import QtQuick
import QtQuick.Layouts

import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami

// Weather from Plasma's weather engine (the same providers as the Weather Report widget:
// BBC, DWD, ENV Canada, NOAA, …). The place is chosen under Configure → Widgets.
Item {
    id: tile
    property var menu
    property int cols: 2
    property int rows: 2

    readonly property string source: menu ? menu.cfg.weatherSource : ""
    readonly property bool fahrenheit: menu ? menu.cfg.temperatureUnit === 1 : false

    P5Support.DataSource {
        id: weather
        engine: "weather"
        connectedSources: tile.source ? [tile.source] : []
        interval: 30 * 60 * 1000
    }
    readonly property var d: tile.source ? (weather.data[tile.source] || {}) : {}
    readonly property bool ready: d["Temperature"] !== undefined || d["Condition Icon"] !== undefined

    // the engine reports in the provider's unit (KUnitConversion ids)
    function temp(v, unit) {
        if (v === undefined || v === null || v === "" || isNaN(Number(v))) return "–"
        let c = Number(v)
        unit = Number(unit || d["Temperature Unit"] || 6001)
        if (unit === 6002) c = (c - 32) * 5 / 9          // °F → °C
        else if (unit === 6000) c = c - 273.15           // K → °C
        const out = fahrenheit ? c * 9 / 5 + 32 : c
        return Math.round(out) + "°"
    }
    readonly property string icon: d["Condition Icon"] || "weather-none-available"
    readonly property string condition: d["Current Conditions"] || ""
    readonly property string place: {
        const p = d["Place"] || (menu ? menu.cfg.weatherPlace : "")
        return String(p).split(",")[0]
    }
    readonly property var forecast: {
        const out = []
        const n = Number(d["Total Weather Days"] || 0)
        for (let i = 0; i < n; i++) {
            const f = String(d["Short Forecast Day " + i] || "").split("|")
            if (f.length < 5) continue
            out.push({ day: f[0], icon: f[1], condition: f[2], high: f[3], low: f[4] })
        }
        return out
    }
    readonly property var today: forecast.length > 0 ? forecast[0] : null

    function activate() {
        if (d["Credit Url"]) menu.openUrl(d["Credit Url"])
    }

    // a hint of the sky behind the tile
    Rectangle {
        anchors.fill: parent
        radius: Kirigami.Units.cornerRadius * 2   // same as the tile
        opacity: 0.35
        gradient: Gradient {
            GradientStop { position: 0; color: tile.skyColor() }
            GradientStop { position: 1; color: "transparent" }
        }
    }
    function skyColor() {
        const i = icon
        if (i.indexOf("night") >= 0) return "#2b2f77"
        if (i.indexOf("storm") >= 0) return "#4a4458"
        if (i.indexOf("snow") >= 0 || i.indexOf("freezing") >= 0 || i.indexOf("hail") >= 0) return "#a9c8e8"
        if (i.indexOf("shower") >= 0 || i.indexOf("rain") >= 0) return "#3a5a85"
        if (i.indexOf("fog") >= 0 || i.indexOf("mist") >= 0) return "#8a9099"
        if (i.indexOf("clouds") >= 0 || i.indexOf("overcast") >= 0) return "#5b7fa8"
        if (i.indexOf("clear") >= 0) return "#2f8ee0"
        return "transparent"
    }

    // ---- no place chosen ------------------------------------------------------
    ColumnLayout {
        anchors.centerIn: parent
        width: parent.width - Kirigami.Units.smallSpacing * 4
        visible: !tile.source
        spacing: Kirigami.Units.smallSpacing
        Kirigami.Icon {
            Layout.alignment: Qt.AlignHCenter
            source: "weather-none-available"
            implicitWidth: Kirigami.Units.iconSizes.medium
            implicitHeight: implicitWidth
            visible: tile.rows > 1
        }
        PlasmaComponents.Button {
            Layout.alignment: Qt.AlignHCenter
            Layout.maximumWidth: parent.width
            text: tile.cols > 1 ? i18n("Set location…") : ""
            icon.name: "mark-location"
            onClicked: tile.menu.configureWidgets()
        }
    }

    // ---- loading ------------------------------------------------------------
    PlasmaComponents.BusyIndicator {
        anchors.centerIn: parent
        width: Math.min(parent.width, parent.height) / 2
        height: width
        visible: tile.source && !tile.ready
        running: visible
    }

    // ---- current conditions (+ forecast when there is room) -----------------
    GridLayout {
        anchors.fill: parent
        anchors.margins: Kirigami.Units.smallSpacing * 2
        visible: tile.ready
        columns: tile.cols >= 4 && tile.rows < 3 ? 2 : 1
        rowSpacing: Kirigami.Units.smallSpacing
        columnSpacing: Kirigami.Units.largeSpacing * 2

        // now
        GridLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: tile.cols >= 4 ? 1 : -1
            columns: tile.rows === 1 || tile.cols >= 2 ? 2 : 1
            columnSpacing: Kirigami.Units.smallSpacing * 2
            rowSpacing: 0

            Kirigami.Icon {
                source: tile.icon
                Layout.alignment: Qt.AlignCenter
                Layout.rowSpan: tile.rows > 1 && tile.cols >= 2 ? 1 : 1
                Layout.preferredWidth: tile.rows === 1 ? Math.min(tile.height - Kirigami.Units.smallSpacing * 4, Kirigami.Units.iconSizes.large)
                                                       : Kirigami.Units.iconSizes.huge * (tile.cols >= 2 ? 0.75 : 0.6)
                Layout.preferredHeight: Layout.preferredWidth
            }
            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: 0
                PlasmaComponents.Label {
                    Layout.fillWidth: true
                    text: tile.temp(tile.d["Temperature"])
                    font.pointSize: Kirigami.Theme.defaultFont.pointSize * (tile.rows > 1 ? 2.2 : 1.4)
                    font.weight: Font.Light
                    horizontalAlignment: tile.cols === 1 && tile.rows > 1 ? Text.AlignHCenter : Text.AlignLeft
                }
                PlasmaComponents.Label {
                    Layout.fillWidth: true
                    visible: tile.cols > 1 && tile.rows === 1 && text.length > 0
                    text: tile.condition
                    elide: Text.ElideRight
                    font: Kirigami.Theme.smallFont
                    opacity: 0.8
                }
            }
            // details under it when the tile is at least a full tile tall
            ColumnLayout {
                Layout.columnSpan: 2
                Layout.fillWidth: true
                visible: tile.rows > 1
                spacing: 0
                PlasmaComponents.Label {
                    Layout.fillWidth: true
                    visible: tile.cols > 1
                    text: tile.condition
                    elide: Text.ElideRight
                }
                PlasmaComponents.Label {
                    Layout.fillWidth: true
                    visible: !!tile.today
                    text: tile.today ? i18nc("high / low temperature", "↑ %1  ↓ %2", tile.temp(tile.today.high), tile.temp(tile.today.low)) : ""
                    elide: Text.ElideRight
                    font: Kirigami.Theme.smallFont
                    opacity: 0.8
                    horizontalAlignment: tile.cols === 1 ? Text.AlignHCenter : Text.AlignLeft
                }
                PlasmaComponents.Label {
                    Layout.fillWidth: true
                    text: tile.place
                    elide: Text.ElideRight
                    font: Kirigami.Theme.smallFont
                    opacity: 0.6
                    horizontalAlignment: tile.cols === 1 ? Text.AlignHCenter : Text.AlignLeft
                }
            }
        }

        // forecast
        RowLayout {
            visible: tile.cols >= 4 && tile.forecast.length > 1
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: Kirigami.Units.smallSpacing
            Repeater {
                model: tile.forecast.slice(1, tile.rows >= 3 ? 6 : 4)
                delegate: ColumnLayout {
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 0
                    PlasmaComponents.Label {
                        Layout.alignment: Qt.AlignHCenter
                        text: modelData.day
                        font: Kirigami.Theme.smallFont
                        opacity: 0.8
                    }
                    Kirigami.Icon {
                        Layout.alignment: Qt.AlignHCenter
                        source: modelData.icon
                        implicitWidth: Kirigami.Units.iconSizes.medium
                        implicitHeight: implicitWidth
                        PlasmaComponents.ToolTip.text: modelData.condition
                    }
                    PlasmaComponents.Label {
                        Layout.alignment: Qt.AlignHCenter
                        text: tile.temp(modelData.high) + " " + tile.temp(modelData.low)
                        font: Kirigami.Theme.smallFont
                    }
                }
            }
        }
    }
}
