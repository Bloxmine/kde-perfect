import QtQuick
import QtQuick.Layouts

import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami
import org.kde.kirigami.primitives as KirigamiPrimitives

// One game as a widget: the one you chose (right-click a game → Add as Widget), or, as
// "Continue playing", whatever you played last. Art behind, time played lately, Play.
Item {
    id: tile
    property var menu
    property int cols: 2
    property int rows: 2
    property var spec: ({})

    readonly property bool latest: !spec.key
    readonly property var game: menu ? (latest ? (menu.games.length > 0 ? menu.games[0] : null) : menu.gameByKey(spec.key)) : null
    property var info: null
    onGameChanged: refresh()
    Connections {
        target: tile.menu
        function onExpandedChanged() { if (tile.menu.expanded) tile.refresh() }
    }
    function refresh() {
        info = null
        if (!game || game.source !== "steam") return
        const key = game.key
        menu.steamDetails(game.appid, d => { if (tile.game && tile.game.key === key) tile.info = d })
    }
    function activate() { if (game) menu.playGame(game) }

    function hours(min) {
        min = Number(min || 0)
        if (min < 60) return i18np("%1 minute", "%1 minutes", Math.round(min))
        const h = min / 60
        return i18np("%1 hour", "%1 hours", h < 10 ? Math.round(h * 10) / 10 : Math.round(h))
    }
    readonly property string recent: info && Number(info.playtime2wks) > 0 ? i18n("%1 in the past two weeks", hours(info.playtime2wks))
                                   : game && game.playtime > 0 ? i18n("%1 played", hours(game.playtime)) : ""

    // art, corners rounded
    Item {
        id: art
        anchors.fill: parent
        visible: false
        layer.enabled: true
        // the software renderer stores layers the other way up than the GPU renderers
        layer.textureMirroring: GraphicsInfo.api === GraphicsInfo.Software ? ShaderEffectSource.NoMirroring : ShaderEffectSource.MirrorVertically
        Rectangle { anchors.fill: parent; color: "#16181d" }
        Image {
            anchors.fill: parent
            source: tile.game ? (tile.game.hero || tile.game.cover) : ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            sourceSize.width: tile.width * 2
        }
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Qt.rgba(0, 0, 0, 0.75) }
                GradientStop { position: 0.8; color: Qt.rgba(0, 0, 0, 0.15) }
            }
        }
    }
    KirigamiPrimitives.ShadowedTexture {
        anchors.fill: parent
        source: art
        radius: Kirigami.Units.cornerRadius * 2
        color: "transparent"
    }

    PlasmaComponents.Label {
        anchors.centerIn: parent
        width: parent.width - Kirigami.Units.largeSpacing * 2
        visible: !tile.game
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        opacity: 0.7
        text: tile.latest ? i18n("Games you play will show up here.") : i18n("This game is no longer installed.")
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Kirigami.Units.largeSpacing
        visible: !!tile.game
        spacing: 0
        Kirigami.Theme.colorSet: Kirigami.Theme.Complementary
        Kirigami.Theme.inherit: false

        PlasmaComponents.Label {
            visible: tile.latest && tile.rows > 1
            text: i18n("Continue playing")
            font: Kirigami.Theme.smallFont
            opacity: 0.8
        }
        Item { Layout.fillHeight: true; visible: tile.rows > 1 }
        Image {
            id: logo
            Layout.preferredHeight: tile.rows > 1 ? Kirigami.Units.gridUnit * 2.4 : Kirigami.Units.gridUnit * 1.4
            Layout.maximumWidth: tile.width * 0.6
            Layout.fillWidth: true
            source: tile.game ? tile.game.logo : ""
            fillMode: Image.PreserveAspectFit
            horizontalAlignment: Image.AlignLeft
            asynchronous: true
            sourceSize.height: height * 2
            visible: status === Image.Ready
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: Kirigami.Units.smallSpacing
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                PlasmaComponents.Label {
                    Layout.fillWidth: true
                    visible: !logo.visible
                    text: tile.game ? tile.game.name : ""
                    font.weight: Font.Bold
                    elide: Text.ElideRight
                }
                PlasmaComponents.Label {
                    Layout.fillWidth: true
                    visible: text.length > 0 && (tile.rows > 1 || !logo.visible)
                    text: tile.recent
                    font: Kirigami.Theme.smallFont
                    elide: Text.ElideRight
                    opacity: 0.85
                }
            }
            PlasmaComponents.Button {
                text: tile.game && !tile.game.installed ? i18n("Install") : i18n("Play")
                icon.name: tile.game && !tile.game.installed ? "download" : "media-playback-start"
                highlighted: true
                display: tile.cols >= 2 ? PlasmaComponents.AbstractButton.TextBesideIcon : PlasmaComponents.AbstractButton.IconOnly
                onClicked: tile.activate()
            }
        }
    }

    TapHandler {
        onDoubleTapped: tile.activate()
    }
}
