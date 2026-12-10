import QtQuick
import QtQuick.Layouts

import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami

// Free space on each drive, plus SD cards and USB sticks with mount and eject.
// One drive per half row (two side by side on a 4-wide tile).
Item {
    id: tile
    property var menu
    property int cols: 2
    property int rows: 2

    // [{dev, name, mount, size, used, free, removable, icon}]
    property var volumes: []
    property string busy: ""          // device being mounted or ejected
    readonly property int perRow: cols >= 4 ? 2 : 1
    readonly property bool live: !menu || menu.menuOpen || !menu.inPanel

    Timer {
        interval: 10000
        repeat: true
        triggeredOnStart: true
        running: tile.live
        onTriggered: tile.refresh()
    }

    function refresh() {
        if (!menu) return
        menu.run(["disks"], out => {
            let tree = []
            try { tree = JSON.parse(out).blockdevices || [] } catch (e) { return }
            const list = []
            const skip = m => /^(\/boot|\/efi|\[SWAP\])/.test(m)
            const walk = (dev, drive) => {
                if (dev.type === "loop" || /^zram/.test(dev.name)) return
                const removable = drive.rm || drive.hotplug || drive.tran === "usb" || /^mmcblk/.test(drive.name)
                const mounts = (dev.mountpoints || []).filter(m => m)
                // "/" when it is there, else the first place it is mounted
                const mount = mounts.indexOf("/") >= 0 ? "/" : (mounts[0] || "")
                if (dev.fstype && dev.fstype !== "swap" && !(mount && skip(mount)) && (mount || removable)) {
                    const size = Number(dev.size) || 0, free = Number(dev.fsavail)
                    list.push({
                        dev: dev.path, mount: mount, removable: removable, size: size,
                        free: isNaN(free) ? -1 : free,
                        name: mount === "/" ? i18n("System")
                            : dev.label || (mount === "/home" ? i18n("Home") : mount ? mount.split("/").pop()
                            : [drive.vendor, drive.model].filter(x => x).join(" ").trim() || dev.name),
                        icon: /^mmcblk/.test(drive.name) ? "media-flash-sd-mmc" : removable ? "drive-removable-media-usb"
                            : drive.tran === "nvme" ? "drive-harddisk-solidstate" : "drive-harddisk"
                    })
                }
                for (const c of dev.children || []) walk(c, drive)
            }
            for (const d of tree) walk(d, d)
            // the system first, removable drives last
            list.sort((a, b) => (a.removable - b.removable) || ((b.mount === "/") - (a.mount === "/")) || a.name.localeCompare(b.name))
            volumes = list
        })
    }
    function mount(v) {
        busy = v.dev
        menu.run(["mount", v.dev], out => { busy = ""; refresh(); if (out.trim()) menu.openTarget(out.trim()) })
    }
    function eject(v) {
        busy = v.dev
        menu.run(["eject", v.dev], out => {
            busy = ""
            if (out.trim() !== "ok") menu.notify(i18n("Can't eject %1", v.name), i18n("Something is still using it. Close the files and apps that use it, then try again."), "media-eject")
            refresh()
        })
    }
    function open(v) { if (v.mount) menu.openTarget(v.mount); else mount(v) }
    function activate() { if (volumes.length) open(volumes[0]) }

    function bytes(n) {
        const units = ["B", "KB", "MB", "GB", "TB"]
        let i = 0
        while (n >= 1000 && i < units.length - 1) { n /= 1000; i++ }
        return (n >= 100 || i === 0 ? Math.round(n) : n.toFixed(1)) + " " + units[i]
    }

    GridLayout {
        anchors.fill: parent
        anchors.margins: Kirigami.Units.smallSpacing * 2
        columns: tile.perRow
        columnSpacing: Kirigami.Units.largeSpacing * 2
        rowSpacing: Kirigami.Units.smallSpacing

        Repeater {
            model: tile.volumes.slice(0, tile.rows * tile.perRow)
            delegate: RowLayout {
                id: vol
                required property var modelData
                readonly property real used: modelData.free >= 0 && modelData.size > 0 ? 1 - modelData.free / modelData.size : 0
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 1
                Layout.preferredHeight: 1
                spacing: Kirigami.Units.smallSpacing

                Kirigami.Icon {
                    Layout.preferredWidth: Kirigami.Units.iconSizes.medium
                    Layout.preferredHeight: Kirigami.Units.iconSizes.medium
                    source: vol.modelData.icon
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    RowLayout {
                        Layout.fillWidth: true
                        PlasmaComponents.Label {
                            Layout.fillWidth: true
                            text: vol.modelData.name
                            elide: Text.ElideRight
                            font.weight: Font.DemiBold
                        }
                        PlasmaComponents.Label {
                            text: vol.modelData.mount ? i18n("%1 free", tile.bytes(vol.modelData.free)) : i18n("Not mounted")
                            visible: tile.cols > 1
                            font: Kirigami.Theme.smallFont
                            opacity: 0.75
                        }
                    }
                    Rectangle {
                        Layout.fillWidth: true
                        visible: !!vol.modelData.mount
                        Layout.preferredHeight: 4
                        radius: 2
                        color: Qt.alpha(Kirigami.Theme.textColor, 0.15)
                        Rectangle {
                            width: parent.width * vol.used
                            height: parent.height
                            radius: 2
                            color: vol.used > 0.92 ? Kirigami.Theme.negativeTextColor : vol.used > 0.8 ? Kirigami.Theme.neutralTextColor : Kirigami.Theme.highlightColor
                        }
                    }
                }
                PlasmaComponents.ToolButton {
                    visible: vol.modelData.removable && tile.cols > 1
                    enabled: tile.busy === ""
                    icon.source: vol.modelData.mount ? (tile.menu ? tile.menu.sym("media-eject-symbolic") : "media-eject")
                                                     : (tile.menu ? tile.menu.sym("folder-open-symbolic") : "folder-open")
                    icon.color: Kirigami.Theme.textColor
                    text: vol.modelData.mount ? i18n("Safely remove %1", vol.modelData.name) : i18n("Mount and open %1", vol.modelData.name)
                    display: PlasmaComponents.AbstractButton.IconOnly
                    PlasmaComponents.ToolTip.text: text
                    PlasmaComponents.ToolTip.visible: hovered
                    onClicked: vol.modelData.mount ? tile.eject(vol.modelData) : tile.mount(vol.modelData)
                }
                TapHandler { onTapped: tile.open(vol.modelData) }
            }
        }
        Item { Layout.fillHeight: true; visible: tile.volumes.length < tile.rows * tile.perRow }
    }
}
