import QtQuick
import QtQuick.Layouts
import QtCore

import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami

// Narrow column on the left: places at the top, account, power and settings at the bottom.
Rectangle {
    id: rail
    required property var menu
    implicitWidth: Kirigami.Units.iconSizes.medium + Kirigami.Units.largeSpacing * 3
    color: Qt.rgba(0, 0, 0, 0.12)
    radius: Kirigami.Units.cornerRadius

    component RailButton: PlasmaComponents.ToolButton {
        property string tip
        Layout.alignment: Qt.AlignHCenter
        Layout.preferredWidth: Kirigami.Units.iconSizes.medium + Kirigami.Units.largeSpacing
        Layout.preferredHeight: Layout.preferredWidth
        display: PlasmaComponents.AbstractButton.IconOnly
        icon.width: Kirigami.Units.iconSizes.smallMedium
        icon.height: Kirigami.Units.iconSizes.smallMedium
        icon.color: Kirigami.Theme.textColor
        // monochrome: `symbol` is a "-symbolic" icon name
        property string symbol
        icon.source: symbol ? rail.menu.sym(symbol) : ""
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
                { tip: i18n("Home"),      icon: "user-home-symbolic",            loc: StandardPaths.HomeLocation },
                { tip: i18n("Desktop"),   icon: "user-desktop-symbolic",         loc: StandardPaths.DesktopLocation },
                { tip: i18n("Documents"), icon: "folder-documents-symbolic",     loc: StandardPaths.DocumentsLocation },
                { tip: i18n("Pictures"),  icon: "folder-pictures-symbolic",      loc: StandardPaths.PicturesLocation },
                { tip: i18n("Music"),     icon: "folder-music-symbolic",         loc: StandardPaths.MusicLocation },
                { tip: i18n("Videos"),    icon: "folder-videos-symbolic",        loc: StandardPaths.MoviesLocation },
                { tip: i18n("Downloads"), icon: "folder-download-symbolic",      loc: StandardPaths.DownloadLocation },
            ]
            delegate: RailButton {
                required property var modelData
                tip: modelData.tip
                symbol: modelData.icon
                onClicked: rail.menu.openUrl(StandardPaths.writableLocation(modelData.loc))
            }
        }

        Item { Layout.fillHeight: true }

        SystemButtons {
            menu: rail.menu
            Layout.alignment: Qt.AlignHCenter
        }
    }
}
