import QtQuick
import QtQuick.Layouts

import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami

// Battery charge, charging state and time left (Plasma's power management data).
// 1×½: percent · 2×½: bar and time · 2×1: plus health and power source
Item {
    id: tile
    property var menu
    property int cols: 2
    property int rows: 1

    P5Support.DataSource {
        id: pm
        engine: "powermanagement"
        connectedSources: ["Battery", "AC Adapter"]
    }
    P5Support.DataSource {   // the first battery itself, for its health
        id: cell
        engine: "powermanagement"
        connectedSources: tile.batteryNames.slice(0, 1)
    }
    readonly property var all: pm.data["Battery"] || {}
    readonly property bool hasBattery: !!all["Has Battery"]
    readonly property int percent: Number(all["Percent"] || 0)
    readonly property string chargeState: all["State"] || ""
    readonly property bool charging: chargeState === "Charging"
    readonly property bool full: chargeState === "FullyCharged" || (percent >= 100 && pluggedIn)
    readonly property bool pluggedIn: !!(pm.data["AC Adapter"] || {})["Plugged in"]
    readonly property real remaining: Number(all["Smoothed Remaining msec"] || all["Remaining msec"] || 0)
    // health of the first battery
    readonly property var batteryNames: Array.from(all["Sources"] || [])
    readonly property var first: batteryNames.length > 0 ? (cell.data[batteryNames[0]] || {}) : {}
    readonly property color barColor: percent <= 10 && !charging ? Kirigami.Theme.negativeTextColor
                                    : percent <= 20 && !charging ? Kirigami.Theme.neutralTextColor
                                    : charging || full ? Kirigami.Theme.positiveTextColor : Kirigami.Theme.highlightColor

    function remainingText() {
        if (full) return i18n("Fully charged")
        if (remaining <= 0) return charging ? i18n("Charging") : (pluggedIn ? i18n("Plugged in, not charging") : i18n("On battery"))
        const m = Math.round(remaining / 60000), h = Math.floor(m / 60), mm = m % 60
        const t = h > 0 ? i18nc("hours and minutes", "%1 h %2 min", h, mm) : i18n("%1 min", mm)
        return charging ? i18n("%1 until full", t) : i18n("%1 left", t)
    }
    function activate() { menu.openTarget("/usr/share/applications/kcm_powerdevilprofilesconfig.desktop") }

    PlasmaComponents.Label {
        anchors.centerIn: parent
        visible: !tile.hasBattery
        text: i18n("No battery")
        opacity: 0.6
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Kirigami.Units.smallSpacing * 2
        visible: tile.hasBattery
        spacing: Kirigami.Units.smallSpacing

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: tile.rows === 1
            spacing: Kirigami.Units.smallSpacing
            PlasmaComponents.Label {
                text: (tile.charging ? "⚡" : "") + tile.percent + "%"
                font.pointSize: Kirigami.Theme.defaultFont.pointSize * (tile.rows > 1 ? 2.2 : 1.4)
                font.weight: Font.Light
            }
            // the bar
            Rectangle {
                Layout.fillWidth: true
                visible: tile.cols > 1
                Layout.preferredHeight: Kirigami.Units.smallSpacing * 2
                Layout.alignment: Qt.AlignVCenter
                radius: height / 2
                color: Qt.alpha(Kirigami.Theme.textColor, 0.15)
                Rectangle {
                    width: parent.width * Math.max(0, Math.min(100, tile.percent)) / 100
                    height: parent.height
                    radius: parent.radius
                    color: tile.barColor
                    Behavior on width { NumberAnimation { duration: Kirigami.Units.longDuration } }
                }
            }
        }
        PlasmaComponents.Label {
            Layout.fillWidth: true
            visible: tile.cols > 1 || tile.rows > 1
            text: tile.remainingText()
            elide: Text.ElideRight
            font: Kirigami.Theme.smallFont
            opacity: 0.8
        }
        Item { Layout.fillHeight: true; visible: tile.rows > 1 }
        PlasmaComponents.Label {
            Layout.fillWidth: true
            visible: tile.rows > 1 && tile.first["Capacity"] !== undefined
            text: i18n("Health: %1%", tile.first["Capacity"])
            elide: Text.ElideRight
            font: Kirigami.Theme.smallFont
            opacity: 0.6
        }
        PlasmaComponents.Label {
            Layout.fillWidth: true
            visible: tile.rows > 1
            text: tile.pluggedIn ? i18n("Plugged in") : i18n("On battery")
            elide: Text.ElideRight
            font: Kirigami.Theme.smallFont
            opacity: 0.6
        }
    }
}
