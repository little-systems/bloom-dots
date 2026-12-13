pragma Singleton
import QtQuick

// Passive notch previews share one owner. A late leave from the previous
// control must never dismiss the next control's preview.
QtObject {
	signal previewChanged()
	property Item anchor: null
	property string text: ""
	property string detail: ""
	property url art: ""
	function show(item, title, subtitle, artwork) {
		if (!title) return;
		text = title;
		detail = subtitle || "";
		art = artwork || "";
		anchor = item;
		previewChanged();
	}
	function hide(item) {
		if (anchor === item) { anchor = null; previewChanged(); }
	}
}
