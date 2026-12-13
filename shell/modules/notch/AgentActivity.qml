import QtQuick
import QtQuick.Effects
import "../../common"
import "../../common/i18n"
import "../../common/render"
import "../../services/agents.js" as Agents

// The live activity (Bloom AgentAlert.tsx/.css): a compact row whose agent
// control expands the list of every agent session below it.
Item {
	id: root

	property var entry: null
	property var sessions: []
	property bool expanded: false
	property real now: 0
	property bool light: false
	property color ink: "white"
	property color mutedInk: "#999999"
	property color badgeFill: "black"
	signal toggleRequested()
	signal focusRequested(var session)
	readonly property bool working: entry?.kind === "working"
	readonly property string activity: entry?.activity === "checking" ? "working" : entry?.activity ?? "thinking"
	readonly property string label: entry ? root.statusLabel(entry) : ""
	readonly property int count: root.sessions.length
	readonly property int desiredWidth: Agents.activityWidth(toggle.width, status.implicitWidth, elapsed.width)
	readonly property string toggleLabel: root.expanded ? I18n.t("agentActivity.hideSessions") : I18n.tCount("agentActivity.showSessions", root.count)

	function statusLabel(session) {
		if (session.kind === "working")
			return I18n.t("agentActivity." + (session.activity === "checking" ? "working" : session.activity ?? "thinking"));
		return I18n.t("agentActivity." + session.kind);
	}
	function kindInk(kind) {
		if (kind === "stopped" || kind === "resolved")
			return root.mutedInk;
		return Agents.kindColor(kind, root.light) || root.ink;
	}

	height: 36
	visible: opacity > 0
	opacity: entry ? 1 : 0
	Behavior on opacity { NumberAnimation { duration: Render.reduceMotion ? 0 : 150 } }

	// The agent control: logo plus, when collapsed over several sessions, their count.
	Rectangle {
		id: toggle
		objectName: "sessionToggle"
		x: 12
		y: (36 - height) / 2
		width: logo.width + 8
		height: 28
		radius: 7
		color: toggleMouse.containsMouse ? Qt.rgba(0.5, 0.5, 0.5, 0.12) : "transparent"
		Behavior on color { ColorAnimation { duration: Render.reduceMotion ? 0 : 150 } }
		activeFocusOnTab: root.entry !== null
		Accessible.role: Accessible.Button
		Accessible.name: root.toggleLabel
		Accessible.onPressAction: root.toggleRequested()
		Keys.onReturnPressed: root.toggleRequested()
		Keys.onSpacePressed: root.toggleRequested()
		HoverHint { text: root.toggleLabel }

		Rectangle {
			visible: toggle.activeFocus
			anchors.fill: parent
			anchors.margins: -4
			radius: toggle.radius + 4
			color: "transparent"
			border.width: 2
			border.color: root.ink
		}
		AgentLogo {
			id: logo
			objectName: "logo"
			x: 4
			anchors.verticalCenter: parent.verticalCenter
			agent: root.entry?.agent ?? ""
			light: root.light
			working: root.working
		}
		// Bloom .agent-session-count: 12px, ringed in 32% ink, at left 15 / bottom 1.
		Rectangle {
			objectName: "sessionCount"
			visible: root.count > 1 && !root.expanded
			x: 14
			y: toggle.height - 1 - 12 - 1
			width: countFill.width + 2
			height: 14
			radius: 7
			color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.32)
			Rectangle {
				id: countFill
				x: 1
				y: 1
				width: Math.max(12, countText.implicitWidth + 4)
				height: 12
				radius: 6
				color: root.badgeFill
				Text {
					id: countText
					anchors.centerIn: parent
					text: String(root.count)
					color: root.ink
					font.family: Fonts.family
					font.pixelSize: Fonts.px(8)
					font.weight: Font.Bold
				}
			}
		}
		MouseArea {
			id: toggleMouse
			anchors.fill: parent
			hoverEnabled: true
			cursorShape: Qt.PointingHandCursor
			onClicked: root.toggleRequested()
		}
	}

	Text {
		id: status
		anchors.left: toggle.right
		anchors.leftMargin: 8
		anchors.right: elapsed.left
		anchors.rightMargin: 24
		y: (36 - height) / 2
		text: root.label
		textFormat: Text.PlainText
		elide: Text.ElideRight
		objectName: "status"
		// Working labels sit at 78% ink under the sweep (Bloom AgentAlert.css).
		color: root.working ? Qt.rgba(root.ink.r, root.ink.g, root.ink.b, root.ink.a * 0.78) : root.kindInk(root.entry?.kind ?? "")
		font.family: Fonts.family
		font.pixelSize: Fonts.px(12)
		font.weight: Font.DemiBold
	}

	// A quiet light pass through the glyphs, with a rest between sweeps: the
	// gradient's bright centre travels from a quarter-width before the label
	// to a quarter-width after it during 16-66% of each period.
	Item {
		id: shimmer
		objectName: "shimmer"
		readonly property var sweep: Agents.shimmer(root.activity)
		readonly property int periodMs: shimmer.sweep.periodMs
		readonly property real span: Math.min(status.implicitWidth, status.width)
		property real progress: 1
		visible: root.working
		x: status.x
		y: status.y
		width: status.width
		height: status.height
		layer.enabled: shimmer.visible
		layer.textureSize: Render.texture(width, height)
		layer.effect: MultiEffect {
			maskEnabled: true
			maskSource: band
		}

		Text {
			anchors.fill: parent
			text: status.text
			textFormat: Text.PlainText
			elide: Text.ElideRight
			color: root.ink
			font: status.font
		}

		SequentialAnimation on progress {
			running: shimmer.visible && !Render.reduceMotion
			loops: Animation.Infinite
			onRunningChanged: if (!running) shimmer.progress = 1
			PropertyAction { value: 0 }
			PauseAnimation { duration: shimmer.periodMs * 0.16 }
			NumberAnimation { from: 0; to: 1; duration: shimmer.periodMs * 0.5; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.42, 0, 0.58, 1, 1, 1] }
			PauseAnimation { duration: shimmer.periodMs * 0.34 }
		}
	}
	Item {
		id: band
		width: shimmer.width
		height: shimmer.height
		visible: false
		layer.enabled: true
		layer.textureSize: Render.texture(width, height)
		Rectangle {
			readonly property real centre: shimmer.span * (-0.25 + 1.5 * shimmer.progress)
			x: centre - width / 2
			width: Math.max(1, shimmer.span * shimmer.sweep.half * 2)
			height: parent.height
			gradient: Gradient {
				orientation: Gradient.Horizontal
				GradientStop { position: 0; color: "transparent" }
				GradientStop { position: 0.5; color: "black" }
				GradientStop { position: 1; color: "transparent" }
			}
		}
	}

	Text {
		id: elapsed
		objectName: "elapsed"
		width: Math.max(34, implicitWidth)
		anchors.right: parent.right
		anchors.rightMargin: 16
		y: (36 - height) / 2
		horizontalAlignment: Text.AlignRight
		text: root.entry ? Agents.formatElapsed(root.entry.started, root.working ? root.now : root.entry.received) : ""
		color: root.mutedInk
		font.family: Fonts.family
		font.pixelSize: Fonts.px(12)
		font.weight: Font.Medium
		font.features: { "tnum": 1 }
	}

	// Bloom .agent-sessions: a hairline, then up to four 42px rows that scroll.
	Item {
		id: list
		objectName: "sessions"
		visible: root.expanded && root.count > 0
		y: 36
		width: root.width
		height: Math.max(0, root.height - 36)
		clip: true

		Rectangle {
			width: parent.width
			height: 1
			color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.09)
		}
		// Clicks and wheel turns between rows stay in the list, so they
		// neither open a panel nor cycle panels.
		// cursor: default — the gaps between session rows
		MouseArea {
			anchors.fill: parent
			onWheel: wheel => wheel.accepted = true
		}
		ListView {
			id: rows
			objectName: "sessionRows"
			x: 5
			y: 1 + 4
			width: parent.width - 10
			height: Math.min(root.count, Agents.SESSIONS_MAX_ROWS) * Agents.SESSION_ROW_HEIGHT
			model: list.visible ? root.sessions : []
			boundsBehavior: Flickable.StopAtBounds
			interactive: root.count > Agents.SESSIONS_MAX_ROWS
			readonly property bool scrolls: root.count > Agents.SESSIONS_MAX_ROWS
			delegate: AgentSessionRow {
				required property var modelData
				width: rows.width - (rows.scrolls ? 6 : 0)
				session: modelData
				focused: !!root.entry && modelData.agent === root.entry.agent && modelData.session === root.entry.session
				statusText: root.statusLabel(modelData)
				statusInk: modelData.kind === "working" ? Agents.kindColor("working", root.light) : root.kindInk(modelData.kind)
				now: root.now
				light: root.light
				ink: root.ink
				mutedInk: root.mutedInk
				onActivated: root.focusRequested(modelData)
			}
		}
		// Bloom's 6px scrollbar thumb, rgba(128,128,128,.3).
		Rectangle {
			visible: rows.scrolls
			x: rows.x + rows.width - 6
			y: rows.y + rows.visibleArea.yPosition * rows.height
			width: 6
			height: rows.visibleArea.heightRatio * rows.height
			radius: 3
			color: Qt.rgba(0.5, 0.5, 0.5, 0.3)
		}
	}
}
