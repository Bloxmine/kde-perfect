import QtQuick
import QtQuick.Layouts

import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.private.clipboard as Clipboard
import org.kde.kirigami as Kirigami

// The last things you copied (Plasma's clipboard history). Click one to copy it again.
// One entry per half row (two on a 4-wide tile).
Item {
    id: tile
    property var menu
    property int cols: 2
    property int rows: 2

    Clipboard.HistoryModel { id: history }

    readonly property int shown: rows * 2       // two entries per half row
    property string copied: ""                  // uuid just copied, for the tick

    function activate() { if (history.count > 1) copy(rowsRep.itemAt(1).uuid) }
    function copy(uuid) {
        history.moveToTop(uuid)
        copied = uuid
        copiedTimer.restart()
    }
    Timer { id: copiedTimer; interval: 1500; onTriggered: tile.copied = "" }

    PlasmaComponents.Label {
        anchors.centerIn: parent
        visible: history.count === 0
        text: i18n("Nothing copied yet")
        opacity: 0.6
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Kirigami.Units.smallSpacing
        spacing: 0

        Repeater {
            id: rowsRep
            model: history
            delegate: PlasmaComponents.ItemDelegate {
                id: entry
                required property int index
                required property var model           // its "display" would clash with the button's
                readonly property string clipText: model.display || ""
                required property var decoration
                required property var uuid
                required property size imageSize
                readonly property bool isImage: imageSize.width > 0 && imageSize.height > 0
                visible: index < tile.shown
                Layout.fillWidth: true
                Layout.fillHeight: visible
                Layout.preferredHeight: 1
                Layout.maximumHeight: visible ? Infinity : 0
                activeFocusOnTab: false
                onClicked: tile.copy(uuid)
                PlasmaComponents.ToolTip.text: clipText.length > 60 ? clipText.slice(0, 400) : ""
                PlasmaComponents.ToolTip.visible: hovered && PlasmaComponents.ToolTip.text !== ""
                PlasmaComponents.ToolTip.delay: Kirigami.Units.toolTipDelay

                contentItem: RowLayout {
                    spacing: Kirigami.Units.smallSpacing
                    Image {
                        visible: entry.isImage
                        Layout.fillHeight: true
                        Layout.preferredWidth: height * Math.min(3, entry.imageSize.width / Math.max(1, entry.imageSize.height))
                        source: entry.isImage ? entry.decoration : ""
                        sourceSize.height: Kirigami.Units.gridUnit * 2
                        fillMode: Image.PreserveAspectFit
                        cache: false
                        asynchronous: true
                    }
                    PlasmaComponents.Label {
                        Layout.fillWidth: true
                        // one line: newlines and runs of spaces become single spaces
                        text: entry.isImage ? i18n("Image %1 × %2", entry.imageSize.width, entry.imageSize.height)
                                            : entry.clipText.replace(/\s+/g, " ").trim()
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        maximumLineCount: 1
                        font.weight: entry.index === 0 ? Font.DemiBold : Font.Normal
                        opacity: entry.index === 0 ? 1 : 0.85
                    }
                    Kirigami.Icon {
                        Layout.preferredWidth: Kirigami.Units.iconSizes.small
                        Layout.preferredHeight: Kirigami.Units.iconSizes.small
                        visible: tile.copied === String(entry.uuid) || entry.hovered
                        source: tile.copied === String(entry.uuid) ? "checkmark"
                                : (tile.menu ? tile.menu.sym("edit-copy-symbolic") : "edit-copy")
                        color: Kirigami.Theme.textColor
                    }
                }
            }
        }
        Item { Layout.fillHeight: true; visible: history.count < tile.shown }
    }
}
