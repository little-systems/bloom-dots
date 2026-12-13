import QtQuick
import "../../common/i18n"
import "../../common"
import "../../common/tokens.js" as Tokens
import "dock.js" as Dock
import "previews.js" as Preview

// Bloom's dock (Dock.tsx @ b5fb962): a bottom-edge pill that drops in, then
// expands into the app row; fixed/smart/peek modes with an edge reveal and
// an adaptive full width. Pure UI: DockWindow feeds it items and overlap.
Item {
	id: root

	property string mode: "smart"
	property int edgeDelay: 200
	property real uiScale: 1
	property bool overlapped: false
	property bool maximized: false
	property bool adaptiveEnabled: false
	property bool userVisible: true
	property bool sessionLocked: false
	property bool lockPreparing: false
	readonly property bool surfaceVisible: root.userVisible && !root.lockPreparing && !root.sessionLocked
	property bool suppressed: false
	property bool iconOnly: false
	property bool separatorEnabled: true
	property bool previewEnabled: true
	property bool captureEnabled: false
	property var previewSources: []
	property var items: ({ pinned: [], unpinned: [] })
	property var extraItems: []
	property string extrasPosition: "off"
	property var trayOnlyItems: []
	// bloom-dock-show-background-apps.
	property bool showBackgroundApps: true
	// Bloom's hidden tray (bloom-dock-show-hidden-icons) and the apps kept out
	// of the dock while in the background (bloom-dock-hidden-background-paths).
	property bool showHiddenIcons: false
	property var hiddenBackgroundIds: []
	// Background apps' tray icons ({ id, trays: [{ key, title, hasMenu }] }).
	property var backgroundTrayItems: []
	property var unseenTrayItems: []
	readonly property var _hidden: ({ icons: root.showHiddenIcons, ids: root.hiddenBackgroundIds })
	readonly property var hiddenTrayIcons: Dock.hiddenTrayIcons(root.items, root.backgroundTrayItems, root.trayOnlyItems, root.showBackgroundApps, root._hidden, root.unseenTrayItems)
	property var workspaceCells: []
	property var menuTarget: id => ({ kind: "background" })
	property var apps: []
	property var pinnedIds: []
	property bool appsLoading: false
	property string toastMessage: ""
	property int toastSerial: 0
	property color bg: Qt.rgba(0, 0, 0, 0.8)
	property color bgExpanded: root.bg
	property color border: "transparent"
	property color groupBg: Qt.rgba(1, 1, 1, 0.06)
	property color textMuted: Qt.rgba(1, 1, 1, 0.6)
	property color accent: "#007aff"
	property color textColor: "white"
	// bloom-edge-shine-enabled: the reflective rim around the dock.
	property bool edgeShine: false
	property color tooltipBg: Qt.rgba(0, 0, 0, Tokens.dock.tooltip.alpha)
	property color tooltipText: "white"
	property color tooltipBorder: "transparent"
	property bool light: false

	signal activated(string id)
	signal newInstance(string id)
	signal reordered(var ids)
	signal runningReordered(var ids)
	signal pinReordered(string id, int index)
	signal menuChosen(string id, string key)
	signal pinRequested(string id)
	signal switchWorkspace(var cell)
	signal stepWorkspace(int dir)
	signal hideWorkspaces()
	signal previewFocus(string address)
	signal previewClose(string address)
	signal extraActivated(string key)
	// A hidden tray popup icon: left click and right click.
	signal trayPopupActivated(string key, real x, real y)
	signal trayPopupMenu(string key, real x, real y)
	signal emptyTrashConfirmed()
	signal trayActivated(string key, real x, real y)
	signal traySecondary(string key)
	signal trayMenuRequested(string key, real x, real y)
	// An entry of a tray icon's menu, chosen under "App options".
	signal trayMenuEntry(string key, int index)

	readonly property bool keyboardWanted: popup.opened || trayPopup.opened
	readonly property bool grabWanted: menu.opened || popup.opened || trayPopup.opened || confirm.opened
	readonly property Item menuItem: menu
	readonly property bool menuOpen: menu.opened
	readonly property Item menuBoxItem: menu.boxItem
	readonly property Item submenuBoxItem: menu.submenuBoxItem
	readonly property Item popupItem: popup
	readonly property Item popupCardItem: popup.cardItem
	readonly property Item trayPopupItem: trayPopup
	readonly property Item trayPopupCardItem: trayPopup.cardItem
	readonly property bool trayPopupOpen: trayPopup.opened
	// The dock window draws the menu's and Add App's shadows from an unblurred
	// layer (DockShadows.qml), so Hyprland's blur never ends in a band on them.
	property bool externalShadows: false
	readonly property bool confirmOpen: confirm.opened
	readonly property Item confirmBoxItem: confirm.boxItem
	readonly property Item previewItem: preview
	readonly property Item previewBoxItem: preview.boxItem
	readonly property var previewCandidates: {
		const item = root.items.pinned.concat(root.items.unpinned).find(i => i.id === root._previewId);
		return item ? Preview.candidates(item, root.previewSources) : [];
	}
	readonly property bool previewOpen: root._previewId !== "" && root.previewCandidates.length > 0
		&& !menu.opened && !popup.opened && !trayPopup.opened && root._dragKey === "" && !root.hidden && root.previewEnabled
	property string _previewId: ""
	property string _previewHoverId: ""
	property var _previewAnchor: null

	function _cancelPreview() { previewDwell.stop(); previewRelease.stop(); root._previewId = ""; root._previewHoverId = ""; }
	function _beginPreview(id, anchor) {
		if (!root.previewEnabled || !root.surfaceVisible || root.hidden || root.grabWanted || root._dragKey !== "") return;
		const item = root.items.pinned.concat(root.items.unpinned).find(i => i.id === id);
		if (!item || item.windows.length === 0) return;
		previewRelease.stop();
		root._previewHoverId = id;
		root._previewAnchor = anchor;
		if (root._previewId !== id) previewDwell.restart();
	}
	function _leavePreview(id) {
		if (root._previewHoverId !== id) return;
		previewDwell.stop();
		if (root._previewId === id && !preview.hovered) previewRelease.restart();
	}
	function _placePreview() {
		const anchor = root._previewAnchor;
		if (!anchor || !root.previewOpen) return;
		const p = anchor.mapToItem(null, 0, 0);
		const placed = Preview.previewPlacement(
			{ x: p.x, y: p.y, width: anchor.width * root.uiScale },
			{ width: preview.width, height: preview.height },
			{ width: root.width, height: root.height }, root.uiScale);
		preview.x = stage.width / 2 + (placed.x - stage.width / 2) / root.uiScale;
	}
	Timer {
		id: previewDwell
		interval: Tokens.dock.preview.dwellMs
		onTriggered: {
			root._previewId = root._previewHoverId;
			root._placePreview();
		}
	}
	Timer { id: previewRelease; interval: Tokens.dock.preview.retainMs; onTriggered: if (!preview.hovered) root._cancelPreview() }
	onPreviewEnabledChanged: if (!root.previewEnabled) root._cancelPreview()
	onPreviewCandidatesChanged: root._placePreview()
	onUiScaleChanged: root._placePreview()
	onHiddenChanged: if (root.hidden) { root._cancelPreview(); trayPopup.close(); }

	function openAddApp() { menu.close(); trayPopup.close(); confirm.opened = false; popup.open(); }
	function closeMenus() { menu.close(); popup.close(); trayPopup.close(); confirm.opened = false; root._cancelPreview(); }
	function toggleTrayPopup() {
		if (trayPopup.opened) {
			trayPopup.close();
			return;
		}
		menu.close();
		popup.close();
		confirm.opened = false;
		root._cancelPreview();
		root._placeTrayPopup();
		trayPopup.open();
	}
	// Bloom: right-aligned to the toggle, inside the dock's rounded shoulders.
	function _placeTrayPopup() {
		let toggle = null;
		for (let i = 0; i < slotRepeater.count; i++) {
			const slot = slotRepeater.itemAt(i);
			if (slot && slot.key === Dock.trayToggleKey) toggle = slot;
		}
		const right = toggle ? toggle.mapToItem(stage, toggle.width, 0).x : pillArea.x + pillArea.width;
		const placed = Dock.trayPopupLayout(root.hiddenTrayIcons.length, right, pillArea.x, pillArea.x + pillArea.width, stage.width);
		trayPopup.x = placed.left;
		trayPopup.width = placed.width;
		trayPopup.columns = placed.columns;
	}
	onHiddenTrayIconsChanged: if (trayPopup.opened) Qt.callLater(root._placeTrayPopup)
	// Bloom closes it when the button goes, the dock hides, or a drag or another menu starts.
	onShowHiddenIconsChanged: if (!root.showHiddenIcons) trayPopup.close()
	on_DragKeyChanged: if (root._dragKey !== "") trayPopup.close()
	function confirmEmptyTrash() { root.closeMenus(); confirm.opened = true; }
	function _insideFloating(scenePos) {
		if (menu.containsScenePoint(scenePos.x, scenePos.y))
			return true;
		if (confirm.opened) {
			const c = confirm.mapFromItem(null, scenePos.x, scenePos.y);
			return c.x >= 0 && c.y >= 0 && c.x < confirm.width && c.y < confirm.height;
		}
		if (trayPopup.opened) {
			const t = trayPopup.mapFromItem(null, scenePos.x, scenePos.y);
			if (t.x >= 0 && t.y >= 0 && t.x < trayPopup.width && t.y < trayPopup.height)
				return true;
		}
		if (!popup.opened)
			return false;
		const p = popup.mapFromItem(null, scenePos.x, scenePos.y);
		return p.x >= 0 && p.y >= 0 && p.x < popup.width && p.y < popup.height;
	}

	function _openMenu(id, target, x, y) {
		root._cancelPreview();
		popup.close();
		trayPopup.close();
		menu.forId = id;
		// A key the loaded catalog lacks keeps dock.js's English text.
		const context = { showHiddenIcons: root.showHiddenIcons, hiddenBackgroundCount: root.hiddenBackgroundIds.length,
			hiddenInBackground: root.hiddenBackgroundIds.indexOf(String(id).toLowerCase()) >= 0 };
		menu.entries = Dock.menuFor(Object.assign({}, target, context), (key, english, params) => {
			const text = I18n.t(key, params);
			return text === key ? Dock.fillEnglish(english, params) : text;
		});
		const p = stage.mapFromItem(null, x, y);
		menu.openAt(p.x, p.y);
	}

	property bool ready: false
	property bool impacted: false
	property bool expanded: false
	property bool startupAnimating: false
	property bool edgeArmed: false
	property string interaction: "none"

	readonly property bool pillHovered: pillHover.hovered
	// The first-run guide shows the real Dock while introducing it (Bloom
	// useOnboardingReveal); the saved mode is untouched.
	property bool guideReveal: false
	readonly property bool hidden: !root.guideReveal && Dock.isHidden(root.mode, root.overlapped, root.interaction, root.startupAnimating)
	readonly property real naturalWidth: root._layout.width + 2 * Tokens.dock.padding
	readonly property bool adaptive: root.adaptiveEnabled && root.mode === "fixed" && root.maximized
		&& root.expanded && !root.hidden && root.surfaceVisible
	readonly property var target: Dock.geometry({
		ready: root.ready, visible: root.surfaceVisible, hidden: root.hidden, expanded: root.expanded,
		impacted: root.impacted, contentWidth: root.naturalWidth, adaptive: root.adaptive,
		adaptiveWidth: Dock.adaptiveWidth(root.width, root.uiScale)
	})
	readonly property bool bandActive: root.hidden && root.mode !== "fixed" && root.surfaceVisible && !root.suppressed
	readonly property Item hitItem: pillArea
	readonly property Item bandItem: band

	function stateObject() {
		return {
			mode: root.mode, hidden: root.hidden, interaction: root.interaction, overlapped: root.overlapped,
			visible: root.surfaceVisible, expanded: root.expanded, adaptive: root.adaptive,
			sessionLocked: root.sessionLocked, lockPreparing: root.lockPreparing, userVisible: root.userVisible,
			width: root.target.width, height: root.target.height, y: root.target.y,
			previewOpen: root.previewOpen,
			keys: root._rows.map(r => r.key),
			surfaceHeight: root.height,
			// The open menu's box in the dock window's coordinates.
			menuBox: menu.opened ? menu.boxItem.mapToItem(null, 0, 0, menu.boxItem.width, menu.boxItem.height) : null
		};
	}

	// Startup (Bloom: impacted at 280 ms, expanded at 350 ms, done at 1500 ms).
	onReadyChanged: {
		if (!root.ready)
			return;
		root.startupAnimating = true;
		impactTimer.restart();
		expandTimer.restart();
		startupTimer.restart();
	}
	Timer { id: impactTimer; interval: Tokens.dock.startup.impactMs; onTriggered: root.impacted = true }
	Timer { id: expandTimer; interval: Tokens.dock.startup.expandMs; onTriggered: root.expanded = true }
	Timer { id: startupTimer; interval: Tokens.dock.startup.animatingMs; onTriggered: root.startupAnimating = false }

	// Interaction and its 800 ms grace (Bloom interactionState).
	// Bloom counts an open menu or Add App card as interaction too.
	readonly property bool _anyInteraction: !root.lockPreparing && !root.sessionLocked && (root.pillHovered || root.edgeArmed || root.grabWanted || root.previewOpen)
	function closeForLock() {
		root.closeMenus();
		root.edgeArmed = false;
		root.interaction = "none";
		graceTimer.stop();
	}
	onLockPreparingChanged: if (root.lockPreparing) root.closeForLock()
	onSessionLockedChanged: if (root.sessionLocked) root.closeForLock()
	on_AnyInteractionChanged: {
		if (root._anyInteraction) {
			graceTimer.stop();
			root.interaction = "active";
		} else if (root.interaction !== "none") {
			root.interaction = "grace";
			graceTimer.restart();
		}
	}
	Timer { id: graceTimer; interval: Tokens.dock.graceMs; onTriggered: root.interaction = "none" }

	// An edge reveal lets go once the pointer reaches the pill, or after the
	// hand-off time if it never does (Wayland reports hover only on movement).
	onBandActiveChanged: if (!root.bandActive && root.edgeArmed) handoff.restart()
	onPillHoveredChanged: if (root.pillHovered) { handoff.stop(); revealTimer.stop(); root.edgeArmed = false; }
	Timer { id: handoff; interval: Tokens.dock.edgeHandoffMs; onTriggered: root.edgeArmed = false }

	// Shown for `ms` as if from the edge (the Command Center's System Tray
	// button); reaching the pill takes over as an edge reveal does.
	function reveal(ms) {
		if (root.lockPreparing || root.sessionLocked) return;
		handoff.stop();
		root.edgeArmed = true;
		revealTimer.interval = Math.max(1, ms);
		revealTimer.restart();
	}
	Timer { id: revealTimer; onTriggered: root.edgeArmed = false }

	// Slots: the row's items with framer AnimatePresence. A leaving slot keeps
	// its place until its exit has played (exitMs), then the row closes up.
	ListModel { id: slotModel }
	property var _rows: []
	property var _leftAt: ({})
	property var _layout: ({ xs: [], width: 0 })
	property string _dragKey: ""
	property real _dragOrigin: 0
	property real _dragX: 0
	property var _dragOrder: []
	property bool _dragPinned: true

	function _pinnedKeys() {
		return root._rows.map(r => r.key).filter(k => (root.items.pinned || []).some(i => i.id === k));
	}

	function _dragStart(key, x) {
		root._cancelPreview();
		root._dragKey = key;
		root._dragOrigin = x;
		root._dragX = x;
		root._dragPinned = (root.items.pinned || []).some(i => i.id === key);
		root._dragOrder = root._dragPinned ? root._pinnedKeys() : (root.items.unpinned || []).map(i => i.id);
	}

	function _dragMove(dx) {
		root._dragX = root._dragOrigin + dx;
		const others = root._dragOrder.filter(k => k !== root._dragKey);
		const centre = k => {
			const row = root._rows.findIndex(r => r.key === k);
			return row >= 0 ? slotModel.get(row).slotX + Tokens.dock.iconBox / 2 : root._dragX;
		};
		const index = Dock.reorderIndex(others.map(centre), root._dragX + Tokens.dock.iconBox / 2);
		const next = Dock.moveKey(root._dragOrder, root._dragKey, index);
		if (JSON.stringify(next) !== JSON.stringify(root._dragOrder)) {
			root._dragOrder = next;
			root._sync();
		}
	}

	function _dragEnd() {
		const order = root._dragOrder, key = root._dragKey;
		const pinned = (root.items.pinned || []).map(i => i.id);
		const before = (root._dragPinned ? root.items.pinned : root.items.unpinned || []).map(i => i.id);
		const center = root._dragX + Tokens.dock.iconBox / 2;
		const centers = pinned.map(k => slotModel.get(root._rows.findIndex(r => r.key === k)).slotX + Tokens.dock.iconBox / 2);
		const intoPins = !root._dragPinned && centers.length > 0 && center < centers[centers.length - 1] + Tokens.dock.iconBox / 2;
		root._dragKey = "";
		root._dragOrder = [];
		if (intoPins) root.pinReordered(key, Dock.reorderIndex(centers, center));
		else if (JSON.stringify(order) !== JSON.stringify(before)) {
			if (root._dragPinned) root.reordered(order);
			else root.runningReordered(order);
		}
		root._sync();
	}

	function _sync() {
		const ordered = root._dragOrder.length > 0
			? Object.assign({}, root.items, { [root._dragPinned ? "pinned" : "unpinned"]: root._dragOrder.map(id => (root._dragPinned ? root.items.pinned : root.items.unpinned).find(i => i.id === id)).filter(Boolean) })
			: root.items;
		const next = Dock.slots(ordered, root.separatorEnabled, root.workspaceCells, root.extraItems, root.extrasPosition, root.trayOnlyItems, root.showBackgroundApps, root._hidden);
		const byKey = {};
		for (const s of next)
			byKey[s.key] = s;
		const now = Date.now();
		// Bloom: a pinned item's exit waits 150 ms then springs; a running
		// app's exit is a 120 ms tween with no delay.
		const holdOf = key => {
			for (let k = 0; k < slotModel.count; k++)
				if (slotModel.get(k).key === key)
					return slotModel.get(k).pinned ? Tokens.dock.exitMs : Tokens.dock.quickExitHoldMs;
			return Tokens.dock.exitMs;
		};
		const expired = root._rows
			.filter(r => r.key.startsWith(Dock.dividerKey) || (r.leaving && root._leftAt[r.key] && now - root._leftAt[r.key].at >= root._leftAt[r.key].ms))
			.map(r => r.key);
		const rows = Dock.reconcile(root._rows, next.map(s => s.key), expired);
		const leftAt = {};
		for (const r of rows)
			if (r.leaving)
				leftAt[r.key] = root._leftAt[r.key] ?? { at: now, ms: holdOf(r.key) };
		const lay = Dock.layout(rows.map(r => r.key), root.workspaceCells.length);
		// Positions are relative to the row's centre (the pill's centre), so a
		// width change moves no one until each slot's layout spring runs.
		const xs = lay.xs.map(x => x - lay.width / 2);
		if (JSON.stringify(lay) !== JSON.stringify(root._layout))
			root._layout = lay;

		for (let i = slotModel.count - 1; i >= 0; i--)
			if (!rows.some(r => r.key === slotModel.get(i).key))
				slotModel.remove(i);
		rows.forEach((r, i) => {
			let j = -1;
			for (let k = 0; k < slotModel.count; k++)
				if (slotModel.get(k).key === r.key) { j = k; break; }
			const s = byKey[r.key];
			if (j < 0) {
				slotModel.insert(i, { key: r.key, kind: s.kind, extraKind: s.extraKind || "", count: s.count || 0,
					backgroundDot: !!s.backgroundDot,
					pinned: s.pinned, name: s.name, icon: s.icon, windows: s.windows, present: true, slotX: xs[i] });
				return;
			}
			if (j !== i)
				slotModel.move(j, i, 1);
			if (s) {
				if (slotModel.get(i).pinned !== s.pinned) slotModel.setProperty(i, "pinned", s.pinned);
				if (slotModel.get(i).name !== s.name) slotModel.setProperty(i, "name", s.name);
				if (slotModel.get(i).icon !== s.icon) slotModel.setProperty(i, "icon", s.icon);
				if (slotModel.get(i).windows !== s.windows) slotModel.setProperty(i, "windows", s.windows);
				if (slotModel.get(i).count !== (s.count || 0)) slotModel.setProperty(i, "count", s.count || 0);
				if (slotModel.get(i).backgroundDot !== !!s.backgroundDot) slotModel.setProperty(i, "backgroundDot", !!s.backgroundDot);
			}
			if (slotModel.get(i).present !== !r.leaving) slotModel.setProperty(i, "present", !r.leaving);
			if (slotModel.get(i).slotX !== xs[i]) slotModel.setProperty(i, "slotX", xs[i]);
		});

		root._rows = rows;
		root._leftAt = leftAt;
		const waits = Object.keys(leftAt).map(k => leftAt[k].at + leftAt[k].ms - now);
		if (waits.length > 0) {
			exitTimer.interval = Math.max(1, Math.min.apply(null, waits));
			exitTimer.restart();
		}
	}
	onItemsChanged: root._sync()
	onExtraItemsChanged: root._sync()
	onExtrasPositionChanged: root._sync()
	onTrayOnlyItemsChanged: root._sync()
	onShowBackgroundAppsChanged: root._sync()
	on_HiddenChanged: root._sync()
	onWorkspaceCellsChanged: root._sync()
	onSeparatorEnabledChanged: root._sync()
	Component.onCompleted: root._sync()
	Timer { id: exitTimer; onTriggered: root._sync() }

	Spring {
		id: wS
		stiffness: Tokens.springs.dockSize.stiffness
		damping: Tokens.springs.dockSize.damping
		mass: Tokens.springs.dockSize.mass
		initial: Tokens.dock.collapsed
		target: root.target.width
	}
	Spring {
		id: hS
		stiffness: Tokens.springs.dockSize.stiffness
		damping: Tokens.springs.dockSize.damping
		mass: Tokens.springs.dockSize.mass
		initial: Tokens.dock.collapsed
		target: root.target.height
	}
	Spring {
		id: yS
		stiffness: Tokens.springs.dockY.stiffness
		damping: Tokens.springs.dockY.damping
		mass: Tokens.springs.dockY.mass
		initial: -800
		target: root.target.y
	}
	Spring {
		id: edgeR
		stiffness: Tokens.springs.dockRadius.stiffness
		damping: Tokens.springs.dockRadius.damping
		initial: 17
		target: root.target.edgeRadius
	}
	Spring {
		id: farR
		stiffness: Tokens.springs.dockRadius.stiffness
		damping: Tokens.springs.dockRadius.damping
		initial: 17
		target: root.target.farRadius
	}

	Item {
		id: stage
		anchors.fill: parent
		scale: root.uiScale
		transformOrigin: Item.Bottom

		Item {
			id: pillLayer
			anchors.fill: parent
			opacity: root.target.opacity
			Behavior on opacity {
				NumberAnimation { duration: Tokens.dock.opacityMs; easing.type: Easing.BezierSpline; easing.bezierCurve: [0, 0, 0.58, 1, 1, 1] }
			}

			EdgeSurface {
				x: (stage.width - width) / 2
				y: stage.height - height + yS.value
				edge: "bottom"
				pillWidth: Math.max(0, wS.value)
				pillHeight: Math.max(0, hS.value)
				edgeRadius: edgeR.value
				farRadius: farR.value
				flares: root.expanded && !root.hidden
				reflective: root.edgeShine
				edgeColor: root.textColor
				color: root.bg
			}
		}

		// The pill's box: hover, input mask and the app row.
		Item {
			id: pillArea
			objectName: "dock-reveal"
			clip: !wS.settled || !hS.settled || !yS.settled
			x: (stage.width - width) / 2
			y: stage.height - height + yS.value
			width: Math.max(0, wS.value)
			height: Math.max(0, hS.value)
			opacity: pillLayer.opacity

			HoverHandler { id: pillHover }

			Item {
				id: row
				objectName: "dock-row"
				// Slots sit relative to the pill's centre (see _sync).
				x: pillArea.width / 2
				y: Tokens.dock.padding
				width: 0
				height: Tokens.dock.iconBox
				// Reveal content with the same geometry as the dock, and clip it
				// until the surface finishes opening. No separate early icon fade.
				opacity: root.expanded ? Math.max(0, Math.min(1,
					(pillArea.width - Tokens.dock.collapsed) / Math.max(1, root.target.width - Tokens.dock.collapsed),
					(pillArea.height - Tokens.dock.collapsed) / Math.max(1, root.target.height - Tokens.dock.collapsed))) : 0

				Repeater {
					id: slotRepeater
					model: slotModel

					delegate: Item {
						id: slot
						objectName: "dock-slot-" + slot.key
						required property string key
						required property string kind
						required property bool pinned
						required property string name
						required property string icon
						required property int windows
						required property string extraKind
						required property int count
						required property bool backgroundDot
						required property bool present
						required property real slotX

						x: root._dragKey === slot.key ? root._dragX : xSpring.value
						width: Dock._width(slot.key, root.workspaceCells.length)
						height: Tokens.dock.iconBox
						z: root._dragKey === slot.key ? 3 : icon.hovered ? 1 : 0

						DragHandler {
							id: drag
							enabled: slot.kind === "app" && root.expanded
							xAxis.enabled: true
							yAxis.enabled: false
							target: null
							onActiveChanged: {
								if (drag.active)
									root._dragStart(slot.key, slot.x);
								else if (root._dragKey === slot.key) {
									// Spring from where it was let go, not from the slot.
									xSpring.jump(root._dragX);
									root._dragEnd();
								}
							}
							// Translation is in scene pixels; the row is scaled by bloom-scale.
							onTranslationChanged: if (drag.active) root._dragMove(drag.translation.x / root.uiScale)
						}

						Spring {
							id: xSpring
							stiffness: Tokens.springs.dockLayout.stiffness
							damping: Tokens.springs.dockLayout.damping
							initial: slot.slotX
							target: slot.slotX
						}

						Rectangle {
							visible: slot.kind === "divider"
							x: Tokens.dock.divider.margin
							anchors.verticalCenter: parent.verticalCenter
							width: Tokens.dock.divider.width
							height: Tokens.dock.divider.height
							radius: 1
							color: Qt.rgba(root.textColor.r, root.textColor.g, root.textColor.b, Tokens.dock.divider.alpha)
						}

						DockIcon {
							id: icon
							anchors.fill: parent
							visible: slot.kind === "app" || slot.kind === "tray" || slot.kind === "trayToggle"
							name: slot.kind === "trayToggle" ? I18n.t("dock.tray.title") : slot.name
							glyph: slot.kind === "trayToggle" ? "chevron-up" : ""
							glyphRotation: slot.kind === "trayToggle" && trayPopup.opened ? 180 : 0
							appId: slot.key
							iconSource: slot.icon
							windows: slot.windows
							backgroundDot: slot.backgroundDot
							present: slot.present && root.expanded
							quickExit: !slot.pinned
							dragging: root._dragKey === slot.key
							anyDragging: root._dragKey !== ""
							iconOnly: root.iconOnly
							previewing: root.previewOpen && root._previewId === slot.key
							light: root.light
							textColor: root.textColor
							tooltipBg: root.tooltipBg
							tooltipText: root.tooltipText
							tooltipBorder: root.tooltipBorder
							onClicked: {
								if (slot.kind === "trayToggle") root.toggleTrayPopup();
								else if (slot.kind === "tray") {
									const p = slot.mapToItem(null, slot.width / 2, slot.height / 2);
									root.trayActivated(slot.key.slice(5), p.x, p.y);
								} else root.activated(slot.key);
							}
							onMiddleClicked: if (slot.kind === "tray") root.traySecondary(slot.key.slice(5)); else root.newInstance(slot.key)
							onHoveredChanged: if (slot.kind === "trayToggle") return; else if (icon.hovered) root._beginPreview(slot.key, slot); else root._leavePreview(slot.key)
							Accessible.role: slot.kind === "trayToggle" ? Accessible.Button : Accessible.NoRole
							Accessible.name: slot.kind === "trayToggle" ? I18n.t("dock.tray.title") : ""
							Accessible.onPressAction: if (slot.kind === "trayToggle") root.toggleTrayPopup()
						}
						DockExtraIcon {
							anchors.fill: parent
							visible: slot.kind === "extra"
							name: slot.name
							iconSource: slot.icon
							kind: slot.extraKind
							count: slot.count
							present: slot.present && root.expanded
							iconOnly: root.iconOnly
							light: root.light
							textColor: root.textColor
							tooltipBg: root.tooltipBg
							tooltipText: root.tooltipText
							tooltipBorder: root.tooltipBorder
							onClicked: root.extraActivated(slot.key.slice(6))
						}

						WorkspaceSegment {
							visible: slot.kind === "workspaces"
							cells: root.workspaceCells
							iconOnly: root.iconOnly
							light: root.light
							textColor: root.textColor
							tooltipBg: root.tooltipBg
							tooltipText: root.tooltipText
							onSwitchTo: cell => root.switchWorkspace(cell)
							onStep: dir => root.stepWorkspace(dir)
							onMenuRequested: (x, y) => {}
						}
					}
				}
			}
			// cursor: default — empty dock space (Bloom .dock-container); slots set their own
			TapHandler {
				acceptedButtons: Qt.RightButton
				onTapped: eventPoint => {
					const local = eventPoint.position;
					const p = pillArea.mapToItem(null, local.x, local.y);
					for (let i = 0; i < slotRepeater.count; i++) {
						const slot = slotRepeater.itemAt(i);
						if (!slot || !slot.present || slot.kind === "divider" || slot.kind === "trayToggle") continue;
						const hit = slot.mapFromItem(pillArea, local.x, local.y);
						if (hit.x >= 0 && hit.x < slot.width && hit.y >= 0 && hit.y < slot.height) {
							const target = slot.kind === "workspaces" ? { kind: "workspaces" } : root.menuTarget(slot.key);
							root._openMenu(slot.kind === "workspaces" ? "" : slot.key, target, p.x, p.y);
							return;
						}
					}
					root._openMenu("", { kind: "background" }, p.x, p.y);
				}
			}
		}

		// A press elsewhere on the surface closes the menu or card. Decided on
		// the press: the menu item's own tap may close the menu before release.
		Item {
			anchors.fill: parent
			z: 8
			visible: root.grabWanted
			// cursor: default — an invisible catcher for outside clicks
			TapHandler {
				id: catcher
				property bool startedInside: false
				onPressedChanged: if (catcher.pressed) catcher.startedInside = root._insideFloating(catcher.point.scenePosition)
				onTapped: if (!catcher.startedInside) root.closeMenus()
			}
		}

		// Under the pill, which covers its bottom 14 px (Bloom: the pill paints above the card).
		DockPreview {
			id: preview
			objectName: "dock-preview"
			z: 2
			y: pillArea.y - height - Tokens.dock.preview.bridge
			candidates: root.previewCandidates
			opened: root.previewOpen
			captureEnabled: root.captureEnabled
			background: root.bgExpanded
			foreground: root.textColor
			onHoveredChanged: {
				if (preview.hovered) previewRelease.stop();
				else if (root._previewId && !previewDwell.running) previewRelease.restart();
			}
			onFocusRequested: address => { root.previewFocus(address); root._cancelPreview(); }
			onCloseRequested: address => { root.previewClose(address); root._cancelPreview(); }
		}
		DockConfirm {
			id: confirm
			z: 9
			x: (stage.width - width) / 2
			y: pillArea.y - height - 14
			background: root.bgExpanded
			foreground: root.textColor
			onConfirmed: root.emptyTrashConfirmed()
		}

		TrayPopup {
			id: trayPopup
			objectName: "tray-popup"
			z: -1
			y: pillArea.y + Tokens.dock.popup.tuck - height
			maxHeight: Math.max(100, pillArea.y + Tokens.dock.popup.tuck - 46)
			ownShadows: !root.externalShadows
			icons: root.hiddenTrayIcons
			bg: root.bgExpanded
			border: root.border
			textColor: root.textColor
			textMuted: root.textMuted
			groupBg: root.groupBg
			light: root.light
			tooltipBg: root.tooltipBg
			tooltipText: root.tooltipText
			tooltipBorder: root.tooltipBorder
			onActivated: (key, x, y) => root.trayPopupActivated(key, x, y)
			onMenuRequested: (key, x, y) => root.trayPopupMenu(key, x, y)
		}

		AddAppPopup {
			id: popup
			z: -1
			x: (stage.width - width) / 2
			y: pillArea.y + Tokens.dock.popup.tuck - height
			ownShadows: !root.externalShadows
			apps: root.apps
			running: (root.items.unpinned || []).filter(i => !i.id.startsWith("class:")).map(i => ({ id: i.id, name: i.name, icon: i.icon }))
			pinned: (root.items.pinned || []).map(i => i.id)
			loading: root.appsLoading
			bg: root.bgExpanded
			border: root.border
			textColor: root.textColor
			textMuted: root.textMuted
			groupBg: root.groupBg
			accent: root.accent
			onPinRequested: id => root.pinRequested(id)
		}

		DockMenu {
			id: menu
			anchors.fill: parent
			z: 10
			viewWidth: stage.width
			ownShadows: !root.externalShadows
			light: root.light
			bg: root.bgExpanded
			border: root.border
			textColor: root.textColor
			groupBg: root.groupBg
			property string forId: ""
			onChosen: key => {
				if (key === "add-app") popup.open();
				else if (key === "hide-workspaces") root.hideWorkspaces();
				else if (key.startsWith("traymenu:")) {
					const rest = key.slice(9);
					const at = rest.lastIndexOf(":");
					root.trayMenuEntry(rest.slice(0, at), parseInt(rest.slice(at + 1)));
				}
				else if (key.startsWith("tray:")) {
					const p = menu.boxItem.mapToItem(null, menu.boxItem.width / 2, menu.boxItem.height / 2);
					const target = root.menuTarget(menu.forId);
					const handle = target.kind === "tray" ? target : (target.trays || []).find(t => t.key === key.slice(5));
					if (handle?.hasMenu) root.trayMenuRequested(key.slice(5), p.x, p.y);
					else root.trayActivated(key.slice(5), p.x, p.y);
				}
				else root.menuChosen(menu.forId, key);
			}
		}

		DockToast {
			id: toast
			objectName: "dock-toast"
			z: 11
			anchors.horizontalCenter: parent.horizontalCenter
			y: stage.height - Tokens.dock.toast.bottom - height
			message: root.toastMessage
			serial: root.toastSerial
		}

		// Reveal band: a 2 px strip across the resting dock (Wayland only
		// senses the pointer inside our input region).
		Item {
			id: band
			x: (stage.width - width) / 2
			y: stage.height - height
			width: root.naturalWidth
			height: Tokens.dock.edgeBand.height
			HoverHandler { id: bandHover }
			Timer {
				interval: root.edgeDelay
				running: root.bandActive && bandHover.hovered
				onTriggered: root.edgeArmed = true
			}
		}
	}
}
