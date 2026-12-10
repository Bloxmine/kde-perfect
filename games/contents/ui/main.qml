import QtQuick
import QtQuick.Layouts

import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami

// Game Library: Perfect Menu's game sections as a widget of their own. On the desktop it shows
// the games; in a panel it is a button that folds them out. The sections themselves
// (GameLibrarySection, GamesSection…) are the menu's, copied in by install.sh, and talk to this
// item as `menu`: it offers what they need of the menu.
PlasmoidItem {
    id: root

    readonly property var cfg: Plasmoid.configuration

    Plasmoid.icon: cfg.icon || "input-gaming"
    toolTipMainText: i18n("Game Library")
    toolTipSubText: games.length ? i18np("%1 game installed", "%1 games installed", games.length) : ""

    readonly property bool inPanel: Plasmoid.formFactor === PlasmaCore.Types.Horizontal || Plasmoid.formFactor === PlasmaCore.Types.Vertical
    // too small on the desktop: an icon that folds out, as in a panel
    switchWidth: Kirigami.Units.gridUnit * 14
    switchHeight: Kirigami.Units.gridUnit * 10
    fullRepresentation: LibraryView { menu: root }

    // whether the games are on screen: the sections reset and fade in by it
    readonly property bool menuOpen: expanded || !inPanel
    onExpandedChanged: if (root.expanded) loadGames()      // installs and play times change meanwhile
    Timer {
        interval: 5 * 60 * 1000
        running: !root.inPanel
        repeat: true
        onTriggered: root.loadGames()
    }
    Component.onCompleted: {
        loadGames()
        symIcons.load()
    }

    // ---- looks (as in the menu) -----------------------------------------------
    readonly property bool animate: cfg.animations && Kirigami.Units.longDuration > 1
    readonly property bool customAccent: cfg.accentColor === 1
    readonly property color accent: "#ffffff"
    readonly property color textColor: cfg.textColor === 1 ? "#ffffff" : Kirigami.Theme.textColor

    // ---- helper ------------------------------------------------------------------
    readonly property string helper: urlToPath(Qt.resolvedUrl("../code/perfect.sh"))
    function urlToPath(u) {
        const s = String(u).replace(/^file:\/\//, "")
        try { return decodeURIComponent(s) } catch (e) { return s }
    }
    function q(s) { return "'" + String(s).replace(/'/g, "'\\''") + "'" }
    function helperCmd(args) { return "bash " + q(helper) + " " + args.map(q).join(" ") }
    P5Support.DataSource {
        id: exec
        engine: "executable"
        connectedSources: []
        property var callbacks: ({})
        property int counter: 0
        function run(cmd, cb) {
            const source = cmd + " # " + (++counter)
            callbacks[source] = cb
            connectSource(source)
        }
        onNewData: (source, data) => {
            const cb = callbacks[source]
            delete callbacks[source]
            disconnectSource(source)
            if (typeof cb === "function") cb(data["stdout"] || "")
        }
    }
    function run(args, cb) { exec.run(helperCmd(args), cb) }

    // a game, a store page, a folder: open it, and fold the popup away
    function openUrl(u) {
        Qt.openUrlExternally(u)
        if (inPanel) expanded = false
    }

    // ---- icons and games, shared with the menu --------------------------------------
    SymIcons { id: symIcons; host: root; color: root.textColor }
    function sym(name) { return symIcons.sym(name) }

    GameData { id: gameData; host: root }
    readonly property alias allGames: gameData.allGames
    readonly property alias games: gameData.games
    function loadGames() { gameData.load() }
    function playGame(g) { gameData.play(g) }
    function openLauncher(source) { gameData.openLauncher(source) }
    function gameByKey(key) { return gameData.byKey(key) }
    readonly property alias storeNames: gameData.storeNames
    readonly property alias storeIcons: gameData.storeIcons
    function isFavoriteGame(key) { return gameData.isFavorite(key) }
    function setFavoriteGame(key, on) { gameData.setFavorite(key, on) }
    function steamDetails(appid, cb) { gameData.steamDetails(appid, cb) }
}
