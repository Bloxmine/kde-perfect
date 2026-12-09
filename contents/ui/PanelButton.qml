import QtQuick
import QtQuick.Layouts

import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami

// The button in the panel, and the menu's popup. Plasma makes this popup for a plain applet;
// a containment has to bring its own (the same kind, so it looks and behaves the same).
// Click opens the menu; long-press or middle-click opens it on Games.
MouseArea {
    id: button
    required property var menu

    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
    property bool wasExpanded: false
    property bool held: false
    onPressed: { wasExpanded = menu.expanded; held = false }
    onPressAndHold: { held = true; menu.openOnPage(1) }
    onClicked: mouse => {
        if (held) return
        if (mouse.button === Qt.MiddleButton) menu.openOnPage(1)
        else menu.expanded = !wasExpanded
    }
    // square in a panel, like Plasma's own buttons
    Layout.minimumWidth: Plasmoid.formFactor === PlasmaCore.Types.Horizontal ? height : 0
    Layout.minimumHeight: Plasmoid.formFactor === PlasmaCore.Types.Vertical ? width : 0
    Layout.maximumWidth: Plasmoid.formFactor === PlasmaCore.Types.Horizontal ? height : Infinity
    Layout.maximumHeight: Plasmoid.formFactor === PlasmaCore.Types.Vertical ? width : Infinity
    activeFocusOnTab: true
    Keys.onPressed: event => {
        if ([Qt.Key_Space, Qt.Key_Enter, Qt.Key_Return, Qt.Key_Select].indexOf(event.key) >= 0) {
            menu.expanded = !menu.expanded
            event.accepted = true
        }
    }
    Accessible.role: Accessible.Button
    Accessible.name: Plasmoid.title
    Accessible.description: menu.toolTipSubText

    Kirigami.Icon {
        anchors.fill: parent
        source: Plasmoid.icon
        active: button.containsMouse || button.menu.expanded
    }

    PlasmaCore.AppletPopup {
        id: popup
        // no appletInterface: with one, the popup is placed by the containment's own (empty)
        // geometry and ends up in the middle of the screen. The menu sizes itself.
        visualParent: button
        popupDirection: {
            switch (Plasmoid.location) {
            case PlasmaCore.Types.TopEdge: return Qt.BottomEdge
            case PlasmaCore.Types.LeftEdge: return Qt.RightEdge
            case PlasmaCore.Types.RightEdge: return Qt.LeftEdge
            default: return Qt.TopEdge
            }
        }
        margin: (Plasmoid.containmentDisplayHints & PlasmaCore.Types.ContainmentPrefersFloatingApplets) ? Kirigami.Units.largeSpacing : 0
        floating: Plasmoid.location === PlasmaCore.Types.Floating
        removeBorderStrategy: Plasmoid.location === PlasmaCore.Types.Floating
            ? PlasmaCore.AppletPopup.AtScreenEdges
            : PlasmaCore.AppletPopup.AtScreenEdges | PlasmaCore.AppletPopup.AtPanelEdges
        backgroundHints: (Plasmoid.containmentDisplayHints & PlasmaCore.Types.ContainmentPrefersOpaqueBackground)
            ? PlasmaCore.AppletPopup.SolidBackground : PlasmaCore.AppletPopup.StandardBackground
        hideOnWindowDeactivate: true
        visible: button.menu.expanded

        property int oldStatus: PlasmaCore.Types.UnknownStatus
        onVisibleChanged: {
            if (visible) {
                // keeps an auto-hiding panel shown while the menu is open
                oldStatus = Plasmoid.status
                Plasmoid.status = PlasmaCore.Types.RequiresAttentionStatus
                requestActivate()
            } else {
                Plasmoid.status = oldStatus
                // a little later, so a click on the button that closed it doesn't reopen it
                expandedSync.restart()
            }
        }

        mainItem: Item {
            id: holder
            implicitWidth: view.Layout.preferredWidth
            implicitHeight: view.Layout.preferredHeight
            Layout.minimumWidth: view.Layout.minimumWidth
            Layout.minimumHeight: view.Layout.minimumHeight
            focus: true
            onActiveFocusChanged: if (activeFocus) view.forceActiveFocus()
            MenuView {
                id: view
                menu: button.menu
                anchors.fill: parent
            }
        }
    }
    Timer {
        id: expandedSync
        interval: 100
        onTriggered: button.menu.expanded = popup.visible
    }
}
