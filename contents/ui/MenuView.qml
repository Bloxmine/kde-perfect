import QtQuick
import QtQuick.Layouts
import QtQuick.Window

import org.kde.plasma.plasmoid
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami

// The popup: [rail | search + all apps | sections or search results]
// Compact: the sections only, with search on top and account/power at the bottom.
// Full screen: as big as the screen allows (Steam Deck mode).
FocusScope {
    id: view
    required property var menu
    readonly property var cfg: menu.cfg

    readonly property bool compact: cfg.compactMode
    // the work area of the screen the menu is on (falls back to the whole screen)
    readonly property rect area: menu.screenArea.width > 0
                                 ? menu.screenArea : Qt.rect(0, 0, Screen.width, Screen.height)
    readonly property bool fullScreen: cfg.fullScreen === 1
                                       || (cfg.fullScreen === 2 && area.width > 0 && area.width <= 1440 && area.height <= 900)
    // room for the popup's frame and the gap to the panel
    readonly property real frame: Kirigami.Units.gridUnit * 1.5

    Layout.preferredWidth: fullScreen ? area.width - frame
                         : Kirigami.Units.gridUnit * (compact ? Math.max(30, cfg.popupWidth - 20) : cfg.popupWidth)
    Layout.preferredHeight: fullScreen ? area.height - frame : Kirigami.Units.gridUnit * cfg.popupHeight
    Layout.minimumWidth: Kirigami.Units.gridUnit * (compact ? 22 : 30)
    Layout.minimumHeight: Kirigami.Units.gridUnit * 24

    // the wallpaper's colour for selections and highlights, when asked for. Plasma's theme only
    // hands a changed colour down to the items inside when the menu stops inheriting its own.
    // (the menu's own item keeps the Plasma style's colour to fall back to)
    Kirigami.Theme.inherit: !menu.customAccent && menu.cfg.textColor !== 1
    Kirigami.Theme.highlightColor: menu.customAccent ? menu.accent : menu.Kirigami.Theme.highlightColor
    Kirigami.Theme.focusColor: menu.customAccent ? menu.accent : menu.Kirigami.Theme.focusColor
    Kirigami.Theme.hoverColor: menu.customAccent ? menu.accent : menu.Kirigami.Theme.hoverColor
    // dark text on a white highlight
    Kirigami.Theme.highlightedTextColor: menu.cfg.accentColor === 1 ? "#1b1e20" : menu.Kirigami.Theme.highlightedTextColor
    // …and the rest as they are
    Kirigami.Theme.textColor: menu.textColor          // white, if chosen
    Kirigami.Theme.disabledTextColor: menu.Kirigami.Theme.disabledTextColor
    Kirigami.Theme.backgroundColor: menu.Kirigami.Theme.backgroundColor
    Kirigami.Theme.alternateBackgroundColor: menu.Kirigami.Theme.alternateBackgroundColor
    Kirigami.Theme.activeTextColor: menu.Kirigami.Theme.activeTextColor
    Kirigami.Theme.linkColor: menu.Kirigami.Theme.linkColor
    Kirigami.Theme.visitedLinkColor: menu.Kirigami.Theme.visitedLinkColor
    Kirigami.Theme.negativeTextColor: menu.Kirigami.Theme.negativeTextColor
    Kirigami.Theme.neutralTextColor: menu.Kirigami.Theme.neutralTextColor
    Kirigami.Theme.positiveTextColor: menu.Kirigami.Theme.positiveTextColor

    // optional colour over the Plasma style's (blurred) popup background
    Rectangle {
        anchors.fill: parent
        anchors.margins: -Kirigami.Units.smallSpacing
        radius: Kirigami.Units.cornerRadius
        color: view.menu.hasWallpaperColors ? view.menu.wallpaperTint : view.cfg.tintColor
        opacity: view.cfg.tintOpacity / 100
        visible: view.cfg.tintOpacity > 0
    }

    ColumnLayout {
        id: body
        anchors.fill: parent
        spacing: 0
        transform: Translate { id: lift }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0

            NavRail {
                menu: view.menu
                visible: !view.compact
                Layout.fillHeight: true
            }

            AppsColumn {
                id: apps
                menu: view.menu
                visible: view.cfg.showAppsColumn && !view.compact
                Layout.fillHeight: true
                Layout.preferredWidth: Kirigami.Units.gridUnit * (view.fullScreen ? 18 : 15)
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
                showSearchField: !apps.visible
                onFocusSearch: view.focusSearch()
            }
        }

        // compact: account, power and settings along the bottom
        Rectangle {
            visible: view.compact
            Layout.fillWidth: true
            implicitHeight: footer.implicitHeight + Kirigami.Units.smallSpacing * 2
            color: Qt.rgba(0, 0, 0, 0.12)
            radius: Kirigami.Units.cornerRadius
            SystemButtons {
                id: footer
                menu: view.menu
                vertical: false
                anchors.fill: parent
                anchors.margins: Kirigami.Units.smallSpacing
                anchors.leftMargin: Kirigami.Units.largeSpacing
            }
        }
    }

    // slide up and fade in on opening
    SequentialAnimation {
        id: openAnim
        PropertyAction { target: body; property: "opacity"; value: 0 }
        PropertyAction { target: lift; property: "y"; value: Kirigami.Units.gridUnit }
        ParallelAnimation {
            NumberAnimation { target: body; property: "opacity"; to: 1; duration: Kirigami.Units.longDuration; easing.type: Easing.OutCubic }
            NumberAnimation { target: lift; property: "y"; to: 0; duration: Kirigami.Units.longDuration * 1.5; easing.type: Easing.OutCubic }
        }
    }

    // on-screen keyboard for the search (controller Y, or a tap on the search field)
    OnScreenKeyboard {
        id: osk
        menu: view.menu
        visible: view.menu.keyboardOpen
        z: 50
        width: Math.min(view.width - Kirigami.Units.largeSpacing * 2, Kirigami.Units.gridUnit * 34)
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Kirigami.Units.largeSpacing
        onVisibleChanged: if (visible) forceActiveFocus()
        onDone: { view.menu.keyboardOpen = false; view.focusSearch() }
    }

    // game controller → the keys the menu already understands
    Loader {
        id: padKeys
        active: view.cfg.gamepad
        source: "GamepadKeys.qml"
    }
    function gamepad(action) {
        // only into this window, and only while it has the focus
        if (!view.Window.active || !padKeys.item) return
        const keys = padKeys.item
        switch (action) {
        case "up": keys.click(Qt.Key_Up); break
        case "down": keys.click(Qt.Key_Down); break
        case "left": keys.click(Qt.Key_Left); break
        case "right": keys.click(Qt.Key_Right); break
        case "a": keys.click(Qt.Key_Return); break
        case "b": keys.click(Qt.Key_Escape); break
        case "x": keys.click(Qt.Key_Menu); break
        case "y": view.menu.keyboardOpen = !view.menu.keyboardOpen; if (!view.menu.keyboardOpen) view.focusSearch(); break
        case "lb": rightPane.setPage(rightPane.page - 1); break
        case "rb": rightPane.setPage(rightPane.page + 1); break
        case "select": keys.click(Qt.Key_Tab); break
        case "start": view.menu.close(); break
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

    // typing anywhere searches; Esc clears the search, then closes; Ctrl+Page Up/Down: pages
    Keys.priority: Keys.AfterItem
    Keys.onPressed: event => {
        if (event.key === Qt.Key_Escape) {
            if (menu.searching) menu.searchText = ""
            else menu.close()
            event.accepted = true
        } else if ((event.modifiers & Qt.ControlModifier) && (event.key === Qt.Key_PageDown || event.key === Qt.Key_PageUp)) {
            rightPane.setPage(rightPane.page + (event.key === Qt.Key_PageDown ? 1 : -1))
            event.accepted = true
        } else if (event.text.length && event.text.trim().length && !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))) {
            menu.searchText += event.text
            focusSearch()
            event.accepted = true
        }
    }

    Connections {
        target: view.menu
        function onGamepadAction(action) { view.gamepad(action) }
        function onMenuOpenChanged() {
            if (!view.menu.menuOpen) return
            view.focusSearch()
            if (view.menu.animate) openAnim.restart()
        }
    }
    // Plasma's theme sets the text colour once more after the menu is built, over the binding
    // above (the highlight it leaves alone): put the chosen one back. At most a few times in a
    // row, so the two can never keep undoing each other.
    property int textFixes: 0
    function applyTextColor() {
        if (Qt.colorEqual(Kirigami.Theme.textColor, menu.textColor) || textFixes >= 5) return
        textFixes++
        textFixReset.restart()
        Kirigami.Theme.textColor = Qt.binding(() => view.menu.textColor)
    }
    Timer { id: textFixReset; interval: 2000; onTriggered: view.textFixes = 0 }
    Connections {
        target: view.Kirigami.Theme
        function onColorsChanged() { Qt.callLater(view.applyTextColor) }
    }
    Connections {
        target: view.menu
        function onTextColorChanged() { Qt.callLater(view.applyTextColor) }
    }
    Component.onCompleted: {
        Qt.callLater(applyTextColor)
        menu.dragSource = dragSource
        focusSearch()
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
