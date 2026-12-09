import QtQuick
import QtQuick.Layouts
import QtCore

import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami
import org.kde.coreaddons as KCoreAddons

// Narrow column on the left: places at the top, account, power and settings at the bottom.
Rectangle {
    id: rail
    required property var menu
    implicitWidth: Kirigami.Units.iconSizes.medium + Kirigami.Units.largeSpacing * 3
    color: Qt.rgba(0, 0, 0, 0.12)
    radius: Kirigami.Units.cornerRadius

    KCoreAddons.KUser { id: user }

    component RailButton: PlasmaComponents.ToolButton {
        property string tip
        Layout.alignment: Qt.AlignHCenter
        Layout.preferredWidth: Kirigami.Units.iconSizes.medium + Kirigami.Units.largeSpacing
        Layout.preferredHeight: Layout.preferredWidth
        display: PlasmaComponents.AbstractButton.IconOnly
        icon.width: Kirigami.Units.iconSizes.smallMedium
        icon.height: Kirigami.Units.iconSizes.smallMedium
        text: tip
        PlasmaComponents.ToolTip.text: tip
        PlasmaComponents.ToolTip.visible: hovered
        PlasmaComponents.ToolTip.delay: Kirigami.Units.toolTipDelay
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.topMargin: Kirigami.Units.largeSpacing
        anchors.bottomMargin: Kirigami.Units.largeSpacing
        spacing: Kirigami.Units.smallSpacing

        Repeater {
            model: [
                { tip: i18n("Home"),      icon: "user-home",            loc: StandardPaths.HomeLocation },
                { tip: i18n("Desktop"),   icon: "user-desktop",         loc: StandardPaths.DesktopLocation },
                { tip: i18n("Documents"), icon: "folder-documents",     loc: StandardPaths.DocumentsLocation },
                { tip: i18n("Pictures"),  icon: "folder-pictures",      loc: StandardPaths.PicturesLocation },
                { tip: i18n("Music"),     icon: "folder-music",         loc: StandardPaths.MusicLocation },
                { tip: i18n("Videos"),    icon: "folder-videos",        loc: StandardPaths.MoviesLocation },
                { tip: i18n("Downloads"), icon: "folder-download",      loc: StandardPaths.DownloadLocation },
            ]
            delegate: RailButton {
                required property var modelData
                tip: modelData.tip
                icon.name: modelData.icon
                onClicked: rail.menu.openUrl(StandardPaths.writableLocation(modelData.loc))
            }
        }

        Item { Layout.fillHeight: true }

        // account picture → Users settings
        PlasmaComponents.ToolButton {
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: Kirigami.Units.iconSizes.medium + Kirigami.Units.largeSpacing
            Layout.preferredHeight: Layout.preferredWidth
            PlasmaComponents.ToolTip.text: user.fullName || user.loginName
            PlasmaComponents.ToolTip.visible: hovered
            onClicked: rail.menu.openTarget("/usr/share/applications/kcm_users.desktop")
            contentItem: Kirigami.Avatar {
                source: user.faceIconUrl
                name: user.fullName || user.loginName
            }
        }

        RailButton {
            tip: i18n("Power")
            icon.name: "system-shutdown"
            onClicked: powerMenu.popup(this, width, 0)
        }
        RailButton {
            tip: i18n("Settings")
            icon.name: "configure"
            onClicked: rail.menu.openTarget("/usr/share/applications/systemsettings.desktop")
        }
    }

    // lock, log out, restart, shut down... (what Plasma offers on this system)
    PlasmaComponents.Menu {
        id: powerMenu
        Instantiator {
            model: rail.menu.systemModel
            delegate: PlasmaComponents.MenuItem {
                required property int index
                required property var model
                text: model.display
                icon.name: typeof model.decoration === "string" ? model.decoration : ""
                onTriggered: rail.menu.trigger(rail.menu.systemModel, index)
            }
            onObjectAdded: (i, o) => powerMenu.insertItem(i, o)
            onObjectRemoved: (i, o) => powerMenu.removeItem(o)
        }
        PlasmaComponents.MenuSeparator { visible: gameMode.visible }
        PlasmaComponents.MenuItem {
            id: gameMode
            // Steam Deck / SteamOS-style session switch, when installed
            visible: rail.menu.hasGameMode
            height: visible ? implicitHeight : 0
            text: i18n("Switch to Game Mode")
            icon.name: "steam"
            onTriggered: rail.menu.openTarget("/usr/share/applications/steamos-gamemode.desktop")
        }
    }
}
