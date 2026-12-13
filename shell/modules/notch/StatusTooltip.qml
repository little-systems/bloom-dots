import QtQuick
import "../../common"
import "../../common/tokens.js" as Tokens
import "../../common/render"

// Bloom's status tooltip card: display only, hung 8 px under the pill and
// centred on its widget, fading in with a 4 px slide after 400 ms.
Item {
	id: root

	property string text: ""
	property string detail: ""
	property url art: ""
	property bool expanded: false
	property real pillLeft: 0
	property real pillRight: 0
	property bool _hintOwned: false
	property point _lastAnchorPosition: Qt.point(0, 0)
	readonly property point anchorPosition: root._anchor ? root._anchor.mapToItem(root.parent, (root._anchor?.width || 0) / 2, root._anchor.height / 2) : root._lastAnchorPosition
	property color bg: Qt.rgba(0, 0, 0, 0.92)
	property color textColor: "white"
	// Bottom edge of the pill in the parent's coordinates.
	property real pillBottom: 36
	property bool shown: false
	property Item _anchor: null

	objectName: "statusTooltip"
	width: card.width
	height: card.height
	visible: opacity > 0
	opacity: root.shown ? 1 : 0
	Behavior on opacity {
		NumberAnimation {
			duration: Render.reduceMotion ? 0 : Tokens.statusStrip.tooltip.fadeMs
			easing.type: Easing.BezierSpline
			easing.bezierCurve: [0, 0, 0.58, 1, 1, 1]
		}
	}

	x: Math.max(0, Math.min((parent?.width || 1000) - width,
		root.expanded
			? (root.anchorPosition.x >= (parent?.width || 1000) / 2 ? root.pillRight + 10 : root.pillLeft - root.width - 10)
			: root.anchorPosition.x - root.width / 2))
	y: root.expanded ? Math.max(4, Math.min((parent?.height || 480) - height - 4, root.anchorPosition.y - height / 2))
		: root.pillBottom + Tokens.statusStrip.tooltip.gap + (root.shown || Render.reduceMotion ? 0 : -Tokens.statusStrip.tooltip.slide)
	Behavior on y {
		NumberAnimation {
			duration: Render.reduceMotion ? 0 : Tokens.statusStrip.tooltip.fadeMs
			easing.type: Easing.BezierSpline
			easing.bezierCurve: [0, 0, 0.58, 1, 1, 1]
		}
	}

	function showFor(anchor) {
		root._hintOwned = false;
		const switching = root.opacity > 0.01;
		root._anchor = anchor;
		if (switching) {
			delay.stop();
			root.shown = true;
		} else delay.restart();
	}

	function hideNow() {
		delay.stop();
		root._lastAnchorPosition = root.anchorPosition;
		root._anchor = null;
		root.shown = false;
		root._hintOwned = false;
	}

	Timer {
		id: delay
		interval: Tokens.statusStrip.tooltip.delayMs
		onTriggered: root.shown = root._anchor !== null && root.text !== ""
	}

	BoxShadow {
		anchors.fill: card
		offset.y: 6
		blur: 20
		radius: card.radius
		color: Qt.rgba(0, 0, 0, 0.35)
	}

	Rectangle {
		id: card
		width: Math.min(260, Math.max(label.implicitWidth, subtitle.implicitWidth) + 2 * Tokens.statusStrip.tooltip.paddingH + (thumbnail.visible ? 48 : 0))
		height: Math.max(thumbnail.visible ? 40 : 0, label.height + (subtitle.visible ? subtitle.height + 3 : 0)) + Tokens.statusStrip.tooltip.paddingV
		radius: Tokens.statusStrip.tooltip.radius
		color: root.bg

		Text {
			id: label
			x: Tokens.statusStrip.tooltip.paddingH + (thumbnail.visible ? 48 : 0)
			width: card.width - x - Tokens.statusStrip.tooltip.paddingH
			elide: Text.ElideRight
			y: Tokens.statusStrip.tooltip.paddingV
			text: root.text
			color: root.textColor
			font.family: Fonts.familyFor(Font.Medium)
			font.pixelSize: Fonts.px(Tokens.statusStrip.tooltip.size)
			font.weight: Font.Medium
			lineHeight: Tokens.statusStrip.tooltip.lineHeight
		}
		AlbumArt {
			id: thumbnail
			x: Tokens.statusStrip.tooltip.paddingH
			y: Tokens.statusStrip.tooltip.paddingV
			width: 40; height: 40
			source: root.art
			visible: root.art.toString() !== ""
		}
		Text {
			id: subtitle
			x: label.x; y: label.y + label.height + 3
			width: label.width
			text: root.detail
			visible: text !== ""
			elide: Text.ElideRight
			color: root.textColor
			opacity: 0.65
			font.family: Fonts.family
			font.pixelSize: Fonts.px(Tokens.statusStrip.tooltip.size)
		}

	}
}
