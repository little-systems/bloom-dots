.pragma library

// Agent live activities (Bloom agentAlerts.ts at cb6e139, agent_alerts.rs at 63a9bf5).
// Events arrive from `bloom agent-hook` over IPC; nothing here touches disk.

var AGENTS = ["claude", "codex", "opencode"];
var KINDS = ["working", "ready", "attention", "error", "resolved", "stopped"];
var ACTIVITIES = ["thinking", "reading", "editing", "running", "working", "checking"];
var FIELDS = ["agent", "session", "project", "kind", "activity", "at", "pid", "started", "transcript"];
var MAX_PAYLOAD = 4096;
// Product names, never translated (Bloom AGENT_NAMES).
var NAMES = { claude: "Claude Code", codex: "Codex", opencode: "OpenCode" };

var EMPTY = { entries: [], active: null };

// A validated event, or null (Bloom's AgentAlert::validate, unknown fields rejected).
function parse(text) {
	if (typeof text !== "string" || text.length > MAX_PAYLOAD)
		return null;
	var a;
	try { a = JSON.parse(text); } catch (e) { return null; }
	if (a === null || typeof a !== "object" || Array.isArray(a))
		return null;
	for (var key in a)
		if (FIELDS.indexOf(key) < 0)
			return null;
	if (AGENTS.indexOf(a.agent) < 0 || KINDS.indexOf(a.kind) < 0
		|| (a.activity !== undefined && ACTIVITIES.indexOf(a.activity) < 0)
		|| typeof a.session !== "string" || a.session.length === 0 || a.session.length > 256)
		return null;
	var project = Array.from(String(a.project || "")).filter(function (c) { return !/[\u0000-\u001f\u007f-\u009f]/.test(c); }).slice(0, 64).join("");
	var out = { agent: a.agent, session: a.session, project: project || "Agent session", kind: a.kind };
	if (a.activity !== undefined)
		out.activity = a.activity;
	if (a.transcript !== undefined) {
		if (!plainPath(a.transcript))
			return null;
		out.transcript = a.transcript;
	}
	for (var i = 0; i < 3; i++) {
		var n = ["at", "pid", "started"][i];
		if (typeof a[n] === "number" && isFinite(a[n]))
			out[n] = a[n];
	}
	return out;
}

// An absolute .jsonl path with no "..", dot or empty segment, or control characters.
function plainPath(p) {
	return typeof p === "string" && p.length <= 1024 && /^\/.*\.jsonl$/.test(p) && !/[\u0000-\u001f\u007f]/.test(p)
		&& p.split("/").slice(1).every(function (seg) { return seg !== "" && seg !== "." && seg !== ".."; });
}

// Background hooks can finish out of order: an event launched before one
// already seen for its session is stale (bounded to 512 sessions).
function ordered(order, key, at) {
	if (order[key] !== undefined && at < order[key])
		return { stale: true, order: order };
	var next = Object.assign({}, order);
	if (Object.keys(next).length >= 512 && next[key] === undefined)
		next = {};
	next[key] = at;
	return { stale: false, order: next };
}

function sameSession(a, b) { return a.agent === b.agent && a.session === b.session; }
function fresh(entry, now) { return now - entry.received < (entry.kind === "working" ? 86400000 : 600000); }

function priority(entry) {
	return { attention: 0, error: 1, ready: 2, working: 3 }[entry.kind] ?? 4;
}

// Urgent sessions first, then the most recent update.
function sessions(entries) {
	return entries.slice().sort(function (a, b) { return priority(a) - priority(b) || b.received - a.received; });
}

function unread(entries) {
	return sessions(entries.filter(function (e) { return e.unread; }));
}

// A lone attention state stays in the pill until the agent resumes or exits.
function holdSoleAttention(entries, active) {
	return entries.filter(function (e) { return !e.ended; }).length === 1
		&& !!active && active.kind === "attention" && active.unread && !active.ended;
}

// Keep active, unread and working sessions when the queue is full.
function bound(entries, keep) {
	if (entries.length <= 12)
		return entries;
	var removable = entries.filter(function (e) {
		return e !== keep && !e.unread && e.kind !== "working" && e.kind !== "attention";
	});
	var removed = removable.slice(0, entries.length - 12);
	var bounded = entries.filter(function (e) { return removed.indexOf(e) < 0; });
	return bounded.length > 12 ? bounded.slice(-12) : bounded;
}

function withActive(entries, active) {
	return { entries: entries, active: active && entries.indexOf(active) >= 0 ? active : null };
}

function reduce(state, action) {
	switch (action.type) {
	case "clear":
		return EMPTY;
	case "prune": {
		var kept = state.entries.filter(function (e) { return fresh(e, action.now); });
		return withActive(kept, state.active);
	}
	case "receive": {
		var alert = action.alert, now = action.now;
		var previous = state.entries.filter(function (e) { return sameSession(e, alert); })[0];
		if (previous && previous.kind === alert.kind && previous.activity === alert.activity && now - previous.received < 2000)
			return state;
		var rest = state.entries.filter(function (e) { return !sameSession(e, alert) && fresh(e, now); });
		var active = state.active;
		if (alert.kind === "resolved") {
			if (active && sameSession(active, alert))
				active = null;
			return withActive(bound(rest, active), active);
		}
		if (alert.kind === "stopped") {
			// A response that was ready before its process exited is still
			// worth reviewing; an interrupted working/attention session is not.
			var retained = previous && (previous.kind === "ready" || previous.kind === "error")
				? Object.assign({}, previous, { ended: true }) : null;
			if (active && sameSession(active, alert))
				active = retained;
			return withActive(bound(retained ? rest.concat([retained]) : rest, retained), active);
		}
		var continuing = previous && (previous.kind === "working" || previous.kind === "attention");
		// A duplicate completion after the user acknowledged it stays read;
		// a new turn clears unread through its working event.
		var isUnread = alert.kind === "working" ? false : previous && previous.kind === alert.kind ? previous.unread : true;
		var next = { agent: alert.agent, session: alert.session, project: alert.project, kind: alert.kind,
			received: now, started: continuing ? previous.started : now, shown: false, unread: isUnread, ended: false };
		if (alert.activity !== undefined)
			next.activity = alert.activity;
		if (active && sameSession(active, alert))
			active = next;
		else if (active && active.kind === "working" && alert.kind !== "working")
			active = next;
		return withActive(bound(rest.concat([next]), active || next), active);
	}
	case "present": {
		if (state.active)
			return state;
		var live = state.entries.filter(function (e) { return fresh(e, action.now); });
		var pick = live.filter(function (e) { return !e.shown && e.kind === "attention"; })[0]
			|| live.filter(function (e) { return !e.shown && (e.kind === "ready" || e.kind === "error"); })[0]
			|| live.filter(function (e) { return e.kind === "working"; })[0];
		return { entries: live, active: pick || null };
	}
	case "finish": {
		if (!state.active || state.active.kind === "working")
			return state;
		var done = state.active;
		var liveEntries = state.entries.filter(function (e) { return !e.ended; });
		var onlyLive = liveEntries.length === 1 && liveEntries[0] === done;
		var onlyEntry = state.entries.length === 1 && state.entries[0] === done;
		// A lone result has nowhere else to live; acknowledge it instead of
		// leaving a side bubble after the toast. Multiple sessions still queue
		// their unread results for the bubble.
		var acknowledge = (done.kind === "ready" || done.kind === "error") && (onlyLive || onlyEntry);
		return { active: null, entries: state.entries.map(function (e) {
			return e === done ? Object.assign({}, e, { shown: true, unread: acknowledge ? false : e.unread }) : e;
		}) };
	}
	case "focus": {
		var entry = state.entries.filter(function (e) { return sameSession(e, action.entry); })[0];
		if (!entry)
			return state;
		// Attention remains unread until the agent resumes or exits.
		var focused = Object.assign({}, entry, { shown: true, unread: entry.kind === "attention" ? entry.unread : false });
		return { entries: state.entries.map(function (e) { return e === entry ? focused : e; }), active: focused };
	}
	case "dismiss":
		return { entries: state.entries.filter(function (e) { return !sameSession(e, action.entry); }),
			active: state.active && sameSession(state.active, action.entry) ? null : state.active };
	}
	return state;
}

// How long a finished activity holds the Island before it steps aside.
function holdMs(kind) { return kind === "attention" ? 8000 : 4000; }

// Alerts wait while the Island is busy (a panel, the shelf, a device alert,
// an announcement) or Do Not Disturb is on.
function canPresent(s) { return s.enabled && !s.blocked && !s.dnd && s.hasEntries && !s.active; }

// Sessions whose agent process is known, keyed agent:session, so a session
// ends when its agent exits even if no end hook ran (at most 256).
function track(owners, alert) {
	var key = alert.agent + ":" + alert.session;
	var next = Object.assign({}, owners);
	if (alert.kind === "resolved" || alert.kind === "stopped") {
		delete next[key];
		return next;
	}
	if (typeof alert.pid !== "number" || typeof alert.started !== "number")
		return owners;
	if (Object.keys(next).length >= 256 && next[key] === undefined)
		return owners;
	next[key] = { alert: { agent: alert.agent, session: alert.session, project: alert.project, kind: "stopped" },
		pid: alert.pid, started: alert.started };
	return next;
}

// Claude transcripts, keyed agent:session (at most 256). Claude Code sends no
// hook when a turn is interrupted mid-reply or rewound, so a session that has
// been silent while working is checked against its transcript's last entry.
function follow(transcripts, alert) {
	var key = alert.agent + ":" + alert.session;
	if (alert.kind === "resolved" || alert.kind === "stopped") {
		if (transcripts[key] === undefined)
			return transcripts;
		var rest = Object.assign({}, transcripts);
		delete rest[key];
		return rest;
	}
	if (typeof alert.transcript !== "string" || transcripts[key] === alert.transcript
		|| (Object.keys(transcripts).length >= 256 && transcripts[key] === undefined))
		return transcripts;
	var next = Object.assign({}, transcripts);
	next[key] = alert.transcript;
	return next;
}

var QUIET_MS = 5000;

// [{ entry, path }] for working sessions silent for QUIET_MS.
function quiet(state, transcripts, now) {
	var out = [];
	state.entries.forEach(function (e) {
		var path = transcripts[e.agent + ":" + e.session];
		if (e.kind === "working" && path !== undefined && now - e.received >= QUIET_MS)
			out.push({ entry: e, path: path });
	});
	return out;
}

var INTERRUPTED = /^\[Request interrupted by user( for tool use)?\]$/;

function userText(message) {
	var c = message && message.content;
	if (typeof c === "string")
		return c;
	if (Array.isArray(c) && c.length === 1 && c[0] && c[0].type === "text")
		return String(c[0].text);
	return null;
}

// How a transcript's tail says the turn ended: "stopped" (interrupted),
// "ready" (finished; its Stop hook went missing) or "" (still going). The
// first line may be cut; bookkeeping entries are skipped.
function turnEnded(text) {
	var lines = String(text).split("\n");
	for (var i = lines.length - 1; i >= 1; i--) {
		var e;
		try { e = JSON.parse(lines[i]); } catch (err) { continue; }
		if (!e || typeof e !== "object")
			continue;
		if (e.type === "system") {
			if (e.subtype === "stop_hook_summary")
				return "ready";
			continue;
		}
		if (e.type === "user")
			return INTERRUPTED.test(userText(e.message) || "") ? "stopped" : "";
		if (e.type === "assistant")
			return "";
	}
	return "";
}

// The probe prints "\x1e\n" before each file's tail.
function splitTails(text) {
	return String(text).split("\u001e\n").slice(1);
}

// pid -> start time from lines of "<pid> <stat fields after comm>".
function aliveFromStat(text) {
	var alive = {};
	String(text).split("\n").forEach(function (line) {
		var f = line.trim().split(/\s+/);
		if (f.length > 20)
			alive[f[0]] = Number(f[20]);
	});
	return alive;
}

function takeEnded(owners, alive, sampled) {
	if (sampled === undefined) sampled = owners;
	var next = {}, ended = [];
	for (var key in owners) {
		var o = owners[key];
		if (sampled[key] !== o || alive[String(o.pid)] === o.started)
			next[key] = o;
		else
			ended.push(o.alert);
	}
	return { owners: next, ended: ended };
}

function pids(owners) {
	return Object.keys(owners).map(function (k) { return String(owners[k].pid); });
}

// "Connected" is remembered from the first real event per agent (Unix seconds).
function verify(verified, agent, seconds) {
	if (verified[agent] !== undefined)
		return verified;
	var next = Object.assign({}, verified);
	next[agent] = seconds;
	return next;
}

function formatElapsed(started, now) {
	var seconds = Math.max(0, Math.floor((now - started) / 1000));
	return Math.floor(seconds / 60) + ":" + String(seconds % 60).padStart(2, "0");
}

// Control + status + elapsed. The 8 is the gap after the agent control.
var MAX_ACTIVITY_WIDTH = 456;
function activityWidth(controlWidth, statusWidth, elapsedWidth) {
	return Math.min(MAX_ACTIVITY_WIDTH, Math.max(240, Math.ceil(32 + controlWidth + 8 + statusWidth + 24 + elapsedWidth)));
}

// The expanded live activity grows by its fixed rows (Bloom App.tsx).
var SESSIONS_MIN_WIDTH = 400;
var SESSION_ROW_HEIGHT = 42;
var SESSIONS_MAX_ROWS = 4;
var SESSIONS_CHROME = 11;
function sessionsHeight(count) {
	return 36 + SESSIONS_CHROME + Math.min(count, SESSIONS_MAX_ROWS) * SESSION_ROW_HEIGHT;
}

// The pill around the live activity: Bloom's fit width plus its 24px.
function pillSize(fitWidth, count, expanded) {
	var open = expanded && count > 0;
	return { width: open ? Math.max(fitWidth + 24, SESSIONS_MIN_WIDTH) : fitWidth + 24, height: open ? sessionsHeight(count) : 36 };
}

// Session status colours (Bloom AgentAlert.css), dark then light theme.
function kindColor(kind, light) {
	var dark = { ready: "#8ee0c4", attention: "#e9b873", error: "#ef9292", working: "#aeb8c8" };
	var lite = { ready: "#147a63", attention: "#8a5a12", error: "#a33a3a", working: "#5f6878" };
	return (light ? lite : dark)[kind] || "";
}

// The working label's light sweep (Bloom AgentAlert.css): period and the
// bright band's half-width as a fraction of the label (the gradient is 250%
// wide; its colour stops sit `start`% from either edge).
function shimmer(activity) {
	var periods = { editing: 3200, reading: 4000, running: 3800, working: 5200, checking: 5200 };
	var starts = { editing: 46, reading: 44 };
	var start = starts[activity] || 40;
	return { periodMs: periods[activity] || 4800, half: (50 - start) * 2.5 / 100 };
}
