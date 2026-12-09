import QtQuick
import QtQuick.Layouts
import QtCore

import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5Support
import org.kde.plasma.private.kicker as Kicker
import org.kde.kirigami as Kirigami

// Perfect Menu: the panel button plus shared state. The popup itself is MenuView.qml;
// every part of it gets this item as `menu`.
PlasmoidItem {
    id: root

    readonly property var cfg: Plasmoid.configuration

    Plasmoid.icon: cfg.icon || "start-here-kde-symbolic"
    toolTipMainText: i18n("Perfect Menu")
    toolTipSubText: i18n("Apps, games, files and widgets")

    // Enter in the search field: the results pane opens its first result
    signal activateFirstResult()

    property string searchText: ""
    readonly property bool searching: searchText.length > 0
    onExpandedChanged: {
        if (root.expanded) loadGames()      // things that can change while the menu is closed
        else searchText = ""
    }

    // ---- paths & helper ------------------------------------------------------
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

    // ---- actions -------------------------------------------------------------
    function close() { expanded = false }
    function configureWidgets() { close(); Plasmoid.internalAction("configure").trigger() }
    function openUrl(u) { Qt.openUrlExternally(u); close() }
    function openTarget(t) { run(["open", t]); close() }
    // trigger row `row` of a Kicker model (app, search result, recent file, power action)
    function trigger(model, row, actionId, actionArgument) {
        const closes = model.trigger(row, actionId || "", actionArgument === undefined ? null : actionArgument)
        if (closes !== false) close()
    }

    // ---- shared models -------------------------------------------------------
    // Same models Kickoff uses. Favourites are shared between launchers; only their order
    // is kept per launcher, so "Pinned" starts out as your Kickoff favourites.
    readonly property var rootModel: Kicker.RootModel {
        autoPopulate: false
        appletInterface: root
        flat: true
        sorted: true
        showSeparators: false
        showTopLevelItems: true
        showAllApps: true
        showAllAppsCategorized: false
        showRecentApps: false
        showRecentDocs: false
        showPowerSession: false
        showFavoritesPlaceholder: false
        Component.onCompleted: {
            favoritesModel.initForClient("io.github.bloxmine.perfectmenu.favorites.instance-" + Plasmoid.id)
            refresh()
        }
    }
    readonly property var allAppsModel: rootModel.count > 0 ? rootModel.modelForRow(0) : null
    readonly property var favoritesModel: rootModel.favoritesModel

    readonly property var runnerModel: Kicker.RunnerModel {
        appletInterface: root
        favoritesModel: root.favoritesModel
        mergeResults: true                  // one list, grouped by the "group" role
        runners: Array.from(root.cfg.searchRunners || [])
        query: root.searchText
    }

    readonly property var systemModel: Kicker.SystemModel {
        favoritesModel: root.favoritesModel
    }

    readonly property var recentDocsModel: Kicker.RecentUsageModel {
        shownItems: Kicker.RecentUsageModel.OnlyDocs
        ordering: Kicker.RecentUsageModel.Recent
    }

    // Steam Deck / SteamOS-style "Return to Gaming Mode" session switch
    property bool hasGameMode: false
    Component.onCompleted: {
        run(["exists", "/usr/share/applications/steamos-gamemode.desktop"], out => hasGameMode = out.trim() === "1")
        loadGames()
        if (cfg.debugSearch) searchText = cfg.debugSearch
    }

    // ---- Steam games ---------------------------------------------------------
    property var games: []          // [{appid, name, lastPlayed, cover, hero, logo}], most recently played first
    function loadGames() {
        run(["steamgames"], out => {
            const list = []
            for (const line of out.split("\n")) {
                const f = line.split("\t")
                if (f.length < 4 || !f[0]) continue
                const url = p => p ? "file://" + p : ""
                list.push({ appid: f[0], name: f[1], lastPlayed: Number(f[2]) || 0,
                            cover: url(f[3]), hero: url(f[4] || ""), logo: url(f[5] || "") })
            }
            list.sort((a, b) => (b.lastPlayed - a.lastPlayed) || a.name.localeCompare(b.name))
            games = list
        })
    }
    function playGame(appid) { openUrl("steam://rungameid/" + appid) }

    // everything Steam keeps locally about one game (see perfect.sh steamdetails)
    function steamDetails(appid, cb) {
        run(["steamdetails", String(appid)], out => {
            const d = { shots: [], store: {} }
            const url = p => p ? "file://" + p : ""
            for (const line of out.split("\n")) {
                const tab = line.indexOf("\t")
                if (tab < 0) continue
                const k = line.slice(0, tab), v = line.slice(tab + 1)
                if (k === "shot") d.shots.push(url(v))
                else if (k === "json") {
                    try { for (const [key, val] of JSON.parse(v)) d.store[key] = val && val.data } catch (e) {}
                } else if (["cover", "header", "hero", "logo"].indexOf(k) >= 0) d[k] = url(v)
                else d[k] = v
            }
            cb(d)
        })
    }


    // ---- popup ---------------------------------------------------------------
    // a button in a panel; the menu itself when placed on the desktop
    readonly property bool inPanel: Plasmoid.formFactor === PlasmaCore.Types.Horizontal || Plasmoid.formFactor === PlasmaCore.Types.Vertical
    preferredRepresentation: inPanel ? compactRepresentation : fullRepresentation
    fullRepresentation: MenuView { menu: root }
}
