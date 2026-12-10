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
            screen.opened()
        }
    }
    // the menu on top, a name being typed, the search, and only then the screen
    onKeyEscapePressed: {
        if (start.popups.length) start.popups[start.popups.length - 1].close()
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
                model: window.page === 2 && !window.start.searching ? [i18n("Categories"), i18nc("apps sorted alphabetically", "A–Z")] : []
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

        // ---- menus ---------------------------------------------------------------------
        KCoreAddons.KUser { id: user }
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
