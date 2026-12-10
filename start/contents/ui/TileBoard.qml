import QtQuick
import QtQuick.Controls as QQC2

import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami

// The start page: your groups of tiles. Each group fills as many columns as it needs, row by
// row, its rows filling the height of the screen. Right-click a tile to resize, move or remove
// it; drag it to move it; right-click a group's name to rename it or add tiles.
// Zoomed out (Ctrl and the wheel, Ctrl+minus, or the button at the bottom right) every group
// shows small, side by side: click one to zoom back in on it.
HScroller {
    id: board
    property real cell: 100                   // a small tile
    property real gap: 8
    property int rows: 4
    readonly property real step: cell + gap
    readonly property real titleHeight: Kirigami.Units.gridUnit * 2.2

    // ---- zoom --------------------------------------------------------------------------------
    property bool zoomedOut: false
    // small enough for every group to fit across, but not tiny
    readonly property real zoomedScale: Math.max(0.15, Math.min(0.4, (width - side * 2) / Math.max(1, content.width)))
    zoom: zoomedOut ? zoomedScale : 1
    Behavior on zoom {
        enabled: board.start.animate
        NumberAnimation { duration: Kirigami.Units.longDuration * 1.5; easing.type: Easing.OutCubic }
    }
    function zoomOut() {
        if (zoomedOut) return
        zoomedOut = true
        reset()
    }
    // back in, at group gi (or where it was)
    function zoomIn(gi) {
        if (!zoomedOut) return
        zoomedOut = false
        reset()
        const it = gi >= 0 ? groupRepeater.itemAt(gi) : null
        if (it) { zoomedGroup = gi; zoomScroll.restart() }
    }
    property int zoomedGroup: -1
    Timer {
        id: zoomScroll
        interval: board.start.animate ? Kirigami.Units.longDuration * 1.5 + 20 : 0
        onTriggered: {
            const it = groupRepeater.itemAt(board.zoomedGroup)
            if (it) board.scrollBy(it.x - board.flickable.contentX)
        }
    }
    onZoomRequested: dir => dir < 0 ? zoomOut() : zoomIn(-1)
    Connections {
        target: board.start
        function onMenuOpenChanged() { if (!board.start.menuOpen) board.zoomedOut = false }
    }

    // right-click the background: add things, zoom out, settings
    onBackgroundMenu: at => { boardMenu.group = Math.max(0, board.start.groups.length - 1); boardMenu.popup(board, at.x, at.y) }

    // ---- the keyboard ----------------------------------------------------------------------------
    // every tile there is, to move between with the arrow keys
    function allTiles() {
        const out = []
        for (let g = 0; g < groupRepeater.count; g++) {
            const it = groupRepeater.itemAt(g)
            if (it) for (let t = 0; t < it.tileItems.count; t++) { const ti = it.tileItems.itemAt(t); if (ti) out.push(ti) }
        }
        return out
    }
    // the nearest tile from `from` that way (dx, dy: -1, 0 or 1)
    function focusNear(from, dx, dy) {
        const c = from.mapToItem(board, from.width / 2, from.height / 2)
        let best = null, bestScore = Infinity
        for (const t of allTiles()) {
            if (t === from) continue
            const p = t.mapToItem(board, t.width / 2, t.height / 2)
            const ax = p.x - c.x, ay = p.y - c.y
            // ahead that way, and not too far off to the side
            const ahead = dx !== 0 ? ax * dx : ay * dy
            const off = dx !== 0 ? Math.abs(ay) : Math.abs(ax)
            if (ahead <= 1) continue
            const score = ahead + off * 2
            if (score < bestScore) { bestScore = score; best = t }
        }
        if (best) best.forceActiveFocus()
    }

    // Where each tile of a group goes: [{x, y, w, h}] in small tiles, and the group's width.
    // The narrowest group that holds every tile within the rows, filled row by row, each tile
    // in the first place it fits.
    function layout(tiles) {
        const sizes = tiles.map(t => ({ w: Math.max(1, t.w || 1), h: Math.max(1, Math.min(rows, t.h || 1)) }))
        const area = sizes.reduce((a, s) => a + s.w * s.h, 0)
        let width = Math.max(2, sizes.reduce((m, s) => Math.max(m, s.w), 1), Math.ceil(area / rows))
        for (; width < 200; width++) {
            const used = []
            const free = (x, y, w, h) => {
                if (x + w > width || y + h > rows) return false
                for (let j = y; j < y + h; j++) for (let i = x; i < x + w; i++) if (used[j * width + i]) return false
                return true
            }
            const places = []
            let ok = true
            for (const s of sizes) {
                let spot = null
                for (let y = 0; y < rows && !spot; y++)
                    for (let x = 0; x < width && !spot; x++)
                        if (free(x, y, s.w, s.h)) spot = { x: x, y: y, w: s.w, h: s.h }
                if (!spot) { ok = false; break }
                for (let j = spot.y; j < spot.y + s.h; j++) for (let i = spot.x; i < spot.x + s.w; i++) used[j * width + i] = true
                places.push(spot)
            }
            if (ok) {
                // a group may end up narrower than it was tried at
                const w = places.reduce((m, p) => Math.max(m, p.x + p.w), 1)
                return { places: places, width: w }
            }
        }
        return { places: sizes.map(() => ({ x: 0, y: 0, w: 1, h: 1 })), width: 1 }
    }

    // ---- changes ----------------------------------------------------------------------------
    function setSize(gi, ti, w, h) {
        const g = start.editGroups()
        g[gi].tiles[ti].w = w
        g[gi].tiles[ti].h = h
        start.saveGroups(g)
    }
    function moveTile(gi, ti, toGroup, toIndex) {
        const g = start.editGroups()
        const t = g[gi].tiles.splice(ti, 1)[0]
        if (toGroup >= g.length) g.push({ name: i18n("Group"), tiles: [] })
        if (toGroup === gi && toIndex > ti) toIndex--
        g[toGroup].tiles.splice(Math.max(0, Math.min(toIndex, g[toGroup].tiles.length)), 0, t)
        start.saveGroups(g.filter(x => x.tiles.length > 0 || x === g[toGroup]))
    }
    function removeTile(gi, ti) {
        const g = start.editGroups()
        g[gi].tiles.splice(ti, 1)
        start.saveGroups(g)
    }
    function renameGroup(gi, name) {
        const g = start.editGroups()
        g[gi].name = name.trim() || i18n("Group")
        start.saveGroups(g)
    }
    function removeGroup(gi) {
        const g = start.editGroups()
        g.splice(gi, 1)
        start.saveGroups(g)
    }
    function moveGroup(from, to) {
        const g = start.editGroups()
        if (to < 0 || to >= g.length) return
        g.splice(to, 0, g.splice(from, 1)[0])
        start.saveGroups(g)
    }
    function setTileProperty(gi, ti, key, value) {
        const g = start.editGroups()
        if (value === undefined || value === "" || value === false) delete g[gi].tiles[ti][key]
        else g[gi].tiles[ti][key] = value
        start.saveGroups(g)
    }
    function addGroup() {
        const g = start.editGroups()
        g.push({ name: i18n("Group"), tiles: [] })
        start.saveGroups(g)
    }
    function addLiveTile(gi, type) {
        const s = start.tileTypes[type].sizes
        const size = s.find(x => x[0] === 2 && x[1] === 1) || s.find(x => x[0] === 2 && x[1] === 2) || s[0]
        start.addTile({ type: type, w: size[0], h: size[1] }, gi)
    }

    // a tile let go at `centre` (where the pointer was, in group gi's tile area): put it before
    // the tile there, or at the end of the group it was dropped on
    function dropTile(gi, ti, centre, groupItem) {
        const p = groupItem.tiles.mapToItem(groupRepeater.parent, centre.x, centre.y)
        for (let g = 0; g < groupRepeater.count; g++) {
            const it = groupRepeater.itemAt(g)
            if (!it) continue
            const q = groupRepeater.parent.mapToItem(it.tiles, p.x, p.y)
            if (q.x < -board.gap * 2 || q.x > it.tiles.width + board.gap * 2) continue
            const cx = Math.floor(q.x / board.step), cy = Math.floor(q.y / board.step)
            // the first tile at or after that spot, reading row by row
            const places = it.placed.places
            let index = places.length
            for (let i = 0; i < places.length; i++) {
                const pl = places[i]
                if ((pl.y > cy) || (pl.y <= cy && cy < pl.y + pl.h && pl.x + pl.w > cx)) { index = i; break }
            }
            if (g === gi && (index === ti || index === ti + 1)) break
            moveTile(gi, ti, g, index)
            return
        }
        groupItem.resetTiles()     // not moved: back to its place
    }

    // ---- the groups ------------------------------------------------------------------------
    Repeater {
        id: groupRepeater
        model: board.start.groups
        delegate: Column {
            id: group
            required property var modelData
            required property int index
            readonly property var placed: board.layout(modelData.tiles)
            property alias tiles: tileArea
            property alias tileItems: tileRepeater
            // the columns of the groups before this one, for the opening animation
            readonly property int firstColumn: {
                let c = 0
                for (let i = 0; i < index; i++) { const g = board.start.groups[i]; if (g) c += board.layout(g.tiles).width + 1 }
                return c
            }
            function resetTiles() { tileRepeater.model = []; tileRepeater.model = Qt.binding(() => group.modelData.tiles) }
            spacing: 0

            // the group's name; right-click for more
            Item {
                width: Math.max(titleLabel.implicitWidth, tileArea.width)
                height: board.titleHeight
                PlasmaComponents.Label {
                    id: titleLabel
                    visible: !rename.visible
                    anchors.verticalCenter: parent.verticalCenter
                    text: group.modelData.name || ""
                    font.pixelSize: Math.round(Kirigami.Units.gridUnit * 1.15)
                    opacity: titleHover.hovered ? 1 : 0.85
                    MouseArea {
                        id: titleHover
                        readonly property bool hovered: containsMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: mouse => { if (mouse.button === Qt.RightButton) groupMenu.openFor(group.index, titleLabel) }
                        onDoubleClicked: rename.begin()
                    }
                }
                PlasmaComponents.TextField {
                    id: rename
                    visible: false
                    anchors.verticalCenter: parent.verticalCenter
                    width: Kirigami.Units.gridUnit * 12
                    function begin() { text = group.modelData.name || ""; visible = true; forceActiveFocus(); selectAll() }
                    onAccepted: { visible = false; board.renameGroup(group.index, text) }
                    onActiveFocusChanged: {
                        board.start.editingText = activeFocus
                        if (!activeFocus && visible) { visible = false; board.renameGroup(group.index, text) }
                    }
                    Connections {
                        target: board.start
                        function onCancelEditing() { if (rename.visible) { rename.text = group.modelData.name || ""; rename.visible = false } }
                    }
                }
                Connections {
                    target: groupMenu
                    function onRenameRequested(gi) { if (gi === group.index) rename.begin() }
                }
            }

            Item {
                id: tileArea
                width: Math.max(board.step, group.placed.width * board.step - board.gap)
                height: board.rows * board.step - board.gap

                // an empty group: room to drop a tile into, and a hint
                PlasmaComponents.Label {
                    visible: group.modelData.tiles.length === 0
                    width: board.cell
                    wrapMode: Text.Wrap
                    opacity: 0.6
                    text: i18n("Drag tiles here, or right-click the group's name to add some")
                }

                Repeater {
                    id: tileRepeater
                    model: group.modelData.tiles
                    delegate: Tile {
                        id: tile
                        required property var modelData
                        required property int index
                        readonly property var place: group.placed.places[index] || ({ x: 0, y: 0, w: 1, h: 1 })
                        start: board.start
                        spec: modelData
                        column: group.firstColumn + place.x
                        x: place.x * board.step
                        y: place.y * board.step
                        width: place.w * board.step - board.gap
                        height: place.h * board.step - board.gap
                        onActivated: board.activate(modelData)
                        onMenuRequested: at => tileMenu.openFor(group.index, index, modelData, tile, at)
                        onDropped: centre => board.dropTile(group.index, index, centre, group)
                        onNavigate: (dx, dy) => board.focusNear(tile, dx, dy)
                        editable: !board.zoomedOut
                        onActiveFocusChanged: if (activeFocus) board.ensureVisible(group.x + x, width)
                    }
                }

                // zoomed out: the whole group is one thing to click, with its name big under it
                MouseArea {
                    visible: board.zoomedOut
                    z: 50
                    y: -board.titleHeight
                    width: Math.max(parent.width, group.width)
                    height: parent.height + board.titleHeight
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: mouse => {
                        if (mouse.button === Qt.RightButton) groupMenu.openFor(group.index, this, Qt.point(mouse.x, mouse.y))
                        else board.zoomIn(group.index)
                    }
                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: -board.gap * 2
                        radius: Kirigami.Units.cornerRadius / board.zoom
                        color: Qt.alpha(Kirigami.Theme.textColor, parent.containsMouse ? 0.15 : 0)
                        border.width: 1 / board.zoom
                        border.color: Qt.alpha(Kirigami.Theme.textColor, parent.containsMouse ? 0.5 : 0)
                    }
                    PlasmaComponents.Label {
                        anchors.top: parent.bottom
                        anchors.topMargin: board.gap * 3
                        width: parent.width
                        text: group.modelData.name || ""
                        font.pixelSize: Math.round(Kirigami.Units.gridUnit * 1.4 / Math.max(0.15, board.zoom))
                        elide: Text.ElideRight
                    }
                }
            }
        }
    }

    function activate(t) {
        switch (t.type) {
        case "app": start.launchApp(t.app); break
        case "place": start.openUrl(start.placeUrl(t.path)); break
        case "desktop": start.close(); break
        case "date": start.openCalendar(); break
        }
        // live tiles do what they do themselves (open the photo, the article…)
    }

    // ---- menus ---------------------------------------------------------------------------
    PlasmaComponents.Menu {
        id: tileMenu
        onAboutToShow: board.start.popupShown(this)
        onAboutToHide: board.start.popupHidden(this)
        property int group: -1
        property int tile: -1
        property var spec: ({})
        readonly property var info: board.start.tileTypes[spec.type] || null
        readonly property bool isLive: !!info && !!info.file
        property var appActions: []
        function openFor(gi, ti, s, tileItem, at) {
            group = gi; tile = ti; spec = s
            appActions = s.type === "app" ? board.start.appActions(s.app) : []
            popup(tileItem, at.x, at.y)
        }
        PlasmaComponents.MenuItem {
            visible: tileMenu.spec.type === "app" || tileMenu.spec.type === "place"
            height: visible ? implicitHeight : 0
            text: i18n("Open")
            icon.name: "document-open"
            onTriggered: board.activate(tileMenu.spec)
        }
        // the app's own actions: a new window, a jump list, uninstall…
        Instantiator {
            model: tileMenu.appActions
            delegate: PlasmaComponents.MenuItem {
                required property var modelData
                text: modelData.text
                icon.name: typeof modelData.icon === "string" ? modelData.icon : ""
                onTriggered: board.start.appAction(tileMenu.spec.app, modelData)
            }
            onObjectAdded: (i, o) => tileMenu.insertItem(1 + i, o)
            onObjectRemoved: (i, o) => tileMenu.removeItem(o)
        }
        PlasmaComponents.MenuSeparator {
            visible: tileMenu.spec.type === "app" || tileMenu.spec.type === "place"
            height: visible ? implicitHeight : 0
        }
        PlasmaComponents.Menu {
            id: sizeMenu
            title: i18n("Resize")
            icon.name: "transform-scale"
            onAboutToShow: board.start.popupShown(this)
            onAboutToHide: board.start.popupHidden(this)
            // the sizes this kind of tile comes in
            Instantiator {
                model: tileMenu.info ? tileMenu.info.sizes : []
                delegate: PlasmaComponents.MenuItem {
                    required property var modelData
                    text: board.sizeName(modelData)
                    checkable: true
                    checked: tileMenu.spec.w === modelData[0] && tileMenu.spec.h === modelData[1]
                    onTriggered: board.setSize(tileMenu.group, tileMenu.tile, modelData[0], modelData[1])
                }
                onObjectAdded: (i, o) => sizeMenu.insertItem(i, o)
                onObjectRemoved: (i, o) => sizeMenu.removeItem(o)
            }
        }
        PlasmaComponents.Menu {
            id: colourMenu
            title: i18n("Colour")
            icon.name: "color-management"
            onAboutToShow: board.start.popupShown(this)
            onAboutToHide: board.start.popupHidden(this)
            Instantiator {
                model: board.tileColours
                delegate: PlasmaComponents.MenuItem {
                    required property var modelData
                    text: modelData.name
                    checkable: true
                    checked: (tileMenu.spec.color || "") === modelData.value
                    // a swatch of the colour
                    icon.name: modelData.value === "" ? "edit-clear" : ""
                    icon.source: modelData.value === "" ? "" : board.swatch(modelData.value)
                    onTriggered: board.setTileProperty(tileMenu.group, tileMenu.tile, "color", modelData.value)
                }
                onObjectAdded: (i, o) => colourMenu.insertItem(i, o)
                onObjectRemoved: (i, o) => colourMenu.removeItem(o)
            }
        }
        PlasmaComponents.MenuItem {
            visible: tileMenu.isLive
            height: visible ? implicitHeight : 0
            text: tileMenu.spec.off ? i18n("Turn Live Tile On") : i18n("Turn Live Tile Off")
            icon.name: tileMenu.spec.off ? "media-playback-start" : "media-playback-pause"
            onTriggered: board.setTileProperty(tileMenu.group, tileMenu.tile, "off", !tileMenu.spec.off)
        }
        PlasmaComponents.MenuSeparator {}
        PlasmaComponents.MenuItem {
            text: i18n("Move Left")
            icon.name: "go-previous"
            enabled: tileMenu.tile > 0
            onTriggered: board.moveTile(tileMenu.group, tileMenu.tile, tileMenu.group, tileMenu.tile - 1)
        }
        PlasmaComponents.MenuItem {
            text: i18n("Move Right")
            icon.name: "go-next"
            enabled: !!board.start.groups[tileMenu.group] && tileMenu.tile < board.start.groups[tileMenu.group].tiles.length - 1
            onTriggered: board.moveTile(tileMenu.group, tileMenu.tile, tileMenu.group, tileMenu.tile + 2)
        }
        PlasmaComponents.MenuItem {
            text: i18n("Move to a New Group")
            icon.name: "folder-new"
            onTriggered: board.moveTile(tileMenu.group, tileMenu.tile, board.start.groups.length, 0)
        }
        PlasmaComponents.MenuSeparator {}
        PlasmaComponents.MenuItem {
            text: i18n("Unpin from Start")
            icon.name: "window-unpin"
            onTriggered: board.removeTile(tileMenu.group, tileMenu.tile)
        }
    }
    // the colours a tile can have: glass in your style's colours, your highlight, or one of
    // the Breeze palette's
    readonly property var tileColours: [
        { name: i18nc("tile colour", "Glass"), value: "" },
        { name: i18nc("tile colour", "Highlight"), value: "accent" },
        { name: i18nc("tile colour", "Blue"), value: "#2980b9" },
        { name: i18nc("tile colour", "Teal"), value: "#16a085" },
        { name: i18nc("tile colour", "Green"), value: "#27ae60" },
        { name: i18nc("tile colour", "Yellow"), value: "#c9961a" },
        { name: i18nc("tile colour", "Orange"), value: "#d35400" },
        { name: i18nc("tile colour", "Red"), value: "#c0392b" },
        { name: i18nc("tile colour", "Pink"), value: "#b03575" },
        { name: i18nc("tile colour", "Purple"), value: "#8e44ad" },
        { name: i18nc("tile colour", "Slate"), value: "#34495e" }
    ]
    // a small square of colour, as a picture for a menu item
    function swatch(c) {
        const hex = c === "accent" ? String(Kirigami.Theme.highlightColor) : c
        return "data:image/svg+xml;utf8," + encodeURIComponent(
            '<svg xmlns="http://www.w3.org/2000/svg" width="16" height="16"><rect x="1" y="1" width="14" height="14" rx="2" fill="'
            + hex + '" stroke="#ffffff" stroke-opacity="0.5"/></svg>')
    }

    // right-click the background
    PlasmaComponents.Menu {
        id: boardMenu
        property int group: 0
        onAboutToShow: board.start.popupShown(this)
        onAboutToHide: board.start.popupHidden(this)
        PlasmaComponents.Menu {
            id: boardAddMenu
            title: i18n("Add Tile")
            icon.name: "list-add"
            onAboutToShow: board.start.popupShown(this)
            onAboutToHide: board.start.popupHidden(this)
            Instantiator {
                model: board.start.addableTiles
                delegate: PlasmaComponents.MenuItem {
                    required property string modelData
                    text: board.start.tileTypes[modelData].name
                    icon.name: board.start.tileTypes[modelData].icon
                    onTriggered: board.addLiveTile(boardMenu.group, modelData)
                }
                onObjectAdded: (i, o) => boardAddMenu.insertItem(i, o)
                onObjectRemoved: (i, o) => boardAddMenu.removeItem(o)
            }
        }
        PlasmaComponents.MenuItem {
            text: i18n("Add Group")
            icon.name: "folder-new"
            onTriggered: board.addGroup()
        }
        PlasmaComponents.MenuItem {
            text: board.zoomedOut ? i18n("Zoom In") : i18n("Zoom Out")
            icon.name: board.zoomedOut ? "zoom-in" : "zoom-out"
            onTriggered: board.zoomedOut ? board.zoomIn(-1) : board.zoomOut()
        }
        PlasmaComponents.MenuSeparator {}
        PlasmaComponents.MenuItem {
            text: i18n("Personalize…")
            icon.name: "configure"
            onTriggered: board.start.configureWidgets()
        }
    }
    function sizeName(s) {
        if (s[0] === 1 && s[1] === 1) return i18nc("tile size", "Small")
        if (s[0] === 2 && s[1] === 1) return i18nc("tile size", "Wide")
        if (s[0] === 2 && s[1] === 2) return i18nc("tile size", "Large")
        if (s[0] === 4 && s[1] === 1) return i18nc("tile size", "Long")
        if (s[0] === 4 && s[1] === 2) return i18nc("tile size", "Extra large")
        return i18nc("tile size: columns × rows", "%1 × %2", s[0], s[1])
    }

    PlasmaComponents.Menu {
        id: groupMenu
        onAboutToShow: board.start.popupShown(this)
        onAboutToHide: board.start.popupHidden(this)
        property int group: -1
        signal renameRequested(int gi)
        function openFor(gi, item, at) { group = gi; popup(item, at ? at.x : 0, at ? at.y : item.height) }
        PlasmaComponents.MenuItem {
            text: i18n("Rename Group")
            icon.name: "edit-rename"
            onTriggered: groupMenu.renameRequested(groupMenu.group)
        }
        PlasmaComponents.Menu {
            id: addMenu
            onAboutToShow: board.start.popupShown(this)
            onAboutToHide: board.start.popupHidden(this)
            title: i18n("Add Tile")
            icon.name: "list-add"
            Instantiator {
                model: board.start.addableTiles
                delegate: PlasmaComponents.MenuItem {
                    required property string modelData
                    text: board.start.tileTypes[modelData].name
                    icon.name: board.start.tileTypes[modelData].icon
                    onTriggered: board.addLiveTile(groupMenu.group, modelData)
                }
                onObjectAdded: (i, o) => addMenu.insertItem(i, o)
                onObjectRemoved: (i, o) => addMenu.removeItem(o)
            }
        }
        PlasmaComponents.MenuItem {
            text: i18n("Add Group")
            icon.name: "folder-new"
            onTriggered: board.addGroup()
        }
        PlasmaComponents.MenuSeparator {}
        PlasmaComponents.MenuItem {
            text: i18n("Move Group Left")
            icon.name: "go-previous"
            enabled: groupMenu.group > 0
            onTriggered: board.moveGroup(groupMenu.group, groupMenu.group - 1)
        }
        PlasmaComponents.MenuItem {
            text: i18n("Move Group Right")
            icon.name: "go-next"
            enabled: groupMenu.group < board.start.groups.length - 1
            onTriggered: board.moveGroup(groupMenu.group, groupMenu.group + 1)
        }
        PlasmaComponents.MenuSeparator {}
        PlasmaComponents.MenuItem {
            text: i18n("Remove Group")
            icon.name: "edit-delete"
            onTriggered: board.removeGroup(groupMenu.group)
        }
    }
}
