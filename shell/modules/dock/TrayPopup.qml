import QtQuick
import "../../common"
import "../../common/tokens.js" as Tokens
import "../../common/render"
import "../../common/i18n"

// Bloom's hidden tray popup (Dock.tsx .tray-popup, Dock.css): the Add App
// card's shell, right-aligned over the dock's toggle and tucked behind the
// pill, with a grid of up to four 48 px columns of 36 px icon cells. Left
// click activates an icon, right click opens its menu; Escape closes it.
Item {
	id: root

	property var icons: []
	property int columns: 1
	property color bg: Qt.rgba(0, 0, 0, 0.92)
	property color border: Qt.rgba(1, 1, 1, 0.12)
	property color textColor: "white"
	property color textMuted: Qt.rgba(1, 1, 1, 0.6)
	property color groupBg: Qt.rgba(1, 1, 1, 0.06)
	property color tooltipBg: Qt.rgba(0, 0, 0, Tokens.dock.tooltip.alpha)
	property color tooltipText: "white"
	property color tooltipBorder: "transparent"
	property bool light: false
	property real maxHeight: 400
	// False when the dock window draws the card's shadow (DockShadows.qml).
	property bool ownShadows: true

	readonly property bool opened: root._open
	readonly property Item cardItem: card
	signal activated(string key, real x, real y)
	signal menuRequested(string key, real x, real y)
	signal closed()

	property bool _open: false
	// The icons drawn. The dock hands over a new list whenever the tray
	// selection re-evaluates; only a real change may rebuild the cells, or a
	// click in progress loses its icon.
	property var _shown: []
	function _syncShown() {
		const next = root._open ? root.icons || [] : [];
		if (JSON.stringify(next) !== JSON.stringify(root._shown))
			root._shown = next;
	}
	onIconsChanged: root._syncShown()
	// The hovered icon, for the one tooltip drawn outside the card's clip.
	property Item _tipCell: null
	readonly property int _rows: Math.ceil(root.icons.length / Math.max(1, root.columns))

	// Bloom .tray-popup: padding 10 10 24 (the bottom 14 sit behind the pill),
	// a 4 px grid gap, and the shared "nothing here" line when empty.
	height: Math.min(root.maxHeight, 10 + (root.icons.length ? root._rows * 36 + Math.max(0, root._rows - 1) * 4 : 6 + empty.implicitHeight) + 24)
	visible: root._open || card.opacity > 0

	function open() {
		root._open = true;
		scaleSpring.jump(0);
		card.forceActiveFocus();
	}
	function close() {
		if (!root._open)
			return;
		root._open = false;
		root.closed();
	}

	Spring {
		id: scaleSpring
		stiffness: Tokens.springs.popupScale.stiffness
		damping: Tokens.springs.popupScale.damping
		mass: Tokens.springs.popupScale.mass
		initial: 0
		target: root._open ? 1 : 0
		autoRun: root._open
	}
	property real _exitScale: 1
	NumberAnimation {
		id: exitAnim
		target: root
		property: "_exitScale"
		from: 1
		to: 0
		duration: Tokens.dock.popup.exitMs
		easing.type: Easing.BezierSpline
		easing.bezierCurve: [0.42, 0, 1, 1, 1, 1]
	}
	on_OpenChanged: {
		root._syncShown();
		if (root._open) {
			root._exitScale = 1;
			return;
		}
		root._tipCell = null;
		exitAnim.restart();
	}

	BoxShadow {
		visible: root.ownShadows
		anchors.fill: card
		offset.y: Tokens.dock.popup.shadow.y
		blur: Tokens.dock.popup.shadow.blur
		radius: card.radius
		color: Qt.rgba(0, 0, 0, Tokens.dock.popup.shadow.alpha)
		opacity: card.opacity
	}

	Rectangle {
		id: card
		objectName: "tray-popup-card"
		anchors.fill: parent
		radius: Tokens.dock.popup.radius
		color: root.bg
		border.width: 1
		border.color: root.border
		clip: true
		activeFocusOnTab: true
		Accessible.role: Accessible.Dialog
		Accessible.name: I18n.t("dock.tray.title")
		opacity: root._open ? 1 : 0
		Behavior on opacity {
			NumberAnimation {
				duration: root._open ? Tokens.dock.popup.fadeMs : Tokens.dock.popup.exitMs
				easing.type: Easing.BezierSpline
				easing.bezierCurve: root._open ? [0, 0, 0.58, 1, 1, 1] : [0.42, 0, 1, 1, 1, 1]
			}
		}
		// Bloom: transformOrigin bottom right.
		transform: Scale {
			origin.y: card.height
			origin.x: card.width
			xScale: Render.macMotion ? 0.97 + 0.03 * (root._open ? scaleSpring.value : scaleSpring.value * root._exitScale) : 1
			yScale: Render.macMotion ? xScale : root._open ? scaleSpring.value : scaleSpring.value * root._exitScale
		}
		Keys.onEscapePressed: root.close()

		Flickable {
			id: grid
			objectName: "tray-popup-grid"
			x: 10
			y: 10
			width: parent.width - 20
			height: Math.max(0, parent.height - 10 - 24)
			contentHeight: cells.implicitHeight
			clip: true
			interactive: contentHeight > height
			boundsBehavior: Flickable.StopAtBounds
			ScrollGlide { flickable: grid }

			Grid {
				id: cells
				width: grid.width
				columns: Math.max(1, root.columns)
				columnSpacing: 4
				rowSpacing: 4
				readonly property real cellWidth: (width - (columns - 1) * 4) / columns

				Repeater {
					model: root._shown
					delegate: Rectangle {
						id: cell
						required property var modelData
						objectName: "tray-popup-icon"
						width: cells.cellWidth
						height: 36
						radius: 10
						color: mouse.hovered || cell.activeFocus ? root.groupBg : "transparent"
						activeFocusOnTab: true
						readonly property string label: cell.modelData.count > 1
							? I18n.t("dock.tray.iconLabel", { name: cell.modelData.name, index: cell.modelData.index }) : cell.modelData.name
						Accessible.role: Accessible.Button
						Accessible.name: cell.label
						Accessible.onPressAction: cell.activate()
						Keys.onReturnPressed: cell.activate()
						Keys.onSpacePressed: cell.activate()
						border.width: cell.activeFocus ? 2 : 0
						border.color: root.textColor

						function centre() { return cell.mapToItem(null, cell.width / 2, cell.height / 2); }
						// Closing destroys this cell: read it first.
						function activate() {
							const key = cell.modelData.key;
							const p = cell.centre();
							root.activated(key, p.x, p.y);
							root.close();
						}

						Image {
							id: image
							anchors.centerIn: parent
							width: 22
							height: 22
							sourceSize: Qt.size(44, 44)
							source: cell.modelData.icon || ""
							visible: cell.modelData.icon !== "" && image.status !== Image.Error
							fillMode: Image.PreserveAspectFit
							smooth: true
							asynchronous: true
						}
						Text {
							anchors.centerIn: parent
							visible: !image.visible
							text: String(cell.modelData.name || "").slice(0, 1).toUpperCase()
							color: root.textMuted
							font.family: Fonts.familyFor(Font.DemiBold)
							font.pixelSize: Fonts.px(Tokens.dock.popup.row.initial)
							font.weight: Font.DemiBold
						}

						// Handlers, as in Add App's rows.
						HoverHandler {
							id: mouse
							cursorShape: Qt.PointingHandCursor
							onHoveredChanged: {
								if (mouse.hovered) root._tipCell = cell;
								else if (root._tipCell === cell) root._tipCell = null;
							}
						}
						Component.onDestruction: if (root._tipCell === cell) root._tipCell = null
						TapHandler {
							acceptedButtons: Qt.LeftButton | Qt.RightButton
							onTapped: (point, button) => {
								if (button === Qt.RightButton) {
									const key = cell.modelData.key;
									const p = cell.centre();
									root.menuRequested(key, p.x, p.y);
									root.close();
								} else cell.activate();
							}
						}
					}
				}
			}
		}

		Text {
			id: empty
			objectName: "tray-popup-empty"
			visible: root.icons.length === 0
			// Bloom .popup-empty, 6 px below the (empty) grid.
			x: 10
			y: 16
			width: parent.width - 20
			horizontalAlignment: Text.AlignHCenter
			padding: Tokens.dock.popup.empty.padding
			text: I18n.t("dock.tray.empty")
			color: root.textMuted
			wrapMode: Text.Wrap
			font.family: Fonts.family
			font.pixelSize: Fonts.px(Tokens.dock.popup.empty.size)
			font.weight: Font.Medium
			Accessible.role: Accessible.StaticText
		}
	}

	// Bloom .tray-icon-tooltip: a fixed dock tooltip centred 36 px above the
	// hovered icon, over the card and never clipped by it.
	Rectangle {
		id: tip
		objectName: "tray-popup-tooltip"
		readonly property Item cell: root._tipCell
		readonly property point at: tip.cell ? tip.cell.mapToItem(root, tip.cell.width / 2, 0) : Qt.point(0, 0)
		visible: tip.cell !== null && root._open
		z: 5
		x: Math.round(tip.at.x - width / 2)
		y: Math.round(tip.at.y - Tokens.dock.tooltip.offset)
		width: Math.min(tipLabel.implicitWidth + 2 * Tokens.dock.tooltip.paddingH, Math.max(1, (root.parent ? root.parent.width : root.width) - 32))
		height: tipLabel.implicitHeight + Tokens.dock.tooltip.paddingV
		radius: Tokens.dock.tooltip.radius
		color: root.tooltipBg
		border.width: root.light ? 1 : 0
		border.color: root.tooltipBorder
		Text {
			id: tipLabel
			x: Tokens.dock.tooltip.paddingH
			width: tip.width - 2 * Tokens.dock.tooltip.paddingH
			y: Tokens.dock.tooltip.paddingV
			text: tip.cell ? tip.cell.modelData.name : ""
			elide: Text.ElideRight
			color: root.tooltipText
			font.family: Fonts.family
			font.pixelSize: Fonts.px(Tokens.dock.tooltip.size)
		}
	}
}
