import QtQuick
import QtQuick.Layouts

import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami

// A launcher tile: big icon over a two-line label, for grids of Kicker model rows (Most used).
PlasmaComponents.ItemDelegate {
    id: tile
    required property var menu
    required property int index
    required property var model
    property bool current: false
    signal menuRequested()

    hoverEnabled: true
    // the grid draws the highlight (the same outline as the app list); no fill of our own
    background: null
    padding: Kirigami.Units.smallSpacing
    Accessible.name: model.display
    PlasmaComponents.ToolTip.text: model.description || model.display
    PlasmaComponents.ToolTip.visible: hovered && label.truncated
    PlasmaComponents.ToolTip.delay: Kirigami.Units.toolTipDelay * 2
    onPressAndHold: menuRequested()

    TapHandler {
        acceptedButtons: Qt.RightButton
        onTapped: tile.menuRequested()
    }

    contentItem: ColumnLayout {
        spacing: Kirigami.Units.smallSpacing
        Kirigami.Icon {
            id: tileIcon
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: Kirigami.Units.iconSizes.large
            Layout.preferredHeight: Kirigami.Units.iconSizes.large
            source: tile.model.decoration
            animated: false
        }
        PlasmaComponents.Label {
            id: label
            Layout.fillWidth: true
            Layout.fillHeight: true
            text: tile.model.display
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignTop
            wrapMode: Text.Wrap
            maximumLineCount: 2
            elide: Text.ElideRight
            font: Kirigami.Theme.smallFont
        }
    }

    Appear { menu: tile.menu; target: tile; index: tile.index }
    Ripple { menu: tile.menu }

    // drag to Pinned, the desktop or a panel
    AppDrag {
        menu: tile.menu
        favoriteId: tile.model.favoriteId || ""
        url: tile.model.url || ""
        iconItem: tileIcon
    }
}
