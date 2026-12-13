import QtQuick
import "render"

// No MouseArea, focus, or click handling: the underlying control stays usable.
Item {
	id: root
	anchors.fill: parent
	property string text: ""
	property string detail: ""
	property url art: ""
	property bool pressed: false
	function update() {
		if (hover.hovered && root.enabled && root.visible && !root.pressed && root.text)
			HoverHints.show(root, root.text, root.detail, root.art);
		else HoverHints.hide(root);
	}
	onTextChanged: update()
	onDetailChanged: update()
	onArtChanged: update()
	onPressedChanged: update()
	onEnabledChanged: update()
	onVisibleChanged: update()
	Component.onDestruction: HoverHints.hide(root)
	HoverHandler { id: hover; onHoveredChanged: root.update() }
}
