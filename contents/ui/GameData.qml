import QtQuick

// Every game from every launcher (see games.py), shared by Perfect Menu and the Game Library
// widget. `host` runs the helper (run(args, cb)), opens links (openUrl) and keeps the settings
// (cfg.favoriteGames).
QtObject {
    id: data
    required property var host

    // installed first, most recently played first:
    // {key, source, name, installed, lastPlayed, playtime, cover, hero, logo, launch, appid,
    //  update, downloading, progress}
    property var allGames: []
    readonly property var games: allGames.filter(g => g.installed)     // what the game sections show by default

    function load() {
        host.run(["games"], out => {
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
    function play(g) {
        if (typeof g !== "object") { host.openUrl("steam://rungameid/" + g); return }
        if (g.launch) host.openUrl(g.launch)
    }
    // the launcher a game comes from
    function openLauncher(source) {
        const urls = { steam: "steam://open/games", shortcut: "steam://open/games", epic: "heroic://", gog: "heroic://",
                       amazon: "heroic://", lutris: "lutris:", itch: "itch://library" }
        if (urls[source]) host.openUrl(urls[source])
    }
    function byKey(key) { return allGames.find(g => g.key === key) || null }

    readonly property var storeNames: ({
        steam: i18n("Steam"), shortcut: i18n("Non-Steam"), epic: i18n("Epic"), gog: i18n("GOG"),
        amazon: i18n("Amazon"), lutris: i18n("Lutris"), bottles: i18n("Bottles"), itch: i18n("itch.io")
    })
    readonly property var storeIcons: ({
        steam: "steam", shortcut: "steam", epic: "com.heroicgameslauncher.hgl", gog: "com.heroicgameslauncher.hgl",
        amazon: "com.heroicgameslauncher.hgl", lutris: "net.lutris.Lutris", bottles: "com.usebottles.bottles", itch: "io.itch.itch"
    })

    // favourite games (keys), for the library's Favourites filter
    function isFavorite(key) { return Array.from(host.cfg.favoriteGames || []).indexOf(key) >= 0 }
    function setFavorite(key, on) {
        const l = Array.from(host.cfg.favoriteGames || []).filter(k => k !== key)
        if (on) l.push(key)
        host.cfg.favoriteGames = l
    }

    // everything Steam keeps locally about one game (see perfect.sh steamdetails)
    function steamDetails(appid, cb) {
        host.run(["steamdetails", String(appid)], out => {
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
}
