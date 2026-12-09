import QtQuick
import QtQuick.Layouts

import org.kde.plasma.plasmoid
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami

// The popup: [rail | search + all apps | sections or search results]
FocusScope {
    id: view
    required property var menu
    readonly property var cfg: menu.cfg

    Layout.preferredWidth: Kirigami.Units.gridUnit * cfg.popupWidth
    Layout.preferredHeight: Kirigami.Units.gridUnit * cfg.popupHeight
    Layout.minimumWidth: Kirigami.Units.gridUnit * 30
    Layout.minimumHeight: Kirigami.Units.gridUnit * 24

    // optional colour over the Plasma style's (blurred) popup background
    Rectangle {
        anchors.fill: parent
        anchors.margins: -Kirigami.Units.smallSpacing
        radius: Kirigami.Units.cornerRadius
        color: view.cfg.tintColor
        opacity: view.cfg.tintOpacity / 100
        visible: view.cfg.tintOpacity > 0
    }

    RowLayout {
        anchors.fill: parent
        spacing: 0

        NavRail {
            menu: view.menu
            Layout.fillHeight: true
        }

        AppsColumn {
            id: apps
            menu: view.menu
            visible: view.cfg.showAppsColumn
            Layout.fillHeight: true
            Layout.preferredWidth: Kirigami.Units.gridUnit * 15
            onMoveRight: rightPane.forceActiveFocus()
        }

        Rectangle {
            visible: apps.visible
            Layout.fillHeight: true
            Layout.topMargin: Kirigami.Units.largeSpacing
            Layout.bottomMargin: Kirigami.Units.largeSpacing
            implicitWidth: 1
            color: Kirigami.Theme.textColor
            opacity: 0.15
        }

        RightPane {
            id: rightPane
            menu: view.menu
            Layout.fillWidth: true
            Layout.fillHeight: true
            // without the apps column the search field lives here
            showSearchField: !view.cfg.showAppsColumn
            onFocusSearch: view.focusSearch()
        }
    }

    // where drags of apps start from (see AppDrag.qml)
    Item {
        id: dragSource
        Drag.dragType: Drag.Automatic
        Drag.supportedActions: Qt.CopyAction | Qt.MoveAction
        Drag.onDragFinished: dropAction => { dragSource.Drag.active = false }
    }

    function focusSearch() {
        if (apps.visible) apps.focusSearch()
        else rightPane.focusSearchField()
    }

    // typing anywhere searches; Esc clears the search, then closes
    Keys.priority: Keys.AfterItem
    Keys.onPressed: event => {
        if (event.key === Qt.Key_Escape) {
            if (menu.searching) menu.searchText = ""
            else menu.close()
            event.accepted = true
        } else if (event.text.length && event.text.trim().length && !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))) {
            menu.searchText += event.text
            focusSearch()
            event.accepted = true
        }
    }

    Connections {
        target: view.menu
        function onExpandedChanged() {
            if (view.menu.expanded) view.focusSearch()
        }
    }
    Component.onCompleted: {
        menu.dragSource = dragSource
        focusSearch()
        console.log("perfectmenu: debugGrabPath", cfg.debugGrabPath)
        if (cfg.debugGrabPath) grabTimer.start()
    }

    // development aid: save a picture of the menu (see the Development config group)
    Timer {
        id: grabTimer
        interval: 3500
        onTriggered: {
            const ok = view.grabToImage(r => console.log("perfectmenu: grab saved", r.saveToFile(view.cfg.debugGrabPath)))
            console.log("perfectmenu: grab started", ok, view.width, view.height, view.visible)
        }
    }
}
