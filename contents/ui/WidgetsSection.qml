import QtQuick
import QtQuick.Layouts

import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami

// The widget grid. Columns are square tiles; rows are HALF a tile tall, so a widget can be
// 1 wide × ½ tall, 2 × 1, 4 × 1½ … Widgets are packed in order, each into the first gap
// it fits (like Windows' live tiles), so small ones fill holes left by bigger ones.
Section {
    id: section
    key: "widgets"
    title: i18n("Widgets")
    // the config entry holding the list: "widgets" (Home page) or "gamingWidgets" (Games page)
    property string listKey: "widgets"

    // type → name, icon and the sizes it supports ([columns, half-rows])
    readonly property var registry: ({
        weather:  { name: i18n("Weather"),        icon: "weather-few-clouds", file: "tiles/WeatherTile.qml",
                    sizes: [[1,1],[2,1],[1,2],[2,2],[4,2],[4,3],[4,4]] },
        clock:    { name: i18n("Clock"),          icon: "clock",              file: "tiles/ClockTile.qml",
                    sizes: [[1,1],[2,1],[2,2]] },
        calendar: { name: i18n("Calendar"),       icon: "view-calendar",      file: "tiles/CalendarTile.qml",
                    sizes: [[2,3],[2,4],[4,4],[4,5]] },
        media:    { name: i18n("Media player"),   icon: "media-playback-start", file: "tiles/MediaTile.qml",
                    sizes: [[2,1],[2,2],[4,1],[4,2]] },
        toggles:  { name: i18n("Quick toggles"),  icon: "configure-toolbars", file: "tiles/TogglesTile.qml",
                    sizes: [[1,1],[2,1],[4,1],[2,2],[4,2],[2,3]] },
        battery:  { name: i18n("Battery"),        icon: "battery-good",       file: "tiles/BatteryTile.qml",
                    sizes: [[1,1],[2,1],[1,2],[2,2]] },
        system:   { name: i18n("System monitor"), icon: "utilities-system-monitor", file: "tiles/SystemTile.qml",
                    sizes: [[2,1],[4,1],[2,2],[4,2],[2,3]] },
        notes:    { name: i18n("Note"),           icon: "knotes",             file: "tiles/NotesTile.qml",
                    sizes: [[2,2],[2,3],[4,2],[4,3],[4,4]] },
        // without a "key": the game you played last; right-click a game → Add as Widget for one game
        game:     { name: i18n("Continue playing"), icon: "input-gaming",     file: "tiles/GameTile.qml",
                    sizes: [[2,1],[2,2],[4,2],[4,3]], spec: true },
        agenda:   { name: i18n("Agenda"),         icon: "view-calendar-list", file: "tiles/AgendaTile.qml",
                    sizes: [[2,2],[2,3],[2,4],[4,2],[4,3],[4,4]] },
        worldclock: { name: i18n("World clock"),  icon: "clock",              file: "tiles/WorldClockTile.qml",
                    sizes: [[2,1],[2,2],[2,3],[4,1],[4,2]] },
        timer:    { name: i18n("Timer"),          icon: "chronometer",        file: "tiles/TimerTile.qml",
                    sizes: [[1,1],[2,1],[2,2],[2,3],[4,2],[4,3]] },
        volume:   { name: i18n("Volume and brightness"), icon: "audio-volume-high", file: "tiles/VolumeTile.qml",
                    sizes: [[2,1],[4,1],[2,2],[4,2],[4,3]] },
        kdeconnect: { name: i18n("Phone"),        icon: "kdeconnect",         file: "tiles/KdeConnectTile.qml",
                    sizes: [[2,1],[4,1],[2,2],[4,2]] },
        clipboard: { name: i18n("Clipboard"),     icon: "klipper",            file: "tiles/ClipboardTile.qml",
                    sizes: [[2,1],[2,2],[2,3],[4,2],[4,3]] },
        disks:    { name: i18n("Disks"),          icon: "drive-harddisk",     file: "tiles/DisksTile.qml",
                    sizes: [[2,1],[2,2],[4,1],[4,2],[2,3]] },
        photo:    { name: i18n("Photo frame"),    icon: "image-x-generic",    file: "tiles/PhotoTile.qml",
                    sizes: [[1,2],[2,2],[2,3],[4,3],[4,4]] },
        news:     { name: i18n("News"),           icon: "application-rss+xml", file: "tiles/NewsTile.qml",
                    sizes: [[2,2],[2,3],[2,4],[4,2],[4,3],[4,4]] },
        network:  { name: i18n("Network speed"),  icon: "network-wired",      file: "tiles/NetworkTile.qml",
                    sizes: [[2,1],[4,1],[2,2],[4,2]] },
        downloads: { name: i18n("Steam downloads"), icon: "folder-download",  file: "tiles/DownloadsTile.qml",
                    sizes: [[2,1],[2,2],[4,1],[4,2],[2,3]] },
        // a real Plasma widget: {type: "plasma", applet: id, plugin}; added through the picker
        plasma:   { name: i18n("Plasma widget"),  icon: "plasma",             file: "tiles/PlasmaTile.qml",
                    sizes: [[1,1],[2,1],[1,2],[2,2],[2,3],[2,4],[4,2],[4,3],[4,4],[4,5]], spec: true, picker: true }
    })
    readonly property var addable: Object.keys(registry).filter(t => !registry[t].picker)

    // ---- the list in the config, as objects ----------------------------------
    readonly property var widgets: {
        try {
            const list = JSON.parse(menu.cfg[listKey] || "[]")
            return Array.isArray(list) ? list.filter(w => w && registry[w.type]) : []
        } catch (e) { return [] }
    }
    function save(list) { menu.cfg[listKey] = JSON.stringify(list) }
    function addWidget(type) {
        const s = registry[type].sizes
        const size = s.find(x => x[0] === 2 && x[1] === 2) || s[0]
        save(widgets.concat([{ type: type, w: size[0], h: size[1] }]))
    }
    function removeWidget(i) {
        const l = widgets.slice()
        const gone = l.splice(i, 1)[0]
        save(l)
        if (gone && gone.type === "plasma") menu.removePlasmaApplet(gone.applet)
    }
    function resizeWidget(i, w, h) { const l = widgets.slice(); l[i] = Object.assign({}, l[i], { w: w, h: h }); save(l) }
    function moveWidget(i, d) {
        const j = i + d
        if (j < 0 || j >= widgets.length) return
        const l = widgets.slice(); const t = l[i]; l[i] = l[j]; l[j] = t; save(l)
        Qt.callLater(() => { const t2 = grid.tileAt(j); if (t2) t2.forceActiveFocus() })
    }

    // ---- geometry ------------------------------------------------------------
    readonly property int columns: Math.max(1, menu.cfg.widgetColumns)
    readonly property real gap: Kirigami.Units.smallSpacing * 2
    readonly property real colW: (width - gap * (columns - 1)) / columns
    readonly property real rowH: (colW - gap) / 2           // two half rows + gap = one square tile

    // first-fit packing → [{x, y, w, h}] in cells
    readonly property var placement: {
        const used = []     // used[row][col]
        const out = []
        const free = (r, c) => !(used[r] && used[r][c])
        for (const wd of widgets) {
            const w = Math.min(columns, Math.max(1, wd.w | 0)), h = Math.max(1, wd.h | 0)
            let done = false
            for (let r = 0; !done; r++) {
                for (let c = 0; c + w <= columns && !done; c++) {
                    let ok = true
                    for (let rr = r; rr < r + h && ok; rr++)
                        for (let cc = c; cc < c + w && ok; cc++) ok = free(rr, cc)
                    if (!ok) continue
                    for (let rr = r; rr < r + h; rr++) {
                        used[rr] = used[rr] || []
                        for (let cc = c; cc < c + w; cc++) used[rr][cc] = true
                    }
                    out.push({ x: c, y: r, w: w, h: h })
                    done = true
                }
            }
        }
        return out
    }
    readonly property int usedRows: placement.reduce((m, p) => Math.max(m, p.y + p.h), 0)

    headerExtras: [
        PlasmaComponents.ToolButton {
            icon.source: section.menu.sym("list-add-symbolic")
            icon.color: Kirigami.Theme.textColor
            text: i18n("Add widget")
            display: PlasmaComponents.AbstractButton.IconOnly
            PlasmaComponents.ToolTip.text: text
            PlasmaComponents.ToolTip.visible: hovered
            onClicked: addMenu.popup(this, 0, height)
            PlasmaComponents.Menu {
                id: addMenu
                Instantiator {
                    model: section.addable.length
                    delegate: PlasmaComponents.MenuItem {
                        readonly property string type: section.addable[index]
                        text: section.registry[type].name
                        icon.name: section.registry[type].icon
                        onTriggered: section.addWidget(type)
                    }
                    onObjectAdded: (i, o) => addMenu.insertItem(i, o)
                    onObjectRemoved: (i, o) => addMenu.removeItem(o)
                }
                PlasmaComponents.MenuSeparator {}
                PlasmaComponents.MenuItem {
                    text: i18n("Plasma Widget…")
                    icon.name: "plasma"
                    enabled: !!section.menu.plasmaWidgets
                    onTriggered: picker.open()
                }
            }
        }
    ]

    PlasmaWidgetPicker {
        id: picker
        menu: section.menu
        listKey: section.listKey
    }

    Item {
        id: grid
        width: parent.width
        height: section.widgets.length === 0 ? emptyHint.implicitHeight
                : section.usedRows * section.rowH + Math.max(0, section.usedRows - 1) * section.gap

        function tileAt(i) { return i >= 0 && i < tiles.count ? tiles.itemAt(i) : null }

        PlasmaComponents.Label {
            id: emptyHint
            visible: section.widgets.length === 0
            width: parent.width
            wrapMode: Text.Wrap
            opacity: 0.7
            text: i18n("No widgets. Use + to add weather, clocks, a calendar or agenda, media and volume, quick toggles, a timer, your phone, news, photos and more, or any Plasma widget.")
        }

        Repeater {
            id: tiles
            model: section.widgets.length

            delegate: FocusScope {
                id: tile
                required property int index
                readonly property var spec: section.widgets[index] || ({})
                readonly property var place: section.placement[index] || ({ x: 0, y: 0, w: 1, h: 1 })
                readonly property var info: section.registry[spec.type] || null

                x: place.x * (section.colW + section.gap)
                y: place.y * (section.rowH + section.gap)
                width: place.w * section.colW + (place.w - 1) * section.gap
                height: place.h * section.rowH + (place.h - 1) * section.gap
                activeFocusOnTab: true
                Accessible.role: Accessible.Pane
                Accessible.name: spec.type === "plasma" && content.item && content.item.applet ? content.item.applet.title
                               : info ? info.name : ""

                Appear { menu: section.menu; target: tile; index: tile.index }

                Rectangle {
                    id: bg
                    readonly property bool frosted: section.menu.cfg.tileStyle === 1
                    readonly property real strength: section.menu.cfg.tileOpacity / 100
                    anchors.fill: parent
                    radius: Kirigami.Units.cornerRadius * 2
                    color: Qt.alpha(Kirigami.Theme.textColor, strength)
                    // frosted glass: lighter at the top, with a thin bright rim
                    gradient: frosted ? frost : null
                    Gradient {
                        id: frost
                        GradientStop { position: 0; color: Qt.alpha(Kirigami.Theme.textColor, bg.strength * 1.6 + 0.04) }
                        GradientStop { position: 1; color: Qt.alpha(Kirigami.Theme.textColor, bg.strength * 0.6) }
                    }
                    border.width: tile.activeFocus ? 2 : frosted ? 1 : 0
                    border.color: tile.activeFocus ? Kirigami.Theme.highlightColor : Qt.alpha(Kirigami.Theme.textColor, 0.16)
                    clip: true


                    Loader {
                        id: content
                        anchors.fill: parent
                        Component.onCompleted: load()
                        function load() {
                            if (!tile.info) return
                            const props = { menu: section.menu, cols: Qt.binding(() => tile.place.w), rows: Qt.binding(() => tile.place.h) }
                            // tiles with settings of their own get their entry ({type, w, h, key…})
                            if (tile.info.spec) props.spec = Qt.binding(() => tile.spec)
                            setSource(tile.info.file, props)
                        }
                        Connections {
                            target: tile
                            function onInfoChanged() { content.load() }
                        }
                    }
                }

                // right click / long press / Menu key → tile menu
                TapHandler {
                    acceptedButtons: Qt.RightButton
                    onTapped: tileMenu.openFor(tile)
                }
                TapHandler {
                    acceptedDevices: PointerDevice.TouchScreen
                    onLongPressed: tileMenu.openFor(tile)
                }
                Keys.onMenuPressed: tileMenu.openFor(tile, true)
                Keys.onPressed: event => {
                    if (event.modifiers & Qt.ControlModifier) {
                        if (event.key === Qt.Key_Left || event.key === Qt.Key_Up) { section.moveWidget(index, -1); event.accepted = true }
                        else if (event.key === Qt.Key_Right || event.key === Qt.Key_Down) { section.moveWidget(index, 1); event.accepted = true }
                    } else if (event.key === Qt.Key_Delete) {
                        section.removeWidget(index); event.accepted = true
                    } else if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space)
                               && content.item && content.item.activate) {
                        content.item.activate(); event.accepted = true
                    }
                }
            }
        }
    }

    // one menu for every tile: size, move, remove
    PlasmaComponents.Menu {
        id: tileMenu
        property int target: -1
        readonly property var spec: section.widgets[target] || ({})
        readonly property var info: section.registry[spec.type] || null
        function openFor(tile, atTile) {
            target = tile.index
            if (atTile) popup(tile, 0, tile.height); else popup()
        }
        PlasmaComponents.Menu {
            id: sizeMenu
            title: i18n("Size")
            icon.name: "zoom-fit-best"
            Instantiator {
                model: tileMenu.info ? tileMenu.info.sizes : []
                delegate: PlasmaComponents.MenuItem {
                    required property var modelData
                    // "2 × 1½": columns × tiles tall
                    text: i18nc("widget size: columns × tiles tall", "%1 × %2", modelData[0],
                                (modelData[1] / 2).toLocaleString(Qt.locale(), 'f', modelData[1] % 2 ? 1 : 0))
                    checkable: true
                    checked: tileMenu.spec.w === modelData[0] && tileMenu.spec.h === modelData[1]
                    onTriggered: section.resizeWidget(tileMenu.target, modelData[0], modelData[1])
                }
                onObjectAdded: (i, o) => sizeMenu.insertItem(i, o)
                onObjectRemoved: (i, o) => sizeMenu.removeItem(o)
            }
        }
        // options of the widget itself
        PlasmaComponents.MenuItem {
            visible: tileMenu.spec.type === "clock"
            height: visible ? implicitHeight : 0
            text: i18n("Show Seconds")
            checkable: true
            checked: section.menu.cfg.clockSeconds
            onTriggered: section.menu.cfg.clockSeconds = !section.menu.cfg.clockSeconds
        }
        PlasmaComponents.MenuItem {
            visible: tileMenu.spec.type === "weather"
            height: visible ? implicitHeight : 0
            text: i18n("Set Location…")
            icon.name: "mark-location"
            onTriggered: section.menu.configureWidgets()
        }
        PlasmaComponents.MenuItem {
            visible: tileMenu.spec.type === "weather"
            height: visible ? implicitHeight : 0
            text: i18n("Show in Fahrenheit")
            checkable: true
            checked: section.menu.cfg.temperatureUnit === 1
            onTriggered: section.menu.cfg.temperatureUnit = section.menu.cfg.temperatureUnit === 1 ? 0 : 1
        }
        PlasmaComponents.MenuItem {
            visible: tileMenu.spec.type === "weather"
            height: visible ? implicitHeight : 0
            text: i18n("Animated Sky")
            checkable: true
            checked: section.menu.cfg.weatherBackground === 1
            onTriggered: section.menu.cfg.weatherBackground = section.menu.cfg.weatherBackground === 1 ? 0 : 1
        }
        PlasmaComponents.MenuItem {
            visible: tileMenu.spec.type === "weather"
            height: visible ? implicitHeight : 0
            text: i18n("Pictures from Folder")
            checkable: true
            checked: section.menu.cfg.weatherBackground === 2
            onTriggered: {
                if (section.menu.cfg.weatherBackground === 2) {
                    section.menu.cfg.weatherBackground = 1
                } else {
                    section.menu.cfg.weatherBackground = 2
                    if (!section.menu.cfg.weatherPhotoFolder) section.menu.configureWidgets()
                }
            }
        }
        PlasmaComponents.MenuItem {
            visible: tileMenu.spec.type === "toggles"
            height: visible ? implicitHeight : 0
            text: i18n("Choose Toggles…")
            icon.name: "configure"
            onTriggered: section.menu.configureWidgets()
        }
        PlasmaComponents.MenuItem {
            visible: ["worldclock", "photo", "news", "agenda"].indexOf(tileMenu.spec.type) >= 0
            height: visible ? implicitHeight : 0
            text: tileMenu.spec.type === "worldclock" ? i18n("Choose Places…")
                : tileMenu.spec.type === "photo" ? i18n("Choose Folder…")
                : tileMenu.spec.type === "news" ? i18n("Choose Feeds…") : i18n("Choose Calendars…")
            icon.name: "configure"
            onTriggered: section.menu.configureWidgets()
        }
        PlasmaComponents.MenuItem {
            visible: tileMenu.spec.type === "plasma"
            height: visible ? implicitHeight : 0
            text: i18n("Configure Widget…")
            icon.name: "configure"
            onTriggered: section.menu.configurePlasmaApplet(tileMenu.spec.applet)
        }
        PlasmaComponents.MenuItem {
            text: i18n("Move Earlier")
            icon.name: "go-previous"
            enabled: tileMenu.target > 0
            onTriggered: section.moveWidget(tileMenu.target, -1)
        }
        PlasmaComponents.MenuItem {
            text: i18n("Move Later")
            icon.name: "go-next"
            enabled: tileMenu.target < section.widgets.length - 1
            onTriggered: section.moveWidget(tileMenu.target, 1)
        }
        PlasmaComponents.MenuSeparator {}
        PlasmaComponents.MenuItem {
            text: i18n("Configure Widgets…")
            icon.name: "configure"
            onTriggered: section.menu.configureWidgets()
        }
        PlasmaComponents.MenuItem {
            text: i18n("Remove")
            icon.name: "edit-delete-remove"
            onTriggered: section.removeWidget(tileMenu.target)
        }
    }
}
