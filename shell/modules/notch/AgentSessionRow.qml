import QtQuick
import QtQuick.Effects
import "../../common"
import "../../common/render"
import "../../services/agents.js" as Agents

// One agent session in the expanded live activity (Bloom .agent-session-row):
// 42px, a 24px logo column, project and agent, a status dot and label, and
// the elapsed time. Unread results keep a tint of their status colour.
Rectangle {
	id: root

	property var session: null
	property bool focused: false
	property string statusText: ""
	property color statusInk: "white"
	property real now: 0
	property bool light: false
	property color ink: "white"
	property color mutedInk: "#8a8a92"
	signal activated()

	readonly property bool working: root.session?.kind === "working"
	readonly property var tints: ({ ready: Qt.rgba(142 / 255, 224 / 255, 196 / 255, 0.08),
		attention: Qt.rgba(233 / 255, 184 / 255, 115 / 255, 0.08), error: Qt.rgba(239 / 255, 146 / 255, 146 / 255, 0.08) })
	readonly property bool tinted: !!root.session?.unread && root.tints[root.session.kind] !== undefined

	objectName: "sessionRow"
	height: Agents.SESSION_ROW_HEIGHT
	radius: 9
	// Bloom's unread tint outranks the hover fill.
	color: root.tinted ? root.tints[root.session.kind] : mouse.containsMouse ? Qt.rgba(0.5, 0.5, 0.5, 0.12) : "transparent"
	Behavior on color { ColorAnimation { duration: Render.reduceMotion ? 0 : 140 } }
	activeFocusOnTab: true
	Accessible.role: Accessible.Button
	Accessible.name: (root.session?.project ?? "") + ", " + (Agents.NAMES[root.session?.agent] ?? "") + ", " + root.statusText
	Accessible.onPressAction: root.activated()
	Keys.onReturnPressed: root.activated()
	Keys.onSpacePressed: root.activated()
	border.width: root.activeFocus ? 2 : 0
	border.color: root.ink

	Rectangle {
		id: logoBox
		x: 9
		anchors.verticalCenter: parent.verticalCenter
		width: 22
		height: 22
		radius: 6
		color: Qt.rgba(0.5, 0.5, 0.5, 0.09)
		AgentLogo {
			anchors.centerIn: parent
			width: 16
			height: 16
			agent: root.session?.agent ?? ""
			light: root.light
		}
	}

	// Project and agent share a baseline; the project elides first.
	Text {
		id: project
		objectName: "project"
		x: logoBox.x + 24 + 8
		width: Math.min(implicitWidth, Math.max(0, status.x - 8 - x - 6 - agentName.implicitWidth))
		anchors.baseline: parent.verticalCenter
		anchors.baselineOffset: 4
		text: root.session?.project ?? ""
		textFormat: Text.PlainText
		elide: Text.ElideRight
		color: root.ink
		font.family: Fonts.family
		font.pixelSize: Fonts.px(11.5)
		font.weight: Font.DemiBold
		font.letterSpacing: -0.005 * Fonts.px(11.5)
	}
	Text {
		id: agentName
		x: project.x + project.width + 6
		anchors.baseline: project.baseline
		text: Agents.NAMES[root.session?.agent] ?? ""
		textFormat: Text.PlainText
		color: root.mutedInk
		font.family: Fonts.family
		font.pixelSize: Fonts.px(9.5)
		font.weight: Font.Medium
	}

	Row {
		id: status
		objectName: "status"
		x: elapsed.x - 8 - width
		anchors.verticalCenter: parent.verticalCenter
		spacing: 5
		Rectangle {
			anchors.verticalCenter: parent.verticalCenter
			width: 5
			height: 5
			radius: 2.5
			color: root.statusInk
		}
		Item {
			width: label.implicitWidth
			height: label.implicitHeight
			Text {
				id: label
				text: root.statusText
				textFormat: Text.PlainText
				// Working rows sweep from 70% of their colour to full ink.
				color: root.working && !Render.reduceMotion ? Qt.rgba(root.statusInk.r, root.statusInk.g, root.statusInk.b, 0.7)
					: root.working ? root.ink : root.statusInk
				font.family: Fonts.family
				font.pixelSize: Fonts.px(10)
				font.weight: Font.DemiBold
			}
			Item {
				id: shimmer
				readonly property var sweep: Agents.shimmer("")
				property real progress: 1
				visible: root.working && !Render.reduceMotion
				anchors.fill: label
				layer.enabled: shimmer.visible
				layer.textureSize: Render.texture(width, height)
				layer.effect: MultiEffect {
					maskEnabled: true
					maskSource: band
				}
				Text {
					anchors.fill: parent
					text: label.text
					textFormat: Text.PlainText
					color: root.ink
					font: label.font
				}
				SequentialAnimation on progress {
					running: shimmer.visible
					loops: Animation.Infinite
					onRunningChanged: if (!running) shimmer.progress = 1
					PropertyAction { value: 0 }
					PauseAnimation { duration: shimmer.sweep.periodMs * 0.16 }
					NumberAnimation { from: 0; to: 1; duration: shimmer.sweep.periodMs * 0.5; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.42, 0, 0.58, 1, 1, 1] }
					PauseAnimation { duration: shimmer.sweep.periodMs * 0.34 }
				}
			}
			Item {
				id: band
				width: label.width
				height: label.height
				visible: false
				layer.enabled: true
				layer.textureSize: Render.texture(width, height)
				Rectangle {
					readonly property real centre: label.width * (-0.25 + 1.5 * shimmer.progress)
					x: centre - width / 2
					width: Math.max(1, label.width * shimmer.sweep.half * 2)
					height: parent.height
					gradient: Gradient {
						orientation: Gradient.Horizontal
						GradientStop { position: 0; color: "transparent" }
						GradientStop { position: 0.5; color: "black" }
						GradientStop { position: 1; color: "transparent" }
					}
				}
			}
		}
	}

	Text {
		id: elapsed
		objectName: "elapsed"
		width: Math.max(30, implicitWidth)
		x: root.width - 9 - width
		anchors.verticalCenter: parent.verticalCenter
		horizontalAlignment: Text.AlignRight
		text: root.session ? Agents.formatElapsed(root.session.started, root.working ? root.now : root.session.received) : ""
		color: root.mutedInk
		font.family: Fonts.family
		font.pixelSize: Fonts.px(10)
		font.weight: Font.Medium
		font.features: { "tnum": 1 }
	}

	MouseArea {
		id: mouse
		anchors.fill: parent
		hoverEnabled: true
		cursorShape: Qt.PointingHandCursor
		onClicked: root.activated()
	}
}
