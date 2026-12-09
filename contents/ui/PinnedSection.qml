import QtQuick
import QtQuick.Layouts

import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.extras as PlasmaExtras
import org.kde.kirigami as Kirigami

// Pinned apps (your Plasma favourites), and folders of them. Pin from any app's right-click
// menu or drag an app here from All apps. Drag a pinned app onto the middle of another to
// make a folder, or between apps to move it; Ctrl+arrows move the selected one.
Section {
    id: section
    key: "pinned"
    title: i18n("Pinned")
    readonly property var model: menu.favoritesModel
    readonly property int columns: Math.max(1, menu.cfg.pinnedColumns)
    readonly property int count: entries.length
    readonly property int shownRows: expandedMore ? Math.ceil(count / columns) : Math.min(menu.cfg.pinnedRows, Math.ceil(count / columns))
    showMore: count > menu.cfg.pinnedColumns * menu.cfg.pinnedRows

    function focusFirst() { grid.forceActiveFocus(); if (grid.currentIndex < 0) grid.currentIndex = 0 }

    // ---- favourites as a plain list ----------------------------------------------------
    property var favs: []               // [{row, id, name, icon, description, actions}]
    Instantiator {
        id: favInst
        model: section.model
        delegate: QtObject {
            required property int index
            required property var model
            readonly property var entry: ({ row: index, id: model.favoriteId || "", name: model.display || "",
                                            icon: model.decoration, description: model.description || "",
                                            actions: model.actionList, url: model.url || "" })
        }
        onObjectAdded: favTimer.restart()
        onObjectRemoved: favTimer.restart()
    }
    Connections {
        target: section.model
        ignoreUnknownSignals: true
        function onRowsMoved() { favTimer.restart() }
        function onDataChanged() { favTimer.restart() }
        function onModelReset() { favTimer.restart() }
    }
    Timer {
        id: favTimer
        interval: 0
        onTriggered: {
            const a = []
            for (let i = 0; i < favInst.count; i++) if (favInst.objectAt(i)) a.push(favInst.objectAt(i).entry)
            a.sort((x, y) => x.row - y.row)
            section.favs = a
        }
    }

    // ---- folders: [{name, apps: [favourite ids]}], shown where their first app is ----------
    readonly property var folders: {
        try { const f = JSON.parse(menu.cfg.pinnedFolders || "[]"); return Array.isArray(f) ? f : [] }
        catch (e) { return [] }
    }
    function saveFolders(list) {
        const pinned = favs.map(f => f.id)
        menu.cfg.pinnedFolders = JSON.stringify(list.map(F => ({ name: F.name, apps: F.apps.filter(id => pinned.indexOf(id) >= 0) }))
                                                    .filter(F => F.apps.length > 0))
    }
    function folderOf(id) { return folders.findIndex(F => F.apps.indexOf(id) >= 0) }

    // what the grid shows: apps not in a folder, and folders
    readonly property var entries: {
        const out = [], seen = {}
        for (const f of favs) {
            const fi = folderOf(f.id)
            if (fi < 0) { out.push({ folder: -1, app: f, ids: [f.id] }); continue }
            if (seen[fi]) continue
            seen[fi] = true
            const members = favs.filter(x => folders[fi].apps.indexOf(x.id) >= 0)
            out.push({ folder: fi, name: folders[fi].name, apps: members, ids: members.map(m => m.id) })
        }
        return out
    }

    // put the favourites in this order of ids, one move at a time
    function applyOrder(ids) {
        const cur = favs.map(f => f.id)
        for (let k = 0; k < ids.length; k++) {
            const p = cur.indexOf(ids[k])
            if (p < 0 || p === k) continue
            model.moveRow(p, k)
            cur.splice(k, 0, cur.splice(p, 1)[0])
        }
    }
    function moveEntry(from, to) {
        if (from === to || from < 0 || to < 0 || from >= entries.length || to >= entries.length) return
        const e = entries.slice()
        e.splice(to, 0, e.splice(from, 1)[0])
        applyOrder([].concat(...e.map(x => x.ids)))
        grid.currentIndex = to
    }
    // an app into a folder (or a new one with the app it was dropped on)
    function addToFolder(id, targetEntry) {
        const t = entries[targetEntry]
        if (!t || t.ids.indexOf(id) >= 0) return
        const list = folders.map(F => ({ name: F.name, apps: F.apps.filter(x => x !== id) }))
        if (t.folder >= 0) list[t.folder].apps.push(id)
        else list.push({ name: i18n("Folder"), apps: [t.app.id, id] })
        saveFolders(list)
        // keep the folder where it was: the app goes right after its last member
        const order = favs.map(f => f.id).filter(x => x !== id)
        order.splice(order.indexOf(t.ids[t.ids.length - 1]) + 1, 0, id)
        applyOrder(order)
    }
    function newFolderWith(id) {
        const list = folders.map(F => ({ name: F.name, apps: F.apps.filter(x => x !== id) }))
        list.push({ name: i18n("Folder"), apps: [id] })
        saveFolders(list)
    }
    function removeFromFolder(id) {
        saveFolders(folders.map(F => ({ name: F.name, apps: F.apps.filter(x => x !== id) })))
    }
    function renameFolder(fi, name) {
        const list = folders.map(F => ({ name: F.name, apps: F.apps.slice() }))
        if (list[fi]) { list[fi].name = name.trim() || i18n("Folder"); saveFolders(list) }
    }
    function ungroup(fi) { saveFolders(folders.filter((F, i) => i !== fi)) }

    function open(i) {
        const e = entries[i]
        if (!e) return
        if (e.folder >= 0) folderPopup.openFolder(e.folder)
        else menu.trigger(model, e.app.row)
    }
    function extrasFor(id) {
        const fi = folderOf(id)
        if (fi >= 0) return [{ text: i18n("Remove from Folder"), icon: "folder-remove", run: () => section.removeFromFolder(id) }]
        const out = folders.map((F, i) => ({ text: i18n("Add to “%1”", F.name), icon: "folder-add", run: () => section.addToFolder(id, section.entries.findIndex(e => e.folder === i)) }))
        out.push({ text: i18n("New Folder"), icon: "folder-new", run: () => section.newFolderWith(id) })
        return out
    }
    function openMenu(i) {
        const e = entries[i]
        if (!e) return
        if (e.folder >= 0) folderMenu.openFor(e.folder)
        else ctx.openFor(model, e.app.row, e.app.id, e.app.actions, extrasFor(e.app.id))
    }

    // ---- dropping: a pinned app (move or make a folder), or an app from elsewhere (pin it) ----
    // where a drop at p (in grid coordinates) goes: {index, into}, into = onto the middle of a tile
    function dropSpot(p) {
        const i = grid.indexAt(p.x, p.y + grid.contentY)
        if (i < 0) return { index: entries.length - 1, into: false }
        const cx = (i % columns) * grid.cellWidth, cy = Math.floor(i / columns) * grid.cellHeight - grid.contentY
        const fx = (p.x - cx) / grid.cellWidth, fy = (p.y - cy) / grid.cellHeight
        return { index: i, into: fx > 0.25 && fx < 0.75 && fy < 0.7 }
    }
    property int dropIndex: -1
    property bool dropInto: false
    function norm(id) { return String(id).replace(/^applications:/, "") }
    function dropApp(id, p) {
        dropIndex = -1
        if (!id) return
        // the same app may come as "applications:x.desktop" or "x.desktop"
        const pinned = favs.find(f => norm(f.id) === norm(id))
        if (pinned) id = pinned.id
        const spot = dropSpot(p)
        const from = entries.findIndex(e => e.folder < 0 && e.app.id === id)
        if (from >= 0) {
            if (spot.into && spot.index !== from) addToFolder(id, spot.index)
            else moveEntry(from, spot.index)
        } else if (pinned) {
            // out of a folder
            removeFromFolder(id)
        } else {
            // pin it: in the folder dropped on, or before the app dropped on
            const target = entries[spot.index]
            model.addFavorite(id, target ? favs.findIndex(f => f.id === target.ids[0]) : -1)
            if (spot.into && target) Qt.callLater(() => section.addToFolder(id, section.entries.findIndex(e => e.ids.indexOf(target.ids[0]) >= 0)))
        }
    }

    PlasmaComponents.Label {
        visible: section.count === 0
        width: parent.width
        wrapMode: Text.Wrap
        opacity: 0.7
        text: i18n("Nothing pinned yet. Right-click an app and choose “Pin to Menu”, or drag it here.")
    }

    GridView {
        id: grid
        visible: section.count > 0
        width: parent.width
        height: Math.max(1, section.shownRows) * cellHeight
        model: section.entries
        interactive: false
        clip: true
        cellWidth: Math.floor(width / section.columns)
        cellHeight: Kirigami.Units.iconSizes.large + Kirigami.Units.gridUnit * 2.6
        currentIndex: -1
        keyNavigationEnabled: true
        activeFocusOnTab: true
        highlightMoveDuration: 0
        highlight: PlasmaExtras.Highlight { pressed: grid.currentItem ? grid.currentItem.down : false }
        onActiveFocusChanged: if (activeFocus && currentIndex < 0) currentIndex = 0
        // a new list resets the selection to the first tile; only keyboard use should show one
        onModelChanged: if (!activeFocus) currentIndex = -1

        Keys.onPressed: event => {
            if (event.modifiers & Qt.ControlModifier) {
                const d = { [Qt.Key_Left]: -1, [Qt.Key_Right]: 1, [Qt.Key_Up]: -section.columns, [Qt.Key_Down]: section.columns }[event.key]
                if (d) { section.moveEntry(currentIndex, currentIndex + d); event.accepted = true }
            }
        }
        Keys.onReturnPressed: section.open(currentIndex)
        Keys.onEnterPressed: section.open(currentIndex)
        Keys.onMenuPressed: section.openMenu(currentIndex)

        delegate: PinnedTile {
            id: tile
            required property int index
            required property var modelData
            readonly property bool folder: modelData.folder >= 0
            readonly property string appId: folder ? "" : modelData.app.id
            width: grid.cellWidth
            Appear { menu: section.menu; target: tile; index: tile.index }
            Ripple { menu: section.menu }
            height: grid.cellHeight
            label: folder ? modelData.name : modelData.app.name
            iconSource: folder ? "" : modelData.app.icon
            tip: folder ? modelData.apps.map(a => a.name).join(", ") : modelData.app.description
            folderIcons: folder ? modelData.apps.map(a => a.icon) : null
            dropInto: section.dropIndex === index && section.dropInto
            onHoveredChanged: { if (hovered) grid.currentIndex = index; else if (!grid.activeFocus && grid.currentIndex === index) grid.currentIndex = -1 }
            onClicked: section.open(index)
            onMenuRequested: section.openMenu(index)
            opacity: mouseDrag.active || touchDrag.active ? 0.5 : 1

            // mouse: a real drag, so apps can also go to the desktop or a panel
            AppDrag {
                id: mouseDrag
                menu: section.menu
                favoriteId: tile.appId
                url: tile.folder ? "" : (tile.modelData.app.url || "")
                touch: false
            }

            // touch: drag inside the menu only
            DragHandler {
                id: touchDrag
                target: null
                enabled: !tile.folder
                acceptedDevices: PointerDevice.TouchScreen
                onCentroidChanged: if (active) {
                    const p = tile.mapToItem(grid, centroid.position.x, centroid.position.y)
                    const s = section.dropSpot(p)
                    section.dropIndex = s.index; section.dropInto = s.into && s.index !== tile.index
                }
                onActiveChanged: if (!active) {
                    const p = tile.mapToItem(grid, centroid.position.x, centroid.position.y)
                    section.dropApp(tile.appId, p)
                }
            }
        }

        DropArea {
            anchors.fill: parent
            keys: ["application/x-perfectmenu-app"]
            onPositionChanged: drag => {
                const s = section.dropSpot(Qt.point(drag.x, drag.y))
                section.dropIndex = s.index
                section.dropInto = s.into
            }
            onExited: section.dropIndex = -1
            onDropped: drop => {
                section.dropApp(drop.getDataAsString("application/x-perfectmenu-app"), Qt.point(drop.x, drop.y))
                drop.accept(Qt.MoveAction)
            }
        }
    }

    // an empty Pinned still takes apps dragged from the list
    DropArea {
        visible: section.count === 0
        width: parent.width
        height: Kirigami.Units.gridUnit * 3
        keys: ["application/x-perfectmenu-app"]
        onDropped: drop => { section.model.addFavorite(drop.getDataAsString("application/x-perfectmenu-app"), -1); drop.accept(Qt.CopyAction) }
    }

    AppContextMenu { id: ctx; menu: section.menu }

    PlasmaComponents.Menu {
        id: folderMenu
        property int folder: -1
        function openFor(fi) { folder = fi; popup() }
        PlasmaComponents.MenuItem {
            text: i18n("Open")
            icon.name: "folder-open"
            onTriggered: folderPopup.openFolder(folderMenu.folder)
        }
        PlasmaComponents.MenuItem {
            text: i18n("Rename…")
            icon.name: "edit-rename"
            onTriggered: { folderPopup.openFolder(folderMenu.folder); folderPopup.rename() }
        }
        PlasmaComponents.MenuItem {
            text: i18n("Ungroup")
            icon.name: "folder-remove"
            onTriggered: section.ungroup(folderMenu.folder)
        }
    }

    // ---- an open folder ---------------------------------------------------------------------
    PlasmaComponents.Popup {
        id: folderPopup
        property int folder: -1
        readonly property var entry: folder >= 0 ? (section.entries.find(e => e.folder === folder) || null) : null
        readonly property var apps: entry ? entry.apps : []
        readonly property int cols: Math.min(4, Math.max(2, apps.length))
        function openFolder(fi) { folder = fi; open(); folderGrid.forceActiveFocus(); folderGrid.currentIndex = 0 }
        function rename() { nameField.forceActiveFocus(); nameField.selectAll() }
        onAppsChanged: if (opened && apps.length === 0) close()

        modal: true
        focus: true
        x: Math.round((section.width - width) / 2)
        y: grid.y
        width: Math.min(section.width, cols * grid.cellWidth + padding * 2)
        padding: Kirigami.Units.largeSpacing

        contentItem: ColumnLayout {
            spacing: Kirigami.Units.smallSpacing
            RowLayout {
                Layout.fillWidth: true
                PlasmaComponents.TextField {
                    id: nameField
                    Layout.fillWidth: true
                    text: folderPopup.entry ? folderPopup.entry.name : ""
                    horizontalAlignment: Text.AlignHCenter
                    font.weight: Font.DemiBold
                    background: null
                    onEditingFinished: if (folderPopup.folder >= 0 && text !== (folderPopup.entry ? folderPopup.entry.name : "")) section.renameFolder(folderPopup.folder, text)
                    Keys.onDownPressed: folderGrid.forceActiveFocus()
                    Accessible.name: i18n("Folder name")
                }
                PlasmaComponents.ToolButton {
                    icon.name: "folder-remove"
                    display: PlasmaComponents.AbstractButton.IconOnly
                    text: i18n("Ungroup")
                    onClicked: { section.ungroup(folderPopup.folder); folderPopup.close() }
                    PlasmaComponents.ToolTip.text: text
                    PlasmaComponents.ToolTip.visible: hovered
                }
            }
            GridView {
                id: folderGrid
                Layout.preferredWidth: folderPopup.cols * grid.cellWidth
                Layout.preferredHeight: Math.ceil(folderPopup.apps.length / folderPopup.cols) * grid.cellHeight
                model: folderPopup.apps
                interactive: false
                cellWidth: grid.cellWidth
                cellHeight: grid.cellHeight
                keyNavigationEnabled: true
                highlightMoveDuration: 0
                highlight: PlasmaExtras.Highlight {}
                Keys.onReturnPressed: if (currentItem) currentItem.clicked()
                Keys.onEnterPressed: if (currentItem) currentItem.clicked()
                Keys.onMenuPressed: if (currentItem) currentItem.menuRequested()
                Keys.onUpPressed: event => { if (currentIndex < folderPopup.cols) nameField.forceActiveFocus(); else moveCurrentIndexUp() }
                delegate: PinnedTile {
                    required property int index
                    required property var modelData
                    width: folderGrid.cellWidth
                    height: folderGrid.cellHeight
                    label: modelData.name
                    iconSource: modelData.icon
                    tip: modelData.description
                    onHoveredChanged: if (hovered) folderGrid.currentIndex = index
                    onClicked: { folderPopup.close(); section.menu.trigger(section.model, modelData.row) }
                    onMenuRequested: ctx.openFor(section.model, modelData.row, modelData.id, modelData.actions, section.extrasFor(modelData.id))
                }
            }
        }
    }
}
