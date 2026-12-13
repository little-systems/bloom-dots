import QtQuick
import qs.services
import "../../common"
import "../../common/i18n"
import "../../common/render"
import "../../services/stats.js" as Stats

// PanelHost supplies the 36 px header, 12 px side insets and shared transition.
Item {
	id: root
	readonly property var dataPoint: SystemStats.snapshot
	readonly property real topHeight: Math.round((height - 46) * 1.12 / 2.12)
	readonly property real smallWidth: (width - 12) / 3
	Accessible.role: Accessible.Grouping
	Accessible.name: title.text

	Component.onCompleted: SystemStats.panels++
	Component.onDestruction: SystemStats.panels--

	Text {
		id: title
		x: 2
		y: 2
		height: 20
		verticalAlignment: Text.AlignVCenter
		text: I18n.t("linux.notch.system.title")
		color: Theme.text
		font.family: Fonts.family
		font.pixelSize: Fonts.px(12.5)
		font.weight: Font.DemiBold
		font.letterSpacing: -0.125
	}

	component Tile: Rectangle {
		id: tile
		required property string icon
		required property string label
		required property string value
		property string detail: ""
		property bool compact: false
		readonly property int inset: compact ? 10 : 11
		readonly property real innerWidth: Math.max(0, width - 2 * inset)
		color: Theme.groupBg
		border.color: Theme.border
		radius: 12
		clip: true

		SvgIcon {
			id: glyph
			x: tile.inset
			y: tile.compact ? 8 : 9
			size: tile.compact ? 10 : 11
			name: tile.icon
			strokeWidth: 2.2
			color: Theme.textMuted
			opacity: 0.55
		}
		Text {
			x: glyph.x + glyph.width + 5
			anchors.verticalCenter: glyph.verticalCenter
			width: Math.max(0, tile.innerWidth - glyph.width - 5)
			text: tile.label
			color: Theme.textMuted
			font.family: Fonts.familyFor(Font.Medium)
			font.weight: Font.Medium
			font.pixelSize: Fonts.px(tile.compact ? 9 : 9.5)
			elide: Text.ElideRight
		}
		Text {
			x: tile.inset
			width: tile.innerWidth
			anchors.bottom: sub.top
			anchors.bottomMargin: sub.visible ? 1 : 0
			text: tile.value
			color: Theme.text
			font.family: Fonts.family
			font.weight: Font.DemiBold
			font.pixelSize: Fonts.px(tile.compact ? 15 : 20)
			font.letterSpacing: Fonts.px(tile.compact ? -0.225 : -0.5)
			font.features: { "tnum": 1 }
			elide: Text.ElideRight
		}
		Text {
			id: sub
			x: tile.inset
			width: tile.innerWidth
			anchors.bottom: parent.bottom
			anchors.bottomMargin: tile.compact ? 7 : 8
			text: tile.detail
			visible: text !== ""
			height: text ? Fonts.px(tile.compact ? 10 : 11) : 0
			color: Theme.textMuted
			opacity: 0.65
			font.family: Fonts.family
			font.pixelSize: Fonts.px(tile.compact ? 8 : 8.5)
			elide: Text.ElideRight
		}
	}

	Row {
		y: 30
		spacing: 6
		Tile {
			width: (root.width - 6) / 2
			height: root.topHeight
			icon: "cpu"
			label: I18n.t("linux.notch.system.processor")
			value: root.dataPoint ? SystemStats.cpu + "%" : "—"
			detail: root.dataPoint ? I18n.tCount("linux.notch.system.coreCount", root.dataPoint.cores) : ""
		}
		Tile {
			width: (root.width - 6) / 2
			height: root.topHeight
			icon: "memory-stick"
			label: I18n.t("linux.notch.system.memory")
			readonly property var mem: root.dataPoint?.mem
			value: mem ? Stats.panelBytes((mem.total - mem.available) * 1024) : "—"
			detail: mem ? I18n.t("linux.notch.system.ofTotal", { total: Stats.panelBytes(mem.total * 1024) }) : ""
		}
	}

	Row {
		y: 36 + root.topHeight
		spacing: 6
		height: root.height - y - 10
		Tile {
			compact: true
			width: root.smallWidth
			height: parent.height
			icon: "hard-drive"
			label: I18n.t("linux.notch.system.storage")
			value: root.dataPoint ? Stats.panelBytes(root.dataPoint.diskAvail) : "—"
			detail: root.dataPoint ? I18n.t("linux.notch.system.freeOfTotal", { total: Stats.panelBytes(root.dataPoint.diskTotal) }) : ""
		}
		Tile {
			compact: true
			width: root.smallWidth
			height: parent.height
			icon: "arrow-up-down"
			label: I18n.t("linux.notch.system.network")
			value: root.dataPoint ? I18n.t("linux.notch.system.download", { value: Stats.panelBytes(SystemStats.down) + "/s" }) : "—"
			detail: root.dataPoint ? I18n.t("linux.notch.system.upload", { value: Stats.panelBytes(SystemStats.up) + "/s" }) : ""
		}
		Tile {
			compact: true
			width: root.smallWidth
			height: parent.height
			icon: "monitor-cog"
			label: I18n.t("linux.notch.system.graphics")
			readonly property var gpu: root.dataPoint?.gpu
			value: gpu == null ? "—" : gpu + "%"
			detail: gpu == null ? "" : gpu < 15 ? I18n.t("linux.notch.system.quiet")
				: gpu < 60 ? I18n.t("linux.notch.system.active") : I18n.t("linux.notch.system.busy")
		}
	}
}
