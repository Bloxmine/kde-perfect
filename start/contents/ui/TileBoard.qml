import QtQuick
import QtQuick.Controls as QQC2

import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami

// The start page: your groups of tiles. Each group fills as many columns as it needs, row by
// row, its rows filling the height of the screen. Right-click a tile to resize, move or remove
// it; drag it to move it; right-click a group's name to rename it or add tiles.
HScroller {
    id: board
    property real cell: 100                   // a small tile
    property real gap: 8
    property int rows: 4
    readonly property real step: cell + gap
    readonly property real titleHeight: Kirigami.Units.gridUnit * 2.2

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
                        onActiveFocusChanged: if (activeFocus) board.ensureVisible(group.x + x, width)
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
        function openFor(gi, ti, s, tileItem, at) {
            group = gi; tile = ti; spec = s
            popup(tileItem, at.x, at.y)
        }
        PlasmaComponents.MenuItem {
            visible: tileMenu.spec.type === "app" || tileMenu.spec.type === "place"
            height: visible ? implicitHeight : 0
            text: i18n("Open")
            icon.name: "document-open"
            onTriggered: board.activate(tileMenu.spec)
        }
        PlasmaComponents.MenuSeparator {
            visible: tileMenu.spec.type === "app" || tileMenu.spec.type === "place"
            height: visible ? implicitHeight : 0
        }
        // the sizes this kind of tile comes in
        Instantiator {
            model: tileMenu.info ? tileMenu.info.sizes : []
            delegate: PlasmaComponents.MenuItem {
                required property var modelData
                readonly property bool current: tileMenu.spec.w === modelData[0] && tileMenu.spec.h === modelData[1]
                text: board.sizeName(modelData)
                checkable: true
                checked: current
                onTriggered: board.setSize(tileMenu.group, tileMenu.tile, modelData[0], modelData[1])
            }
            onObjectAdded: (i, o) => tileMenu.insertItem(2 + i, o)
            onObjectRemoved: (i, o) => tileMenu.removeItem(o)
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
            text: i18n("Remove from Start")
            icon.name: "list-remove"
            onTriggered: board.removeTile(tileMenu.group, tileMenu.tile)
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
        function openFor(gi, item) { group = gi; popup(item, 0, item.height) }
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
            text: i18n("Remove Group")
            icon.name: "edit-delete"
            onTriggered: board.removeGroup(groupMenu.group)
        }
    }
}
