import QtQuick
import QtQuick.Controls
import org.kde.kirigami as Kirigami

// Fades a scroll bar out when it isn't needed: it shows while the view scrolls (wheel, drag,
// touch, keys) or while you point at it, and goes away shortly after.
// Usage: AutoHide { view: scrollView }   (a QtQuick.Controls ScrollView)
Item {
    id: helper
    property var view: null
    readonly property var bar: view ? view.ScrollBar.vertical : null
    readonly property var flickable: view ? view.contentItem : null
    readonly property bool held: !!bar && (bar.hovered || bar.pressed)

    visible: false
    function show() {
        if (!bar) return
        fade.stop()
        if (bar.opacity < 1) appear.restart()
        hideTimer.restart()
    }
    onBarChanged: if (bar) bar.opacity = 0
    onHeldChanged: show()
    Connections {
        target: helper.flickable
        ignoreUnknownSignals: true
        function onContentYChanged() { helper.show() }
    }
    Timer {
        id: hideTimer
        interval: 900
        onTriggered: {
            if (helper.held || (helper.flickable && helper.flickable.moving)) { restart(); return }
            appear.stop(); fade.restart()
        }
    }
    NumberAnimation { id: appear; target: helper.bar; property: "opacity"; to: 1; duration: Kirigami.Units.shortDuration }
    NumberAnimation { id: fade; target: helper.bar; property: "opacity"; to: 0; duration: Kirigami.Units.longDuration }
}
