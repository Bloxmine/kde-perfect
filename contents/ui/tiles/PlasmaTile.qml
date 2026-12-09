import QtQuick

import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami

// A real Plasma widget in the grid. It is an applet of the menu (a containment); this tile
// borrows its item while shown and hands it back when it goes away.
Item {
    id: tile
    required property var menu
    property int cols: 2
    property int rows: 2
    property var spec: ({})

    readonly property var applet: { menu.appletsRevision; return menu.appletById(spec.applet) }
    property Item appletItem: null

    function attach() {
        const it = menu.appletItem(applet)
        if (it === appletItem) return
        detach()
        if (!it) return
        it.parent = area
        it.anchors.fill = area
        it.visible = true
        appletItem = it
    }
    function detach() {
        if (appletItem && appletItem.parent === area) menu.releaseAppletItem(appletItem)
        appletItem = null
    }
    onAppletChanged: attach()
    Component.onCompleted: attach()
    Component.onDestruction: detach()

    Item {
        id: area
        anchors.fill: parent
        anchors.margins: Kirigami.Units.smallSpacing
    }

    // the applet is gone (removed elsewhere, or its plugin uninstalled)
    PlasmaComponents.Label {
        visible: !tile.applet
        anchors.centerIn: parent
        width: parent.width - Kirigami.Units.largeSpacing * 2
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        opacity: 0.7
        text: i18n("This widget is no longer there. Right-click to remove it.")
    }
}
