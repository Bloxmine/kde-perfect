import QtQuick

import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami

// A page of groups side by side that scrolls sideways: with the mouse wheel, a swipe, by
// dragging the background, or the arrows at the edges. Clicking the background closes the screen.
Item {
    id: scroller
    required property var start
    property real side: 0                      // room left and right of the groups
    default property alias groups: row.data
    property alias spacing: row.spacing
    readonly property alias flickable: flick

    function scrollBy(dx) {
        const to = Math.max(0, Math.min(flick.contentWidth - flick.width, (anim.running ? anim.to : flick.contentX) + dx))
        anim.stop()
        anim.from = flick.contentX
        anim.to = to
        anim.start()
    }
    function reset() { anim.stop(); flick.contentX = 0 }
    // bring a part of the content (x, width in the groups' row) into view
    function ensureVisible(x, w) {
        const left = x + scroller.side, right = left + w
        if (left < flick.contentX) scrollBy(left - flick.contentX - scroller.side)
        else if (right > flick.contentX + flick.width) scrollBy(right - flick.contentX - flick.width + scroller.side)
    }

    Flickable {
        id: flick
        anchors.fill: parent
        contentWidth: row.width + scroller.side * 2
        contentHeight: height
        flickableDirection: Flickable.HorizontalFlick
        boundsBehavior: Flickable.StopAtBounds
        clip: false

        // the background: click to close
        MouseArea {
            width: Math.max(flick.contentWidth, flick.width)
            height: flick.height
            onClicked: scroller.start.close()
        }
        Row {
            id: row
            x: scroller.side
            height: flick.height
            spacing: Kirigami.Units.gridUnit * 3
        }
    }
    NumberAnimation {
        id: anim
        target: flick
        property: "contentX"
        duration: Kirigami.Units.longDuration
        easing.type: Easing.OutCubic
    }
    // the mouse wheel scrolls sideways
    WheelHandler {
        parent: flick
        target: null
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            // a wheel goes up and down; a touchpad may go sideways too
            const d = Math.abs(event.angleDelta.x) > Math.abs(event.angleDelta.y) ? event.angleDelta.x : event.angleDelta.y
            if (event.pixelDelta.x !== 0 || event.pixelDelta.y !== 0) {
                const p = Math.abs(event.pixelDelta.x) > Math.abs(event.pixelDelta.y) ? event.pixelDelta.x : event.pixelDelta.y
                anim.stop()
                flick.contentX = Math.max(0, Math.min(flick.contentWidth - flick.width, flick.contentX - p))
            } else {
                scroller.scrollBy(-d / 120 * Kirigami.Units.gridUnit * 12)
            }
        }
    }

    // the arrows at the edges, while there is more that way
    component Edge: PlasmaComponents.ToolButton {
        property int direction: 1
        anchors.verticalCenter: parent.verticalCenter
        visible: direction > 0 ? flick.contentX < flick.contentWidth - flick.width - 1 : flick.contentX > 1
        icon.name: direction > 0 ? "go-next" : "go-previous"
        icon.width: Kirigami.Units.iconSizes.medium
        icon.height: Kirigami.Units.iconSizes.medium
        display: PlasmaComponents.AbstractButton.IconOnly
        text: direction > 0 ? i18n("Scroll right") : i18n("Scroll left")
        opacity: hovered ? 1 : 0.6
        onClicked: scroller.scrollBy(direction * flick.width * 0.8)
    }
    Edge {
        direction: 1
        anchors.right: parent.right
        anchors.rightMargin: Kirigami.Units.smallSpacing
    }
    Edge {
        direction: -1
        anchors.left: parent.left
        anchors.leftMargin: Kirigami.Units.smallSpacing
    }
}
