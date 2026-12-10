import QtQuick
import QtQuick.Layouts

import org.kde.plasma.components as PlasmaComponents
import org.kde.ksysguard.sensors as Sensors
import org.kde.kirigami as Kirigami

// Download and upload speed with a graph of the last minute (while the menu is open).
Item {
    id: tile
    property var menu
    property int cols: 2
    property int rows: 2

    readonly property bool live: !menu || menu.menuOpen || !menu.inPanel
    readonly property int samples: 60
    property var down: []
    property var up: []

    Sensors.Sensor { id: downSensor; sensorId: "network/all/download"; enabled: tile.live; updateRateLimit: 1000 }
    Sensors.Sensor { id: upSensor;   sensorId: "network/all/upload";   enabled: tile.live; updateRateLimit: 1000 }

    Timer {
        interval: 1000
        repeat: true
        running: tile.live
        onTriggered: {
            const push = (list, v) => list.concat([Number(v) || 0]).slice(-tile.samples)
            tile.down = push(tile.down, downSensor.value)
            tile.up = push(tile.up, upSensor.value)
            graph.requestPaint()
        }
    }

    function activate() { menu.openTarget("/usr/share/applications/org.kde.plasma-systemmonitor.desktop") }

    readonly property color downColor: Kirigami.Theme.highlightColor
    readonly property color upColor: Kirigami.Theme.positiveTextColor

    Canvas {
        id: graph
        anchors.fill: parent
        visible: tile.rows > 1
        onPaint: {
            const ctx = getContext("2d")
            ctx.reset()
            const all = tile.down.concat(tile.up)
            const top = Math.max(1024 * 16, ...all) * 1.15     // at least 16 KiB/s full scale
            const step = width / (tile.samples - 1)
            const line = (list, color) => {
                if (list.length < 2) return
                const x0 = width - (list.length - 1) * step
                ctx.beginPath()
                ctx.moveTo(x0, height)
                for (let i = 0; i < list.length; i++) ctx.lineTo(x0 + i * step, height - list[i] / top * height)
                ctx.lineTo(width, height)
                ctx.closePath()
                ctx.fillStyle = Qt.alpha(color, 0.25)
                ctx.fill()
                ctx.beginPath()
                for (let i = 0; i < list.length; i++) {
                    const x = x0 + i * step, y = height - list[i] / top * height
                    if (i === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y)
                }
                ctx.strokeStyle = color
                ctx.lineWidth = 1.5
                ctx.stroke()
            }
            line(tile.down, tile.downColor)
            line(tile.up, tile.upColor)
        }
    }

    RowLayout {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: Kirigami.Units.smallSpacing * 2
        height: tile.rows > 1 ? implicitHeight : parent.height - anchors.margins * 2
        spacing: Kirigami.Units.largeSpacing

        Repeater {
            model: [
                { label: i18n("Download"), arrow: "↓", sensor: downSensor, color: tile.downColor },
                { label: i18n("Upload"), arrow: "↑", sensor: upSensor, color: tile.upColor }
            ]
            delegate: ColumnLayout {
                required property var modelData
                spacing: 0
                Layout.fillWidth: true
                PlasmaComponents.Label {
                    visible: tile.rows > 1 || tile.cols > 2
                    text: modelData.label
                    font: Kirigami.Theme.smallFont
                    opacity: 0.75
                }
                PlasmaComponents.Label {
                    text: modelData.arrow + " " + (modelData.sensor.formattedValue || "–")
                    color: modelData.color
                    font.weight: Font.DemiBold
                    font.features: { "tnum": 1 }
                }
            }
        }
    }
}
