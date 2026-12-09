import QtQuick
import QtQuick.Layouts

import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami

// Steam games downloading or waiting for an update, with progress.
// One game per half row.
Item {
    id: tile
    property var menu
    property int cols: 2
    property int rows: 2

    property var queue: []     // games with update or downloading, downloading first
    property bool loaded: false
    readonly property bool live: !menu || menu.expanded || !menu.inPanel

    Timer {
        // Steam writes progress to the game's manifest every few seconds
        interval: tile.queue.some(g => g.downloading) ? 3000 : 15000
        repeat: true
        triggeredOnStart: true
        running: tile.live
        onTriggered: tile.refresh()
    }
    function refresh() {
        if (!menu) return
        menu.run(["games"], out => {
            let list = []
            try { list = JSON.parse(out.trim()) } catch (e) { return }
            queue = list.filter(g => g.source === "steam" && (g.update || g.downloading))
                        .sort((a, b) => (b.downloading - a.downloading) || a.name.localeCompare(b.name))
            loaded = true
        })
    }
    function activate() { menu.openUrl("steam://open/downloads") }

    PlasmaComponents.Label {
        anchors.fill: parent
        anchors.margins: Kirigami.Units.smallSpacing * 2
        visible: tile.loaded && tile.queue.length === 0
        text: i18n("No downloads")
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        wrapMode: Text.Wrap
        opacity: 0.6
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Kirigami.Units.smallSpacing * 2
        spacing: Kirigami.Units.smallSpacing

        Repeater {
            model: tile.queue.slice(0, tile.rows)
            delegate: RowLayout {
                id: game
                required property var modelData
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredHeight: 1
                spacing: Kirigami.Units.smallSpacing

                Image {
                    Layout.fillHeight: true
                    Layout.maximumHeight: Kirigami.Units.gridUnit * 2.5
                    Layout.preferredWidth: height * 2 / 3
                    source: game.modelData.cover ? (game.modelData.cover.indexOf("/") === 0 ? "file://" + game.modelData.cover : game.modelData.cover) : ""
                    sourceSize.height: Kirigami.Units.gridUnit * 3
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    RowLayout {
                        Layout.fillWidth: true
                        PlasmaComponents.Label {
                            Layout.fillWidth: true
                            text: game.modelData.name
                            elide: Text.ElideRight
                            font.weight: Font.DemiBold
                        }
                        PlasmaComponents.Label {
                            visible: tile.cols > 1
                            text: game.modelData.progress >= 0 ? Math.round(game.modelData.progress * 100) + "%"
                                  : game.modelData.downloading ? i18n("Downloading") : i18n("Update waiting")
                            font: Kirigami.Theme.smallFont
                            opacity: 0.75
                        }
                    }
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 4
                        radius: 2
                        color: Qt.alpha(Kirigami.Theme.textColor, 0.15)
                        Rectangle {
                            width: parent.width * Math.max(0, game.modelData.progress)
                            height: parent.height
                            radius: 2
                            color: game.modelData.downloading ? Kirigami.Theme.highlightColor : Kirigami.Theme.neutralTextColor
                            Behavior on width { NumberAnimation { duration: Kirigami.Units.longDuration } }
                        }
                    }
                }
                TapHandler { onTapped: tile.activate() }
            }
        }
        Item { Layout.fillHeight: true; visible: tile.queue.length < tile.rows }
    }
}
