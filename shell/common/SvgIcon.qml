import QtQuick
import "icons.js" as Icons

// Keep alpha outside the SVG: a hover fade must not reload the image on
// every frame. RGB/name changes keep the previous texture until ready.
Item {
	id: root

	required property string name
	property color color: "white"
	property real size: 12
	property real strokeWidth: 2

	width: size
	height: size
	readonly property alias source: image.source
	readonly property alias status: image.status

	Image {
		id: image
		anchors.fill: parent
		sourceSize: Qt.size(Math.ceil(root.size * 2), Math.ceil(root.size * 2))
		fillMode: Image.PreserveAspectFit
		smooth: true
		retainWhileLoading: true
		opacity: root.color.a
		source: {
			const svg = Icons.svg[root.name];
			if (!svg) {
				console.warn(`bloom: unknown icon "${root.name}"`);
				return "";
			}
			const c = root.color;
			const hex = "#" + [c.r, c.g, c.b].map(v => Math.round(v * 255).toString(16).padStart(2, "0")).join("");
			const painted = svg.replace(/currentColor/g, hex).replace('stroke-width="2"', `stroke-width="${root.strokeWidth}"`);
			return "data:image/svg+xml;utf8," + encodeURIComponent(painted);
		}
	}
}
