import QtQuick
import QtQuick.Layouts
import QtCore

import org.kde.plasma.components as PlasmaComponents
import org.kde.ksvg as KSvg
import org.kde.kirigami as Kirigami

// One tile: a pane of glass in your Plasma style's colours, with an app, a folder, the desktop,
// the date, or one of Perfect Menu's live tiles in it.
// Clicks go to a MouseArea under the tile's content, not a TapHandler: since Qt 6.12 a
// TapHandler lets the click through to the background under it, which closes the screen.
Item {
    id: tile
    required property var start
    required property var spec               // {type, w, h, …}
    property int column: 0                   // where it is, for the opening animation
    property bool editable: true             // false for the recent page's tiles
    // a tile for an item of a Kicker model instead (the recent page): {name, icon}
    property var item: null

    signal activated()
    signal menuRequested(point at)            // where in the tile its menu opens
    signal dropped(point at)                 // let go after dragging, at this point (in the parent)
    signal navigate(int dx, int dy)          // an arrow key: to the tile that way
    property point dragPoint

    readonly property var info: start.tileTypes[spec.type] || null
    readonly property var app: spec.type === "app" ? start.appsById[spec.app] || null : null
    // a live tile turned off shows its icon and name, like any other
    readonly property bool liveOff: !!info && !!info.file && !!spec.off
    readonly property bool live: !!info && !!info.file && !spec.off
    // its colour: glass in your style's colours (""), your highlight ("accent"), or one picked
    readonly property color tint: spec.color === "accent" ? Kirigami.Theme.highlightColor
                                : spec.color ? spec.color : "transparent"
    readonly property bool tinted: !!spec.color
    // unread notifications of its app
    readonly property int badge: app && start.cfg.badges ? start.badgeFor(spec.app) : 0
    readonly property real gu: Kirigami.Units.gridUnit
    readonly property bool lit: hover.hovered || activeFocus
    readonly property bool dragging: drag.active

    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: label.text || (info ? info.name : "")
    Keys.onReturnPressed: activated()
    Keys.onEnterPressed: activated()
    Keys.onSpacePressed: activated()
    Keys.onMenuPressed: menuRequested(Qt.point(0, height))
    Keys.onLeftPressed: navigate(-1, 0)
    Keys.onRightPressed: navigate(1, 0)
    Keys.onUpPressed: navigate(0, -1)
    Keys.onDownPressed: navigate(0, 1)

    // pressed: a little smaller, as if pushed in
    scale: press.pressed && !dragging ? 0.96 : 1
    Behavior on scale { NumberAnimation { duration: Kirigami.Units.shortDuration; easing.type: Easing.OutQuad } }
    z: dragging ? 10 : 0

    HoverHandler { id: hover }
    // drag it somewhere else in the groups
    DragHandler {
        id: drag
        enabled: tile.editable
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad | PointerDevice.Stylus
        // the page scrolls sideways when dragged (a finger still does): not while moving a tile
        grabPermissions: PointerHandler.CanTakeOverFromAnything
        // where the pointer is, not the tile's middle: a wide tile goes where you point
        onCentroidChanged: if (active) tile.dragPoint = tile.mapToItem(tile.parent, centroid.position.x, centroid.position.y)
        onActiveChanged: if (!active) tile.dropped(tile.dragPoint)
    }

    // ---- the glass ------------------------------------------------------------------------
    Rectangle {
        id: glass
        anchors.fill: parent
        radius: Kirigami.Units.cornerRadius
        gradient: Gradient {
            GradientStop {
                position: 0
                color: tile.tinted ? Qt.alpha(Qt.lighter(tile.tint, tile.lit ? 1.35 : 1.15), 0.92)
                                   : Qt.alpha(Kirigami.Theme.textColor, tile.lit ? 0.24 : 0.15)
            }
            GradientStop {
                position: 1
                color: tile.tinted ? Qt.alpha(tile.lit ? Qt.lighter(tile.tint, 1.15) : tile.tint, 0.92)
                                   : Qt.alpha(Kirigami.Theme.textColor, tile.lit ? 0.12 : 0.06)
            }
        }
        border.width: 1
        border.color: tile.activeFocus ? Kirigami.Theme.highlightColor : Qt.alpha(Kirigami.Theme.textColor, tile.lit ? 0.4 : 0.2)
        Behavior on border.color { ColorAnimation { duration: Kirigami.Units.shortDuration } }
    }
    // the shine across the top half
    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 1
        height: parent.height * 0.45
        radius: glass.radius
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.rgba(1, 1, 1, 0.10) }
            GradientStop { position: 1; color: Qt.rgba(1, 1, 1, 0) }
        }
    }

    // clicks: under what is in it, so a live tile's own buttons come first
    MouseArea {
        id: press
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton) tile.menuRequested(Qt.point(mouse.x, mouse.y))
            else tile.activated()
        }
        onPressAndHold: mouse => { if (!tile.dragging) tile.menuRequested(Qt.point(mouse.x, mouse.y)) }
    }

    // ---- what is in it ------------------------------------------------------------------------
    // a picture filling the tile: the desktop's wallpaper
    Image {
        anchors.fill: parent
        anchors.margins: 1
        visible: tile.spec.type === "desktop"
        source: visible ? tile.start.wallpaper : ""
        sourceSize.width: 512
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        layer.enabled: true
        opacity: tile.lit ? 1 : 0.85
    }

    // an icon at the top left (apps, folders, the recent page's apps and files)
    Kirigami.Icon {
        id: icon
        readonly property bool wide: tile.width > tile.height * 1.5
        visible: source !== "" && source !== undefined && source !== null
        x: Kirigami.Units.largeSpacing
        y: wide ? (tile.height - label.height - height) / 2 : Kirigami.Units.largeSpacing
        width: Math.round(Math.min(tile.height * 0.42, Kirigami.Units.iconSizes.enormous))
        height: width
        source: tile.item ? tile.item.icon
              : tile.liveOff ? tile.info.icon
              : tile.app ? tile.app.icon
              : tile.spec.type === "place" ? tile.spec.icon || "folder"
              : tile.spec.type === "app" ? "application-x-executable"
              : ""
        opacity: tile.spec.type === "app" && !tile.app ? 0.4 : 1      // the app is gone
        active: tile.lit
    }

    // the date: the day big at the top right, the weekday under it
    ColumnLayout {
        visible: tile.spec.type === "date"
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: Kirigami.Units.largeSpacing
        spacing: 0
        property date now: new Date()
        Timer {
            interval: 60000
            running: parent.visible && tile.start.menuOpen
            repeat: true
            triggeredOnStart: true
            onTriggered: parent.now = new Date()
        }
        PlasmaComponents.Label {
            Layout.alignment: Qt.AlignRight
            text: parent.now.getDate()
            font.pixelSize: Math.round(tile.height * 0.42)
            font.weight: Font.Light
        }
        PlasmaComponents.Label {
            Layout.alignment: Qt.AlignRight
            Layout.topMargin: -Math.round(tile.height * 0.06)
            text: parent.now.toLocaleDateString(Qt.locale(), "dddd")
            opacity: 0.85
        }
    }

    // one of Perfect Menu's live tiles
    Loader {
        id: content
        anchors.fill: parent
        active: tile.live
        Component.onCompleted: load()
        function load() {
            if (!tile.live) return
            // Perfect Menu's rows are half a tile
            const props = { menu: tile.start, cols: Qt.binding(() => tile.spec.w), rows: Qt.binding(() => tile.spec.h * 2) }
            if (tile.info.spec) props.spec = Qt.binding(() => tile.spec)
            setSource("tiles/" + tile.info.file + ".qml", props)
        }
    }

    // the name at the bottom left (not on live tiles: they say what they are)
    PlasmaComponents.Label {
        id: label
        visible: text !== ""
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: Kirigami.Units.largeSpacing
        anchors.leftMargin: icon.visible && icon.wide ? icon.x + icon.width + Kirigami.Units.largeSpacing : Kirigami.Units.largeSpacing
        anchors.rightMargin: badgeBox.visible ? badgeBox.width + Kirigami.Units.largeSpacing * 2 : Kirigami.Units.largeSpacing
        text: tile.item ? tile.item.name
            : tile.app ? tile.app.name
            : tile.spec.type === "app" ? i18n("Not installed")
            : tile.spec.type === "place" ? tile.spec.name || ""
            : tile.spec.type === "desktop" ? i18n("Desktop")
            : tile.spec.type === "date" ? i18n("Calendar")
            : tile.liveOff ? tile.info.name
            : ""
        elide: Text.ElideRight
        maximumLineCount: icon.wide ? 2 : 1
        wrapMode: icon.wide ? Text.Wrap : Text.NoWrap
        style: tile.spec.type === "desktop" ? Text.Raised : Text.Normal
        styleColor: Qt.rgba(0, 0, 0, 0.6)
    }

    // unread notifications: the number at the bottom right
    Rectangle {
        id: badgeBox
        visible: tile.badge > 0
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: Kirigami.Units.largeSpacing
        height: badgeLabel.implicitHeight + Kirigami.Units.smallSpacing
        width: Math.max(height, badgeLabel.implicitWidth + Kirigami.Units.largeSpacing)
        radius: height / 2
        color: Kirigami.Theme.highlightColor
        PlasmaComponents.Label {
            id: badgeLabel
            anchors.centerIn: parent
            text: tile.badge > 99 ? "99+" : tile.badge
            color: Kirigami.Theme.highlightedTextColor
            font.bold: true
        }
    }

    // your Plasma style's highlight over it, on hover
    KSvg.FrameSvgItem {
        anchors.fill: parent
        imagePath: "widgets/viewitem"
        prefix: "hover"
        opacity: tile.lit && !tile.live ? 0.6 : 0
        Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration } }
    }

    // ---- opening: the tiles come in from the right, column by column ----------------------
    transform: Translate { id: shift }
    Connections {
        target: tile.start
        function onMenuOpenChanged() { if (tile.start.menuOpen) tile.comeIn() }
    }
    function comeIn() {
        if (!start.animate) return
        appear.restart()
    }
    SequentialAnimation {
        id: appear
        PropertyAction { target: shift; property: "x"; value: tile.gu * 6 }
        PropertyAction { target: tile; property: "opacity"; value: 0 }
        PauseAnimation { duration: Math.min(tile.column, 14) * 22 }
        ParallelAnimation {
            NumberAnimation { target: shift; property: "x"; to: 0; duration: Kirigami.Units.longDuration * 1.6; easing.type: Easing.OutCubic }
            NumberAnimation { target: tile; property: "opacity"; to: 1; duration: Kirigami.Units.longDuration; easing.type: Easing.OutQuad }
        }
    }
}
