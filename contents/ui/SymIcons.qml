import QtQuick

// Monochrome icons in one colour, shared by Perfect Menu and the Game Library widget.
// Your icon theme's own "-symbolic" icons where it has them; for the ones it lacks, those of
// the themes it inherits from (Oxygen inherits Breeze). Plasma would otherwise fall back to the
// theme's coloured icon. The helper (host.run) hands back copies in `color`.
QtObject {
    id: icons
    required property var host
    property color color
    property var names: [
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
    property var files: ({})
    function sym(name) { return files[name] ? "file://" + files[name] : name }

    onColorChanged: reload.restart()
    property Timer reload: Timer { interval: 300; onTriggered: icons.load() }   // once the theme has settled
    function hex() { return "#" + [color.r, color.g, color.b].map(v => ("0" + Math.round(v * 255).toString(16)).slice(-2)).join("") }
    function load() {
        const c = hex()
        host.run(["symicons", c].concat(names), out => {
            if (c !== icons.hex()) return       // the colour changed meanwhile: a newer load follows
            const m = {}
            for (const line of out.split("\n")) { const f = line.split("\t"); if (f.length === 2) m[f[0]] = f[1] }
            files = m
        })
    }
}
