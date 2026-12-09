import QtQuick

import org.kde.plasma.networkmanagement as PlasmaNM
import org.kde.bluezqt as BluezQt
import org.kde.notificationmanager as NotificationManager
import org.kde.plasma.private.brightnesscontrolplugin as Brightness
import org.kde.plasma.private.batterymonitor as Battery

// The quick toggles' back ends (the same ones the system tray uses), shared by the
// toggles widget and search ("wifi", "bluetooth", "night light"…).
Item {
    id: toggles
    visible: false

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
            label: i18n("Do Not Disturb"), icon: toggles.dndOn ? "notifications-disabled" : "notifications",
            on: toggles.dndOn, available: true, toggle: toggles.toggleDnd }
        case "nightlight": return {
            label: i18n("Night Light"), icon: toggles.nightLight.inhibited ? "redshift-status-off" : "redshift-status-on",
            on: !toggles.nightLight.inhibited, available: true, toggle: () => toggles.nightLight.toggleInhibition() }
        case "powerprofile": return {
            label: toggles.profileNames[profiles.activeProfile] || i18n("Power Profile"),
            icon: toggles.profileIcons[profiles.activeProfile] || "battery-profile-balanced",
            on: profiles.activeProfile === "performance", available: profiles.isPowerProfileDaemonInstalled,
            toggle: toggles.nextProfile }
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

    // words that find a toggle in search
    readonly property var keywords: ({
        wifi: ["wifi", "wi-fi", "wireless", "wlan", "network"],
        bluetooth: ["bluetooth"],
        dnd: ["do not disturb", "dnd", "notifications", "focus"],
        nightlight: ["night light", "night color", "blue light", "redshift"],
        powerprofile: ["power profile", "performance", "power save", "balanced"],
        airplane: ["airplane mode", "flight mode", "aeroplane"]
    })
    readonly property var all: ["wifi", "bluetooth", "dnd", "nightlight", "powerprofile", "airplane"]
}
