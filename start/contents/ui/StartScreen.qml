import QtQuick
import QtQuick.Layouts
import QtQuick.Effects

import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.private.kicker as Kicker
import org.kde.plasma.private.sessions as Sessions
import org.kde.kirigami as Kirigami
import org.kde.coreaddons as KCoreAddons

// The start screen: a full-screen window (as Plasma's Application Dashboard uses) with
//   start  recent  all                          [search] [power ▾] [you ▾]
//   Group            Group
//   [tiles…]         [tiles…]                   → scrolls sideways
// Colours come from your Plasma style's light-on-dark colour set, over your wallpaper.
Kicker.DashboardWindow {
    id: window
    required property var start
    readonly property var cfg: start.cfg

    visualParent: start.button
    backgroundColor: "black"
    keyEventProxy: start.editingText ? null : search

    // open and close with the menu state; Escape and the like close it too
    // (a property: the window's children all go to mainItem)
    property Connections follow: Connections {
        target: window.start
        function onMenuOpenChanged() {
            if (window.start.menuOpen !== window.visible) window.toggle()
        }
    }
    onVisibleChanged: {
        if (!visible) window.start.close()
        else {
            page = Math.max(0, Math.min(2, cfg.startPage))
            charms.shown = false
            screen.opened()
        }
    }
    // keys that work anywhere on the screen (the search field passes them on too):
    //   Ctrl+Tab / Ctrl+Shift+Tab  the next or last page
    //   Ctrl+minus / Ctrl+plus     zoom the start page out or in
    function commonKey(event) {
        if (!(event.modifiers & Qt.ControlModifier)) return
        if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) {
            start.searchText = ""
            page = (page + (event.key === Qt.Key_Backtab || (event.modifiers & Qt.ShiftModifier) ? 2 : 1)) % 3
            event.accepted = true
        } else if (event.key === Qt.Key_Minus || event.key === Qt.Key_Underscore) {
            start.searchText = ""
            page = 0
            pages.board.zoomOut()
            event.accepted = true
        } else if (event.key === Qt.Key_Plus || event.key === Qt.Key_Equal) {
            pages.board.zoomIn(-1)
            event.accepted = true
        }
    }
    // the menu on top, a name being typed, the search, and only then the screen
    onKeyEscapePressed: {
        if (start.popups.length) start.popups[start.popups.length - 1].close()
        else if (charms.shown) charms.shown = false
        else if (pages.board.zoomedOut) pages.board.zoomIn(-1)
        else if (start.editingText) start.cancelEditing()
        else if (start.searching) start.searchText = ""
        else start.close()
    }

    // 0 start, 1 recent, 2 all
    property int page: 0
    readonly property int shownPage: start.searching ? 3 : page

    mainItem: FocusScope {
        id: screen
        signal opened()
        anchors.fill: parent              // the window's own content item
        focus: true
        Keys.onPressed: event => window.commonKey(event)

        // light text on a dark background, in your Plasma style's colours; white text and
        // highlight when chosen (as in Perfect Menu)
        Kirigami.Theme.colorSet: Kirigami.Theme.Complementary
        Kirigami.Theme.inherit: false
        Kirigami.Theme.textColor: window.start.textColor
        Kirigami.Theme.highlightColor: window.start.customAccent ? window.start.accent : scheme.Kirigami.Theme.highlightColor
        Kirigami.Theme.focusColor: window.start.customAccent ? window.start.accent : scheme.Kirigami.Theme.focusColor
        Kirigami.Theme.hoverColor: window.start.customAccent ? window.start.accent : scheme.Kirigami.Theme.hoverColor
        Kirigami.Theme.highlightedTextColor: window.start.customAccent ? "#1b1e20" : scheme.Kirigami.Theme.highlightedTextColor
        // Plasma sets the text colour back once after it is built: put ours back (a few times at
        // most, so the two can never keep at it)
        property int textFixes: 0
        function applyTextColor() {
            if (Qt.colorEqual(Kirigami.Theme.textColor, window.start.textColor) || textFixes >= 5) return
            textFixes++
            textFixReset.restart()
            Kirigami.Theme.textColor = Qt.binding(() => window.start.textColor)
        }
        Timer { id: textFixReset; interval: 2000; onTriggered: screen.textFixes = 0 }
        Connections {
            target: screen.Kirigami.Theme
            function onColorsChanged() { Qt.callLater(screen.applyTextColor) }
        }
        Connections {
            target: window.start
            function onTextColorChanged() { Qt.callLater(screen.applyTextColor) }
        }
        Component.onCompleted: Qt.callLater(applyTextColor)

        // the colour set as it is, untouched by the choices above
        Item {
            id: scheme
            Kirigami.Theme.colorSet: Kirigami.Theme.Complementary
            Kirigami.Theme.inherit: false
            Binding { target: window.start; property: "schemeText"; value: scheme.Kirigami.Theme.textColor }
        }

        readonly property real gu: Kirigami.Units.gridUnit
        // the margin on the left and right, as in the picture this follows: a good part of the width
        readonly property real side: Math.max(gu * 3, width * 0.055)

        // ---- background --------------------------------------------------------------
        Rectangle {
            anchors.fill: parent
            color: scheme.Kirigami.Theme.backgroundColor
        }
        Image {
            id: wall
            anchors.fill: parent
            visible: false
            source: window.cfg.background === 0 ? window.start.wallpaper : ""
            sourceSize.width: 640              // small is enough: it is blurred
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
        }
        MultiEffect {
            anchors.fill: parent
            source: wall
            visible: wall.status === Image.Ready
            autoPaddingEnabled: false
            blurEnabled: true
            blur: 1
            blurMax: 48
            saturation: -0.15
        }
        Rectangle {
            anchors.fill: parent
            color: scheme.Kirigami.Theme.backgroundColor
            opacity: window.cfg.background === 0 && wall.status === Image.Ready ? window.cfg.tintOpacity / 100 : 1
        }
        // a little darker towards the top, for the header
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.rgba(0, 0, 0, 0.35) }
                GradientStop { position: 0.3; color: Qt.rgba(0, 0, 0, 0) }
                GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0.2) }
            }
        }

        // click on the background: back to the desktop (the pages have their own, under the tiles)
        MouseArea {
            anchors.fill: parent
            onClicked: window.start.close()
        }

        // ---- header ----------------------------------------------------------------------
        RowLayout {
            id: header
            x: screen.side
            y: screen.gu * 2
            width: parent.width - screen.side * 2
            spacing: screen.gu * 1.4

            Repeater {
                model: [i18nc("the start page of tiles", "start"), i18nc("recently used apps and files", "recent"),
                        i18nc("all apps", "all")]
                delegate: PlasmaComponents.Label {
                    required property string modelData
                    required property int index
                    readonly property bool current: !window.start.searching && window.page === index
                    text: modelData
                    font.pixelSize: Math.round(screen.gu * 2.4)
                    font.weight: Font.Light
                    opacity: current ? 1 : pivotHover.hovered ? 0.6 : 0.35
                    Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration } }
                    Accessible.role: Accessible.PageTab
                    Accessible.name: text
                    // a MouseArea, not a TapHandler: the background under it would get the click too
                    MouseArea {
                        id: pivotHover
                        readonly property bool hovered: containsMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: { window.start.searchText = ""; window.page = index }
                    }
                }
            }
            Item { Layout.fillWidth: true }

            // all apps: by category or A to Z
            Repeater {
                model: window.page === 2 && !window.start.searching
                       ? [i18n("Categories"), i18nc("apps sorted alphabetically", "A–Z"), i18nc("apps sorted by how often they are used", "Most used")] : []
                delegate: PlasmaComponents.ToolButton {
                    required property string modelData
                    required property int index
                    text: modelData
                    checkable: true
                    checked: window.cfg.allView === index
                    onClicked: window.cfg.allView = index
                }
            }

            // typing anywhere searches (the window sends the keys here)
            PlasmaExtras.SearchField {
                id: search
                Layout.preferredWidth: screen.gu * 16
                opacity: activeFocus || text !== "" ? 1 : 0.7
                placeholderText: i18n("Search")
                text: window.start.searchText
                onTextEdited: window.start.searchText = text
                Keys.onReturnPressed: pages.activateFirst()
                Keys.onEnterPressed: pages.activateFirst()
                Keys.onDownPressed: pages.focusFirst()
                Keys.onPressed: event => window.commonKey(event)
            }
            PlasmaComponents.ToolButton {
                icon.name: "system-shutdown"
                text: i18n("Power")
                display: PlasmaComponents.AbstractButton.IconOnly
                onClicked: powerMenu.popup(this, 0, height)
                PlasmaComponents.ToolTip.text: i18n("Lock, log out, restart, shut down…")
                PlasmaComponents.ToolTip.visible: hovered
            }
            PlasmaComponents.ToolButton {
                id: userButton
                onClicked: userMenu.popup(this, 0, height)
                Accessible.name: user.fullName || user.loginName
                contentItem: RowLayout {
                    spacing: Kirigami.Units.smallSpacing
                    Kirigami.Avatar {
                        Layout.preferredWidth: screen.gu * 2
                        Layout.preferredHeight: screen.gu * 2
                        source: user.faceIconUrl
                        name: user.fullName || user.loginName
                    }
                    PlasmaComponents.Label {
                        text: user.fullName || user.loginName
                    }
                    Kirigami.Icon {
                        source: "arrow-down"
                        Layout.preferredWidth: Kirigami.Units.iconSizes.small
                        Layout.preferredHeight: Layout.preferredWidth
                    }
                }
            }
        }

        // ---- the pages -------------------------------------------------------------------
        Pages {
            id: pages
            start: window.start
            page: window.shownPage
            side: screen.side
            anchors.top: header.bottom
            anchors.topMargin: screen.gu * 1.5
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.bottomMargin: screen.gu * 2.5
            Connections {
                target: screen
                function onOpened() { pages.opened() }
            }
        }

        // ---- the bottom: to all apps and back, new apps, zoom ------------------------------
        RowLayout {
            id: bottomBar
            x: screen.side - Kirigami.Units.smallSpacing
            width: parent.width - screen.side * 2 + Kirigami.Units.smallSpacing * 2
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Math.round(screen.gu * 0.35)
            visible: !window.start.searching && window.page !== 1
            spacing: Kirigami.Units.largeSpacing

            // ↓ all apps (on the start page), ↑ back to your tiles (on all apps)
            MouseArea {
                id: allAppsButton
                readonly property bool toApps: window.page === 0
                Layout.preferredWidth: Math.round(screen.gu * 2)
                Layout.preferredHeight: Layout.preferredWidth
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                Accessible.role: Accessible.Button
                Accessible.name: toApps ? i18n("All apps") : i18n("Start")
                onClicked: window.page = toApps ? 2 : 0
                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: Qt.alpha(Kirigami.Theme.textColor, allAppsButton.pressed ? 0.3 : allAppsButton.containsMouse ? 0.15 : 0)
                    border.width: Math.max(1, Math.round(screen.gu / 10))
                    border.color: Qt.alpha(Kirigami.Theme.textColor, allAppsButton.containsMouse ? 0.9 : 0.6)
                }
                // an arrow, down or up (drawn: icon themes' arrows differ too much)
                Canvas {
                    id: arrow
                    anchors.centerIn: parent
                    width: Math.round(parent.width * 0.5)
                    height: width
                    rotation: allAppsButton.toApps ? 0 : 180
                    opacity: allAppsButton.containsMouse ? 1 : 0.75
                    readonly property color ink: Kirigami.Theme.textColor
                    onInkChanged: requestPaint()
                    onWidthChanged: requestPaint()
                    onPaint: {
                        const c = getContext("2d"), w = width, h = height
                        c.reset()
                        c.strokeStyle = ink
                        c.lineWidth = Math.max(1.5, w / 9)
                        c.lineCap = "round"
                        c.lineJoin = "round"
                        c.beginPath()
                        c.moveTo(w / 2, h * 0.12); c.lineTo(w / 2, h * 0.88)
                        c.moveTo(w * 0.18, h * 0.56); c.lineTo(w / 2, h * 0.88); c.lineTo(w * 0.82, h * 0.56)
                        c.stroke()
                    }
                }
                PlasmaComponents.ToolTip.text: Accessible.name
                PlasmaComponents.ToolTip.visible: containsMouse
            }
            // apps installed lately and not started yet
            PlasmaComponents.Label {
                visible: window.page === 0 && window.start.newApps.length > 0
                text: i18np("%1 new app", "%1 new apps", window.start.newApps.length)
                opacity: newHover.hovered ? 1 : 0.75
                HoverHandler { id: newHover; cursorShape: Qt.PointingHandCursor }
                MouseArea { anchors.fill: parent; onClicked: { window.cfg.allView = 2; window.page = 2 } }
            }
            Item { Layout.fillWidth: true }
            // the start page, zoomed out to see every group
            PlasmaComponents.ToolButton {
                visible: window.page === 0
                icon.name: pages.board.zoomedOut ? "zoom-in" : "zoom-out"
                text: pages.board.zoomedOut ? i18n("Zoom in") : i18n("Zoom out to see every group")
                display: PlasmaComponents.AbstractButton.IconOnly
                opacity: hovered ? 1 : 0.7
                onClicked: pages.board.zoomedOut ? pages.board.zoomIn(-1) : pages.board.zoomOut()
                PlasmaComponents.ToolTip.text: text + " (Ctrl+−)"
                PlasmaComponents.ToolTip.visible: hovered
            }
        }

        // ---- the charms: point at a right-hand corner ----------------------------------------
        Repeater {
            model: window.cfg.charms ? [0, 1] : []
            delegate: Item {
                required property int modelData
                anchors.right: parent.right
                y: modelData === 0 ? 0 : screen.height - height
                width: Math.round(screen.gu * 0.8)
                height: width
                HoverHandler { onHoveredChanged: if (hovered) charms.shown = true }
            }
        }
        Charms {
            id: charms
            start: window.start
            anchors.fill: parent
            onSearchRequested: { window.start.searchText = ""; search.forceActiveFocus() }
            onSettingsRequested: at => settingsMenu.popup(charms, at.x, at.y)
        }
        PlasmaComponents.Menu {
            id: settingsMenu
            onAboutToShow: window.start.popupShown(this)
            onAboutToHide: window.start.popupHidden(this)
            PlasmaComponents.MenuItem {
                text: i18n("Personalize Perfect Start…")
                icon.name: "configure"
                onTriggered: window.start.configureWidgets()
            }
            PlasmaComponents.MenuItem {
                text: i18n("System Settings")
                icon.name: "systemsettings"
                onTriggered: window.start.openTarget("/usr/share/applications/systemsettings.desktop")
            }
            PlasmaComponents.MenuItem {
                text: i18n("Help")
                icon.name: "help-contents"
                onTriggered: window.start.openUrl("https://github.com/Bloxmine/kde-perfect#perfect-start")
            }
            PlasmaComponents.MenuSeparator {}
            PlasmaComponents.MenuItem {
                text: i18n("Power")
                icon.name: "system-shutdown"
                onTriggered: powerMenu.popup(charms, 0, charms.height / 2)
            }
        }

        // ---- menus ---------------------------------------------------------------------
        KCoreAddons.KUser { id: user }
        Sessions.SessionManagement { id: session }
        Sessions.SessionsModel {
            id: sessions
            includeUnusedSessions: false
        }
        PlasmaComponents.Menu {
            id: userMenu
            onAboutToShow: window.start.popupShown(this)
            onAboutToHide: window.start.popupHidden(this)
            PlasmaComponents.MenuItem {
                enabled: false
                text: user.fullName || user.loginName
                icon.name: "user-identity"
            }
            Instantiator {
                model: sessions
                delegate: PlasmaComponents.MenuItem {
                    required property var model
                    text: i18n("Switch to %1", model.realName || model.name)
                    icon.name: model.iconName || "system-switch-user"
                    onTriggered: { sessions.switchUser(model.vtNumber, sessions.shouldLock); window.start.close() }
                }
                onObjectAdded: (i, o) => userMenu.insertItem(1 + i, o)
                onObjectRemoved: (i, o) => userMenu.removeItem(o)
            }
            PlasmaComponents.MenuItem {
                visible: sessions.canStartNewSession
                height: visible ? implicitHeight : 0
                text: i18n("New Session…")
                icon.name: "system-switch-user"
                onTriggered: { sessions.startNewSession(sessions.shouldLock); window.start.close() }
            }
            PlasmaComponents.MenuSeparator {}
            PlasmaComponents.MenuItem {
                visible: session.canLock
                height: visible ? implicitHeight : 0
                text: i18n("Lock")
                icon.name: "system-lock-screen"
                onTriggered: { window.start.close(); session.lock() }
            }
            PlasmaComponents.MenuItem {
                visible: session.canLogout
                height: visible ? implicitHeight : 0
                text: i18n("Sign Out")
                icon.name: "system-log-out"
                onTriggered: { window.start.close(); session.requestLogout() }
            }
            PlasmaComponents.MenuSeparator {}
            PlasmaComponents.MenuItem {
                text: i18n("Change Account Picture")
                icon.name: "user-identity"
                onTriggered: window.start.openTarget("/usr/share/applications/kcm_users.desktop")
            }
            PlasmaComponents.MenuItem {
                text: i18n("Account Settings")
                icon.name: "preferences-system-users"
                onTriggered: window.start.openTarget("/usr/share/applications/kcm_users.desktop")
            }
            PlasmaComponents.MenuItem {
                text: i18n("Configure Perfect Start…")
                icon.name: "configure"
                onTriggered: window.start.configureWidgets()
            }
        }
        PlasmaComponents.Menu {
            id: powerMenu
            onAboutToShow: window.start.popupShown(this)
            onAboutToHide: window.start.popupHidden(this)
            Instantiator {
                model: window.start.systemModel
                delegate: PlasmaComponents.MenuItem {
                    required property int index
                    required property var model
                    text: model.display
                    icon.name: typeof model.decoration === "string" ? model.decoration : ""
                    onTriggered: window.start.trigger(window.start.systemModel, index)
                }
                onObjectAdded: (i, o) => powerMenu.insertItem(i, o)
                onObjectRemoved: (i, o) => powerMenu.removeItem(o)
            }
        }
    }
}
