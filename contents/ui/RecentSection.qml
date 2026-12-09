import QtQuick
import QtQuick.Layouts

import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.extras as PlasmaExtras
import org.kde.kirigami as Kirigami

// Recently opened files, two per row.
Section {
    id: section
    key: "recent"
    title: i18n("Recent")
    readonly property var model: menu.recentDocsModel
    readonly property int count: model ? model.count : 0
    readonly property int shown: expandedMore ? Math.min(count, 24) : Math.min(count, menu.cfg.recentShown)
    showMore: count > menu.cfg.recentShown

    PlasmaComponents.Label {
        visible: section.count === 0
        width: parent.width
        opacity: 0.7
        text: i18n("No recent files.")
    }

    GridView {
        id: grid
        visible: section.count > 0
        width: parent.width
        height: Math.ceil(section.shown / 2) * cellHeight
        model: section.model
        interactive: false
        clip: true
        cellWidth: Math.floor(width / 2)
        cellHeight: Kirigami.Units.iconSizes.medium + Kirigami.Units.smallSpacing * 4
        currentIndex: -1
        keyNavigationEnabled: true
        activeFocusOnTab: true
        highlightMoveDuration: 0
        highlight: PlasmaExtras.Highlight { pressed: grid.currentItem ? grid.currentItem.down : false }
        onActiveFocusChanged: if (activeFocus && currentIndex < 0) currentIndex = 0
        Keys.onReturnPressed: if (currentIndex >= 0) section.menu.trigger(model, currentIndex)
        Keys.onEnterPressed: if (currentIndex >= 0) section.menu.trigger(model, currentIndex)
        Keys.onMenuPressed: if (currentItem) currentItem.openMenu()

        delegate: PlasmaComponents.ItemDelegate {
            id: item
            required property int index
            required property var model
            width: grid.cellWidth
            height: grid.cellHeight
            visible: index < section.shown
            hoverEnabled: true
            background: null   // the grid's highlight outlines the current file
            onHoveredChanged: { if (hovered) grid.currentIndex = index; else if (!grid.activeFocus && grid.currentIndex === index) grid.currentIndex = -1 }
            Accessible.name: model.display
            onClicked: section.menu.trigger(grid.model, index)
            function openMenu() { ctx.openFor(grid.model, index, "", model.actionList) }
            onPressAndHold: openMenu()
            TapHandler {
                acceptedButtons: Qt.RightButton
                onTapped: item.openMenu()
            }

            contentItem: RowLayout {
                spacing: Kirigami.Units.largeSpacing
                Kirigami.Icon {
                    source: item.model.decoration
                    Layout.preferredWidth: Kirigami.Units.iconSizes.medium
                    Layout.preferredHeight: Kirigami.Units.iconSizes.medium
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    PlasmaComponents.Label {
                        Layout.fillWidth: true
                        text: item.model.display
                        elide: Text.ElideMiddle
                    }
                    PlasmaComponents.Label {
                        Layout.fillWidth: true
                        text: item.model.description || ""
                        visible: text.length > 0
                        elide: Text.ElideMiddle
                        font: Kirigami.Theme.smallFont
                        opacity: 0.7
                    }
                }
            }
        }
    }

    AppContextMenu { id: ctx; menu: section.menu }
}
