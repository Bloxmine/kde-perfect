import QtQuick
import QtQuick.Layouts

import org.kde.plasma.components as PlasmaComponents
import org.kde.ksysguard.sensors as Sensors
import org.kde.kirigami as Kirigami

// CPU, memory, temperature, GPU and disk, from Plasma's system sensors (as in System Monitor).
// Each half row holds one reading; 4 wide shows two side by side.
Item {
    id: tile
    property var menu
    property int cols: 2
    property int rows: 1

    readonly property bool live: !menu || menu.menuOpen || !menu.inPanel
    readonly property var readings: [
        { label: i18n("CPU"),         sensor: cpu,  max: 100 },
        { label: i18n("Memory"),      sensor: mem,  max: 100 },
        { label: i18n("Temperature"), sensor: temp, max: 100 },
        { label: i18n("GPU"),         sensor: gpu,  max: 100 },
        { label: i18n("Disk"),        sensor: disk, max: 100 },
        { label: i18n("Download"),    sensor: down, max: -1 }
    ]
    // readings side by side per half row: 1 wide → 1, 2 wide → 2, 4 wide → 3
    readonly property int perRow: cols >= 4 ? 3 : cols >= 2 ? 2 : 1
    readonly property int shown: Math.min(readings.length, rows * perRow)

    Sensors.Sensor { id: cpu;  sensorId: "cpu/all/usage";               enabled: tile.live; updateRateLimit: 1000 }
    Sensors.Sensor { id: mem;  sensorId: "memory/physical/usedPercent"; enabled: tile.live; updateRateLimit: 1000 }
    Sensors.Sensor { id: temp; sensorId: "cpu/all/averageTemperature";  enabled: tile.live; updateRateLimit: 1000 }
    Sensors.Sensor { id: gpu;  sensorId: "gpu/all/usage";               enabled: tile.live; updateRateLimit: 1000 }
    Sensors.Sensor { id: disk; sensorId: "disk/all/usedPercent";        enabled: tile.live; updateRateLimit: 5000 }
    Sensors.Sensor { id: down; sensorId: "network/all/download";        enabled: tile.live; updateRateLimit: 1000 }

    function activate() { menu.openTarget("/usr/share/applications/org.kde.plasma-systemmonitor.desktop") }

    GridLayout {
        anchors.fill: parent
        anchors.margins: Kirigami.Units.smallSpacing * 2
        columns: tile.perRow
        columnSpacing: Kirigami.Units.largeSpacing * 2
        rowSpacing: Kirigami.Units.smallSpacing

        Repeater {
            model: tile.shown
            delegate: ColumnLayout {
                id: reading
                required property int index
                readonly property var r: tile.readings[index]
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 1
                spacing: 2
                RowLayout {
                    Layout.fillWidth: true
                    PlasmaComponents.Label {
                        Layout.fillWidth: true
                        text: reading.r.label
                        font: Kirigami.Theme.smallFont
                        opacity: 0.75
                        elide: Text.ElideRight
                    }
                    PlasmaComponents.Label {
                        text: reading.r.sensor.formattedValue || "–"
                        font.weight: Font.DemiBold
                    }
                }
                Rectangle {
                    Layout.fillWidth: true
                    visible: reading.r.max > 0
                    Layout.preferredHeight: 4
                    radius: 2
                    color: Qt.alpha(Kirigami.Theme.textColor, 0.15)
                    Rectangle {
                        readonly property real f: Math.max(0, Math.min(1, (reading.r.sensor.value || 0) / reading.r.max))
                        width: parent.width * f
                        height: parent.height
                        radius: 2
                        color: f > 0.85 ? Kirigami.Theme.negativeTextColor : f > 0.65 ? Kirigami.Theme.neutralTextColor : Kirigami.Theme.highlightColor
                        Behavior on width { NumberAnimation { duration: Kirigami.Units.longDuration } }
                    }
                }
            }
        }
    }
}
