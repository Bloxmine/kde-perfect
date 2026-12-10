import QtQuick
import QtQuick.Layouts
import QtCore

import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5Support
import org.kde.plasma.private.kicker as Kicker
import org.kde.notification as KNotification
import org.kde.kirigami as Kirigami

// Perfect Start: a full-screen start screen. The panel shows a button (StartButton); the screen
// itself is StartScreen, a full-screen window like Plasma's Application Dashboard.
// The live tiles (weather, news, photos…) are Perfect Menu's, copied in by install.sh; they talk
// to this item as `menu`, so it offers what they need of the menu.
PlasmoidItem {
    id: root

    readonly property var cfg: Plasmoid.configuration

    Plasmoid.icon: cfg.icon || "start-here-kde-symbolic"
    toolTipMainText: i18n("Perfect Start")
    toolTipSubText: i18n("Your apps, files and live tiles, full screen")

    // like the Application Dashboard: the button is all that shows in the panel
    preferredRepresentation: fullRepresentation
    compactRepresentation: null
    fullRepresentation: StartButton { start: root }

    // the start screen is showing (the tiles know it as the menu being open)
    property bool menuOpen: false
    readonly property bool inPanel: true        // tiles pause while closed
    function toggle() { menuOpen = !menuOpen }
    function close() { menuOpen = false }
    Connections {
        target: Plasmoid
        // Meta / the launcher shortcut
        function onActivated() { root.toggle() }
    }
    onMenuOpenChanged: {
        if (menuOpen) {
            loadGames()
            loadWallpaper()
        } else {
            searchText = ""
        }
    }

    // ---- the screen ----------------------------------------------------------------
    property Item button: null           // StartButton, which the screen opens on
    StartScreen { start: root }

    property string searchText: ""
    readonly property bool searching: searchText.length > 0

    // The screen's window takes Escape and sends typing to the search field before anything
    // inside it sees them (see StartScreen). So menus say when they are open, and text fields
    // when they are being typed in: Escape then closes those first, and typing stays there.
    property var popups: []
    function popupShown(p) { popups = popups.filter(x => x !== p).concat([p]) }
    function popupHidden(p) { popups = popups.filter(x => x !== p) }
    property bool editingText: false
    signal cancelEditing()

    // ---- looks -------------------------------------------------------------------
    readonly property bool animate: cfg.animations && Kirigami.Units.longDuration > 1
    readonly property bool customAccent: cfg.accentColor === 1
    readonly property color accent: "#ffffff"
    // the colour scheme's text on the screen's dark background (StartScreen fills it in), or white
    property color schemeText: "#ffffff"
    readonly property color textColor: cfg.textColor === 1 ? "#ffffff" : schemeText

    property string wallpaper: ""
    function loadWallpaper() {
        run(["wallpaper"], out => {
            const p = out.trim()
            wallpaper = p ? "file://" + p.split("/").map(encodeURIComponent).join("/") : ""
        })
    }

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

    function openUrl(u) { Qt.openUrlExternally(u); close() }
    function openTarget(t) { run(["open", t]); close() }
    function configureWidgets() { close(); Plasmoid.internalAction("configure").trigger() }
    // trigger row `row` of a Kicker model (app, search result, recent file, power action)
    function trigger(model, row, actionId, actionArgument) {
        const closes = model.trigger(row, actionId || "", actionArgument === undefined ? null : actionArgument)
        if (closes !== false) close()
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
        notifier.sendEvent()
    }

    // ---- apps (the same models Kickoff uses) ------------------------------------------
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
            favoritesModel.initForClient("io.github.bloxmine.perfectstart.favorites.instance-" + Plasmoid.id)
            refresh()
        }
    }
    readonly property var allAppsModel: rootModel.count > 0 ? rootModel.modelForRow(0) : null
    readonly property var favoritesModel: rootModel.favoritesModel
    // all apps by category: each row a category, modelForRow(i) its apps
    readonly property var categoriesModel: Kicker.RootModel {
        autoPopulate: false
        appletInterface: root
        flat: true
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
    readonly property var recentAppsModel: Kicker.RecentUsageModel {
        favoritesModel: root.favoritesModel
        shownItems: Kicker.RecentUsageModel.OnlyApps
        ordering: Kicker.RecentUsageModel.Recent
    }
    readonly property var recentDocsModel: Kicker.RecentUsageModel {
        shownItems: Kicker.RecentUsageModel.OnlyDocs
        ordering: Kicker.RecentUsageModel.Recent
    }
    readonly property var runnerModel: Kicker.RunnerModel {
        appletInterface: root
        favoritesModel: root.favoritesModel
        // all in one list; the search page sorts them into groups (one model per runner finds nothing)
        mergeResults: true
        query: root.searchText
    }
    // all apps, the ones you start most first
    readonly property var mostUsedModel: Kicker.RecentUsageModel {
        favoritesModel: root.favoritesModel
        shownItems: Kicker.RecentUsageModel.OnlyApps
        ordering: Kicker.RecentUsageModel.Popular
    }
    readonly property var systemModel: Kicker.SystemModel {
        favoritesModel: root.favoritesModel
    }

    // every app: {row, name, icon, id, isNew}, and the same by id ("org.kde.dolphin.desktop")
    // isNew: installed lately and not started yet
    property var appList: []
    property var appsById: ({})
    Instantiator {
        id: appsInst
        model: root.allAppsModel
        delegate: QtObject {
            required property int index
            required property var model
            readonly property var entry: ({ row: index, name: model.display || "", icon: model.decoration,
                                            id: root.appId(model.favoriteId), description: model.description || "",
                                            isNew: !!model.isNewlyInstalled })
            onEntryChanged: listTimer.restart()
            // its jump list and more: asked for only when a menu opens (reading it while the
            // list is made crashes Plasma: Kicker wants the widget's panel then)
            function actions() { return model.hasActionList ? model.actionList : [] }
        }
        onObjectAdded: listTimer.restart()
        onObjectRemoved: listTimer.restart()
    }
    Timer {
        id: listTimer
        interval: 50
        onTriggered: {
            const a = [], m = {}
            for (let i = 0; i < appsInst.count; i++) {
                const o = appsInst.objectAt(i)
                if (!o) continue
                a.push(o.entry)
                m[o.entry.id] = o.entry
            }
            root.appList = a
            root.appsById = m
            if (!root.groupsReady) root.makeDefaultGroups()
        }
    }
    // a folder tile's folder: one of the standard ones by name, or a path
    function placeUrl(p) {
        const loc = { HOME: StandardPaths.HomeLocation, DOCUMENTS: StandardPaths.DocumentsLocation,
                      PICTURES: StandardPaths.PicturesLocation, MUSIC: StandardPaths.MusicLocation,
                      VIDEOS: StandardPaths.MoviesLocation, DOWNLOAD: StandardPaths.DownloadLocation,
                      DESKTOP: StandardPaths.DesktopLocation }
        if (loc[p] !== undefined) return String(StandardPaths.writableLocation(loc[p]))
        return String(p).indexOf("/") === 0 ? "file://" + p : String(p)
    }
    // the date tile: your calendar app, if there is one
    function openCalendar() {
        for (const id of ["org.kde.merkuro.calendar.desktop", "org.kde.korganizer.desktop", "org.gnome.Calendar.desktop",
                          "org.kde.kontact.desktop", "thunderbird.desktop"])
            if (appsById[id]) { launchApp(id); return }
    }
    readonly property var newApps: appList.filter(a => a.isNew)
    // an app's actions: its jump list, "Uninstall"…
    function appActions(id) {
        const a = appsById[id]
        const o = a ? appsInst.objectAt(a.row) : null
        return o ? usableActions(o.actions()) : []
    }
    // one of them
    function appAction(id, action) {
        const a = appsById[id]
        if (a && action) trigger(allAppsModel, a.row, action.actionId, action.actionArgument)
    }
    // the parts of an actions list one can click (Kicker's lists have titles and separators)
    function usableActions(list) {
        return Array.from(list || []).filter(x => x && x.type !== "separator" && x.type !== "title" && x.text
                                                  && String(x.actionId || "").indexOf("_kicker_favorite") !== 0)
    }
    function appId(favoriteId) { return String(favoriteId || "").replace(/^applications:/, "") }
    function launchApp(id) {
        const a = appsById[id]
        if (a) trigger(allAppsModel, a.row)
    }

    // ---- the tiles ------------------------------------------------------------------
    // Groups of tiles, side by side: [{name, tiles: [{type, w, h, …}]}]. w and h count small
    // tiles. app: {app: id}; place: {path, name, icon}; game: {key}; the rest: live tiles.
    readonly property var groups: {
        try {
            const g = JSON.parse(cfg.groups || "[]")
            return Array.isArray(g) ? g.filter(x => x && Array.isArray(x.tiles)) : []
        } catch (e) {
            return []
        }
    }
    // What a tile can be. Sizes count small tiles ([w, h]). `file`: one of Perfect Menu's live
    // tiles (tiles/), which count half a tile per row; Tile.qml converts.
    readonly property var tileTypes: ({
        app:      { name: i18n("App"), icon: "applications-other", sizes: [[1,1],[2,1],[2,2]] },
        place:    { name: i18n("Folder"), icon: "folder", sizes: [[1,1],[2,1]] },
        desktop:  { name: i18n("Desktop"), icon: "user-desktop", sizes: [[1,1],[2,1],[2,2]] },
        date:     { name: i18n("Date"), icon: "view-calendar-day", sizes: [[1,1],[2,1]] },
        weather:  { name: i18n("Weather"), icon: "weather-few-clouds", file: "WeatherTile", sizes: [[1,1],[2,1],[2,2],[4,2]] },
        clock:    { name: i18n("Clock"), icon: "clock", file: "ClockTile", sizes: [[1,1],[2,1],[2,2]] },
        media:    { name: i18n("Now playing"), icon: "media-playback-start", file: "MediaTile", sizes: [[2,1],[2,2],[4,1],[4,2]] },
        news:     { name: i18n("Feeds"), icon: "application-rss+xml", file: "NewsTile", sizes: [[2,1],[2,2],[4,2]] },
        photo:    { name: i18n("Gallery"), icon: "image-x-generic", file: "PhotoTile", sizes: [[1,1],[2,1],[2,2],[4,2]] },
        calendar: { name: i18n("Month"), icon: "view-calendar", file: "CalendarTile", sizes: [[2,2],[4,2]] },
        agenda:   { name: i18n("Agenda"), icon: "view-calendar-list", file: "AgendaTile", sizes: [[2,1],[2,2],[4,2]] },
        toggles:  { name: i18n("Quick toggles"), icon: "configure-toolbars", file: "TogglesTile", sizes: [[1,1],[2,1],[2,2],[4,1]] },
        volume:   { name: i18n("Volume and brightness"), icon: "audio-volume-high", file: "VolumeTile", sizes: [[2,1],[2,2],[4,1]] },
        battery:  { name: i18n("Battery"), icon: "battery-good", file: "BatteryTile", sizes: [[1,1],[2,1]] },
        system:   { name: i18n("System monitor"), icon: "utilities-system-monitor", file: "SystemTile", sizes: [[2,1],[2,2],[4,1]] },
        network:  { name: i18n("Network speed"), icon: "network-wired", file: "NetworkTile", sizes: [[2,1],[2,2],[4,1]] },
        disks:    { name: i18n("Disks"), icon: "drive-harddisk", file: "DisksTile", sizes: [[2,1],[2,2],[4,1]] },
        worldclock: { name: i18n("World clock"), icon: "clock", file: "WorldClockTile", sizes: [[2,1],[2,2],[4,1]] },
        notes:    { name: i18n("Note"), icon: "knotes", file: "NotesTile", sizes: [[2,1],[2,2],[4,2]] },
        clipboard: { name: i18n("Clipboard"), icon: "klipper", file: "ClipboardTile", sizes: [[2,1],[2,2]] },
        kdeconnect: { name: i18n("Phone"), icon: "kdeconnect", file: "KdeConnectTile", sizes: [[2,1],[2,2],[4,1]] },
        downloads: { name: i18n("Steam downloads"), icon: "folder-download", file: "DownloadsTile", sizes: [[2,1],[2,2],[4,1]] },
        game:     { name: i18n("Continue playing"), icon: "input-gaming", file: "GameTile", spec: true, sizes: [[2,1],[2,2],[4,2]] }
    })
    // the live tiles one can add (apps come from the app lists, folders are made by default)
    readonly property var addableTiles: Object.keys(tileTypes).filter(t => t !== "app" && t !== "place")

    readonly property bool groupsReady: cfg.groups !== ""
    onGroupsReadyChanged: if (!groupsReady) makeDefaultGroups()      // "Start Over" in the settings
    function saveGroups(list) { cfg.groups = JSON.stringify(list) }
    // a copy to change and save
    function editGroups() { return JSON.parse(JSON.stringify(groups)) }

    // The first start: something like a start screen of old. Live tiles around your favourite
    // apps (the ones pinned in Kickoff or Perfect Menu), and your folders.
    function makeDefaultGroups() {
        if (groupsReady || appList.length === 0) return
        const favs = Array.from(favoritesModel ? favoritesModel.favorites : []).map(appId).filter(id => appsById[id])
        for (const id of ["org.kde.dolphin.desktop", "systemsettings.desktop", "org.kde.konsole.desktop",
                          "org.kde.discover.desktop", "org.kde.kate.desktop", "firefox.desktop", "org.kde.spectacle.desktop",
                          "org.kde.okular.desktop", "org.kde.gwenview.desktop"])
            if (favs.length < 9 && appsById[id] && favs.indexOf(id) < 0) favs.push(id)
        const app = i => favs[i] ? [{ type: "app", app: favs[i], w: 1, h: 1 }] : []
        const essentials = [].concat(
            [{ type: "media", w: 2, h: 1 }, { type: "date", w: 2, h: 1 }, { type: "news", w: 2, h: 1 }],
            app(0), app(1), app(2), app(3),
            [{ type: "photo", w: 2, h: 1 }],
            app(4), app(5),
            [{ type: "weather", w: 2, h: 2 }],
            app(6), app(7),
            [{ type: "desktop", w: 2, h: 1 }],
            app(8),
            [{ type: "clock", w: 1, h: 1 }])
        const place = (path, name, icon) => ({ type: "place", path: path, name: name, icon: icon, w: 1, h: 1 })
        const libraries = [
            place("DOCUMENTS", i18n("Documents"), "folder-documents"),
            place("PICTURES", i18n("Pictures"), "folder-pictures"),
            place("MUSIC", i18n("Music"), "folder-music"),
            place("VIDEOS", i18n("Videos"), "folder-videos"),
            place("DOWNLOAD", i18n("Downloads"), "folder-download"),
            place("HOME", i18n("Home"), "user-home")
        ]
        saveGroups([{ name: i18n("Essentials"), tiles: essentials }, { name: i18n("Libraries"), tiles: libraries }])
    }

    // add a tile to a group (the first one by default)
    function addTile(tile, groupIndex) {
        const g = editGroups()
        if (g.length === 0) g.push({ name: i18n("Essentials"), tiles: [] })
        g[Math.max(0, Math.min(groupIndex || 0, g.length - 1))].tiles.push(tile)
        saveGroups(g)
    }
    function pinApp(id) { if (id) addTile({ type: "app", app: id, w: 1, h: 1 }, 0) }
    // a file or folder (from the recent page or a search), as a folder tile
    function pinFile(url, name, icon) {
        if (!url) return
        const u = String(url)
        addTile({ type: "place", path: u.indexOf("file://") === 0 ? decodeURIComponent(u.slice(7)) : u,
                  name: name || u.split("/").pop(), icon: typeof icon === "string" && icon ? icon : "document-open", w: 1, h: 1 }, 0)
    }
    function isFilePinned(url) {
        const u = String(url || "")
        const p = u.indexOf("file://") === 0 ? decodeURIComponent(u.slice(7)) : u
        return groups.some(g => g.tiles.some(t => t.type === "place" && t.path === p))
    }

    // ---- badges: unread notifications on app tiles ---------------------------------------
    // (in a Loader: without Plasma's notifications module, no badges, but the rest still works)
    Loader {
        id: badgeLoader
        active: root.cfg.badges
        source: "Badges.qml"
    }
    readonly property var badges: badgeLoader.item ? badgeLoader.item.counts : ({})
    function badgeFor(id) { return badges[String(id || "").replace(/\.desktop$/, "")] || 0 }
    function isPinned(id) { return groups.some(g => g.tiles.some(t => t.type === "app" && t.app === id)) }

    // ---- the menu's settings, once ---------------------------------------------------
    // the live tiles' settings (weather place, feeds…) and the colours, from Perfect Menu
    readonly property var importKeys: ["weatherSource", "weatherPlace", "temperatureUnit", "weatherBackground",
        "weatherPhotoFolder", "weatherOnline", "toggles", "clockSeconds", "worldClocks", "photoFolder",
        "photoInterval", "newsFeeds", "agendaPlugins", "notes", "favoriteGames", "accentColor", "textColor"]
    function importMenuSettings() {
        if (cfg.importedMenu) return
        run(["menuconfig"], out => {
            let groups
            try { groups = JSON.parse(out) } catch (e) { return }
            for (const g in groups)
                for (const k in groups[g])
                    if (importKeys.indexOf(k) >= 0) cfg[k] = fromConfigString(cfg[k], groups[g][k])
            cfg.importedMenu = true
        })
    }
    function fromConfigString(current, v) {
        if (typeof current === "boolean") return v === "true"
        if (typeof current === "number") return Number(v)
        if (Array.isArray(current) || (current && typeof current === "object" && current.length !== undefined && typeof current !== "string")) {
            if (v === "") return []
            return v.split(/(?<!\\),/).map(x => x.replace(/\\,/g, ","))
        }
        return v
    }

    // ---- shared with Perfect Menu ------------------------------------------------------
    readonly property Toggles toggles: Toggles {}
    SymIcons { id: symIcons; host: root; color: root.textColor }
    function sym(name) { return symIcons.sym(name) }

    GameData { id: gameData; host: root }
    readonly property alias allGames: gameData.allGames
    readonly property alias games: gameData.games
    function loadGames() { gameData.load() }
    function playGame(g) { gameData.play(g) }
    function gameByKey(key) { return gameData.byKey(key) }
    function steamDetails(appid, cb) { gameData.steamDetails(appid, cb) }

    Component.onCompleted: {
        importMenuSettings()
        loadGames()
        loadWallpaper()
        symIcons.load()
    }
}
