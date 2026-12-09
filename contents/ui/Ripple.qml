import QtQuick

import org.kde.kirigami as Kirigami

// A soft circle that grows from where its parent was pressed, then fades. It only watches
// presses (a passive handler), so the parent's own clicks and drags work as before.
// Off when the menu's animations are off.
Item {
    id: ripple
    property var menu
    property color color: Kirigami.Theme.textColor
    readonly property bool on: !menu || menu.animate
    anchors.fill: parent
    clip: true
    z: 100

    PointHandler {
        id: point
        enabled: ripple.on
        acceptedButtons: Qt.LeftButton
        onActiveChanged: if (active) ripple.start(point.point.position)
    }

    function start(p) {
        circle.cx = p.x
        circle.cy = p.y
        grow.restart()
    }

    Rectangle {
        id: circle
        property real cx: 0
        property real cy: 0
        readonly property real r: Math.hypot(Math.max(cx, ripple.width - cx), Math.max(cy, ripple.height - cy))
        x: cx - r
        y: cy - r
        width: r * 2
        height: width
        radius: r
        color: ripple.color
        opacity: 0
        scale: 0
    }
    ParallelAnimation {
        id: grow
        NumberAnimation { target: circle; property: "scale"; from: 0.05; to: 1; duration: Kirigami.Units.longDuration * 2; easing.type: Easing.OutCubic }
        SequentialAnimation {
            PropertyAction { target: circle; property: "opacity"; value: 0.16 }
            PauseAnimation { duration: Kirigami.Units.longDuration }
            NumberAnimation { target: circle; property: "opacity"; to: 0; duration: Kirigami.Units.longDuration * 2 }
        }
    }
}
