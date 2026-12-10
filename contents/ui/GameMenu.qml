import QtQuick
import org.kde.plasma.components as PlasmaComponents

// Right-click menu for a game from any launcher.
PlasmaComponents.Menu {
    id: gameMenu
    required property var menu
    property var game: null
    readonly property bool steam: !!game && game.source === "steam"
    readonly property bool installed: !!game && game.installed
    function openFor(g, item, atItem) {
        game = g
        if (atItem) popup(item, 0, item.height / 2); else popup()
    }

    PlasmaComponents.MenuItem {
        text: gameMenu.installed ? i18n("Play") : i18n("Install")
        icon.name: gameMenu.installed ? "media-playback-start" : "download"
        onTriggered: gameMenu.menu.playGame(gameMenu.game)
    }
    PlasmaComponents.MenuSeparator {}
    PlasmaComponents.MenuItem {
        readonly property bool fav: !!gameMenu.game && gameMenu.menu.isFavoriteGame(gameMenu.game.key)
        text: fav ? i18n("Remove from Favourites") : i18n("Add to Favourites")
        icon.name: fav ? "starred-symbolic" : "non-starred-symbolic"
        onTriggered: gameMenu.menu.setFavoriteGame(gameMenu.game.key, !fav)
    }
    PlasmaComponents.MenuItem {
        // only in the menu, not in the Game Library widget
        visible: gameMenu.installed && typeof gameMenu.menu.pinGame === "function"
        height: visible ? implicitHeight : 0
        text: i18n("Pin to Menu")
        icon.name: "window-pin"
        onTriggered: gameMenu.menu.pinGame(gameMenu.game)
    }
    PlasmaComponents.MenuItem {
        visible: typeof gameMenu.menu.addWidget === "function"
        height: visible ? implicitHeight : 0
        text: i18n("Add as Widget")
        icon.name: "list-add"
        onTriggered: gameMenu.menu.addWidget({ type: "game", key: gameMenu.game.key, w: 2, h: 2 })
    }
    PlasmaComponents.MenuSeparator {}
    PlasmaComponents.MenuItem {
        visible: gameMenu.steam
        height: visible ? implicitHeight : 0
        text: i18n("Show in Steam")
        icon.name: "steam"
        onTriggered: gameMenu.menu.openUrl("steam://nav/games/details/" + gameMenu.game.appid)
    }
    PlasmaComponents.MenuItem {
        visible: gameMenu.steam && gameMenu.installed
        height: visible ? implicitHeight : 0
        text: i18n("Verify Game Files")
        icon.name: "security-high"
        onTriggered: gameMenu.menu.openUrl("steam://validate/" + gameMenu.game.appid)
    }
    PlasmaComponents.MenuItem {
        visible: gameMenu.steam && gameMenu.installed
        height: visible ? implicitHeight : 0
        text: i18n("Properties")
        icon.name: "configure"
        onTriggered: gameMenu.menu.openUrl("steam://gameproperties/" + gameMenu.game.appid)
    }
    PlasmaComponents.MenuItem {
        visible: !!gameMenu.game && !gameMenu.steam && gameMenu.game.source !== "bottles"
        height: visible ? implicitHeight : 0
        text: gameMenu.game ? i18n("Open %1", gameMenu.menu.storeNames[gameMenu.game.source] || "") : ""
        icon.name: gameMenu.game ? (gameMenu.menu.storeIcons[gameMenu.game.source] || "applications-games") : ""
        onTriggered: gameMenu.menu.openLauncher(gameMenu.game.source)
    }
}
