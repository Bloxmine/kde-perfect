import QtQuick
import QtQuick.Layouts
import QtCore

import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5Support
import org.kde.plasma.private.kicker as Kicker
import org.kde.notification as KNotification
import org.kde.kirigami as Kirigami
import org.kde.draganddrop as DnD

// Perfect Menu: the panel button plus shared state. The popup itself is MenuView.qml;
// every part of it gets this item as `menu`.
// A containment, not a plain applet, so that real Plasma widgets can live in the widget grid
// (see PlasmaTile). A containment always shows its full representation inline, so in a panel
// that is the button, and the menu has its own popup (like the system tray does).
ContainmentItem {
    id: root

    readonly property var cfg: Plasmoid.configuration

    Plasmoid.icon: cfg.icon || "start-here-kde-symbolic"
    toolTipMainText: i18n("Perfect Menu")
    toolTipSubText: i18n("Apps, games, files and widgets")

    // Enter in the search field: the results pane opens its first result
    signal activateFirstResult()

    property string searchText: ""
    readonly property bool searching: searchText.length > 0
    // Open or not. Not Plasma's `expanded`: a containment counts as expanded all the time (it
    // shows its full view), and a popup tied to that opened on its own at every start.
    property bool menuOpen: false
    Connections {
        target: Plasmoid
        // Meta / the launcher shortcut (Plasma toggles `expanded` too; nothing uses it)
        function onActivated() { root.menuOpen = !root.menuOpen }
    }
    onMenuOpenChanged: {
        if (root.menuOpen) {
            loadGames()      // things that can change while the menu is closed
            loadWallpaper()
            choosePage()
        } else {
            searchText = ""
            keyboardOpen = false
        }
    }

    // ---- pages and looks -------------------------------------------------------
    // the page shown on the right: 0 = Home, 1 = Games (see RightPane)
    property int currentPage: cfg.startPage === 2 ? 1 : cfg.startPage === 1 ? 0 : cfg.lastPage
    function choosePage() {
        if (pendingPage >= 0) { currentPage = pendingPage; pendingPage = -1; return }
        if (cfg.startPage === 1) currentPage = 0
        else if (cfg.startPage === 2) currentPage = 1
        else if (cfg.startPage === 3) run(["gamepads"], out => currentPage = Number(out.trim()) > 0 ? 1 : 0)
        // opened by the Game Library shortcut (perfect.sh opengames)
        run(["takegamesflag"], out => { if (out.trim() === "1") currentPage = 1 })
    }
    // open the menu on a page (long-press or middle-click on the panel button: Games)
    property int pendingPage: -1
    function openOnPage(p) {
        if (menuOpen) { currentPage = p; return }
        pendingPage = p
        menuOpen = true
    }

    // ---- game controller and on-screen keyboard --------------------------------
    // While the menu is open, a helper waits for one controller action at a time (see
    // gamepad.py); MenuView turns them into key presses.
    signal gamepadAction(string action)
    property bool keyboardOpen: false
    property bool systemKeyboard: false      // KWin shows its own on-screen keyboard on touch
    readonly property bool padActive: menuOpen && cfg.gamepad
    onPadActiveChanged: if (padActive) padRead("")
    property bool padReading: false
    property int padStreak: 0                // the same direction repeated: faster repeats
    function padRead(held) {
        if (padReading || !padActive) return
        padReading = true
        const started = Date.now()
        const dir = ["up", "down", "left", "right"].indexOf(held) >= 0
        run(["gamepad", "1500"].concat(dir ? [held, padStreak > 0 ? "70" : "350"] : []), out => {
            padReading = false
            const a = out.trim()
            if (!padActive) return
            // no controller, or no Python: look again in a while
            if (a === "nodevice" || (!a && Date.now() - started < 300)) { padRetry.restart(); return }
            padStreak = a && a === held ? padStreak + 1 : 0
            if (a) gamepadAction(a)
            padRead(a)
        })
    }
    Timer { id: padRetry; interval: 3000; onTriggered: root.padRead("") }
    readonly property bool animate: cfg.animations && Kirigami.Units.longDuration > 1
    // colours of the desktop wallpaper, when asked for
    property string wallpaper: ""
    function loadWallpaper() {
        if (cfg.accentColor !== 2) return
        run(["wallpaper"], out => wallpaper = out.trim() ? "file://" + out.trim().split("/").map(encodeURIComponent).join("/") : "")
    }
    Connections {
        target: root.cfg
        function onAccentColorChanged() { root.loadWallpaper() }
    }
    Kirigami.ImageColors {
        id: wallColors
        source: root.cfg.accentColor === 2 ? root.wallpaper : ""
        onSourceChanged: update()
    }
    readonly property bool hasWallpaperColors: cfg.accentColor === 2 && wallpaper !== "" && wallColors.palette.length > 0
    // our own highlight colour instead of the colour scheme's: white, or the wallpaper's
    readonly property bool customAccent: cfg.accentColor === 1 || hasWallpaperColors
    // the menu's text: the colour scheme's, or plain white
    readonly property color textColor: cfg.textColor === 1 ? "#ffffff" : Kirigami.Theme.textColor
    readonly property color accent: cfg.accentColor === 1 ? "#ffffff" : wallColors.highlight
    readonly property color wallpaperAccent: wallColors.highlight
    readonly property color wallpaperTint: wallColors.dominant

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
    function close() { menuOpen = false }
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
    // No appletInterface on these: Kicker reads the applet behind it for "Add to Panel" and
    // the like, and finds none behind a containment (it would crash Plasma).
    readonly property var rootModel: Kicker.RootModel {
        autoPopulate: false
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
        highlightNewlyInstalledApps: root.cfg.markNewApps
        Component.onCompleted: {
            favoritesModel.initForClient("io.github.bloxmine.perfectmenu.favorites.instance-" + Plasmoid.id)
            refresh()
        }
    }
    readonly property var allAppsModel: rootModel.count > 0 ? rootModel.modelForRow(0) : null
    readonly property var favoritesModel: rootModel.favoritesModel

    readonly property var runnerModel: Kicker.RunnerModel {
        favoritesModel: root.favoritesModel
        mergeResults: true                  // one list, grouped by the "group" role
        runners: Array.from(root.cfg.searchRunners || [])
        query: root.searchText
    }

    readonly property var systemModel: Kicker.SystemModel {
        favoritesModel: root.favoritesModel
    }

    // calculator and unit conversion, asked separately so the answer can go on its own card
    readonly property var answerModel: Kicker.RunnerModel {
        mergeResults: true
        runners: ["calculator", "unitconverter"]
        query: root.cfg.searchAnswers ? root.searchText : ""
    }

    // the quick toggles' back ends, for the toggles widget and for search
    readonly property Toggles toggles: Toggles {}

    // every app and power action as plain lists, for matching in search
    property var appList: []          // [{row, name, icon, favoriteId}]
    Instantiator {
        id: appsInst
        model: root.allAppsModel
        delegate: QtObject {
            required property int index
            required property var model
            readonly property var entry: ({ row: index, name: model.display || "", icon: model.decoration, favoriteId: model.favoriteId || "" })
        }
        onObjectAdded: listTimer.restart()
        onObjectRemoved: listTimer.restart()
    }
    property var powerList: []        // [{row, name, icon, id}]
    Instantiator {
        id: powerInst
        model: root.systemModel
        delegate: QtObject {
            required property int index
            required property var model
            readonly property var entry: ({ row: index, name: model.display || "", icon: model.decoration, id: model.favoriteId || "" })
        }
        onObjectAdded: listTimer.restart()
        onObjectRemoved: listTimer.restart()
    }
    Timer {
        id: listTimer
        interval: 50
        onTriggered: {
            const a = [], p = []
            for (let i = 0; i < appsInst.count; i++) if (appsInst.objectAt(i)) a.push(appsInst.objectAt(i).entry)
            for (let i = 0; i < powerInst.count; i++) if (powerInst.objectAt(i)) p.push(powerInst.objectAt(i).entry)
            root.appList = a
            root.powerList = p
        }
    }

    property Item dragSource: null      // set by MenuView

    // the .desktop file of an app, for when a model has no url for it
    function appUrl(favoriteId) {
        const id = String(favoriteId || "").replace(/^applications:/, "")
        return id.indexOf("/") === 0 ? "file://" + id : (id ? "file:///usr/share/applications/" + id : "")
    }

    // what was searched for, newest first
    function rememberSearch(text) {
        text = String(text).trim()
        if (!cfg.rememberSearches || text.length < 2) return
        const h = Array.from(cfg.searchHistory || []).filter(t => t.toLowerCase() !== text.toLowerCase())
        h.unshift(text)
        cfg.searchHistory = h.slice(0, 8)
    }
    function forgetSearches() { cfg.searchHistory = [] }

    // apps you open most, for the Most used section
    readonly property var frequentModel: Kicker.RecentUsageModel {
        favoritesModel: root.favoritesModel
        shownItems: Kicker.RecentUsageModel.OnlyApps
        ordering: Kicker.RecentUsageModel.Popular
    }

    // apps by category (Development, Games, Graphics…), for the apps column's category view
    // Kicker's AppsModel stays empty on its own (it fills itself once it has an applet
    // interface, which a containment can't give it): the root model's categories instead
    readonly property var categoriesModel: Kicker.RootModel {
        autoPopulate: false
        flat: false
        sorted: true
        showAllApps: false
        showAllAppsCategorized: true
        showRecentApps: false
        showRecentDocs: false
        showPowerSession: false
        showFavoritesPlaceholder: false
        showTopLevelItems: false
        showSeparators: false
        Component.onCompleted: refresh()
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
        symTimer.start()
        loadWallpaper()
        run(["inputmethod"], out => systemKeyboard = out.trim() !== "")
        migrateOldConfig()
        for (const a of Plasmoid.applets) parkApplet(a)
    }

    // ---- settings from before the menu was a containment ----------------------
    // An applet's settings live under [Configuration]; a containment's one level up, so 0.5
    // and older's would be lost. The helper reads them back once.
    function migrateOldConfig() {
        if (cfg.configMigrated) return
        run(["oldconfig", String(Plasmoid.id)], out => {
            let groups
            try { groups = JSON.parse(out) } catch (e) { return }    // try again next time
            const keys = cfg.keys()
            for (const g in groups)
                for (const k in groups[g])
                    if (k !== "configMigrated" && keys.indexOf(k) >= 0) cfg[k] = fromConfigString(cfg[k], groups[g][k])
            cfg.configMigrated = true
        })
    }
    // a KConfig string as the type of the entry's current value
    function fromConfigString(current, v) {
        if (typeof current === "boolean") return v === "true"
        if (typeof current === "number") return Number(v)
        if (Array.isArray(current) || (current && typeof current === "object" && current.length !== undefined && typeof current !== "string")) {
            if (v === "") return []
            // split at commas that aren't escaped, then undo "\,"
            return v.split(/(?<!\\),/).map(x => x.replace(/\\,/g, ","))
        }
        if (current && typeof current === "object" && current.r !== undefined) {   // colour: "r,g,b[,a]" or "#rrggbb"
            const n = v.split(",").map(Number)
            return n.length >= 3 ? Qt.rgba(n[0] / 255, n[1] / 255, n[2] / 255, n.length > 3 ? n[3] / 255 : 1) : v
        }
        return v
    }

    // ---- real Plasma widgets in the grid --------------------------------------
    // They are applets of this containment; a "plasma" entry in a widget list holds the
    // applet's id. Their items wait here, hidden, while no tile shows them.
    Item { id: appletHolder; visible: false }
    property int appletsRevision: 0        // bumps when applets come and go
    function parkApplet(a) {
        const it = root.itemFor(a)
        if (it && (!it.parent || it.parent === root)) { it.parent = appletHolder; it.anchors.fill = undefined }
    }
    function appletById(id) {
        for (const a of Plasmoid.applets) if (a.id === id) return a
        return null
    }
    function appletItem(a) { return a ? root.itemFor(a) : null }
    function releaseAppletItem(it) {
        if (!it) return
        it.anchors.fill = undefined
        it.parent = appletHolder
    }
    // Plasma's widget explorer lists every widget there is (a private API, so it is loaded
    // on its own and only while the picker shows it; when it is missing, only the "Plasma
    // widget" choice is). It is not tied to this containment: Plasma adds the widget the way it
    // does one dropped on it.
    property bool listPlasmaWidgets: false
    readonly property var plasmaWidgets: explorerLoader.item
    Loader {
        id: explorerLoader
        active: root.listPlasmaWidgets
        source: "PlasmaWidgets.qml"
    }
    DnD.DragArea { id: appletDrop; visible: false; width: 1; height: 1 }
    property var pendingApplet: null       // {plugin, listKey} while Plasma creates it
    function addPlasmaWidget(plugin, listKey) {
        pendingApplet = { plugin: plugin, listKey: listKey }
        appletDrop.mimeData.setData("text/x-plasmoidservicename", plugin)
        root.processMimeData(appletDrop.mimeData, 0, 0)
    }
    function removePlasmaApplet(id) {
        const a = appletById(id)
        const remove = a ? a.internalAction("remove") : null
        if (remove) remove.trigger()
    }
    // applets no widget list holds any more (removal undone, or the list edited by hand)
    Timer {
        interval: 5000
        running: true
        onTriggered: {
            let ids
            try {
                ids = ["widgets", "gamingWidgets"].flatMap(k => JSON.parse(root.cfg[k] || "[]"))
                                                .filter(w => w && w.type === "plasma").map(w => w.applet)
            } catch (e) { return }
            for (const a of Plasmoid.applets) if (ids.indexOf(a.id) < 0) root.removePlasmaApplet(a.id)
        }
    }
    function configurePlasmaApplet(id) {
        const a = appletById(id)
        if (!a) return
        close()
        const configure = a.internalAction("configure")
        if (configure) configure.trigger()
    }
    Connections {
        target: Plasmoid
        function onAppletAdded(applet) {
            root.parkApplet(applet)
            root.appletsRevision++
            const p = root.pendingApplet
            if (!p || applet.pluginName !== p.plugin) return
            root.pendingApplet = null
            let list = []
            try { list = JSON.parse(root.cfg[p.listKey] || "[]") } catch (e) {}
            list.push({ type: "plasma", applet: applet.id, plugin: applet.pluginName, w: 2, h: 2 })
            root.cfg[p.listKey] = JSON.stringify(list)
        }
        function onAppletRemoved(applet) { root.appletsRevision++ }
    }

    // ---- monochrome icons ----------------------------------------------------
    // Your icon theme's own "-symbolic" icons where it has them; for the ones it lacks,
    // those of the themes it inherits from (Oxygen inherits Breeze). Plasma would otherwise
    // fall back to the theme's coloured icon. The helper hands back copies in the text colour.
    readonly property var symNames: [
        "user-home-symbolic", "user-desktop-symbolic", "folder-documents-symbolic", "folder-pictures-symbolic",
        "folder-music-symbolic", "folder-videos-symbolic", "folder-download-symbolic",
        "system-shutdown-symbolic", "configure-symbolic", "list-add-symbolic",
        "arrow-down-symbolic", "arrow-right-symbolic", "arrow-up-symbolic", "go-previous-symbolic", "go-next-symbolic",
        "media-playback-start-symbolic", "media-playback-pause-symbolic", "view-refresh-symbolic",
        "weather-clear-symbolic", "weather-clear-night-symbolic", "audio-volume-high-symbolic",
        "audio-volume-muted-symbolic", "brightness-high-symbolic", "media-eject-symbolic",
        "edit-copy-symbolic", "edit-delete-symbolic", "folder-open-symbolic",
        "notifications-symbolic", "notifications-disabled-symbolic", "input-gaming-symbolic"
    ]
    property var symFiles: ({})
    function sym(name) { return symFiles[name] ? "file://" + symFiles[name] : name }
    readonly property color symColor: textColor
    onSymColorChanged: symTimer.restart()
    Timer { id: symTimer; interval: 300; onTriggered: root.loadSymIcons() }   // once the theme has settled
    function loadSymIcons() {
        const c = "#" + [symColor.r, symColor.g, symColor.b].map(v => ("0" + Math.round(v * 255).toString(16)).slice(-2)).join("")
        run(["symicons", c].concat(symNames), out => {
            const m = {}
            for (const line of out.split("\n")) { const f = line.split("\t"); if (f.length === 2) m[f[0]] = f[1] }
            symFiles = m
        })
    }

    // ---- games ---------------------------------------------------------------
    // Every game from every launcher (see games.py): installed first, most recently played first.
    // {key, source, name, installed, lastPlayed, playtime, cover, hero, logo, launch, appid,
    //  update, downloading, progress}
    property var allGames: []
    readonly property var games: allGames.filter(g => g.installed)     // what the game sections show by default
    function loadGames() {
        run(["games"], out => {
            const url = p => !p ? "" : (p.indexOf("/") === 0 ? "file://" + p.split("/").map(encodeURIComponent).join("/") : p)
            let list = []
            const text = out.trim()
            if (text.indexOf("[") === 0) {
                try { list = JSON.parse(text) } catch (e) { console.warn("perfectmenu: bad game list", e) }
            } else {
                // no Python: the shell's Steam-only list (appid, name, lastPlayed, cover, hero, logo)
                for (const line of text.split("\n")) {
                    const f = line.split("\t")
                    if (f.length < 4 || !f[0]) continue
                    list.push({ key: "steam:" + f[0], source: "steam", appid: f[0], name: f[1], installed: true,
                                lastPlayed: Number(f[2]) || 0, playtime: -1, cover: f[3], hero: f[4] || "", logo: f[5] || "",
                                launch: "steam://rungameid/" + f[0] })
                }
                list.sort((a, b) => (b.lastPlayed - a.lastPlayed) || a.name.localeCompare(b.name))
            }
            for (const g of list) { g.cover = url(g.cover); g.hero = url(g.hero); g.logo = url(g.logo) }
            allGames = list
        })
    }
    // a game object (or a Steam app id): play it, or install it if it isn't
    function playGame(g) {
        if (typeof g !== "object") { openUrl("steam://rungameid/" + g); return }
        if (g.launch) openUrl(g.launch)
    }
    // the launcher a game comes from
    function openLauncher(source) {
        const urls = { steam: "steam://open/games", shortcut: "steam://open/games", epic: "heroic://", gog: "heroic://",
                       amazon: "heroic://", lutris: "lutris:", itch: "itch://library" }
        if (urls[source]) openUrl(urls[source])
    }
    function gameByKey(key) { return allGames.find(g => g.key === key) || null }
    readonly property var storeNames: ({
        steam: i18n("Steam"), shortcut: i18n("Non-Steam"), epic: i18n("Epic"), gog: i18n("GOG"),
        amazon: i18n("Amazon"), lutris: i18n("Lutris"), bottles: i18n("Bottles"), itch: i18n("itch.io")
    })
    readonly property var storeIcons: ({
        steam: "steam", shortcut: "steam", epic: "com.heroicgameslauncher.hgl", gog: "com.heroicgameslauncher.hgl",
        amazon: "com.heroicgameslauncher.hgl", lutris: "net.lutris.Lutris", bottles: "com.usebottles.bottles", itch: "io.itch.itch"
    })

    // favourite games (keys), for the library's Favourites filter
    function isFavoriteGame(key) { return Array.from(cfg.favoriteGames || []).indexOf(key) >= 0 }
    function setFavoriteGame(key, on) {
        const l = Array.from(cfg.favoriteGames || []).filter(k => k !== key)
        if (on) l.push(key)
        cfg.favoriteGames = l
    }
    // a game in Pinned: a small .desktop file that starts it, pinned like any app
    function pinGame(g) {
        const icon = g.source === "steam" ? "steam_icon_" + g.appid : (urlToPath(g.cover) || "applications-games")
        run(["gamedesktop", g.key, g.name, g.launch, icon], out => {
            const id = out.trim()
            if (id) pinTimer.pending = id, pinTimer.restart()
        })
    }
    Timer {   // Plasma notices the new .desktop file after a moment
        id: pinTimer
        property string pending
        interval: 1500
        onTriggered: root.favoritesModel.addFavorite("applications:" + pending)
    }
    // add a widget to the grid, e.g. {type: "game", key: "steam:620", w: 2, h: 2}:
    // to the Games page's widgets while that page is shown
    function addWidget(spec) {
        const games = cfg.usePages && currentPage === 1 && Array.from(cfg.gamesPageSections || []).indexOf("gamewidgets") >= 0
                      && Array.from(cfg.hiddenSections || []).indexOf("gamewidgets") < 0
        const key = games ? "gamingWidgets" : "widgets"
        let list = []
        try { list = JSON.parse(cfg[key] || "[]") } catch (e) {}
        list.push(spec)
        cfg[key] = JSON.stringify(list)
    }

    // ---- timer widget ----------------------------------------------------------
    // Kept here, not in the widget, so it rings with the menu closed.
    // {mode: "timer"|"pomodoro"|"stopwatch", length (ms), end (epoch ms while running),
    //  left (ms while paused), phase "work"|"break", round, start + acc (stopwatch)}
    readonly property var timerState: {
        try { const s = JSON.parse(cfg.timerState || "{}"); return s && typeof s === "object" ? s : {} } catch (e) { return {} }
    }
    function setTimerState(s) { cfg.timerState = JSON.stringify(s) }
    Timer {
        interval: 500
        repeat: true
        running: !!root.timerState.end
        onTriggered: if (Date.now() >= root.timerState.end) root.timerDone()
    }
    function timerDone() {
        const s = timerState
        if (s.mode === "pomodoro") {
            const working = s.phase !== "break"
            const round = s.round || 1
            const minutes = working ? (round % 4 === 0 ? 15 : 5) : 25
            const next = { mode: "pomodoro", phase: working ? "break" : "work", round: working ? round : round + 1,
                           length: minutes * 60000, end: Date.now() + minutes * 60000 }
            setTimerState(next)
            notify(working ? i18n("Time for a break") : i18n("Back to work"),
                   working ? i18np("Take %1 minute.", "Take %1 minutes.", minutes) : i18n("Round %1", next.round), "chronometer")
        } else {
            setTimerState({ mode: s.mode || "timer", length: s.length || 300000 })
            notify(i18n("Time's up"), i18n("Your %1 timer has finished.", formatDuration(s.length || 0)), "chronometer")
        }
    }
    // 90000 → "1:30", 3600000 → "1:00:00"
    function formatDuration(ms) {
        const t = Math.max(0, Math.round(ms / 1000)), h = Math.floor(t / 3600), m = Math.floor(t / 60) % 60, sec = t % 60
        const two = n => (n < 10 ? "0" : "") + n
        return h > 0 ? h + ":" + two(m) + ":" + two(sec) : m + ":" + two(sec)
    }
    KNotification.Notification {
        id: notifier
        componentName: "plasma_workspace"
        eventId: "notification"
        autoDelete: false
    }
    function notify(title, text, icon) {
        notifier.title = title
        notifier.text = text || ""
        notifier.iconName = icon || "start-here-kde"
        notifier.setHint("sound-name", "alarm-clock-elapsed")
        notifier.sendEvent()
    }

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
    // the work area of the screen: a nested containment has no screen of its own, so ask the
    // panel (or desktop) it sits in
    readonly property rect screenArea: {
        if (availableScreenRect.width > 0) return availableScreenRect
        for (let p = parent; p; p = p.parent)
            if (p.availableScreenRect !== undefined && p.availableScreenRect.width > 0) return p.availableScreenRect
        return Qt.rect(0, 0, 0, 0)
    }
    // a containment shows what is inside it, so that is the button or the menu
    Loader {
        id: face
        anchors.fill: parent
        sourceComponent: root.inPanel ? panelButton : inlineMenu
    }
    Layout.minimumWidth: face.item ? face.item.Layout.minimumWidth : 0
    Layout.minimumHeight: face.item ? face.item.Layout.minimumHeight : 0
    Layout.preferredWidth: face.item ? face.item.Layout.preferredWidth : -1
    Layout.preferredHeight: face.item ? face.item.Layout.preferredHeight : -1
    Layout.maximumWidth: face.item && root.inPanel ? face.item.Layout.maximumWidth : Infinity
    Layout.maximumHeight: face.item && root.inPanel ? face.item.Layout.maximumHeight : Infinity
    Component {
        id: inlineMenu
        MenuView { menu: root }
    }
    Component {
        id: panelButton
        PanelButton { menu: root }
    }
}
