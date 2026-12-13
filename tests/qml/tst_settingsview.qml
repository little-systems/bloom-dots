import QtQuick
import QtTest
import "../../shell/settings"
import "../../shell/common/render"
import "../../shell/common/i18n"

Item {
	id: host
	width: 776
	height: 560

	QtObject {
		id: fakeStore
		property var values: ({})
		property var sets: []
		function set(key, value) {
			const next = Object.assign({}, values);
			next[key] = value;
			values = next;
			sets.push([key, value]);
		}
	}
	readonly property var defaults: ({
		"bloom-lock-media-enabled": true,
		"bloom-show-update-indicator": true, "bloom-reduce-motion": false, "bloom-corners-enabled": true, "bloom-edge-shine-enabled": true, "bloom-calendar-monday-first": false, "bloom-dock-show-background-apps": true, "bloom-night-light": false, "bloom-night-temperature": 4500, "bloom-translate-to": "en", "bloom-timer-sound-enabled": true, "bloom-battery-sound-enabled": true, "bloom-font-family": "", "bloom-ai-model": "gemini-2.5-flash",
		"bloom-osd-timeout": 2000, "bloom-volume-protection-enabled": false, "bloom-volume-max-jump": 10, "bloom-volume-max-level": 99,
		"bloom-notifications-dnd": false, "bloom-notifications-timeout": 2500, "bloom-notifications-history-limit": 200,
		"bloom-media-visualizer-enabled": true, "bloom-media-album-art-enabled": true, "bloom-time-format-24h": false, "bloom-low-power": "off",
		"bloom-low-battery-threshold": 20, "bloom-theme-mode": "dark", "bloom-theme-color": "#007aff",
		"bloom-theme-opacity": 0.8, "bloom-theme-saturation": 0.5, "bloom-theme-brightness": 0.15, "bloom-scale": 1.1,
		"bloom-volume-hud-enabled": true, "bloom-volume-edge-enabled": true,
		"bloom-brightness-hud-enabled": true, "bloom-brightness-edge-enabled": true,
		"bloom-notch-mode": "fixed", "bloom-notch-edge-delay": 200, "bloom-calendar-enabled": true,
		"bloom-notch-command-center-enabled": false, "bloom-notch-devices-enabled": false, "bloom-notch-panel-memory": true,
		"bloom-notch-default-panel": "calendar", "bloom-music-mode-enabled": true, "bloom-music-compact-notch": true,
		"bloom-media-layout": "classic", "bloom-media-ambience-enabled": true, "bloom-media-compact-glow-enabled": true,
		"bloom-shelf-persist": false, "bloom-weather-enabled": true, "bloom-weather-city": "", "bloom-temp-unit": "celsius",
		"bloom-status-widgets": { left: ["weather"], right: ["battery"] },
		"bloom-enabled-modules": ["dock"], "bloom-dock-mode": "smart", "bloom-dock-edge-delay": 200,
		"bloom-dock-preview-enabled": true, "bloom-dock-icon-only": false, "bloom-dock-separator-enabled": true,
		"bloom-dock-workspaces-enabled": true, "bloom-dock-win-number-enabled": true, "bloom-dock-adaptive": false,
		"bloom-dock-extras-position": "left", "bloom-dock-extras-drives": true, "bloom-dock-extras-hidden-drives": "[]",
		"bloom-dock-extras-recycle-bin": true, "bloom-dock-extras-folders": "downloads", "bloom-dock-extras-custom-folders": "[{\"name\":\"Code\",\"path\":\"/code\"}]"
	})

	QtObject {
		id: fakeSys
		property var monitors: [{ name: "eDP-1", description: "Panel", width: 1920, height: 1080, refreshRate: 60.05, scale: 1, x: 0, y: 0, availableModes: ["1920x1080@60.05Hz", "1280x720@60.00Hz"] }]
		property var disks: [{ path: "/", size: 2e11, used: 1e11 }]
		property var hypr: ({})
		property var mixer: [{ id: 1, name: "Music", volume: 0.5 }]
		property var startup: [{ id: "thing", name: "Thing", state: "on" }]
		property var vpns: [{ name: "Work", type: "vpn", active: "no" }]
		property var timezones: ["Asia/Kolkata", "Europe/Paris"]
		property var layouts: ["us", "de"]
		property var defaultChoices: ({ browser: [{ value: "firefox.desktop", label: "Firefox" }] })
		property var installed: [{ id: "a", name: "Alpha" }, { id: "b", name: "Beta" }]
		property var taskEntries: [
			{ id: "io.missioncenter.MissionCenter", name: "Mission Center", categories: ["System", "Monitor"], noDisplay: false },
			{ id: "htop", name: "Htop", categories: ["System", "Monitor"], noDisplay: false },
			{ id: "a", name: "Alpha", categories: ["Utility"], noDisplay: false }]
		function setStreamVolume(i, v) { calls.push(["stream", i, v]); }
		function setStartup(i, o) { calls.push(["startup", i, o]); }
		function setVpn(n, o) { calls.push(["vpn", n, o]); }
		function setTimezone(z) { calls.push(["zone", z]); }
		function setDefault(i, m, d) { calls.push(["default", i, d]); }
		function launch(i) {}
		function uninstall(i) { calls.push(["uninstall", i]); }
		property string aiKey: "missing"
		property string aiCheck: ""
		function setAiKey(k) { calls.push(["key", k]); }
		function removeAiKey() {}
		function checkAi() {}
		property bool hyprLoaded: true
		property string lastError: ""
		function clearError() { lastError = ""; }
		property var hyprLive: ({ "general.gaps_in": 9 })
		property var pendingDisplay: null
		property bool displayBusy: false
		property int pendingSeconds: 15
		function keepDisplay() { calls.push(["keep"]); pendingDisplay = null; }
		function revertDisplay() { calls.push(["revert"]); pendingDisplay = null; }
		property var calls: []
		property var sinks: [{ name: "a", description: "Speakers" }]
		property var sources: []
		property string sink: "a"
		property string source: ""
		property real volume: 0.5
		property bool brightnessAvailable: true
		property real brightness: 0.5
		property string powerMode: "balanced"
		property bool batteryAvailable: false
		property int batteryLevel: 0
		property string hostname: "box"
		property string cpu: "CPU"
		property string memory: "8 GB"
		property string kernel: "7.0"
		property string timezone: "Asia/Kolkata"
		property bool ntp: true
		property int updates: 3
		property var defaults: ({ browser: "org.mozilla.firefox.desktop" })
		function setHypr(path, value) { calls.push(["hypr", path, value]); }
		function setMonitor(m, mode, scale) { calls.push(["monitor", m.name, mode, scale]); }
		function setPowerMode(mode) { calls.push(["power", mode]); }
		function setNtp(on) { calls.push(["ntp", on]); }
		function runUpdates() { calls.push(["updates"]); }
		function setVolume(v) {}
		function setBrightness(v) {}
		function setSink(n) {}
		function setSource(n) {}
	}
	QtObject {
		id: fakeNet
		property bool loaded: true
		property bool available: true
		property bool wifiEnabled: true
		property bool connected: true
		property string ssid: "Home"
		property bool scanning: false
		property string busy: ""
		property var lastError: null
		property var networks: [
			{ ssid: "Home", signal: 80, security: "wpa2", connected: true, saved: true },
			{ ssid: "Cafe", signal: 30, security: "wpa2", connected: false, saved: false }
		]
		property var calls: []
		function clearError() { lastError = null; }
		property var holds: []
		function hold(k, w) { holds.push(w); }
		function refresh(r) { calls.push(["refresh"]); }
		function setWifi(on) { calls.push(["wifi", on]); }
		function connect(s, p) { calls.push(["connect", s, p]); }
		function disconnect(s) { calls.push(["disconnect", s]); }
		function forget(s) { calls.push(["forget", s]); }
	}
	QtObject {
		id: fakeBt
		property bool loaded: true
		property string error: ""
		property bool available: true
		property bool powered: true
		property bool discovering: false
		property string busy: ""
		property string pairing: ""
		property var prompt: null
		property var lastError: null
		property var paired: [{ path: "/a", name: "Buds", connected: false, icon: "audio-headset" }]
		property var nearby: [{ path: "/b", name: "Mouse", icon: "input-mouse" }]
		property var calls: []
		property var holds: []
		function clearError() {}
		function hold(k, w) { holds.push(w); }
		function discover(w) { calls.push(["discover", w]); }
		property string refuse: ""
		function setPowered(on) { return refuse; }
		function setConnected(p, w) { calls.push(["connected", p, w]); }
		function unpair(p) { calls.push(["unpair", p]); }
		function pair(p) { calls.push(["pair", p]); }
		function respond(a, pin) { calls.push(["respond", a, pin]); }
	}
	Component {
		id: viewComponent
		SettingsView { width: 776; height: 560; store: fakeStore; version: "0.1.0"; sys: fakeSys; net: fakeNet; bt: fakeBt }
	}

	QtObject {
		id: fakeAgents
		property var integrations: [
			{ agent: "claude", installed: true, needsUpdate: false, verifiedAt: null, path: "" },
			{ agent: "codex", installed: true, needsUpdate: false, verifiedAt: null, path: "" },
			{ agent: "opencode", installed: false, needsUpdate: false, verifiedAt: null, path: "" }]
		property bool busy: false
		property string error: ""
		property string message: ""
		property string messageAgent: ""
		property var requests: []
		function request(action, agent, kind) { requests = requests.concat([[action, agent ?? "", kind ?? ""]]); }
	}

	TestCase {
		name: "SettingsView"
		when: windowShown

		// Springs land at once, so clicks don't chase moving controls.
		function initTestCase() { Render.reduceMotion = true; }
		function cleanupTestCase() { Render.reduceMotion = false; }

		function make(tab) {
			fakeStore.values = Object.assign({}, host.defaults);
			fakeStore.sets = [];
			const v = createTemporaryObject(viewComponent, host, { tab: tab || "general" });
			verify(v);
			return v;
		}
		function part(v, name) {
			tryVerify(() => findChild(v, name) !== null, 1000, name);
			return findChild(v, name);
		}
		// Scrolls a row into view, however much sits above it.
		function reveal(v, name) {
			waitForRendering(host);
			const page = part(v, "page");
			page.contentY = Math.max(0, part(v, name).mapToItem(page.contentItem, 0, 0).y - 120);
		}
		function click(v, name) {
			waitForRendering(host);
			const it = part(v, name);
			const p = it.mapToItem(host, it.width / 2, it.height / 2);
			mouseClick(host, p.x, p.y);
		}
		function spy(target, signalName) {
			const s = createTemporaryQmlObject("import QtTest; SignalSpy {}", host);
			s.target = target;
			s.signalName = signalName;
			return s;
		}

		function test_largerTypeFitsSettingRows() {
			const v = make();
			const row = part(v, "row:24-Hour Time");
			const label = findChild(row, "label");
			const desc = findChild(row, "desc");
			verify(label.font.pixelSize >= 16);
			verify(desc.font.pixelSize >= 13);
			verify(label.height >= label.font.pixelSize * 1.2);
			verify(desc.height >= desc.font.pixelSize * 1.2);
			verify(row.height >= label.height + desc.height + 20);
		}

		function test_headingFollowsTheTab() {
			const v = make();
			compare(part(v, "heading").text, "General");
			v.tab = "appearance";
			compare(part(v, "heading").text, "Appearance");
			compare(part(v, "copy").text, "Make every surface feel at home on your desktop.");
		}

		// Bloom's boxes as Chromium lays them out (tools/bloom-audit/
		// record-settings.cjs at zoom 1.25, divided back). Bloom has no search
		// or system groups, so the sidebar's tabs sit lower than in Bloom.
		// Text and line heights are larger at the owner's request.
		function test_matchesBloomsLayout() {
			const v = make();
			v.width = 776;
			v.height = 560;
			waitForRendering(host);
			function at(item, x, y, w, h, what) {
				const p = item.mapToItem(v, 0, 0);
				fuzzyCompare(p.x, x, 1, what + " x");
				if (y !== undefined) fuzzyCompare(p.y, y, 1, what + " y");
				if (w !== undefined) fuzzyCompare(item.width, w, 1, what + " width");
				if (h !== undefined) fuzzyCompare(item.height, h, 1, what + " height");
			}
			at(part(v, "tab:general"), 12.8, undefined, 181.2, 36, "tab");
			at(part(v, "close"), 735.2, 16.8, 22, 22, "close");
			at(part(v, "heading"), 230.8, 62.8, undefined, 34, "heading");
			at(part(v, "copy"), 230.8, 99.8, undefined, 18, "copy");
			compare(Math.round(part(v, "row:24-Hour Time").height), 59);
			compare(part(v, "time24").width, 42);
			compare(part(v, "time24").height, 24);
		}

		function test_toggleWrites() {
			const v = make();
			click(v, "time24");
			compare(fakeStore.sets, [["bloom-time-format-24h", true]]);
			verify(part(v, "time24").checked);
		}
		function test_lockMediaPrivacyToggle() {
			const v = make();
			reveal(v, "lockMedia");
			click(v, "lockMedia");
			compare(fakeStore.sets, [["bloom-lock-media-enabled", false]]);
			verify(!part(v, "lockMedia").checked);
		}

		function test_screenCornersToggle() {
			const v = make("appearance");
			reveal(v, "screenCorners");
			verify(part(v, "screenCorners").checked, "on by default");
			click(v, "screenCorners");
			compare(fakeStore.sets, [["bloom-corners-enabled", false]]);
		}

		function test_mondayFirstToggle() {
			const v = make("notch");
			reveal(v, "mondayFirst");
			verify(!part(v, "mondayFirst").checked, "off by default");
			click(v, "mondayFirst");
			compare(fakeStore.sets, [["bloom-calendar-monday-first", true]]);
			fakeStore.values = Object.assign({}, fakeStore.values, { "bloom-calendar-enabled": false });
			verify(!findChild(v, "mondayFirstRow").visible, "hidden without the calendar");
		}

		function test_backgroundAppsToggle() {
			const v = make("dock");
			reveal(v, "backgroundApps");
			verify(part(v, "backgroundApps").checked, "on by default");
			click(v, "backgroundApps");
			compare(fakeStore.sets, [["bloom-dock-show-background-apps", false]]);
		}

		function test_edgeShineToggle() {
			const v = make("appearance");
			reveal(v, "edgeShine");
			verify(part(v, "edgeShine").checked, "on by default");
			click(v, "edgeShine");
			compare(fakeStore.sets, [["bloom-edge-shine-enabled", false]]);
		}

		function test_sliderSnapsToSteps() {
			const v = make();
			reveal(v, "battery");
			const s = findChild(part(v, "battery"), "sliderTrack");
			waitForRendering(host);
			const p = s.mapToItem(host, s.width, s.height / 2);
			mouseClick(host, p.x - 1, p.y);
			compare(fakeStore.sets, [["bloom-low-battery-threshold", 50]]);
			compare(part(v, "row:Low Battery Alert") !== null, true);
			compare(findChild(part(v, "row:Low Battery Alert"), "desc").text, "Trigger at 50%");
		}

		function test_selectPicks() {
			const v = make("appearance");
			click(v, "themeMode");
			click(v, "option:custom");
			compare(fakeStore.sets, [["bloom-theme-mode", "custom"]]);
			compare(part(v, "selectLabel").text, "Custom Color");
			verify(!part(v, "selectPopup").visible);
			verify(part(v, "color").visible, "custom mode shows its colour");
		}

		function test_scaleButtonsStopAtTheEnds() {
			const v = make("appearance");
			reveal(v, "scale:up");
			click(v, "scale:up");
			click(v, "scale:up");
			compare(fakeStore.values["bloom-scale"], 1.3);
			click(v, "scale:up");
			compare(fakeStore.sets.length, 2);
		}

		function test_edgeRowsFollowTheirHud() {
			const v = make("overlays");
			verify(part(v, "volumeEdge").visible);
			click(v, "volume");
			compare(fakeStore.values["bloom-volume-hud-enabled"], false);
			verify(!part(v, "volumeEdge").visible);
		}

		function test_actionsSignal() {
			const v = make();
			const restart = spy(v, "restartRequested"), quit = spy(v, "quitRequested");
			reveal(v, "restart");
			click(v, "restart");
			reveal(v, "quit");
			click(v, "quit");
			compare([restart.count, quit.count], [1, 1]);
		}

		function test_about() {
			const v = make("about");
			compare(part(v, "version").text, "Version 0.1.0");
			const exported = spy(v, "exportRequested"), imported = spy(v, "importRequested");
			reveal(v, "export");
			click(v, "export");
			reveal(v, "import");
			click(v, "import");
			compare([exported.count, imported.count], [1, 1]);
		}

		// Bloom's Language row (GeneralTab.tsx): first in System, System default
		// plus each language in its own name; the choice applies live.
		function test_languageRow() {
			const v = make("general");
			const select = part(v, "language");
			compare(select.options.map(o => o.label), ["System default", "English", "Italiano", "Русский", "Français", "Español",
				"Português (Brasil)", "Português (Portugal)"]);
			compare(select.options.map(o => o.value), ["system", "en", "it", "ru", "fr", "es", "pt-BR", "pt-PT"]);
			compare(select.value, "system");
			select.activated("ru");
			compare(v.store.values["bloom-language"], "ru");
			tryCompare(I18n, "language", "ru");
			compare(part(v, "title").text, "Настройки");
			v.query = I18n.t("settings.appearance.themeMode");
			verify(v._hits.some(hit => hit.tab === "appearance"), "search follows the chosen language");
			select.activated("system");
		}

		// Bloom's "Made with ❤️ by" credit, both authors linked to GitHub.
		function test_aboutCreditsLinkToTheAuthors() {
			const v = make("about");
			const link = spy(v, "linkRequested");
			compare(part(v, "credit:dhanush").author, "Dhanush");
			compare(part(v, "credit:sehaz").author, "Sehaz");
			compare(part(v, "creditHeart").text, "\u2764\uFE0F", "Bloom's colour ❤️ emoji");
			// Centred on the page, under both the Bloom and the distribution identity.
			v.sys = { osInfo: { name: "Arch Linux", release: "Rolling release" } };
			const credit = part(v, "credit"), distro = part(v, "distributionIdentity");
			tryVerify(() => distro.visible, 1000, "the distribution identity");
			fuzzyCompare(credit.x + credit.width / 2, credit.parent.width / 2, 1);
			verify(credit.mapToItem(null, 0, 0).y > distro.mapToItem(null, 0, distro.height).y, "below both identities");
			click(v, "credit:dhanush");
			click(v, "credit:sehaz");
			compare(link.count, 2);
			compare(String(link.signalArguments[0][0]), "https://github.com/DhanushSantosh");
			compare(String(link.signalArguments[1][0]), "https://github.com/SehajveerSingh2005");
		}

		function test_aboutSystemMetadataOmitsUnavailableFields() {
			const v = make("about");
			v.sys = { osInfo: { name: "Arch Linux", release: "Rolling release" }, kernel: "7.0-fixture", architecture: "x86_64" };
			compare(part(v, "systemValue:Distribution").text, "Arch Linux");
			compare(part(v, "systemValue:Release").text, "Rolling release");
			compare(part(v, "systemValue:Kernel").text, "7.0-fixture");
			verify(!findChild(v, "aboutSystem:Edition"));
			v.sys = {};
			tryVerify(() => !part(v, "distributionIdentity").visible);
		}

		// About is the one place for this machine: device details sit in its
		// System group, there is no separate Device page, and the Data group
		// keeps the normal gap below System.
		function test_aboutHoldsTheDeviceDetails() {
			const v = make("about");
			v.sys = { osInfo: { name: "Arch Linux", id: "arch" }, kernel: "7.0-fixture", architecture: "x86_64",
				hostname: "arch-dev", cpu: "Intel i3", memory: "11.5 GB" };
			compare(part(v, "systemValue:Device Name").text, "arch-dev");
			compare(part(v, "systemValue:Processor").text, "Intel i3");
			compare(part(v, "systemValue:Memory").text, "11.5 GB");
			compare(part(v, "systemValue:Kernel").text, "7.0-fixture");
			verify(findChild(v, "tab:about"), "sidebar is built");
			verify(!findChild(v, "tab:device"), "no separate Device page");
			const data = part(v, "dataLabel");
			compare(data.above, part(v, "systemLabel").aboveGroup, "Data has the normal group gap");
			verify(data.above > 0);
		}

		function test_resetAsksFirst() {
			const v = make();
			const confirmed = spy(v, "resetConfirmed");
			reveal(v, "reset");
			click(v, "reset");
			verify(part(v, "confirm").visible);
			click(v, "confirmCancel");
			verify(!part(v, "confirm").visible);
			compare(confirmed.count, 0);
			click(v, "reset");
			click(v, "confirmOk");
			compare(confirmed.count, 1);
		}

		function test_openSetupReplaysTheGuide() {
			const v = make();
			const requested = spy(v, "setupRequested");
			reveal(v, "openSetup");
			compare(part(v, "openSetupLabel").text, "Open setup");
			click(v, "openSetup");
			compare(requested.count, 1);
		}

		// Opening Integrations asks the backend for the agents' status.
		function test_integrationsAskForStatusWhenOpened() {
			const v = make("general");
			v.agentIntegrations = fakeAgents;
			fakeAgents.requests = [];
			v.tab = "integrations";
			compare(fakeAgents.requests, [["status", "", ""]]);
		}

		// Bloom's AgentIntegrations: "Setup help" opens a two-step verify guide.
		function test_integrationSetupGuide() {
			const v = make("integrations");
			v.agentIntegrations = fakeAgents;
			reveal(v, "help-claude");
			click(v, "help-claude");
			compare(part(v, "setupTitle").text, "Verify Claude Code");
			compare(part(v, "setupStep1").text, "Restart Claude Code");
			compare(part(v, "setupStep1Desc").text, "Restart the agent to load the integration.");
			compare(part(v, "setupStep2").text, "Send a new prompt");
			click(v, "help-codex");
			compare(part(v, "setupStep1").text, "Allow Bloom’s hooks");
			reveal(v, "setupClose");
			click(v, "setupClose");
			verify(!part(v, "setupPanel").visible);
			verify(part(v, "activityNote").text.startsWith("The activity stays in the notch"));
		}

		function test_integrationMessages() {
			const v = make("integrations");
			v.agentIntegrations = fakeAgents;
			fakeAgents.message = "preview";
			compare(part(v, "integrationMessage").text, "Preview sent to the Island. It shows when the Island is free and Do Not Disturb is off.");
			fakeAgents.message = "disconnected";
			fakeAgents.messageAgent = "codex";
			compare(part(v, "integrationMessage").text, "Codex disconnected. Restart the agent to apply.");
			fakeAgents.message = "";
			verify(!part(v, "integrationMessage").visible);
		}

		function test_lastPanelCantTurnOff() {
			const v = make("notch");
			verify(!part(v, "calendar").enabled, "the only panel on stays on");
		}

		function test_notchRowsFollowTheirSettings() {
			const v = make("notch");
			verify(!part(v, "notchPeek").visible);
			verify(!part(v, "defaultPanel").visible);
			fakeStore.set("bloom-notch-mode", "peek");
			fakeStore.set("bloom-notch-panel-memory", false);
			verify(part(v, "notchPeek").visible);
			verify(part(v, "defaultPanel").visible);
		}

		function test_citySearch() {
			const v = make("notch");
			const queried = spy(v, "cityQueried");
			const field = part(v, "city");
			field.forceActiveFocus();
			waitForRendering(host);
			part(v, "page").contentY = field.mapToItem(part(v, "page").contentItem, 0, 0).y - 120;
			keyClick("P");
			compare(queried.count, 1);
			v.cityResults = [{ name: "Pune", country: "India", latitude: 18.5, longitude: 73.8 }];
			click(v, "cityResult:Pune");
			compare(fakeStore.values["bloom-weather-city"], "Pune");
			compare(fakeStore.values["bloom-weather-lat"], 18.5);
			compare(fakeStore.values["bloom-weather-lon"], 73.8);
		}

		// Owner: new city results under a resting pointer stay dark until it
		// moves.
		function test_cityTypingIgnoresHoverUntilThePointerMoves() {
			const v = make("notch");
			const field = part(v, "city");
			field.forceActiveFocus();
			waitForRendering(host);
			part(v, "page").contentY = field.mapToItem(part(v, "page").contentItem, 0, 0).y - 120;
			keyClick("P");
			v.cityResults = [{ name: "Pune", country: "India", latitude: 18.5, longitude: 73.8 }];
			waitForRendering(host);
			const city = part(v, "cityResult:Pune");
			const at = city.mapToItem(host, city.width / 2, city.height / 2);
			mouseMove(host, at.x, at.y);
			tryVerify(() => city.color.a > 0, 500, "moving onto a result lights it");
			keyClick("u");
			v.cityResults = [{ name: "Pune", country: "India", latitude: 18.5, longitude: 73.8 }, { name: "Puri", country: "India", latitude: 19.8, longitude: 85.8 }];
			waitForRendering(host);
			const now = part(v, "cityResult:Pune");
			mouseMove(host, at.x, at.y);
			wait(100);
			compare(now.color.a, 0, "a still pointer stays dark while typing");
			mouseMove(host, at.x + 20, at.y);
			tryVerify(() => now.color.a > 0, 500, "moving brings it back");
		}

		function test_dockToggleEditsTheModules() {
			const v = make("dock");
			verify(part(v, "dockRows").visible);
			click(v, "dock");
			compare(fakeStore.values["bloom-enabled-modules"], []);
			verify(!part(v, "dockRows").visible);
		}

		function test_dockExtrasChips() {
			const v = make("dock");
			v.drives = [{ id: "sda1", label: "Data" }];
			const d = part(v, "disclosure:Manage dock extras");
			d.open = true;
			reveal(v, "folder:documents");
			click(v, "folder:documents");
			compare(fakeStore.values["bloom-dock-extras-folders"], "downloads,documents");
			reveal(v, "drive:sda1");
			click(v, "drive:sda1");
			compare(fakeStore.values["bloom-dock-extras-hidden-drives"], '["sda1"]');
			reveal(v, "removeFolder:/code");
			click(v, "removeFolder:/code");
			compare(fakeStore.values["bloom-dock-extras-custom-folders"], "[]");
		}

		function test_widgetButtons() {
			const v = make("notch");
			part(v, "disclosure:Choose status widgets").open = true;
			part(v, "page").contentY = 900;
			click(v, "pill:weather:swap");
			compare(fakeStore.values["bloom-status-widgets"], { left: [], right: ["battery", "weather"] });
			click(v, "pill:weather:x");
			compare(fakeStore.values["bloom-status-widgets"], { left: [], right: ["battery"] });
		}

		function test_widgetDragBetweenZones() {
			const v = make("notch");
			part(v, "disclosure:Choose status widgets").open = true;
			waitForRendering(host);
			const page = part(v, "page");
			page.contentY = page.contentHeight - page.height;
			waitForRendering(host);
			const pill = part(v, "pill:cpu"), zone = part(v, "zone:left");
			const from = pill.mapToItem(host, pill.width / 2, pill.height / 2);
			const to = zone.mapToItem(host, zone.width - 30, zone.height / 2);
			mousePress(host, from.x, from.y);
			for (let i = 1; i <= 6; i++) {
				mouseMove(host, from.x + (to.x - from.x) * i / 6, from.y + (to.y - from.y) * i / 6);
				wait(20);
			}
			verify(part(v, "dragGhost").visible, "the pill follows the pointer");
			mouseRelease(host, to.x, to.y);
			compare(fakeStore.values["bloom-status-widgets"].left, ["weather", "cpu"]);
		}

		function test_systemPagesShowInTheSidebar() {
			const v = make();
			click(v, "tab:display");
			compare(part(v, "heading").text, "Display");
			verify(part(v, "page:display").visible);
		}

		function test_displayChangesGoThroughTheStore() {
			fakeSys.calls = [];
			const v = make("display");
			click(v, "mode:eDP-1");
			click(v, "option:1280x720@60.00Hz");
			compare(fakeSys.calls, [["monitor", "eDP-1", "1280x720@60.00Hz", 1]]);
		}

		function test_windowsPageWritesHyprland() {
			fakeSys.calls = [];
			const v = make("hyprland");
			click(v, "animations");
			compare(fakeSys.calls, [["hypr", "animations.enabled", false]]);
		}

		function test_updatesCountsAndRuns() {
			fakeSys.calls = [];
			const v = make("updates");
			compare(findChild(part(v, "runUpdates"), "label").text, "3 Updates Available");
			click(v, "runUpdates");
			compare(fakeSys.calls, [["updates"]]);
		}

		// Leaving a tall system page left its height behind, pushing Bloom's
		// tabs and the connection panels down the page.
		function test_noGapAfterLeavingASystemPage() {
			const v = make("hyprland");
			waitForRendering(host);
			v.tab = "overlays";
			waitForRendering(host);
			const y = part(v, "row:Volume HUD").mapToItem(part(v, "page").contentItem, 0, 0).y;
			verify(y < 150, "the first group sits under the heading, not at " + y);
		}

		function test_tabReachesControls() {
			const v = make();
			waitForRendering(host);
			part(v, "time24").forceActiveFocus();
			keyClick(Qt.Key_Space);
			compare(fakeStore.values["bloom-time-format-24h"], true);
			keyClick(Qt.Key_Tab);
			verify(!part(v, "time24").activeFocus, "tab moves on");
		}

		function test_sliderKeys() {
			const v = make();
			part(v, "battery").forceActiveFocus();
			keyClick(Qt.Key_Right);
			compare(fakeStore.values["bloom-low-battery-threshold"], 25);
			keyClick(Qt.Key_Home);
			compare(fakeStore.values["bloom-low-battery-threshold"], 5);
			keyClick(Qt.Key_End);
			compare(fakeStore.values["bloom-low-battery-threshold"], 50);
		}

		function test_selectKeys() {
			const v = make("appearance");
			part(v, "themeMode").forceActiveFocus();
			keyClick(Qt.Key_Return);
			verify(part(v, "selectPopup").visible);
			const list = part(v, "popupList");
			tryCompare(list.parent, "height", list.y + list.height, 2000, "no empty bottom inset");
			keyClick(Qt.Key_Down);
			keyClick(Qt.Key_Return);
			compare(fakeStore.values["bloom-theme-mode"], "light");
			verify(part(v, "themeMode").activeFocus, "focus comes back");
			keyClick(Qt.Key_Return);
			keyClick(Qt.Key_Escape);
			verify(!part(v, "selectPopup").visible);
		}

		function test_pageShortcuts() {
			const v = make("display");
			waitForRendering(host);
			v.forceActiveFocus();
			keyClick(Qt.Key_PageDown, Qt.ControlModifier);
			compare(v.tab, "sound");
			keyClick(Qt.Key_PageUp, Qt.ControlModifier);
			compare(v.tab, "display");
		}

		function test_actionRowFromTheKeyboard() {
			const v = make();
			const restart = spy(v, "restartRequested");
			part(v, "restart").forceActiveFocus();
			keyClick(Qt.Key_Return);
			compare(restart.count, 1);
		}

		function test_controlsHaveNames() {
			const v = make();
			compare(part(v, "time24").accessibleName, "24-Hour Time");
			compare(part(v, "battery").accessibleName, "Low Battery Alert");
		}

		function test_displayChangeAsksToKeep() {
			fakeSys.calls = [];
			const v = make("display");
			verify(!part(v, "keepDisplay").visible);
			fakeSys.pendingDisplay = { name: "eDP-1" };
			verify(part(v, "keepDisplay").visible);
			compare(part(v, "keepCountdown").text, "Reverting in 15 seconds");
			click(v, "displayRevert");
			compare(fakeSys.calls, [["revert"]]);
			verify(!part(v, "keepDisplay").visible);
		}

		function test_displayConfirmationWaitsForWorker() {
			fakeSys.calls = [];
			fakeSys.pendingDisplay = { name: "eDP-1" };
			fakeSys.displayBusy = true;
			const v = make("display");
			verify(!part(v, "displayKeep").enabled);
			verify(!part(v, "displayRevert").enabled);
			compare(part(v, "keepCountdown").text, "Applying display settings…");
			fakeSys.displayBusy = false;
			verify(part(v, "displayKeep").enabled);
			click(v, "displayKeep");
			compare(fakeSys.calls, [["keep"]]);
		}

		function test_pagesShowLiveValues() {
			const v = make("hyprland");
			compare(part(v, "gapsIn").value, 9);
			compare(findChild(part(v, "row:Inner Gaps"), "desc").text, "9 px between windows");
		}

		function test_volumeProtectionRows() {
			const v = make("overlays");
			verify(!part(v, "maxJump").visible);
			fakeStore.set("bloom-volume-protection-enabled", true);
			verify(part(v, "maxJump").visible);
		}

		function test_networkConnectsWithAPassword() {
			fakeNet.calls = [];
			const v = make("network");
			click(v, "net:Cafe");
			const field = part(v, "password:Cafe");
			verify(field.visible);
			field.text = "secret";
			click(v, "netConnect:Cafe");
			compare(fakeNet.calls[fakeNet.calls.length - 1], ["connect", "Cafe", "secret"]);
		}

		function test_networkDisconnects() {
			fakeNet.calls = [];
			const v = make("network");
			click(v, "net:Home");
			click(v, "netDisconnect:Home");
			compare(fakeNet.calls[fakeNet.calls.length - 1], ["disconnect", "Home"]);
		}

		function test_bluetoothPageActs() {
			fakeBt.calls = [];
			const v = make("bluetooth");
			click(v, "device:Buds");
			click(v, "deviceConnect:Buds");
			// The last test's page stops discovery as it goes.
			const calls = () => fakeBt.calls.filter(c => c[0] !== "discover");
			compare(calls()[0], ["connected", "/a", true]);
			click(v, "nearby:Mouse");
			compare(calls()[1], ["pair", "/b"]);
		}

		function test_pairingConfirm() {
			fakeBt.calls = [];
			const v = make("bluetooth");
			fakeBt.pairing = "/b";
			fakeBt.prompt = { kind: "confirm", pin: "123456" };
			compare(part(v, "pairPrompt").text, "Does the device show 123456?");
			click(v, "pairYes");
			compare(fakeBt.calls.filter(c => c[0] !== "discover")[0][0], "respond");
			fakeBt.pairing = "";
			fakeBt.prompt = null;
		}

		// The same page object serves both tabs.
		function test_movingToBluetoothStartsWatchingIt() {
			const v = make("network");
			fakeBt.holds = [];
			fakeNet.holds = [];
			v.tab = "bluetooth";
			compare(fakeNet.holds, [false]);
			compare(fakeBt.holds, [true]);
		}

		function test_notYetKnownIsNotAbsent() {
			const v = make("bluetooth");
			fakeBt.loaded = false;
			fakeBt.available = false;
			compare(findChild(part(v, "row:Bluetooth"), "desc").text, "Checking…");
			verify(!part(v, "bluetooth").enabled);
			fakeBt.loaded = true;
			compare(findChild(part(v, "row:Bluetooth"), "desc").text, "No Bluetooth adapter found");
			fakeBt.available = true;
		}

		function test_noInventedHyprlandValues() {
			const v = make("hyprland");
			fakeSys.hyprLoaded = false;
			verify(part(v, "hyprNotice").visible);
			verify(!part(v, "gapsIn").enabled);
			verify(!part(v, "animations").enabled);
			fakeSys.hyprLoaded = true;
			verify(part(v, "gapsIn").enabled);
		}

		function test_failuresAreShown() {
			const v = make();
			verify(!part(v, "errorBanner").visible);
			fakeSys.lastError = "Couldn't change automatic time";
			verify(part(v, "errorBanner").visible);
			compare(part(v, "errorText").text, "Couldn't change automatic time");
			fakeSys.lastError = "";
			v.saveError = "bloom-scale: too big";
			compare(part(v, "errorText").text, "bloom-scale: too big");
		}

		function test_ntpWaitsForTheSystem() {
			fakeSys.calls = [];
			fakeSys.ntp = false;
			const v = make("time");
			click(v, "ntp");
			compare(fakeSys.calls, [["ntp", true]]);
			verify(!part(v, "ntp").checked, "stays until the read-back says otherwise");
		}

		function test_aiKeySavesAndClears() {
			fakeSys.calls = [];
			const v = make("ai");
			compare(findChild(part(v, "aiKeyRow"), "desc").text, "Not set");
			const field = part(v, "aiKey");
			field.text = "  k3y  ";
			click(v, "aiSave");
			compare(fakeSys.calls, [["key", "k3y"]]);
			compare(field.text, "", "the key doesn't stay on screen");
		}

		function test_aiKeyIsHidden() {
			const v = make("ai");
			verify(part(v, "aiKey").secret);
		}

		function test_searchFindsARowOnAnotherPage() {
			const v = make();
			const field = part(v, "settingsSearch");
			field.text = "gaps";
			click(v, "hit:Inner Gaps");
			compare(v.tab, "hyprland");
			compare(field.text, "", "search clears after going there");
		}

		// Owner: while typing, a resting pointer doesn't light up a result
		// until it moves.
		function test_typingIgnoresHoverUntilThePointerMoves() {
			const v = make();
			part(v, "settingsSearch").focusField();
			keyClick("g");
			keyClick("a");
			waitForRendering(host);
			const hit = part(v, "hit:Inner Gaps");
			const at = hit.mapToItem(host, hit.width / 2, hit.height / 2);
			mouseMove(host, at.x, at.y);
			tryVerify(() => hit.color.a > 0, 500, "hover lights the result");
			keyClick("p");
			waitForRendering(host);
			const now = part(v, "hit:Inner Gaps");
			const under = now.mapToItem(host, now.width / 2, now.height / 2);
			mouseMove(host, under.x, under.y);
			wait(100);
			compare(now.color.a, 0, "a still pointer stays dark while typing");
			mouseMove(host, under.x + 20, under.y);
			tryVerify(() => now.color.a > 0, 500, "moving brings it back");
		}

		// Owner: the opacity slider runs from 60% to 100%.
		function test_opacitySliderStartsAtSixty() {
			const v = make("appearance");
			const slider = part(v, "opacity");
			compare(slider.from, 0.6);
			compare(slider.to, 1);
		}

		function test_searchWithNothing() {
			const v = make();
			part(v, "settingsSearch").text = "zzzz";
			verify(part(v, "noHits").visible);
		}

		function test_missingFontIsRefused() {
			const v = make("appearance");
			part(v, "font").text = "Not A Real Font";
			part(v, "font").accepted();
			compare(fakeStore.sets, []);
			compare(findChild(part(v, "fontRow"), "desc").text, "That font isn't installed");
		}

		function test_refusedBluetoothSays() {
			const v = make("bluetooth");
			fakeBt.refuse = "Bluetooth adapter unavailable";
			click(v, "bluetooth");
			compare(part(v, "toggleError").text, "Bluetooth adapter unavailable");
			fakeBt.refuse = "";
		}

		function test_startupToggles() {
			fakeSys.calls = [];
			const v = make("apps");
			reveal(v, "startup:thing");
			click(v, "startup:thing");
			compare(fakeSys.calls[0], ["startup", "thing", false]);
			verify(part(v, "startup:thing").checked, "stays until the read-back");
		}

		function test_defaultAppChanges() {
			fakeSys.calls = [];
			const v = make("apps");
			click(v, "default:browser");
			click(v, "option:firefox.desktop");
			compare(fakeSys.calls[0], ["default", "browser", "firefox.desktop"]);
		}

		// Owner: a default task manager beside the other default apps; it is
		// Bloom's own setting (no MIME type), Mission Center unless changed.
		function test_defaultTaskManager() {
			const v = make("apps");
			fakeStore.values = Object.assign({}, fakeStore.values, { "bloom-task-manager": "io.missioncenter.MissionCenter" });
			const row = part(v, "row:Task manager");
			compare(findChild(row, "desc").text, "Mission Center");
			click(v, "default:taskManager");
			part(v, "option:io.missioncenter.MissionCenter");
			verify(findChild(v, "option:a") === null, "only task managers are offered");
			click(v, "option:htop");
			compare(fakeStore.sets[fakeStore.sets.length - 1], ["bloom-task-manager", "htop"]);
			compare(findChild(row, "desc").text, "Htop");
		}

		// Owner: Settings opens fast. A system page builds only when shown, so
		// the hidden Apps list doesn't rebuild as desktop entries load.
		function test_onlyTheShownSystemPageIsBuilt() {
			const v = make("display");
			part(v, "page:display");
			waitForRendering(host);
			compare(findChild(v, "app:a"), null, "the Apps page waits until it is opened");
			compare(findChild(v, "page:sound"), null);
			v.tab = "apps";
			part(v, "app:a");
		}

		// Each tab gets the view's live values and hands its requests up.
		function test_tabsForwardTheirValuesAndRequests() {
			const v = make("general");
			const tab = () => part(v, "tabLoader").item;
			const fired = (name, call, check) => {
				const s = spy(v, name);
				call();
				compare(s.count, 1, name);
				if (check) check(s.signalArguments[0]);
			};
			verify(tab().popup !== null);
			compare(tab().theme, v.theme);
			compare(tab().store, v.store);
			const was = v.autostart;
			v.autostart = !was;
			compare(tab().autostart, !was, "autostart stays bound");
			v.autostart = was;
			fired("autostartToggled", () => tab().autostartToggled(true), a => compare(a[0], true));
			fired("restartRequested", () => tab().restartRequested());
			fired("quitRequested", () => tab().quitRequested());
			fired("setupRequested", () => tab().setupRequested());
			tab().resetRequested();
			verify(part(v, "confirm").visible, "reset asks first");
			part(v, "confirm").visible = false;

			v.tab = "appearance";
			fired("colorRequested", () => tab().colorRequested());

			v.tab = "notch";
			v.cityResults = [{ name: "Pune", country: "India" }];
			compare(tab().cityResults.length, 1);
			fired("cityQueried", () => tab().cityQueried("Pu"), a => compare(a[0], "Pu"));

			v.tab = "dock";
			v.drives = [{ id: "sda1", label: "Data" }];
			compare(tab().drives.length, 1);
			fired("addFolderRequested", () => tab().addFolderRequested());

			v.tab = "integrations";
			compare(tab().backend, v.agentIntegrations);

			v.tab = "about";
			v.version = "9.9.9";
			compare(tab().version, "9.9.9");
			compare(tab().exportLabel, v.exportLabel);
			fired("exportRequested", () => tab().exportRequested());
			fired("importRequested", () => tab().importRequested());
			fired("linkRequested", () => tab().linkRequested("https://example.com"), a => compare(String(a[0]), "https://example.com"));
		}

		// A preloaded Settings is reused: each open starts fresh on its page.
		function test_resetOpensAPageFresh() {
			const v = make("general");
			part(v, "settingsSearch").text = "gaps";
			part(v, "confirm").visible = true;
			v.tab = "about";
			part(v, "page").contentY = 100;
			v.reset("sound");
			compare(v.tab, "sound");
			compare(part(v, "settingsSearch").text, "");
			verify(!part(v, "confirm").visible);
			compare(part(v, "page").contentY, 0);
			v.tab = "general";
			part(v, "page").contentY = 100;
			v.reset("general");
			compare(part(v, "page").contentY, 0, "the same page also starts at the top");
		}

		function test_installedAppsFilter() {
			const v = make("apps");
			reveal(v, "appSearch");
			part(v, "appSearch").text = "alp";
			tryVerify(() => findChild(v, "app:a") !== null && findChild(v, "app:b") === null, 1000, "filtered");
		}

		function test_timeZonePicker() {
			fakeSys.calls = [];
			const v = make("time");
			part(v, "zoneSearch").text = "paris";
			click(v, "zone:Europe/Paris");
			compare(fakeSys.calls[0], ["zone", "Europe/Paris"]);
		}

		function test_vpn() {
			fakeSys.calls = [];
			const v = make("network");
			reveal(v, "vpn:Work");
			click(v, "vpn:Work");
			compare(fakeSys.calls[0], ["vpn", "Work", true]);
		}

		function test_badLayoutIsRefused() {
			fakeSys.calls = [];
			const v = make("input");
			part(v, "layouts").text = "us,zz";
			part(v, "layouts").accepted();
			compare(fakeSys.calls, []);
			compare(findChild(part(v, "layoutRow"), "desc").text, "zz isn't a layout");
		}

		function test_appVolumes() {
			const v = make("sound");
			verify(part(v, "stream:Music").visible);
		}

		function test_nightLight() {
			const v = make("display");
			reveal(v, "nightLight");
			click(v, "nightLight");
			compare(fakeStore.values["bloom-night-light"], true);
		}

		function test_scrollbarAppearsOnlyWhenNeeded() {
			const v = make("display");
			waitForRendering(host);
			verify(!part(v, "pageThumb").visible);
			v.tab = "notch";
			waitForRendering(host);
			tryVerify(() => part(v, "pageThumb").visible, 1000, "long page");
			verify(part(v, "sideThumb").visible, "the sidebar overflows");
		}

		function test_pageKeysScroll() {
			const v = make("notch");
			waitForRendering(host);
			v.forceActiveFocus();
			keyClick(Qt.Key_PageDown);
			verify(part(v, "page").contentY > 100);
		}

		function test_longSelectScrolls() {
			const v = make("general");
			const popup = part(v, "selectPopup");
			popup.show(part(v, "lowPower"), new Array(30).fill(0).map((_, i) => ({ value: "o" + i, label: "Option " + i })), () => {}, "o0");
			tryVerify(() => part(v, "popupList").contentHeight > part(v, "popupList").height, 1000, "scrolls");
			keyClick(Qt.Key_Escape);
		}

		function test_closeSignals() {
			const v = make();
			const closed = spy(v, "closeRequested");
			click(v, "close");
			compare(closed.count, 1);
		}
	}
}
