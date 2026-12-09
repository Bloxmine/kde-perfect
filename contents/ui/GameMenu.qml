import QtQuick
import org.kde.plasma.components as PlasmaComponents

// Right-click menu for a Steam game.
PlasmaComponents.Menu {
    id: gameMenu
    required property var menu
    property var game: null
    function openFor(g, item, atItem) {
        game = g
        if (atItem) popup(item, 0, item.height / 2); else popup()
    }
    PlasmaComponents.MenuItem {
        text: i18n("Play")
        icon.name: "media-playback-start"
        onTriggered: gameMenu.menu.playGame(gameMenu.game.appid)
    }
    PlasmaComponents.MenuItem {
        text: i18n("Show in Steam")
        icon.name: "steam"
        onTriggered: gameMenu.menu.openUrl("steam://nav/games/details/" + gameMenu.game.appid)
    }
    PlasmaComponents.MenuItem {
        text: i18n("Properties")
        icon.name: "configure"
        onTriggered: gameMenu.menu.openUrl("steam://gameproperties/" + gameMenu.game.appid)
    }
}
