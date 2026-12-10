import QtQuick
import QtQuick.Layouts

import org.kde.plasma.components as PlasmaComponents
import org.kde.ksvg as KSvg
import org.kde.kirigami as Kirigami

// The charms: point at the top or bottom right corner and a bar comes in from the right
// (search, share, start, devices, settings), with a big clock at the bottom left.
// It goes again when the pointer leaves it, or with Escape.
// Both are drawn as your Plasma style draws its popups (its dialog background, its highlight,
// its colours), with your icon theme's icons.
Item {
    id: charms
    Kirigami.Theme.colorSet: Kirigami.Theme.Window
    Kirigami.Theme.inherit: false
    required property var start
    property bool shown: false
    signal searchRequested()
    signal settingsRequested(point at)

    readonly property real gu: Kirigami.Units.gridUnit

    onShownChanged: if (shown) { hideTimer.restart(); now = new Date() }
    Timer {
        id: hideTimer
        interval: 1500
        onTriggered: if (!barHover.hovered) charms.shown = false
    }
    property date now: new Date()
    Timer {
        interval: 1000
        running: charms.shown
        repeat: true
        onTriggered: charms.now = new Date()
    }

    // ---- the bar -------------------------------------------------------------------------------
    KSvg.FrameSvgItem {
        id: bar
        imagePath: "dialogs/background"
        // against the right edge: no border there
        enabledBorders: KSvg.FrameSvg.LeftBorder
        width: Math.round(charms.gu * 6.5) + margins.left
        height: parent.height
        x: charms.shown ? parent.width - width : parent.width
        visible: x < parent.width
        Behavior on x {
            enabled: charms.start.animate
            NumberAnimation { duration: Kirigami.Units.longDuration; easing.type: Easing.OutCubic }
        }
        HoverHandler {
            id: barHover
            onHoveredChanged: if (!hovered && charms.shown) hideTimer.restart()
        }
        // its own clicks (not the background's, which closes the screen)
        MouseArea { anchors.fill: parent }

        ColumnLayout {
            anchors.verticalCenter: parent.verticalCenter
            x: bar.margins.left
            width: parent.width - bar.margins.left
            spacing: charms.gu * 0.6
            Charm {
                icon: "system-search"
                text: i18nc("the search charm", "Search")
                onClicked: { charms.shown = false; charms.searchRequested() }
            }
            Charm {
                readonly property string app: ["org.kde.kdeconnect.app.desktop", "org.kde.kdeconnect-settings.desktop"]
                                              .find(id => !!charms.start.appsById[id]) || ""
                visible: app !== ""
                icon: "kdeconnect"
                text: i18nc("the share charm", "Share")
                onClicked: charms.start.launchApp(app)
            }
            Charm {
                icon: "start-here-kde"
                text: i18nc("the start charm: back to the desktop", "Start")
                big: true
                onClicked: charms.start.close()
            }
            Charm {
                icon: "video-display"
                text: i18nc("the devices charm", "Devices")
                onClicked: charms.start.openTarget("/usr/share/applications/kcm_kscreen.desktop")
            }
            Charm {
                id: settingsCharm
                icon: "preferences-system"
                text: i18nc("the settings charm", "Settings")
                onClicked: charms.settingsRequested(mapToItem(charms, 0, height / 2))
            }
        }
    }

    // ---- the clock ------------------------------------------------------------------------------
    KSvg.FrameSvgItem {
        id: clock
        imagePath: "dialogs/background"
        x: Math.round(charms.gu * 3)
        y: parent.height - height - Math.round(charms.gu * 4)
        width: clockRow.implicitWidth + margins.left + margins.right + charms.gu * 2
        height: clockRow.implicitHeight + margins.top + margins.bottom + charms.gu
        opacity: charms.shown ? 1 : 0
        visible: opacity > 0
        Behavior on opacity {
            enabled: charms.start.animate
            NumberAnimation { duration: Kirigami.Units.longDuration }
        }
        RowLayout {
            id: clockRow
            anchors.centerIn: parent
            spacing: charms.gu
            PlasmaComponents.Label {
                text: charms.now.toLocaleTimeString(Qt.locale(), Locale.ShortFormat)
                font.pixelSize: Math.round(charms.gu * 5)
                font.weight: Font.Light
            }
            ColumnLayout {
                spacing: 0
                Layout.alignment: Qt.AlignBottom
                Layout.bottomMargin: charms.gu * 0.6
                PlasmaComponents.Label {
                    text: charms.now.toLocaleDateString(Qt.locale(), "dddd")
                    font.pixelSize: Math.round(charms.gu * 1.4)
                    font.weight: Font.Light
                }
                PlasmaComponents.Label {
                    text: charms.now.toLocaleDateString(Qt.locale(), "d MMMM")
                    font.pixelSize: Math.round(charms.gu * 1.4)
                    font.weight: Font.Light
                }
            }
        }
    }

    // one charm: an icon in a ring, its name under it
    component Charm: MouseArea {
        id: charm
        property string icon
        property string text
        property bool big: false
        Layout.fillWidth: true
        Layout.preferredHeight: col.implicitHeight + charms.gu * 0.8
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        Accessible.role: Accessible.Button
        Accessible.name: text
        // your style's highlight, as its lists have it
        KSvg.FrameSvgItem {
            anchors.fill: parent
            anchors.leftMargin: Kirigami.Units.smallSpacing
            anchors.rightMargin: Kirigami.Units.smallSpacing
            imagePath: "widgets/viewitem"
            prefix: charm.pressed ? "selected+hover" : "hover"
            opacity: charm.containsMouse ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration } }
        }
        ColumnLayout {
            id: col
            anchors.centerIn: parent
            spacing: Kirigami.Units.smallSpacing
            Kirigami.Icon {
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: charm.big ? Kirigami.Units.iconSizes.large : Kirigami.Units.iconSizes.medium * 1.25
                Layout.preferredHeight: Layout.preferredWidth
                source: charm.icon
                fallback: "configure"
                active: charm.containsMouse
            }
            PlasmaComponents.Label {
                Layout.alignment: Qt.AlignHCenter
                text: charm.text
                opacity: charm.containsMouse ? 1 : 0.85
            }
        }
    }
}
