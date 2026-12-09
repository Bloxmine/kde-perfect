import QtQuick
import QtQuick.Layouts

import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami

// Quick toggles. Every toggle takes one column × half a row, so a 2×½ tile holds two and a
// 4×1 tile holds eight. Which ones, and their order, is set under Configure → Widgets.
Item {
    id: tile
    property var menu
    property int cols: 2
    property int rows: 1

    readonly property var toggles: menu ? menu.toggles : null
    function info(key) { return toggles ? toggles.info(key) : null }

    readonly property var keys: String(menu ? menu.cfg.toggles : "").split(",").map(s => s.trim())
                                .filter(k => k.length > 0).slice(0, cols * rows)

    function activate() { if (grid.children.length > 0) grid.children[0].forceActiveFocus() }

    GridLayout {
        id: grid
        anchors.fill: parent
        anchors.margins: Kirigami.Units.smallSpacing
        columns: tile.cols
        rowSpacing: Kirigami.Units.smallSpacing
        columnSpacing: Kirigami.Units.smallSpacing

        Repeater {
            model: tile.keys
            delegate: PlasmaComponents.ToolButton {
                id: btn
                required property string modelData
                readonly property var t: tile.info(modelData)
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 1
                Layout.preferredHeight: 1
                visible: t !== null
                enabled: t !== null && t.available
                checkable: true
                checked: t !== null && t.on
                icon.name: t ? t.icon : ""
                text: t ? t.label : ""
                // label only when there is room for it
                display: width > Kirigami.Units.gridUnit * 5 ? PlasmaComponents.AbstractButton.TextBesideIcon
                                                             : PlasmaComponents.AbstractButton.IconOnly
                PlasmaComponents.ToolTip.text: text
                PlasmaComponents.ToolTip.visible: hovered && display === PlasmaComponents.AbstractButton.IconOnly
                Accessible.name: text
                onClicked: {
                    t.toggle()
                    // a checkable button flips itself; let the backend decide instead
                    checked = Qt.binding(() => btn.t !== null && btn.t.on)
                }
            }
        }
    }
}
