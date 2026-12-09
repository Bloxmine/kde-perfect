import QtQuick
import QtQuick.Layouts

import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami

// A tile in Pinned: an app (big icon over its name), or a folder (up to four of its apps'
// icons in a rounded square). The grid draws the highlight.
PlasmaComponents.ItemDelegate {
    id: tile
    property string label
    property var iconSource
    property string tip
    property var folderIcons: null      // icons of the apps in a folder; null for an app
    property bool dropInto: false       // something is being dragged onto it to make or fill a folder
    signal menuRequested()

    readonly property bool isFolder: folderIcons !== null
    hoverEnabled: true
    background: null
    padding: Kirigami.Units.smallSpacing
    Accessible.name: isFolder ? i18n("Folder %1", label) : label
    PlasmaComponents.ToolTip.text: tip || label
    PlasmaComponents.ToolTip.visible: hovered && (labelItem.truncated || (tip !== "" && tip !== label))
    PlasmaComponents.ToolTip.delay: Kirigami.Units.toolTipDelay * 2
    onPressAndHold: menuRequested()

    TapHandler {
        acceptedButtons: Qt.RightButton
        onTapped: tile.menuRequested()
    }

    contentItem: ColumnLayout {
        spacing: Kirigami.Units.smallSpacing
        Item {
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: Kirigami.Units.iconSizes.large
            Layout.preferredHeight: Kirigami.Units.iconSizes.large

            // "drop to make a folder"
            Rectangle {
                anchors.fill: parent
                anchors.margins: -Kirigami.Units.smallSpacing
                radius: Kirigami.Units.cornerRadius * 2
                color: Qt.alpha(Kirigami.Theme.highlightColor, 0.25)
                border.width: 2
                border.color: Kirigami.Theme.highlightColor
                visible: tile.dropInto
            }
            Kirigami.Icon {
                anchors.fill: parent
                visible: !tile.isFolder
                source: tile.iconSource
                animated: false
            }
            Rectangle {
                anchors.fill: parent
                visible: tile.isFolder
                radius: Kirigami.Units.cornerRadius * 2
                color: Qt.alpha(Kirigami.Theme.textColor, 0.12)
                border.width: 1
                border.color: Qt.alpha(Kirigami.Theme.textColor, 0.15)
                Grid {
                    anchors.centerIn: parent
                    columns: 2
                    spacing: Math.round(parent.width * 0.06)
                    Repeater {
                        model: tile.isFolder ? tile.folderIcons.slice(0, 4) : []
                        delegate: Kirigami.Icon {
                            required property var modelData
                            width: Math.round(tile.contentItem.width > 0 ? Kirigami.Units.iconSizes.large * 0.38 : 0)
                            height: width
                            source: modelData
                            animated: false
                        }
                    }
                }
            }
        }
        PlasmaComponents.Label {
            id: labelItem
            Layout.fillWidth: true
            Layout.fillHeight: true
            text: tile.label
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignTop
            wrapMode: Text.Wrap
            maximumLineCount: 2
            elide: Text.ElideRight
            font: Kirigami.Theme.smallFont
        }
    }
}
