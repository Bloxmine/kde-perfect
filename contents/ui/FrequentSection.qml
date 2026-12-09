import QtQuick
import QtQuick.Layouts

import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.extras as PlasmaExtras
import org.kde.kirigami as Kirigami

// The apps you open most, learned by Plasma's activity tracking: one row, more with More.
Section {
    id: section
    key: "frequent"
    title: i18n("Most used")
    readonly property var model: menu.frequentModel
    readonly property int columns: Math.max(1, menu.cfg.pinnedColumns)
    readonly property int count: model ? Math.min(model.count, columns * 3) : 0
    readonly property int shownRows: expandedMore ? Math.ceil(count / columns) : Math.min(1, count)
    showMore: count > columns

    PlasmaComponents.Label {
        visible: section.count === 0
        width: parent.width
        wrapMode: Text.Wrap
        opacity: 0.7
        text: i18n("Apps you open often will show up here.")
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
        Keys.onReturnPressed: if (currentIndex >= 0) section.menu.trigger(model, currentIndex)
        Keys.onEnterPressed: if (currentIndex >= 0) section.menu.trigger(model, currentIndex)
        Keys.onMenuPressed: if (currentItem) currentItem.menuRequested()

        delegate: AppTile {
            menu: section.menu
            width: grid.cellWidth
            height: grid.cellHeight
            visible: index < section.count
            current: GridView.isCurrentItem
            onHoveredChanged: { if (hovered) grid.currentIndex = index; else if (!grid.activeFocus && grid.currentIndex === index) grid.currentIndex = -1 }
            onClicked: section.menu.trigger(grid.model, index)
            onMenuRequested: ctx.openFor(grid.model, index, model.favoriteId, model.actionList)
        }
    }

    AppContextMenu { id: ctx; menu: section.menu }
}
