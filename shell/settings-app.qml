//@ pragma UseQApplication
//@ pragma AppId bloom-settings
import QtQuick
import QtQuick.Dialogs
// Native dialog when the desktop provides one, else Qt Widgets' file dialog
// (this is a QApplication), which focuses its name field and shows the
// suggested file. Qt Quick's own fallback did neither.
import Qt.labs.platform as Platform
import QtQuick.Window
import Quickshell
import Quickshell.Io
import qs.services
import "settings"
import "common/render"
import "common/i18n"
import "common"
import "common/tokens.js" as Tokens
import "services/settings.js" as Logic
import "modules/dock/extras.js" as Extras

// The settings app: its own process (`bloom ipc settings open`), so a crash
// here can't take the shell down. Both watch the same file, so a change here
// applies live. SettingsView is the pure part; this does the system work.
ShellRoot {
	id: app
	Binding { target: Fonts; property: "override"; value: Settings.values["bloom-font-family"] }
	Binding { target: I18n; property: "environment"; value: ({ LC_ALL: Quickshell.env("LC_ALL") || "", LC_MESSAGES: Quickshell.env("LC_MESSAGES") || "", LANG: Quickshell.env("LANG") || "" }) }
	Binding { target: Render; property: "uiScale"; value: Settings.values["bloom-scale"] }
	Binding { target: Render; property: "fontScale"; value: Settings.values["bloom-font-scale"] }

	Binding { target: Render; property: "reduceMotion"; value: Settings.values["bloom-reduce-motion"] }
	Binding {
		target: Render
		property: "animationStyle"
		value: Settings.values["bloom-animation-style"]
	}

	// What a reset leaves alone: which surfaces run, and the chosen wallpaper.
	readonly property var _keep: ["bloom-enabled-modules", "bloom-wallpaper", "bloom-wallpaper-dir", "bloom-device-looks"]
	property string version: ""
	property string exportState: "idle"
	readonly property string exportLabel: ({ idle: I18n.t("settings.about.export"), busy: I18n.t("linux.settings.exporting"), success: I18n.t("linux.settings.settingsExported"), failed: I18n.t("linux.settings.exportFailed") })[app.exportState]
	property string importState: "idle"
	readonly property string importLabel: ({ idle: I18n.t("settings.about.import"), busy: I18n.t("linux.settings.importing"), success: I18n.t("linux.settings.settingsImported"), failed: I18n.t("linux.settings.importFailed") })[app.importState]
	property var cityResults: []
	// Every drive, including the ones hidden from the dock: that's how they
	// come back.
	property var drives: []
	property string _cityQuery: ""

	// Bloom's city search: Open-Meteo's geocoder, debounced.
	function searchCity(text) {
		app._cityQuery = text.trim();
		if (app._cityQuery.length < 2) {
			app.cityResults = [];
			cityTimer.stop();
		} else {
			cityTimer.restart();
		}
	}
	function _fetchCities() {
		const query = app._cityQuery;
		// Bounded, and a newer search cancels an older one still in flight.
		Http.get("https://geocoding-api.open-meteo.com/v1/search?count=5&name=" + encodeURIComponent(query), json => {
			if (query !== app._cityQuery) return;
			app.cityResults = Array.isArray(json?.results) ? json.results.slice(0, 5) : [];
		}, 8000, { key: "city-search", maxBytes: 65536 });
	}

	function run(argv) { Quickshell.execDetached(argv); }
	// The platform dialog is created on open, so the suggested file is chosen
	// after: the name field then shows it, selected and focused.
	function openExport() {
		exportDialog.open();
		exportDialog.currentFile = "file://" + Quickshell.env("HOME") + "/bloom-settings.json";
	}
	function reset() {
		const defaults = Logic.defaults();
		const changes = {};
		Logic.keys().filter(key => app._keep.indexOf(key) < 0).forEach(key => changes[key] = defaults[key]);
		app.saveError = "";
		Settings.setMany(changes, error => { app.saveError = error; if (error === "") app.run(["systemctl", "--user", "restart", "bloom-shell"]); });
	}
	function importFrom(text) {
		let parsed;
		try {
			parsed = JSON.parse(text);
		} catch (e) {
			app.importState = "failed";
			return;
		}
		if (parsed === null || typeof parsed !== "object" || Array.isArray(parsed)) {
			app.importState = "failed";
			app.saveError = I18n.t("linux.settings.importMustContainASettingsObject");
			return;
		}
		const changes = {};
		Logic.keys().filter(key => key in parsed && key !== "bloom-enabled-modules").forEach(key => changes[key] = parsed[key]);
		app.importState = "busy";
		Settings.setMany(changes, error => { app.saveError = error; app.importState = error === "" ? "success" : "failed"; });
	}

	// Owner: Settings is preloaded at login (scripts/preload-settings.sh), so
	// opening it only shows a window that is already built. Closing hides it.
	readonly property bool preloaded: Quickshell.env("BLOOM_SETTINGS_HIDDEN") === "1"
	readonly property string instance: Math.random().toString(36).slice(2)
	property bool _refreshOnFrame: false
	function show(page) {
		view.reset(page || "display");
		appEntrance.jump(Render.macMotion ? 0 : 1);
		app._refreshOnFrame = store.started;
		win.visible = true;
	}
	function hide() {
		win.savedWidth = win.width;
		win.savedHeight = win.height;
		win.visible = false;
	}

	SystemStore { id: store; autoStart: false }
	// The store's queries fork a dozen helpers; start them once the window
	// has its first frame, so they don't hold it back. A preloaded Settings
	// has no window to hold back, and re-reads them each time it is shown.
	Component.onCompleted: if (app.preloaded) store.start()
	Connections {
		target: win.contentItem.Window.window
		enabled: !store.started || app._refreshOnFrame
		function onFrameSwapped() {
			if (!store.started) store.start();
			else if (app._refreshOnFrame) {
				app._refreshOnFrame = false;
				store.refresh();
			}
		}
	}
	// Settings.set reports a refused write; dropping that would show a change
	// that never happened.
	property string saveError: ""
	QtObject {
		id: checkedStore
		readonly property var values: Settings.values
		function set(key, value) { app.saveError = ""; Settings.set(key, value, error => app.saveError = error); }
	}

	OpeningMotion { id: appEntrance; initial: Render.macMotion ? 0 : 1; target: 1 }

	FloatingWindow {
		id: win
		readonly property real uiScale: Settings.values["bloom-scale"]
		title: "Bloom Settings"
		color: "transparent"
		// Match the owner's chosen window independently of font/UI scale, while
		// keeping it reachable when moved onto a smaller logical screen.
		readonly property int fixedWidth: Math.min(Tokens.settings.window.width, Math.max(320, (win.screen?.width || 1920) - 32))
		readonly property int fixedHeight: Math.min(Tokens.settings.window.height, Math.max(240, (win.screen?.height || 1080) - 32))
		property int savedWidth: 0
		property int savedHeight: 0
		implicitWidth: win.savedWidth || win.fixedWidth
		implicitHeight: win.savedHeight || win.fixedHeight
		minimumSize: Qt.size(Math.min(win.fixedWidth, Math.ceil(Tokens.settings.window.minWidth * win.uiScale)),
			Math.min(win.fixedHeight, Math.ceil(Tokens.settings.window.minHeight * win.uiScale)))
		visible: !app.preloaded
		onClosed: app.hide()

		SettingsView {
			id: view
			objectName: "view"
			width: win.width / win.uiScale
			height: win.height / win.uiScale
			scale: win.uiScale
			transformOrigin: Item.TopLeft
			opacity: appEntrance.progress
			transform: [
				Scale { origin.x: view.width / 2; origin.y: view.height / 2; xScale: appEntrance.zoom; yScale: appEntrance.zoom },
				Translate { y: appEntrance.rise }
			]
			theme: Theme
			agentIntegrations: integrationStore
			store: checkedStore
			saveError: app.saveError
			onErrorDismissed: app.saveError = ""
			autostart: store.autostart
			version: app.version
			exportLabel: app.exportLabel
			importLabel: app.importLabel
			onCloseRequested: app.hide()
			onDragRequested: win.startSystemMove()
			onAutostartToggled: enabled => store.setAutostart(enabled)
			onResetConfirmed: app.reset()
			onRestartRequested: app.run(["systemctl", "--user", "restart", "bloom-shell"])
			onQuitRequested: app.run(["systemctl", "--user", "stop", "bloom-shell"])
			onExportRequested: if (!exportCopy.running) app.openExport()
			onLinkRequested: link => Qt.openUrlExternally(link)
			onImportRequested: if (app.importState !== "busy" && !importFile.running) importDialog.open()
			onColorRequested: colorDialog.open()
			cityResults: app.cityResults
			drives: app.drives
			sys: store
			tab: Quickshell.env("BLOOM_SETTINGS_TAB") || "display"
			net: Network
			bt: Bluetooth
			onCheatsheetRequested: app.run(["qs", "-c", "bloom", "ipc", "call", "cheatsheet", "toggle"])
			onSetupRequested: app.run(["qs", "-c", "bloom", "ipc", "call", "onboarding", "open"])
			onCityQueried: text => app.searchCity(text)
			onAddFolderRequested: folderDialog.open()
		}
		// Native Wayland resize requests keep edge drags in the compositor.
		Repeater {
			model: [
				{ edges: Qt.LeftEdge, cursor: Qt.SizeHorCursor },
				{ edges: Qt.RightEdge, cursor: Qt.SizeHorCursor },
				{ edges: Qt.TopEdge, cursor: Qt.SizeVerCursor },
				{ edges: Qt.BottomEdge, cursor: Qt.SizeVerCursor },
				{ edges: Qt.LeftEdge | Qt.TopEdge, cursor: Qt.SizeFDiagCursor },
				{ edges: Qt.RightEdge | Qt.BottomEdge, cursor: Qt.SizeFDiagCursor },
				{ edges: Qt.RightEdge | Qt.TopEdge, cursor: Qt.SizeBDiagCursor },
				{ edges: Qt.LeftEdge | Qt.BottomEdge, cursor: Qt.SizeBDiagCursor }
			]
			delegate: MouseArea {
				required property var modelData
				readonly property bool horizontalEdge: (modelData.edges & (Qt.LeftEdge | Qt.RightEdge)) !== 0
				readonly property bool verticalEdge: (modelData.edges & (Qt.TopEdge | Qt.BottomEdge)) !== 0
				x: (modelData.edges & Qt.RightEdge) ? win.width - width : 0
				y: (modelData.edges & Qt.BottomEdge) ? win.height - height : 0
				width: horizontalEdge ? 6 : win.width
				height: verticalEdge ? 6 : win.height
				cursorShape: modelData.cursor
				onPressed: win.startSystemResize(modelData.edges)
			}
		}

	}

	Platform.FileDialog {
		parentWindow: win.contentItem.Window.window
		id: exportDialog
		fileMode: Platform.FileDialog.SaveFile
		// A fixed start, not wherever the app was launched from.
		folder: "file://" + Quickshell.env("HOME")
		onAccepted: {
			exportCopy.destination = decodeURIComponent(file.toString().replace("file://", ""));
			app.saveError = "";
			app.exportState = "busy";
			exportCopy.running = true;
		}
	}
	Platform.FileDialog {
		parentWindow: win.contentItem.Window.window
		id: importDialog
		fileMode: Platform.FileDialog.OpenFile
		folder: "file://" + Quickshell.env("HOME")
		nameFilters: ["JSON (*.json)"]
		onAccepted: {
			app.importState = "busy";
			importFile.path = decodeURIComponent(file.toString().replace("file://", ""));
			importFile.running = true;
		}
	}
	AgentIntegrationStore { id: integrationStore }

	Process {
		id: exportCopy
		property string destination: ""
		command: ["python3", Quickshell.shellPath("scripts/export-settings.py"), Settings.path, exportCopy.destination]
		onExited: code => {
			app.exportState = code === 0 ? "success" : "failed";
			if (code !== 0) app.saveError = I18n.t("linux.settings.couldnTExportSettingsCheckTheSelectedFile");
		}
	}

	Process {
		id: importFile
		property string path: ""
		command: ["cat", importFile.path]
		stdout: StdioCollector { onStreamFinished: app.importFrom(text) }
	}
	Process {
		running: true
		command: ["lsblk", "--json", "--bytes", "-o", "PATH,UUID,LABEL,FSTYPE,MOUNTPOINT,RM,HOTPLUG,TYPE"]
		stdout: StdioCollector {
			onStreamFinished: app.drives = Extras.parseDrives(text, "[]").map(d => ({ id: d.uuid || "path:" + d.device, label: d.name || d.label || d.device }))
		}
	}
	Timer {
		id: cityTimer
		interval: 300
		onTriggered: app._fetchCities()
	}
	FolderDialog {
		parentWindow: win.contentItem.Window.window
		id: folderDialog
		onAccepted: {
			const path = selectedFolder.toString().replace("file://", "");
			let list = [];
			try {
				list = JSON.parse(Settings.values["bloom-dock-extras-custom-folders"]);
			} catch (e) {}
			if (list.some(f => f.path === path)) return;
			checkedStore.set("bloom-dock-extras-custom-folders", JSON.stringify(list.concat([{ name: path.split("/").pop(), path: path }])));
		}
	}
	ColorDialog {
		parentWindow: win.contentItem.Window.window
		id: colorDialog
		selectedColor: Settings.values["bloom-theme-color"]
		onAccepted: checkedStore.set("bloom-theme-color", String(selectedColor))
	}

	Process {
		running: true
		command: ["cat", Quickshell.shellPath("../VERSION")]
		stdout: StdioCollector { onStreamFinished: app.version = text.trim() }
	}

	IpcHandler {
		target: "settingsapp"
		function state(): string {
			return JSON.stringify({ tab: view.tab, autostart: store.autostart, version: app.version,
				width: win.width, height: win.height, minimumWidth: win.minimumSize.width, maximumWidth: win.maximumSize.width, minimumHeight: win.minimumSize.height, maximumHeight: win.maximumSize.height, fixedWidth: win.fixedWidth, fixedHeight: win.fixedHeight,
				distribution: store.osInfo, distroLogo: store.distroLogo, architecture: store.architecture, kernel: store.kernel, storeStarted: store.started, visible: win.visible, instance: app.instance, exportStatus: app.exportLabel, importStatus: app.importLabel });
		}
		function tab(id: string): string { view.tab = id; return "ok"; }
		function open(page: string): string { app.show(page); return "ok"; }
		function close(): string { app.hide(); return "ok"; }
		function quit(): string { Qt.quit(); return "ok"; }
	}
}
