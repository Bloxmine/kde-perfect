import QtQuick
import QtQuick.Layouts

import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.plasma5support as P5Support
import org.kde.plasma.private.sessions as Sessions
import org.kde.kirigami as Kirigami
import org.kde.coreaddons as KCoreAddons

// Notifications, account (and switching user), Game Mode, power (with the battery) and
// settings: at the bottom of the rail, or in a row at the bottom of the compact menu.
GridLayout {
    id: buttons
    required property var menu
    property bool vertical: true
    flow: vertical ? GridLayout.TopToBottom : GridLayout.LeftToRight
    rows: vertical ? -1 : 1
    columns: vertical ? 1 : -1
    rowSpacing: Kirigami.Units.smallSpacing
    columnSpacing: Kirigami.Units.smallSpacing

    readonly property real buttonSize: Kirigami.Units.iconSizes.medium + Kirigami.Units.largeSpacing

    KCoreAddons.KUser { id: user }

    // other people's sessions, to switch to
    Sessions.SessionsModel {
        id: sessions
        includeUnusedSessions: false
    }

    // the battery, for the note by the power button
    P5Support.DataSource {
        id: pm
        engine: "powermanagement"
        connectedSources: buttons.menu.cfg.showBatteryByPower ? ["Battery", "AC Adapter"] : []
    }
    readonly property var battery: pm.data["Battery"] || {}
    readonly property bool hasBattery: menu.cfg.showBatteryByPower && !!battery["Has Battery"]
    readonly property int percent: Number(battery["Percent"] || 0)
    readonly property bool charging: battery["State"] === "Charging"
    readonly property real remaining: Number(battery["Smoothed Remaining msec"] || battery["Remaining msec"] || 0)
    readonly property string timeLeft: {
        if (remaining <= 0) return ""
        const m = Math.round(remaining / 60000), h = Math.floor(m / 60)
        const t = h > 0 ? i18nc("hours and minutes", "%1 h %2 min", h, m % 60) : i18n("%1 min", m)
        return charging ? i18n("%1 until full", t) : i18n("%1 left", t)
    }

    component SysButton: PlasmaComponents.ToolButton {
        property string tip
        property string symbol          // a "-symbolic" icon name
        Layout.alignment: Qt.AlignCenter
        Layout.preferredWidth: buttons.buttonSize
        Layout.preferredHeight: buttons.buttonSize
        display: PlasmaComponents.AbstractButton.IconOnly
        icon.width: Kirigami.Units.iconSizes.smallMedium
        icon.height: Kirigami.Units.iconSizes.smallMedium
        icon.color: Kirigami.Theme.textColor
        icon.source: symbol ? buttons.menu.sym(symbol) : ""
        text: tip
        PlasmaComponents.ToolTip.text: tip
        PlasmaComponents.ToolTip.visible: hovered
        PlasmaComponents.ToolTip.delay: Kirigami.Units.toolTipDelay
    }

    NotificationBell {
        menu: buttons.menu
        vertical: buttons.vertical
        visible: buttons.menu.cfg.showBell
        size: buttons.buttonSize
    }

    // account picture: switch user, or your account's settings
    PlasmaComponents.ToolButton {
        id: account
        Layout.alignment: Qt.AlignCenter
        Layout.preferredWidth: buttons.buttonSize
        Layout.preferredHeight: buttons.buttonSize
        PlasmaComponents.ToolTip.text: user.fullName || user.loginName
        PlasmaComponents.ToolTip.visible: hovered
        Accessible.name: user.fullName || user.loginName
        onClicked: buttons.vertical ? userMenu.popup(this, width, 0) : userMenu.popup(this, 0, -userMenu.implicitHeight)
        contentItem: Kirigami.Avatar {
            source: user.faceIconUrl
            name: user.fullName || user.loginName
        }
    }
    PlasmaComponents.Label {
        visible: !buttons.vertical
        Layout.fillWidth: true
        text: user.fullName || user.loginName
        elide: Text.ElideRight
    }

    SysButton {
        visible: buttons.menu.hasGameMode && buttons.menu.cfg.showGameModeButton
        tip: i18n("Switch to Game Mode")
        symbol: "input-gaming-symbolic"
        onClicked: buttons.menu.openTarget("/usr/share/applications/steamos-gamemode.desktop")
    }

    // power, with the battery beside or under it
    ColumnLayout {
        Layout.alignment: Qt.AlignCenter
        spacing: 0
        SysButton {
            tip: buttons.hasBattery ? i18n("Power — battery %1%", buttons.percent) + (buttons.timeLeft ? ", " + buttons.timeLeft : "")
                                    : i18n("Power")
            symbol: "system-shutdown-symbolic"
            onClicked: buttons.vertical ? powerMenu.popup(this, width, 0) : powerMenu.popup(this, 0, -powerMenu.implicitHeight)
        }
        PlasmaComponents.Label {
            visible: buttons.hasBattery && buttons.vertical
            Layout.alignment: Qt.AlignHCenter
            text: (buttons.charging ? "⚡" : "") + buttons.percent + "%"
            font.pixelSize: Kirigami.Units.gridUnit * 0.6
            color: buttons.percent <= 15 && !buttons.charging ? Kirigami.Theme.negativeTextColor : Kirigami.Theme.textColor
            opacity: 0.8
        }
    }
    PlasmaComponents.Label {
        visible: buttons.hasBattery && !buttons.vertical
        text: (buttons.charging ? "⚡" : "") + buttons.percent + "%" + (buttons.timeLeft ? " · " + buttons.timeLeft : "")
        font: Kirigami.Theme.smallFont
        color: buttons.percent <= 15 && !buttons.charging ? Kirigami.Theme.negativeTextColor : Kirigami.Theme.textColor
        opacity: 0.8
    }

    SysButton {
        tip: i18n("Settings")
        symbol: "configure-symbolic"
        onClicked: buttons.menu.openTarget("/usr/share/applications/systemsettings.desktop")
    }

    // switch to someone else's session, start a new one, or your account's settings
    PlasmaComponents.Menu {
        id: userMenu
        PlasmaComponents.MenuItem {
            enabled: false
            text: user.fullName || user.loginName
            icon.name: "user-identity"
        }
        Instantiator {
            model: sessions
            delegate: PlasmaComponents.MenuItem {
                required property var model
                text: i18n("Switch to %1", model.realName || model.name)
                icon.name: model.iconName || "system-switch-user"
                onTriggered: { sessions.switchUser(model.vtNumber, sessions.shouldLock); buttons.menu.close() }
            }
            onObjectAdded: (i, o) => userMenu.insertItem(1 + i, o)
            onObjectRemoved: (i, o) => userMenu.removeItem(o)
        }
        PlasmaComponents.MenuItem {
            visible: sessions.canStartNewSession
            height: visible ? implicitHeight : 0
            text: i18n("New Session…")
            icon.name: "system-switch-user"
            onTriggered: { sessions.startNewSession(sessions.shouldLock); buttons.menu.close() }
        }
        PlasmaComponents.MenuSeparator {}
        PlasmaComponents.MenuItem {
            text: i18n("Account Settings")
            icon.name: "preferences-system-users"
            onTriggered: buttons.menu.openTarget("/usr/share/applications/kcm_users.desktop")
        }
    }

    // lock, log out, restart, shut down... (what Plasma offers on this system)
    PlasmaComponents.Menu {
        id: powerMenu
        Instantiator {
            model: buttons.menu.systemModel
            delegate: PlasmaComponents.MenuItem {
                required property int index
                required property var model
                text: model.display
                icon.name: typeof model.decoration === "string" ? model.decoration : ""
                onTriggered: buttons.menu.trigger(buttons.menu.systemModel, index)
            }
            onObjectAdded: (i, o) => powerMenu.insertItem(i, o)
            onObjectRemoved: (i, o) => powerMenu.removeItem(o)
        }
        PlasmaComponents.MenuSeparator { visible: gameMode.visible }
        PlasmaComponents.MenuItem {
            id: gameMode
            // Steam Deck / SteamOS-style session switch, when installed
            visible: buttons.menu.hasGameMode
            height: visible ? implicitHeight : 0
            text: i18n("Switch to Game Mode")
            icon.name: "steam"
            onTriggered: buttons.menu.openTarget("/usr/share/applications/steamos-gamemode.desktop")
        }
    }
}
