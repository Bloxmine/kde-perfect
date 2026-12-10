import QtQuick
import QtQuick.Layouts

import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami

// The panel button: opens and closes the start screen.
MouseArea {
    id: button
    required property var start

    readonly property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical
    Layout.minimumWidth: vertical ? -1 : height
    Layout.maximumWidth: vertical ? Infinity : height
    Layout.minimumHeight: vertical ? width : -1
    Layout.maximumHeight: vertical ? width : Infinity

    hoverEnabled: true
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: i18n("Perfect Start")
    onClicked: start.toggle()
    Keys.onPressed: event => {
        if ([Qt.Key_Space, Qt.Key_Enter, Qt.Key_Return, Qt.Key_Select].indexOf(event.key) >= 0) {
            start.toggle()
            event.accepted = true
        }
    }
    Component.onCompleted: start.button = button

    Kirigami.Icon {
        anchors.fill: parent
        source: Plasmoid.icon
        active: button.containsMouse || button.start.menuOpen
    }
}
