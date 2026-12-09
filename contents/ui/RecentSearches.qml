import QtQuick
import QtQuick.Layouts

import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami

// What you searched for lately, as chips under the empty search field. Click one to search again.
Flow {
    id: recent
    required property var menu
    readonly property var history: Array.from(menu.cfg.searchHistory || []).slice(0, 6)
    visible: menu.cfg.rememberSearches && !menu.searching && history.length > 0
    spacing: Kirigami.Units.smallSpacing

    Repeater {
        model: recent.history
        delegate: Chip {
            required property string modelData
            text: modelData
            iconName: "edit-undo-symbolic"
            onClicked: recent.menu.searchText = modelData
            Accessible.name: i18n("Search again for %1", modelData)
        }
    }
    Chip {
        iconName: "edit-clear-history"
        onClicked: recent.menu.forgetSearches()
        Accessible.name: i18n("Forget recent searches")
        PlasmaComponents.ToolTip.text: Accessible.name
        PlasmaComponents.ToolTip.visible: hovered
    }
}
