import QtQuick
import QtQuick.Layouts

import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami

import "weather.js" as W

// Weather from Plasma's weather engine (the same providers as the Weather Report widget:
// BBC, DWD, ENV Canada, NOAA, …). The place is chosen under Configure → Widgets.
// Behind it: an animated sky, pictures from a folder, or a hint of colour. Sunrise, sunset
// and feels-like are worked out here; the hourly forecast and "rain in the next hour" come
// from open-meteo.com, only when that is switched on.
Item {
    id: tile
    property var menu
    property int cols: 2
    property int rows: 2

    readonly property var cfg: menu ? menu.cfg : ({})
    readonly property string source: cfg.weatherSource || ""
    readonly property bool fahrenheit: cfg.temperatureUnit === 1
    readonly property int background: cfg.weatherBackground === undefined ? 1 : cfg.weatherBackground
    readonly property bool online: !!cfg.weatherOnline
    readonly property bool shown: !menu || menu.menuOpen || !menu.inPanel

    P5Support.DataSource {
        id: weather
        engine: "weather"
        connectedSources: tile.source ? [tile.source] : []
        interval: 30 * 60 * 1000
    }
    readonly property var d: tile.source ? (weather.data[tile.source] || {}) : {}
    readonly property bool ready: d["Temperature"] !== undefined || d["Condition Icon"] !== undefined

    // ---- numbers ------------------------------------------------------------------
    function num(v) { return v === undefined || v === null || v === "" ? NaN : Number(v) }
    // the engine reports in the provider's unit (KUnitConversion ids); this gives °C
    function celsius(v, unit) {
        let c = num(v)
        unit = Number(unit || d["Temperature Unit"] || 6001)
        if (unit === 6002) c = (c - 32) * 5 / 9
        else if (unit === 6000) c = c - 273.15
        return c
    }
    function degrees(c) {
        if (isNaN(c)) return "–"
        return Math.round(fahrenheit ? c * 9 / 5 + 32 : c) + "°"
    }
    function temp(v, unit) { return degrees(celsius(v, unit)) }
    function clock(date) { return date ? date.toLocaleTimeString(Qt.locale(), Locale.ShortFormat) : "" }

    readonly property string icon: d["Condition Icon"] || "weather-none-available"
    readonly property string condition: d["Current Conditions"] || ""
    readonly property string place: String(d["Place"] || cfg.weatherPlace || "").split(",")[0]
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

    readonly property real lat: num(d["Latitude"])
    readonly property real lon: num(d["Longitude"])
    readonly property real tempC: celsius(d["Temperature"])
    readonly property real humidity: num(d["Humidity"])
    readonly property real windMs: isNaN(num(d["Wind Speed"])) ? NaN : W.toMs(d["Wind Speed"], d["Wind Speed Unit"])
    readonly property real feelsC: om && !isNaN(om.apparent) ? om.apparent : W.feelsLike(tempC, humidity, windMs)
    readonly property string windText: {
        if (isNaN(windMs)) return d["Wind Speed"] ? String(d["Wind Speed"]) : ""
        if (windMs < 0.5) return i18nc("no wind", "Calm")
        const v = fahrenheit ? i18nc("wind speed", "%1 mph", Math.round(windMs / 0.44704))
                             : i18nc("wind speed", "%1 km/h", Math.round(windMs * 3.6))
        const dir = d["Wind Direction"] && d["Wind Direction"] !== "VR" ? " " + d["Wind Direction"] : ""
        return v + dir
    }

    // the time, a minute at a time while the menu is open: for day and night, and the next hour
    property date now: new Date()
    Timer {
        interval: 60 * 1000
        repeat: true
        running: tile.shown
        triggeredOnStart: true
        onTriggered: tile.now = new Date()
    }
    readonly property var sun: W.sunTimes(now, lat, lon)
    readonly property string phase: W.phase(now, lat, lon, icon)
    readonly property string kind: W.kind(icon)

    // ---- Open-Meteo (opt-in) ----------------------------------------------------------
    property var om: null    // { lat, lon, fetched, apparent, hourly: [{time, icon, temp, pop}], next: [{time, mm}] }
    function fetchOnline() {
        if (!online || isNaN(lat) || isNaN(lon)) return
        // ~1 km is plenty for a forecast, and all the service gets
        const la = lat.toFixed(2), lo = lon.toFixed(2)
        if (om && om.lat === la && om.lon === lo && Date.now() - om.fetched < 20 * 60 * 1000) return
        const xhr = new XMLHttpRequest()
        xhr.onreadystatechange = () => {
            if (xhr.readyState !== XMLHttpRequest.DONE || xhr.status !== 200) return
            try {
                const r = JSON.parse(xhr.responseText)
                const h = r.hourly, m = r.minutely_15
                const hourly = []
                for (let i = 1; i < h.time.length; i++)          // [0] is the hour we are in
                    hourly.push({ time: new Date(h.time[i] * 1000), icon: W.iconForCode(h.weather_code[i], h.is_day[i] === 1),
                                  temp: h.temperature_2m[i], pop: h.precipitation_probability[i] })
                const next = []
                for (let i = 0; i < m.time.length; i++) next.push({ time: m.time[i] * 1000, mm: m.precipitation[i] })
                tile.om = { lat: la, lon: lo, fetched: Date.now(), apparent: r.current ? r.current.apparent_temperature : NaN,
                            hourly: hourly, next: next }
            } catch (e) {
                console.warn("perfectmenu: unexpected Open-Meteo answer", e)
            }
        }
        xhr.open("GET", "https://api.open-meteo.com/v1/forecast?latitude=" + la + "&longitude=" + lo
                 + "&current=apparent_temperature&hourly=temperature_2m,weather_code,precipitation_probability,is_day"
                 + "&minutely_15=precipitation&forecast_hours=13&forecast_minutely_15=6&timeformat=unixtime&timezone=auto")
        xhr.send()
    }
    onShownChanged: if (shown) fetchOnline()
    onOnlineChanged: { if (!online) om = null; fetchOnline() }
    onLatChanged: fetchOnline()
    onLonChanged: fetchOnline()
    Timer {
        interval: 30 * 60 * 1000
        repeat: true
        running: tile.online && tile.shown
        onTriggered: tile.fetchOnline()
    }
    readonly property var hourly: online && om ? om.hourly : []

    // "Rain in about 20 min", "Rain stopping in about 15 min", "Rain for the next hour"
    readonly property string rainNote: {
        if (!online || !om) return ""
        const t = now.getTime()
        const slots = om.next.filter(s => s.time + 15 * 60000 > t).slice(0, 4)
        if (slots.length === 0) return ""
        const wet = slots.map(s => s.mm >= 0.1)
        const snow = tempC <= 0.5
        const mins = s => Math.max(5, Math.round((s.time - t) / 60000 / 5) * 5)
        if (wet[0]) {
            const dry = wet.indexOf(false)
            if (dry < 0) return snow ? i18n("Snow for the next hour") : i18n("Rain for the next hour")
            return snow ? i18n("Snow stopping in about %1 min", mins(slots[dry]))
                        : i18n("Rain stopping in about %1 min", mins(slots[dry]))
        }
        const first = wet.indexOf(true)
        if (first < 0) return ""
        return snow ? i18n("Snow in about %1 min", mins(slots[first]))
                    : i18n("Rain in about %1 min", mins(slots[first]))
    }

    // ---- pictures (opt-in) ------------------------------------------------------------
    property string photo: ""
    readonly property var photoNames: {
        const tod = phase === "night" ? "night" : "day"
        const names = ({
            clear: ["clear", "sunny"], partly: ["partly-cloudy", "partly"], cloudy: ["cloudy", "overcast"],
            rain: ["rain"], storm: ["storm", "thunder", "rain"], snow: ["snow"], sleet: ["sleet", "snow", "rain"],
            fog: ["fog", "mist"]
        })[kind] || ["cloudy"]
        const out = []
        for (const n of names) {
            if (phase === "dawn" || phase === "dusk") out.push(n + "-" + phase)
            out.push(n + "-" + tod, n)
        }
        if (phase === "dawn" || phase === "dusk") out.push(phase)
        out.push(tod, "default")
        return out
    }
    function findPhoto() {
        if (background !== 2 || !photoFolder || !menu) { photo = ""; return }
        const want = JSON.stringify(photoNames) + photoFolder
        menu.run(["picture", photoFolder].concat(photoNames), out => {
            if (JSON.stringify(photoNames) + photoFolder !== want) return     // asked again since
            const f = out.trim()
            photo = f ? "file://" + f.split("/").map(encodeURIComponent).join("/") : ""
        })
    }
    readonly property string photoFolder: cfg.weatherPhotoFolder || ""
    onPhotoNamesChanged: findPhoto()
    onBackgroundChanged: findPhoto()
    onPhotoFolderChanged: findPhoto()
    Component.onCompleted: { findPhoto(); fetchOnline() }

    function activate() {
        if (d["Credit Url"]) menu.openUrl(d["Credit Url"])
    }

    // ---- background ---------------------------------------------------------------------
    readonly property bool onSky: ready && background !== 0
    Loader {
        anchors.fill: parent
        active: tile.onSky
        sourceComponent: WeatherScene {
            kind: tile.kind
            phase: tile.phase
            light: W.light(tile.icon)
            photo: tile.background === 2 ? tile.photo : ""
            running: tile.shown
            radius: Kirigami.Units.cornerRadius * 2   // same as the tile
        }
    }
    // a hint of the sky
    Rectangle {
        anchors.fill: parent
        visible: !tile.onSky
        radius: Kirigami.Units.cornerRadius * 2
        opacity: 0.35
        gradient: Gradient {
            GradientStop { position: 0; color: tile.skyColor() }
            GradientStop { position: 1; color: "transparent" }
        }
    }
    function skyColor() {
        if (phase === "night") return "#2b2f77"
        switch (kind) {
        case "storm": return "#4a4458"
        case "snow": case "sleet": return "#a9c8e8"
        case "rain": return "#3a5a85"
        case "fog": return "#8a9099"
        case "cloudy": case "partly": return "#5b7fa8"
        case "clear": return "#2f8ee0"
        }
        return "transparent"
    }

    // ---- no place chosen ------------------------------------------------------------------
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

    // ---- loading ----------------------------------------------------------------------------
    PlasmaComponents.BusyIndicator {
        anchors.centerIn: parent
        width: Math.min(parent.width, parent.height) / 2
        height: width
        visible: tile.source && !tile.ready
        running: visible
    }

    // ---- the weather ----------------------------------------------------------------------
    // light text on the sky or picture
    Item {
        anchors.fill: parent
        anchors.margins: Kirigami.Units.smallSpacing * 2
        visible: tile.ready
        Kirigami.Theme.colorSet: tile.onSky ? Kirigami.Theme.Complementary : Kirigami.Theme.View
        Kirigami.Theme.inherit: !tile.onSky

        readonly property bool wide: tile.cols >= 4
        readonly property bool tall: tile.rows >= 3

        GridLayout {
            anchors.fill: parent
            columns: parent.wide && !parent.tall ? 2 : 1
            rowSpacing: Kirigami.Units.smallSpacing * 2
            columnSpacing: Kirigami.Units.largeSpacing * 2

            // now, with the details beside it on big tiles
            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: !parent.parent.tall || !parent.parent.wide
                Layout.preferredWidth: parent.parent.wide && !parent.parent.tall ? (parent.width - parent.columnSpacing) / 2 : -1
                spacing: Kirigami.Units.largeSpacing * 2

                Current { Layout.fillWidth: true; Layout.fillHeight: true }
                Details {
                    visible: tile.cols >= 4 && tile.rows >= 3
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignTop
                }
            }

            // hourly or daily beside (½ tall) or under it (bigger; also on a tall square tile,
            // as Perfect Start has)
            ColumnLayout {
                visible: tile.cols >= 4 || (tile.cols >= 2 && tile.rows >= 4)
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: parent.parent.wide && !parent.parent.tall ? (parent.width - parent.columnSpacing) / 2 : -1
                spacing: Kirigami.Units.smallSpacing * 2

                PlasmaComponents.Label {
                    Layout.fillWidth: true
                    visible: tile.rows < 3 && text.length > 0
                    text: tile.rainNote
                    elide: Text.ElideRight
                    font.weight: Font.DemiBold
                }
                Hourly {
                    visible: tile.hourly.length > 0
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                }
                Daily {
                    visible: tile.forecast.length > 1 && (tile.hourly.length === 0 || tile.rows >= 4)
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                }
            }
        }
    }

    // icon, temperature and the short story
    component Current: GridLayout {
        id: current
        columns: tile.rows === 1 || tile.cols >= 2 ? 2 : 1
        columnSpacing: Kirigami.Units.smallSpacing * 2
        rowSpacing: 0

        Kirigami.Icon {
            source: tile.icon
            Layout.alignment: Qt.AlignCenter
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
                opacity: 0.85
            }
        }
        // under it when the tile is at least a full tile tall
        ColumnLayout {
            Layout.columnSpan: current.columns
            Layout.fillWidth: true
            visible: tile.rows > 1
            spacing: 0
            PlasmaComponents.Label {
                Layout.fillWidth: true
                visible: tile.cols > 1
                // on small tiles the next hour matters more than what it is like now
                text: tile.cols < 4 && tile.rainNote ? tile.rainNote : tile.condition
                font.weight: tile.cols < 4 && tile.rainNote ? Font.DemiBold : Font.Normal
                elide: Text.ElideRight
            }
            PlasmaComponents.Label {
                Layout.fillWidth: true
                visible: !!tile.today
                text: !tile.today ? ""
                    : tile.today.high === "" ? i18nc("low temperature", "↓ %1", tile.temp(tile.today.low))
                    : i18nc("high / low temperature", "↑ %1  ↓ %2", tile.temp(tile.today.high), tile.temp(tile.today.low))
                elide: Text.ElideRight
                font: Kirigami.Theme.smallFont
                opacity: 0.85
                horizontalAlignment: tile.cols === 1 ? Text.AlignHCenter : Text.AlignLeft
            }
            PlasmaComponents.Label {
                Layout.fillWidth: true
                text: tile.place
                elide: Text.ElideRight
                font: Kirigami.Theme.smallFont
                opacity: 0.7
                horizontalAlignment: tile.cols === 1 ? Text.AlignHCenter : Text.AlignLeft
            }
        }
    }

    // feels like, wind, humidity, sun, the next hour
    component Details: GridLayout {
        columns: 2
        columnSpacing: Kirigami.Units.largeSpacing
        rowSpacing: 0
        readonly property var entries: [
            [i18n("Feels like"), tile.degrees(tile.feelsC)],
            [i18n("Wind"), tile.windText],
            [i18n("Humidity"), isNaN(tile.humidity) ? "" : i18nc("percent", "%1%", Math.round(tile.humidity))],
            [i18n("Sunrise"), tile.sun ? tile.clock(tile.sun.sunrise) : ""],
            [i18n("Sunset"), tile.sun ? tile.clock(tile.sun.sunset) : ""],
            [i18n("Next hour"), tile.online && tile.om ? (tile.rainNote || i18n("Dry")) : ""]
        ].filter(r => r[1] && r[1] !== "–")
        Repeater {
            model: parent.entries.length * 2
            delegate: PlasmaComponents.Label {
                required property int index
                readonly property var row: parent.entries[Math.floor(index / 2)]
                readonly property bool value: index % 2 === 1
                Layout.fillWidth: value
                text: row ? row[value ? 1 : 0] : ""
                elide: Text.ElideRight
                font: Kirigami.Theme.smallFont
                opacity: value ? 1 : 0.75
            }
        }
    }

    // the next hours from Open-Meteo
    component Hourly: RowLayout {
        id: strip
        spacing: 0
        // from the tile, not the strip: the strip is only as wide as what is in it
        readonly property int fits: Math.max(1, Math.floor((tile.width / (tile.rows < 3 ? 2 : 1) - Kirigami.Units.largeSpacing * 2)
                                                          / (Kirigami.Units.gridUnit * 2.8)))
        Repeater {
            model: tile.hourly.slice(0, Math.min(strip.fits, 8))
            delegate: ColumnLayout {
                required property var modelData
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                Layout.maximumWidth: Number.POSITIVE_INFINITY
                Layout.alignment: Qt.AlignVCenter
                spacing: 0
                PlasmaComponents.Label {
                    Layout.alignment: Qt.AlignHCenter
                    text: tile.clock(modelData.time)
                    font: Kirigami.Theme.smallFont
                    opacity: 0.85
                }
                Kirigami.Icon {
                    Layout.alignment: Qt.AlignHCenter
                    source: modelData.icon
                    implicitWidth: Kirigami.Units.iconSizes.smallMedium
                    implicitHeight: implicitWidth
                }
                PlasmaComponents.Label {
                    Layout.alignment: Qt.AlignHCenter
                    text: tile.degrees(modelData.temp)
                    font: Kirigami.Theme.smallFont
                }
                PlasmaComponents.Label {
                    Layout.alignment: Qt.AlignHCenter
                    text: i18nc("percent", "%1%", modelData.pop)
                    font: Kirigami.Theme.smallFont
                    // only when rain is likely enough to matter
                    opacity: modelData.pop >= 20 ? 0.85 : 0
                }
            }
        }
    }

    // the coming days from the weather engine
    component Daily: RowLayout {
        spacing: Kirigami.Units.smallSpacing
        Repeater {
            model: tile.forecast.slice(1, tile.rows >= 3 ? 6 : 4)
            delegate: ColumnLayout {
                required property var modelData
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                Layout.maximumWidth: Number.POSITIVE_INFINITY
                Layout.alignment: Qt.AlignVCenter
                spacing: 0
                PlasmaComponents.Label {
                    Layout.alignment: Qt.AlignHCenter
                    text: modelData.day
                    font: Kirigami.Theme.smallFont
                    opacity: 0.85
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
                    text: (modelData.high === "" ? "" : tile.temp(modelData.high) + " ") + tile.temp(modelData.low)
                    font: Kirigami.Theme.smallFont
                }
            }
        }
    }
}
