import QtQuick
import QtQuick.Layouts

import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.extras as PlasmaExtras
import org.kde.kirigami as Kirigami

// Pinned apps (your Plasma favourites). Pin from any app's right-click menu.
// Ctrl+arrows (or drag) moves a pinned app.
Section {
    id: section
    key: "pinned"
    title: i18n("Pinned")
    readonly property var model: menu.favoritesModel
    readonly property int count: model ? model.count : 0
    readonly property int columns: Math.max(1, menu.cfg.pinnedColumns)
    readonly property int shownRows: expandedMore ? Math.ceil(count / columns) : Math.min(menu.cfg.pinnedRows, Math.ceil(count / columns))
    showMore: count > menu.cfg.pinnedColumns * menu.cfg.pinnedRows

    function focusFirst() { grid.forceActiveFocus(); if (grid.currentIndex < 0) grid.currentIndex = 0 }

    PlasmaComponents.Label {
        visible: section.count === 0
        width: parent.width
        wrapMode: Text.Wrap
        opacity: 0.7
        text: i18n("Nothing pinned yet. Right-click an app and choose “Pin to Menu”.")
    }

    GridView {
        id: grid
        visible: section.count > 0
        width: parent.width
        height: section.shownRows * cellHeight
        model: section.model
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

        function moveItem(from, to) {
            if (to < 0 || to >= count || from === to) return
            section.model.moveRow(from, to)
            currentIndex = to
        }
        Keys.onPressed: event => {
            if (event.modifiers & Qt.ControlModifier) {
                const d = { [Qt.Key_Left]: -1, [Qt.Key_Right]: 1, [Qt.Key_Up]: -section.columns, [Qt.Key_Down]: section.columns }[event.key]
                if (d) { moveItem(currentIndex, currentIndex + d); event.accepted = true }
            }
        }
        Keys.onReturnPressed: if (currentIndex >= 0) section.menu.trigger(model, currentIndex)
        Keys.onEnterPressed: if (currentIndex >= 0) section.menu.trigger(model, currentIndex)
        Keys.onMenuPressed: if (currentItem) currentItem.openMenu()

        delegate: AppTile {
            id: tile
            menu: section.menu
            width: grid.cellWidth
            height: grid.cellHeight
            current: GridView.isCurrentItem
            onHoveredChanged: { if (hovered) grid.currentIndex = index; else if (!grid.activeFocus && grid.currentIndex === index) grid.currentIndex = -1 }
            onClicked: section.menu.trigger(grid.model, index)
            function openMenu() { ctx.openFor(grid.model, index, model.favoriteId, model.actionList) }
            onMenuRequested: openMenu()

            // drag onto another pinned app to move it there
            DragHandler {
                id: drag
                target: null
                acceptedDevices: PointerDevice.Mouse | PointerDevice.Stylus
                onActiveChanged: {
                    if (active) return
                    const p = tile.mapToItem(grid.contentItem, centroid.position.x, centroid.position.y)
                    const to = grid.indexAt(p.x, p.y)
                    if (to >= 0) grid.moveItem(tile.index, to)
                }
            }
            opacity: drag.active ? 0.5 : 1
        }
    }

    AppContextMenu { id: ctx; menu: section.menu }
}
