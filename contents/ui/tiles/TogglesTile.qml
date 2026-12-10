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
                // on a light highlight (white), Plasma's checked frame would leave light text on
                // white: draw a solid pill with dark text and icon instead
                readonly property bool lightOn: checked && Kirigami.ColorUtils.brightnessForColor(Kirigami.Theme.highlightColor) === Kirigami.ColorUtils.Light
                Rectangle {
                    visible: btn.lightOn
                    z: 1
                    anchors.fill: parent
                    radius: Kirigami.Units.cornerRadius
                    color: Qt.alpha(Kirigami.Theme.highlightColor, btn.hovered ? 1 : 0.9)
                    RowLayout {
                        anchors.centerIn: parent
                        width: Math.min(implicitWidth, parent.width - Kirigami.Units.smallSpacing * 2)
                        spacing: Kirigami.Units.smallSpacing
                        Kirigami.Icon {
                            source: btn.icon.name
                            color: Kirigami.Theme.highlightedTextColor
                            Layout.preferredWidth: Kirigami.Units.iconSizes.smallMedium
                            Layout.preferredHeight: Kirigami.Units.iconSizes.smallMedium
                        }
                        PlasmaComponents.Label {
                            visible: btn.display !== PlasmaComponents.AbstractButton.IconOnly
                            Layout.fillWidth: true
                            text: btn.text
                            color: Kirigami.Theme.highlightedTextColor
                            elide: Text.ElideRight
                        }
                    }
                }
                onClicked: {
                    t.toggle()
                    // a checkable button flips itself; let the backend decide instead
                    checked = Qt.binding(() => btn.t !== null && btn.t.on)
                }
            }
        }
    }
}
