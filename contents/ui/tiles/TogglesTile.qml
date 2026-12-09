import QtQuick
import QtQuick.Layouts

import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.networkmanagement as PlasmaNM
import org.kde.bluezqt as BluezQt
import org.kde.notificationmanager as NotificationManager
import org.kde.plasma.private.brightnesscontrolplugin as Brightness
import org.kde.plasma.private.batterymonitor as Battery
import org.kde.kirigami as Kirigami

// Quick toggles. Every toggle takes one column × half a row, so a 2×½ tile holds two and a
// 4×1 tile holds eight. Which ones, and their order, is set under Configure → Widgets.
Item {
    id: tile
    property var menu
    property int cols: 2
    property int rows: 1

    // ---- backends (the same ones the system tray uses) -----------------------
    PlasmaNM.EnabledConnections { id: nmEnabled }
    PlasmaNM.Handler { id: nmHandler }
    NotificationManager.Settings { id: notifySettings }
    readonly property var nightLight: Brightness.NightLightInhibitor
    Battery.PowerProfilesControl { id: profiles }

    readonly property bool dndOn: {
        const until = notifySettings.notificationsInhibitedUntil
        return !!until && !isNaN(until.getTime()) && until > new Date()
    }
    function toggleDnd() {
        if (dndOn) {
            notifySettings.notificationsInhibitedUntil = undefined
            notifySettings.revokeApplicationInhibitions()
        } else {
            const d = new Date()
            d.setFullYear(d.getFullYear() + 1)   // "until turned off"
            notifySettings.notificationsInhibitedUntil = d
        }
        notifySettings.save()
    }

    readonly property var profileNames: ({
        "power-saver": i18n("Power Save"), "balanced": i18n("Balanced"), "performance": i18n("Performance")
    })
    readonly property var profileIcons: ({
        "power-saver": "battery-profile-powersave", "balanced": "battery-profile-balanced", "performance": "battery-profile-performance"
    })
    function nextProfile() {
        const list = Array.from(profiles.profiles || []).map(p => p.Profile || p.profile || p)
        if (list.length === 0) return
        const i = list.indexOf(profiles.activeProfile)
        profiles.setProfile(list[(i + 1) % list.length])
    }

    // name → {label, icon, on, available, toggle(), detail}
    function info(key) {
        switch (key) {
        case "wifi": return {
            label: i18n("Wi-Fi"), icon: nmEnabled.wirelessEnabled ? "network-wireless-on" : "network-wireless-off",
            on: nmEnabled.wirelessEnabled, available: nmEnabled.wirelessHwEnabled && !PlasmaNM.Configuration.airplaneModeEnabled,
            toggle: () => nmHandler.enableWireless(!nmEnabled.wirelessEnabled) }
        case "bluetooth": return {
            label: i18n("Bluetooth"), icon: BluezQt.Manager.bluetoothBlocked ? "network-bluetooth-inactive" : "network-bluetooth",
            on: !BluezQt.Manager.bluetoothBlocked && BluezQt.Manager.bluetoothOperational,
            available: BluezQt.Manager.adapters.length > 0,
            toggle: () => BluezQt.Manager.bluetoothBlocked = !BluezQt.Manager.bluetoothBlocked }
        case "dnd": return {
            label: i18n("Do Not Disturb"), icon: tile.dndOn ? "notifications-disabled" : "notifications",
            on: tile.dndOn, available: true, toggle: tile.toggleDnd }
        case "nightlight": return {
            label: i18n("Night Light"), icon: tile.nightLight.inhibited ? "redshift-status-off" : "redshift-status-on",
            on: !tile.nightLight.inhibited, available: true, toggle: () => tile.nightLight.toggleInhibition() }
        case "powerprofile": return {
            label: tile.profileNames[profiles.activeProfile] || i18n("Power Profile"),
            icon: tile.profileIcons[profiles.activeProfile] || "battery-profile-balanced",
            on: profiles.activeProfile === "performance", available: profiles.isPowerProfileDaemonInstalled,
            toggle: tile.nextProfile }
        case "airplane": return {
            label: i18n("Airplane Mode"), icon: PlasmaNM.Configuration.airplaneModeEnabled ? "network-flightmode-on" : "network-flightmode-off",
            on: PlasmaNM.Configuration.airplaneModeEnabled, available: true,
            toggle: () => {
                const v = !PlasmaNM.Configuration.airplaneModeEnabled
                nmHandler.enableAirplaneMode(v)
                PlasmaNM.Configuration.airplaneModeEnabled = v
            } }
        }
        return null
    }

    readonly property var keys: String(menu ? menu.cfg.toggles : "").split(",").map(s => s.trim())
                                .filter(k => k.length > 0).slice(0, cols * rows)

    function activate() { if (grid.children.length > 0) grid.children[0].forceActiveFocus() }

    GridLayout {
        id: grid
        anchors.fill: parent
        anchors.margins: Kirigami.Units.smallSpacing
        columns: tile.cols
        rowSpacing: Kirigami.Units.smallSpacing
        columnSpacing: Kirigami.Units.smallSpacing

        Repeater {
            model: tile.keys
            delegate: PlasmaComponents.ToolButton {
                id: btn
                required property string modelData
                readonly property var t: tile.info(modelData)
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 1
                Layout.preferredHeight: 1
                visible: t !== null
                enabled: t !== null && t.available
                checkable: true
                checked: t !== null && t.on
                icon.name: t ? t.icon : ""
                text: t ? t.label : ""
                // label only when there is room for it
                display: width > Kirigami.Units.gridUnit * 5 ? PlasmaComponents.AbstractButton.TextBesideIcon
                                                             : PlasmaComponents.AbstractButton.IconOnly
                PlasmaComponents.ToolTip.text: text
                PlasmaComponents.ToolTip.visible: hovered && display === PlasmaComponents.AbstractButton.IconOnly
                Accessible.name: text
                onClicked: {
                    t.toggle()
                    // a checkable button flips itself; let the backend decide instead
                    checked = Qt.binding(() => btn.t !== null && btn.t.on)
                }
            }
        }
    }
}
