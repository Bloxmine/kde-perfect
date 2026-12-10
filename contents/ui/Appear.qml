import QtQuick

import org.kde.kirigami as Kirigami

// Fades its parent in and lifts it a little each time the menu opens, slightly after the
// items before it (`index`). Off when the menu's animations are off.
QtObject {
    id: appear
    required property var menu
    required property Item target
    property int index: 0

    readonly property Translate shift: Translate {}
    Component.onCompleted: target.transform = [shift]

    readonly property Connections watch: Connections {
        target: appear.menu
        function onMenuOpenChanged() {
            if (appear.menu.menuOpen && appear.menu.animate) run.restart()
        }
    }
    readonly property SequentialAnimation run: SequentialAnimation {
        PropertyAction { target: appear.target; property: "opacity"; value: 0 }
        PropertyAction { target: appear.shift; property: "y"; value: Kirigami.Units.gridUnit * 0.6 }
        PauseAnimation { duration: Math.max(0, Math.min(appear.index, 15)) * 25 }
        ParallelAnimation {
            NumberAnimation { target: appear.target; property: "opacity"; to: 1; duration: Kirigami.Units.longDuration; easing.type: Easing.OutCubic }
            NumberAnimation { target: appear.shift; property: "y"; to: 0; duration: Kirigami.Units.longDuration; easing.type: Easing.OutCubic }
        }
    }
}
