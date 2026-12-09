import QtQuick
import QtQuick.Layouts

import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.private.mpris as Mpris
import org.kde.kirigami as Kirigami

// Whatever is playing (any MPRIS player: Spotify, Firefox, Elisa, Steam…), with the album
// art blurred behind it. ½ tall: one row of title + buttons · 1 tall: art, title, artist, buttons
Item {
    id: tile
    property var menu
    property int cols: 2
    property int rows: 2

    Mpris.Mpris2Model { id: mpris }
    readonly property var player: mpris.currentPlayer
    readonly property bool hasPlayer: player !== null && player !== undefined
    readonly property bool playing: hasPlayer && player.playbackStatus === Mpris.PlaybackStatus.Playing
    readonly property string art: hasPlayer ? (player.artUrl || "") : ""
    readonly property bool tall: rows >= 2

    function sym(n) { return menu ? menu.sym(n) : n }
    function activate() { if (hasPlayer && player.canControl) player.PlayPause() }

    // blurred cover behind it: the art decoded tiny and stretched (no shader needed)
    Image {
        anchors.fill: parent
        source: tile.art
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        sourceSize.width: 12
        sourceSize.height: 12
        smooth: true
        opacity: status === Image.Ready ? 0.55 : 0
        Behavior on opacity { NumberAnimation { duration: Kirigami.Units.longDuration } }
    }
    Rectangle {
        anchors.fill: parent
        visible: tile.art !== ""
        color: Qt.rgba(0, 0, 0, 0.25)
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: Kirigami.Units.smallSpacing * 2
        spacing: Kirigami.Units.largeSpacing
        visible: tile.hasPlayer

        Image {
            id: cover
            Layout.preferredWidth: tile.tall ? parent.height : parent.height
            Layout.preferredHeight: Layout.preferredWidth
            Layout.alignment: Qt.AlignVCenter
            visible: tile.cols > 1 && (tile.tall || tile.cols > 2)
            source: tile.art
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            sourceSize.width: 256
            Kirigami.Icon {
                anchors.fill: parent
                anchors.margins: parent.width / 5
                visible: cover.status !== Image.Ready
                source: tile.player ? (tile.player.iconName || "media-default-album") : "media-default-album"
            }
            RaiseHandler {}
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0

            Item { Layout.fillHeight: true; visible: tile.tall }
            PlasmaComponents.Label {
                Layout.fillWidth: true
                text: tile.hasPlayer ? (tile.player.track || tile.player.identity || "") : ""
                font.weight: Font.DemiBold
                elide: Text.ElideRight
                maximumLineCount: tile.tall ? 2 : 1
                wrapMode: tile.tall ? Text.Wrap : Text.NoWrap
                RaiseHandler {}
            }
            PlasmaComponents.Label {
                Layout.fillWidth: true
                visible: text.length > 0 && (tile.tall || tile.cols > 2)
                text: tile.hasPlayer ? (tile.player.artist || "") : ""
                elide: Text.ElideRight
                opacity: 0.75
                font: Kirigami.Theme.smallFont
            }
            Item { Layout.fillHeight: true; visible: tile.tall }

            RowLayout {
                spacing: 0
                Layout.alignment: tile.tall ? Qt.AlignLeft : Qt.AlignLeft
                visible: tile.tall
                PlasmaComponents.ToolButton {
                    icon.source: tile.sym("media-skip-backward-symbolic")
                    icon.color: Kirigami.Theme.textColor
                    enabled: tile.hasPlayer && tile.player.canGoPrevious
                    onClicked: tile.player.Previous()
                    Accessible.name: i18n("Previous track")
                }
                PlasmaComponents.ToolButton {
                    icon.source: tile.sym(tile.playing ? "media-playback-pause-symbolic" : "media-playback-start-symbolic")
                    icon.color: Kirigami.Theme.textColor
                    enabled: tile.hasPlayer && (tile.playing ? tile.player.canPause : tile.player.canPlay)
                    onClicked: tile.player.PlayPause()
                    Accessible.name: tile.playing ? i18n("Pause") : i18n("Play")
                }
                PlasmaComponents.ToolButton {
                    icon.source: tile.sym("media-skip-forward-symbolic")
                    icon.color: Kirigami.Theme.textColor
                    enabled: tile.hasPlayer && tile.player.canGoNext
                    onClicked: tile.player.Next()
                    Accessible.name: i18n("Next track")
                }
            }
        }

        // ½-tall: buttons on the right
        PlasmaComponents.ToolButton {
            visible: !tile.tall
            icon.source: tile.sym(tile.playing ? "media-playback-pause-symbolic" : "media-playback-start-symbolic")
                    icon.color: Kirigami.Theme.textColor
            enabled: tile.hasPlayer && (tile.playing ? tile.player.canPause : tile.player.canPlay)
            onClicked: tile.player.PlayPause()
            Accessible.name: tile.playing ? i18n("Pause") : i18n("Play")
        }
        PlasmaComponents.ToolButton {
            visible: !tile.tall && tile.cols > 1
            icon.source: tile.sym("media-skip-forward-symbolic")
                    icon.color: Kirigami.Theme.textColor
            enabled: tile.hasPlayer && tile.player.canGoNext
            onClicked: tile.player.Next()
            Accessible.name: i18n("Next track")
        }
    }

    // click the art or title: bring the player's window up
    component RaiseHandler: TapHandler {
        enabled: tile.hasPlayer && tile.player.canRaise
        onTapped: { tile.player.Raise(); if (tile.menu) tile.menu.close() }
    }

    ColumnLayout {
        anchors.centerIn: parent
        visible: !tile.hasPlayer
        spacing: Kirigami.Units.smallSpacing
        Kirigami.Icon {
            Layout.alignment: Qt.AlignHCenter
            source: "media-playback-stopped"
            implicitWidth: Kirigami.Units.iconSizes.medium
            implicitHeight: implicitWidth
            opacity: 0.6
            visible: tile.tall
        }
        PlasmaComponents.Label {
            Layout.alignment: Qt.AlignHCenter
            text: i18n("Nothing playing")
            opacity: 0.6
            font: Kirigami.Theme.smallFont
        }
    }
}
