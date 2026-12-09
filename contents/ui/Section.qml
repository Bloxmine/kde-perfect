import QtQuick
import QtQuick.Layouts

import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami

// A collapsible block on the right: "⌄ Title ............ [extra] [More ›]"
ColumnLayout {
    id: section
    required property var menu
    required property string key          // widgets / pinned / games / recent
    property string title
    property bool showMore: false         // a "More/Less" button
    property bool expandedMore: false
    default property alias content: body.data
    property alias headerExtras: extras.data

    readonly property bool collapsed: Array.from(menu.cfg.collapsedSections || []).indexOf(key) >= 0
    function setCollapsed(v) {
        let list = Array.from(menu.cfg.collapsedSections || []).filter(k => k !== key)
        if (v) list.push(key)
        menu.cfg.collapsedSections = list
    }

    spacing: Kirigami.Units.smallSpacing

    RowLayout {
        Layout.fillWidth: true
        spacing: Kirigami.Units.smallSpacing

        PlasmaComponents.ToolButton {
            icon.source: section.menu.sym(section.collapsed ? "arrow-right-symbolic" : "arrow-down-symbolic")
            icon.color: Kirigami.Theme.textColor
            text: section.title
            font.weight: Font.DemiBold
            font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.15
            display: PlasmaComponents.AbstractButton.TextBesideIcon
            onClicked: section.setCollapsed(!section.collapsed)
            Accessible.description: section.collapsed ? i18n("Expand") : i18n("Collapse")
        }
        Item { Layout.fillWidth: true }
        RowLayout { id: extras; visible: !section.collapsed; spacing: Kirigami.Units.smallSpacing }
        PlasmaComponents.Button {
            visible: section.showMore && !section.collapsed
            text: section.expandedMore ? i18n("Less") : i18n("More")
            icon.source: section.menu.sym(section.expandedMore ? "arrow-up-symbolic" : "arrow-right-symbolic")
            icon.color: Kirigami.Theme.textColor
            flat: true
            onClicked: section.expandedMore = !section.expandedMore
        }
    }

    Item {
        id: body
        visible: !section.collapsed
        Layout.fillWidth: true
        implicitHeight: childrenRect.height
    }
}
