import QtQuick
import QtQuick.Templates as T

import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami

// A small rounded button: search filters, recent searches, game filters.
T.AbstractButton {
    id: chip
    property string iconName: ""
    implicitWidth: row.implicitWidth + Kirigami.Units.largeSpacing * 2
    implicitHeight: Math.max(row.implicitHeight + Kirigami.Units.smallSpacing * 2, Kirigami.Units.gridUnit * 1.4)
    hoverEnabled: true
    activeFocusOnTab: true
    Accessible.role: checkable ? Accessible.CheckBox : Accessible.Button
    Accessible.name: text

    background: Rectangle {
        radius: height / 2
        color: chip.checked ? Qt.alpha(Kirigami.Theme.highlightColor, chip.hovered ? 0.5 : 0.38)
                            : Qt.alpha(Kirigami.Theme.textColor, chip.down ? 0.2 : chip.hovered ? 0.13 : 0.07)
        border.width: chip.visualFocus ? 1 : 0
        border.color: Kirigami.Theme.highlightColor
    }
    contentItem: Item {
        Row {
            id: row
            anchors.centerIn: parent
            spacing: Kirigami.Units.smallSpacing
            Kirigami.Icon {
                visible: chip.iconName !== ""
                source: chip.iconName
                width: Kirigami.Units.iconSizes.small
                height: width
                anchors.verticalCenter: parent.verticalCenter
            }
            PlasmaComponents.Label {
                text: chip.text
                font: Kirigami.Theme.smallFont
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }
    Keys.onReturnPressed: clicked()
    Keys.onEnterPressed: clicked()
}
