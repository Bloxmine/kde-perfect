import QtQuick
import QtQuick.Layouts

import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami
import org.kde.coreaddons as KCoreAddons

// Account, power and settings: at the bottom of the rail, or in a row at the bottom of the
// compact menu.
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

    // account picture → Users settings
    PlasmaComponents.ToolButton {
        Layout.alignment: Qt.AlignCenter
        Layout.preferredWidth: buttons.buttonSize
        Layout.preferredHeight: buttons.buttonSize
        PlasmaComponents.ToolTip.text: user.fullName || user.loginName
        PlasmaComponents.ToolTip.visible: hovered
        Accessible.name: user.fullName || user.loginName
        onClicked: buttons.menu.openTarget("/usr/share/applications/kcm_users.desktop")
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
        tip: i18n("Power")
        symbol: "system-shutdown-symbolic"
        onClicked: buttons.vertical ? powerMenu.popup(this, width, 0) : powerMenu.popup(this, 0, -powerMenu.implicitHeight)
    }
    SysButton {
        tip: i18n("Settings")
        symbol: "configure-symbolic"
        onClicked: buttons.menu.openTarget("/usr/share/applications/systemsettings.desktop")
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
