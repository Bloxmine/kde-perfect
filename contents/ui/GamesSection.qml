import QtQuick
import QtQuick.Layouts

import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.extras as PlasmaExtras
import org.kde.kirigami as Kirigami

// Installed Steam games, most recently played first, as library covers.
Section {
    id: section
    key: "games"
    title: i18n("Games")
    readonly property var games: menu.games
    readonly property int columns: Math.max(1, menu.cfg.gamesShown)
    readonly property int shown: expandedMore ? games.length : Math.min(games.length, menu.cfg.gamesShown)
    showMore: games.length > menu.cfg.gamesShown

    headerExtras: [
        PlasmaComponents.ToolButton {
            icon.name: "steam"
            text: i18n("Open Steam")
            display: PlasmaComponents.AbstractButton.IconOnly
            PlasmaComponents.ToolTip.text: text
            PlasmaComponents.ToolTip.visible: hovered
            onClicked: section.menu.openUrl("steam://open/games")
        }
    ]

    PlasmaComponents.Label {
        visible: section.games.length === 0
        width: parent.width
        wrapMode: Text.Wrap
        opacity: 0.7
        text: i18n("No Steam games found.")
    }

    GridView {
        id: grid
        visible: section.games.length > 0
        width: parent.width
        height: Math.ceil(section.shown / section.columns) * cellHeight
        model: section.games.slice(0, section.shown)
        interactive: false
        cellWidth: Math.floor(width / section.columns)
        cellHeight: Math.round((cellWidth - Kirigami.Units.smallSpacing * 2) * 1.5) + Kirigami.Units.smallSpacing * 2
        currentIndex: -1
        keyNavigationEnabled: true
        activeFocusOnTab: true
        highlightMoveDuration: 0
        onActiveFocusChanged: if (activeFocus && currentIndex < 0) currentIndex = 0
        Keys.onReturnPressed: if (currentItem) section.menu.playGame(currentItem.modelData)
        Keys.onEnterPressed: if (currentItem) section.menu.playGame(currentItem.modelData)
        Keys.onMenuPressed: if (currentItem) gameMenu.openFor(currentItem.modelData, currentItem, true)

        delegate: PlasmaComponents.ItemDelegate {
            id: game
            required property var modelData
            required property int index
            width: grid.cellWidth
            height: grid.cellHeight
            padding: Kirigami.Units.smallSpacing
            hoverEnabled: true
            highlighted: GridView.isCurrentItem && grid.activeFocus
            Accessible.name: modelData.name
            PlasmaComponents.ToolTip.text: modelData.name
            PlasmaComponents.ToolTip.visible: hovered
            onClicked: section.menu.playGame(modelData)
            onPressAndHold: gameMenu.openFor(modelData, game, true)
            TapHandler {
                acceptedButtons: Qt.RightButton
                onTapped: gameMenu.openFor(game.modelData, game, false)
            }
            Appear { menu: section.menu; target: game; index: game.index }
            Ripple { menu: section.menu; anchors.margins: game.padding }

            contentItem: Item {
                Rectangle {
                    anchors.fill: parent
                    radius: Kirigami.Units.cornerRadius
                    color: Qt.alpha(Kirigami.Theme.textColor, 0.08)
                    visible: cover.status !== Image.Ready
                    PlasmaComponents.Label {
                        anchors.fill: parent
                        anchors.margins: Kirigami.Units.smallSpacing
                        text: game.modelData.name
                        wrapMode: Text.Wrap
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        elide: Text.ElideRight
                        font: Kirigami.Theme.smallFont
                    }
                }
                Image {
                    id: cover
                    anchors.fill: parent
                    source: game.modelData.cover
                    fillMode: Image.PreserveAspectCrop   // header images are wide: crop to portrait
                    asynchronous: true
                    sourceSize.width: 300
                    smooth: true
                    scale: game.hovered ? 1.04 : 1
                    Behavior on scale { NumberAnimation { duration: Kirigami.Units.shortDuration } }
                }
            }
        }
    }

    GameMenu { id: gameMenu; menu: section.menu }
}
