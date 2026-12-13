# UI parity with Windows Bloom

The source of truth for appearance and interaction is the sibling Windows
checkout, `../bloom/src`. Linux service APIs differ; the UI should keep the
same layout and action sequence wherever the capability exists.

## Motion

Owner override, 2026-12-13: use Windows Bloom's spring bounce throughout
the Linux UI. The default animation style is `"bloom"`, using the imported
Windows spring parameters for notch geometry, panels, dock, OSD, popups,
notifications and controls. Retargeting preserves velocity so interrupted
transitions remain continuous.

The restrained fade, scale and slide style remains available through
`"bloom-animation-style": "macos"` in settings.json. The Settings UI has no
animation-style control. Respect Reduce Motion during entry and while an
animation is running. Content scrollers use the shared `ScrollGlide` for
wheel easing and touchpad momentum, with immediate interruption by a press,
scrollbar or keyboard navigation.

Settings text remains intentionally larger at the owner's request, with
16 px row labels and 13 px descriptions.

## Surface references

| Linux surface | Windows reference | Required comparison |
| --- | --- | --- |
| Notch and panel strip | `App.tsx`, `App.css` | Spring geometry, clock, arrows, click, wheel, corner radii |
| Calendar and timer | `App.tsx` Calendar/timer split view, `App.css` | Split columns, current month grid, editable timer, play/reset, presets |
| Command Center | `App.tsx` controls, `App.css` | 2×2 monochrome tiles, circular actions, volume and brightness sliders |
| Wi-Fi and Bluetooth | `components/WifiPanel.tsx`, `BluetoothPanel.tsx`, `QuickPanel.css` | Clock strip, back/title/radio header, expandable rows, explicit actions |
| System | `components/SystemPanel.tsx`, `SystemPanel.css` | Opt-in 360×236 grid, status shortcuts, shared panel spring and blur exit. Linux uses root filesystem space and the busiest available DRM `gpu_busy_percent` counter, or — when unavailable. |
| Connected devices and alerts | `components/ConnectedDevicesPanel.tsx`, `devices/*`, `QuickPanel.css` | Grouped device rows, Bloom drawings, reported battery meters |
| Shelf | `App.tsx` shelf, `App.css` | Empty drop target, horizontal preview cards, open/copy/drag/remove |
| Agent live activity | `components/AgentAlert.tsx`, `AgentAlert.css`, `agentAlerts.ts` | Agent control with session count, expanded 42 px rows (four visible, then scroll), unread tints and side bubble, lone attention held in the pill, lone result acknowledged after its toast |

The 2026-10-29 Phase 5 parity pass ports these layouts and the original device
drawings. Platform features absent from the current Linux backend still need
follow-up: Bluetooth discovery/pairing and per-device appearance choices,
Windows-specific settings links, and animated device-art sequences. Keep these
visible capability gaps explicit as later phases add the corresponding
services. Do not substitute unrelated controls for them.

## Settings and supporting surfaces

Owner updates, 2026-11-01:

- UI Scale (`bloom-scale`) controls geometry; Font Scale (`bloom-font-scale`)
  controls text independently through `Fonts.px`. Existing text size is kept
  when adding the font setting. Settings ranges accept exact values through
  `SNumber`, independently of slider drag increments, with range validation.
- AI chat has a dedicated conversation layout in `ChatView` / `ChatMessage`,
  with stable streaming rows, a multiline composer, stop/retry/copy actions,
  common math normalization and opt-in following of new text while reading.
- The session menu presents screen/sleep and session/power actions as two
  labeled rows of tiles, with a short consequence on each choice. Firmware
  setup sits below those common actions. Keep package/download confirmations
  and keyboard navigation intact when changing its layout.
- Dock content is clipped and revealed with its opening surface. Pinned apps
  and running apps can be reordered; running order is saved in dock state.
  Dropping a running app into the pinned area pins it at the selected position.
  Normalize Qt list signal arguments before saving app order. Exercise drag
  input through the compositor and verify the saved order after a shell restart;
  view-only drag tests cannot catch a rejected service write.
- Notifications share one card stack that slides in from the top-right for
  2.5 seconds and returns when the corner is hovered. Each card puts the app
  icon and controls in its top row, with a readable full-width title and body.
  Resolve sender icons from notification hints or installed desktop entries;
  fall back to an initial only when no icon is available. The compact view is
  one intact card with a count, and cards slide horizontally without fading
  or shifting their top edge. The viewport tracks the first card's rendered
  height so wrapped bodies and action buttons keep their rounded bottom edge.
  The top-right trigger is a four-pixel strip at the screen edge, not the
  nearby desktop. The first card's top control expands or collapses a stack
  showing two complete cards at a time; a thin draggable scrollbar sits in its
  own gutter. The stack height stays stable as the list reaches its end.
  Wheel and trackpad input over that gutter scrolls the same list as input
  over the cards. Leave native `ListView` snapping off: it fights `ScrollGlide`
  when neighboring cards have equal heights and can stop wheel scrolling.
  Once a scroll gesture settles, align the nearest full card. Keep the
  expanded viewport from shrinking as taller middle cards are encountered.
  A floating round button clears live cards and history.
  There is no separate sheet, bell, or notch badge. App-requested persistent
  alerts stay in history until dismissed.
- The volume and brightness OSDs reveal only from the centered portion of
  their screen edges, aligned with their visible rails.
- The selected theme drives supported GTK, Qt, Kitty, Fuzzel and Hyprland
  palettes in every mode, through `Theme` and `scripts/adaptive-theme.sh`.
  GTK3 uses an installed light/dark theme (preferring adw-gtk3), rather than
  assuming Adwaita-dark exists: missing themes can make Electron's System
  appearance fall back to light even when the portal reports dark.
  Tests set `BLOOM_THEME_HOME` and `BLOOM_THEME_NO_RELOAD=1` for isolation.
  Application opacity is independent of Bloom; the Translucent Apps feature
  and its setting were removed.

### Owner overrides (2026-12-13)

Settings can be resized by dragging an edge/corner or using the compositor's
resize gesture; reopening preserves the requested size within the session.
Hover previews are passive and delayed, use the Windows status-card styling,
and show control names/status or activity artwork and details. Hover animations
move the visual layer of Command Center controls, keeping their hit areas fixed.
Shared dropdowns, dock menus/submenus, and Add App lists have no empty bottom
inset after the final item. Top/side padding and trigger gaps remain unchanged.

### Windows 3.11.0 port (2026-12-13)

Ported from Windows `cb6e139` (v3.11.0 plus the `website/` retirement):

- Catalogs synced, Italian added (`it`), and the System panel and shelf
  count use the shared Windows strings instead of Linux copies.
- Expandable agent sessions (#436) and the lone-result acknowledgement
  (00262b3). The agent pill now adds Bloom's 24 px around its fit width, which
  the Linux pill had left out.
- Hidden tray popup (fe5e79f): `bloom-dock-show-hidden-icons` adds the
  chevron toggle at the right end of the dock. Its popup lists every SNI icon
  the dock doesn't show: background apps' icons with their app's icon, and
  tray-only icons, including those of apps never seen with a window, which
  the dock itself leaves out (SNI Passive icons stay hidden). Left click
  activates, right click opens the item's menu.
  `bloom-dock-hidden-background-paths` holds desktop ids, set from an unpinned
  app's menu.
- The Command Center's Bluetooth count is translated (34cc87e).

Not ported, as platform gaps:

- A grouped app's click minimizing its active window (e399552). Hyprland has
  no minimize, so clicking an app whose window is in front still cycles its
  windows. The preview half of that change already holds here: previews are
  not inside the dock item.
- Settings has no native tooltip on a disabled toggle. The notch's last
  enabled panel gives `ui.notchTab.atLeastOnePanel` as its accessible
  description.
- Windows-only fixes: layered hit-testing (35b8a5a, 317ec82), DPI geometry
  (a24169d), dock hit geometry (63e998a), ARM64 installers (19f8bc9) and Add
  App's Win32 activation (5aa8b94; here the layer surface takes keyboard
  focus on demand while the card is open).
