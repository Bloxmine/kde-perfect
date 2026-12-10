import QtQuick

// Put inside an app's delegate to drag the app: onto Pinned, the desktop, a panel or a file
// manager. Like Kickoff: the icon is grabbed first, then a real drag starts from one shared
// drag source (MenuView's), so it outlives the delegate.
// The handlers sit on the delegate itself (their parent), not on this item: since Qt 6.12 a
// mouse DragHandler in a child item takes the press, and the delegate's click never comes.
Item {
    id: drag
    required property var menu
    property string favoriteId
    property url url
    property Item iconItem: null         // what the drag looks like; the whole delegate if unset
    property bool touch: true            // also start drags with a finger
    readonly property bool active: mouseDrag.active || touchDrag.active

    function perform(handler) {
        const src = menu.dragSource
        if (!src) return
        if (!handler.active) {
            src.Drag.active = false
            src.Drag.imageSource = ""
            return
        }
        const u = String(drag.url) || menu.appUrl(drag.favoriteId)
        ;(iconItem || drag.parent).grabToImage(result => {
            if (!handler.active) return
            src.Drag.imageSource = result.url
            const data = { "application/x-perfectmenu-app": drag.favoriteId }
            if (u) data["text/uri-list"] = [u]
            src.Drag.mimeData = data
            src.Drag.active = true
        })
    }

    DragHandler {
        id: mouseDrag
        parent: drag.parent
        target: null
        enabled: drag.favoriteId !== ""
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad | PointerDevice.Stylus
        onActiveChanged: drag.perform(this)
    }
    DragHandler {
        id: touchDrag
        parent: drag.parent
        target: null
        enabled: drag.touch && drag.favoriteId !== ""
        acceptedDevices: PointerDevice.TouchScreen
        yAxis.enabled: false             // vertical swipes still scroll
        onActiveChanged: drag.perform(this)
    }
}
