import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import QtQuick.Dialogs as QtDialogs

import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.plasma.plasma5support as P5Support

KCM.SimpleKCM {
    id: page
    property alias cfg_widgetColumns: colsSpin.value
    property string cfg_weatherSource
    property string cfg_weatherPlace
    property alias cfg_temperatureUnit: unitCombo.currentIndex
    property var cfg_toggles: []
    property alias cfg_clockSeconds: secondsBox.checked
    property alias cfg_weatherBackground: backgroundCombo.currentIndex
    property alias cfg_weatherPhotoFolder: folderField.text
    property alias cfg_weatherOnline: onlineBox.checked
    property string cfg_widgets      // kept as is; widgets are added and sized in the menu itself
    property var cfg_worldClocks: []
    property alias cfg_photoFolder: photoField.text
    property alias cfg_photoInterval: photoSpin.value
    property var cfg_newsFeeds: []
    property var cfg_agendaPlugins: []
    property string cfg_timerState   // kept as is

    // ---- world clock: every zone the system knows, to search in ---------------
    property var allZones: []
    P5Support.DataSource {
        engine: "executable"
        connectedSources: ["timedatectl list-timezones 2>/dev/null || (cd /usr/share/zoneinfo && find . -type f -name '[A-Z]*' | sed 's|^./||' | grep / | sort)"]
        onNewData: (source, data) => {
            page.allZones = String(data["stdout"] || "").split("\n").filter(z => z.indexOf("/") > 0)
            disconnectSource(source)
        }
    }
    readonly property var zoneMatches: {
        const q = zoneField.text.trim().toLowerCase().replace(/ /g, "_")
        if (q.length < 2) return []
        return allZones.filter(z => z.toLowerCase().indexOf(q) >= 0 && Array.from(cfg_worldClocks).indexOf(z) < 0).slice(0, 8)
    }
    function addZone(z) { cfg_worldClocks = Array.from(cfg_worldClocks).concat([z]); zoneField.text = "" }
    function removeZone(z) { cfg_worldClocks = Array.from(cfg_worldClocks).filter(x => x !== z) }
    function moveZone(z, d) {
        const l = Array.from(cfg_worldClocks), i = l.indexOf(z), j = i + d
        if (i < 0 || j < 0 || j >= l.length) return
        l[i] = l[j]; l[j] = z
        cfg_worldClocks = l
    }

    // ---- news feeds ----
    function addFeed(url) {
        url = url.trim()
        if (!/^https?:\/\//.test(url)) url = "https://" + url
        if (Array.from(cfg_newsFeeds).indexOf(url) < 0) cfg_newsFeeds = Array.from(cfg_newsFeeds).concat([url])
        feedField.text = ""
    }
    function removeFeed(url) { cfg_newsFeeds = Array.from(cfg_newsFeeds).filter(x => x !== url) }

    // ---- agenda ----
    readonly property var agendaSources: [
        ["pimevents", i18n("Your calendars (accounts set up in Merkuro or KOrganizer)")],
        ["holidaysevents", i18n("Holidays")],
        ["astronomicalevents", i18n("Moon phases and seasons")]
    ]
    function setAgendaPlugin(id, on) {
        const l = Array.from(cfg_agendaPlugins).filter(x => x !== id)
        if (on) l.push(id)
        cfg_agendaPlugins = l
    }

    QtDialogs.FolderDialog {
        id: photoDialog
        title: i18n("Folder with pictures")
        onAccepted: {
            const s = String(selectedFolder).replace(/^file:\/\//, "")
            try { photoField.text = decodeURIComponent(s) } catch (e) { photoField.text = s }
        }
    }

    // ---- weather place search: ask every provider, list what they find --------
    property var providers: ({})     // id → display name
    property var places: []          // [{label, provider, source}]
    property int pending: 0
    property bool searched: false

    P5Support.DataSource {
        id: weather
        engine: "weather"
        connectedSources: ["ions"]
        onNewData: (source, data) => {
            if (source === "ions") {
                const p = {}
                for (const k in data) {
                    const f = String(data[k]).split("|")
                    if (f.length >= 2) p[f[1]] = f[0]
                }
                page.providers = p
                return
            }
            if (data["validate"] === undefined) return
            disconnectSource(source)
            page.pending = Math.max(0, page.pending - 1)
            const f = String(data["validate"]).split("|")
            if (f[1] !== "valid") return
            const found = page.places.slice()
            for (let i = 3; i < f.length; i++) {
                if (f[i] !== "place") continue
                const name = f[i + 1]
                let src = f[0] + "|weather|" + name
                if (f[i + 2] === "extra") src += "|" + f[i + 3]
                found.push({ label: name, provider: page.providers[f[0]] || f[0], source: src })
            }
            page.places = found
        }
    }
    function search(text) {
        text = text.trim()
        if (!text) return
        places = []
        searched = true
        const ids = Object.keys(providers)
        pending = ids.length
        for (const id of ids) weather.connectSource(id + "|validate|" + text)
    }

    QtDialogs.FolderDialog {
        id: folderDialog
        title: i18n("Folder with weather pictures")
        onAccepted: {
            const s = String(selectedFolder).replace(/^file:\/\//, "")
            try { folderField.text = decodeURIComponent(s) } catch (e) { folderField.text = s }
        }
    }

    // ---- toggles --------------------------------------------------------------
    readonly property var toggleNames: ({
        wifi: i18n("Wi-Fi"), bluetooth: i18n("Bluetooth"), dnd: i18n("Do Not Disturb"),
        nightlight: i18n("Night Light"), powerprofile: i18n("Power profile"), airplane: i18n("Airplane mode")
    })
    readonly property var toggleOrder: {
        const on = Array.from(cfg_toggles || []).filter(k => toggleNames[k])
        return on.concat(Object.keys(toggleNames).filter(k => on.indexOf(k) < 0))
    }
    function toggleOn(k) { return Array.from(cfg_toggles || []).indexOf(k) >= 0 }
    function setToggle(k, on) {
        const l = Array.from(cfg_toggles || []).filter(x => x !== k)
        if (on) l.push(k)
        cfg_toggles = l
    }
    function moveToggle(k, d) {
        const l = Array.from(cfg_toggles || [])
        const i = l.indexOf(k), j = i + d
        if (i < 0 || j < 0 || j >= l.length) return
        l[i] = l[j]; l[j] = k
        cfg_toggles = l
    }

    Kirigami.FormLayout {
        QQC2.Label {
            Layout.maximumWidth: Kirigami.Units.gridUnit * 26
            wrapMode: Text.Wrap
            text: i18n("Add widgets with + in the menu. Right-click a widget to resize, move or remove it. Rows are half a tile tall, so small widgets fit in the gaps.")
        }
        RowLayout {
            Kirigami.FormData.label: i18n("Widget grid:")
            QQC2.SpinBox { id: colsSpin; from: 2; to: 8 }
            QQC2.Label { text: i18n("tiles wide") }
        }

        Kirigami.Separator { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Weather") }

        QQC2.Label {
            Kirigami.FormData.label: i18n("Location:")
            text: page.cfg_weatherPlace || i18n("Not set")
            font.weight: Font.DemiBold
        }
        RowLayout {
            Kirigami.FormData.label: i18n("Find a place:")
            QQC2.TextField {
                id: placeField
                Layout.preferredWidth: Kirigami.Units.gridUnit * 14
                placeholderText: i18n("City name")
                onAccepted: page.search(text)
            }
            QQC2.Button {
                text: i18n("Search")
                icon.name: "search"
                enabled: placeField.text.trim().length > 0 && Object.keys(page.providers).length > 0
                onClicked: page.search(placeField.text)
            }
            QQC2.BusyIndicator {
                running: page.pending > 0
                visible: running
                Layout.preferredHeight: Kirigami.Units.iconSizes.medium
                Layout.preferredWidth: Layout.preferredHeight
            }
        }
        QQC2.Label {
            visible: page.searched && page.pending === 0 && page.places.length === 0
            text: i18n("No places found.")
            opacity: 0.7
        }
        ColumnLayout {
            visible: page.places.length > 0
            spacing: 0
            Repeater {
                model: page.places
                delegate: QQC2.RadioButton {
                    required property var modelData
                    text: i18nc("place (weather provider)", "%1 (%2)", modelData.label, modelData.provider)
                    checked: page.cfg_weatherSource === modelData.source
                    onToggled: if (checked) { page.cfg_weatherSource = modelData.source; page.cfg_weatherPlace = modelData.label }
                }
            }
        }
        QQC2.ComboBox {
            id: unitCombo
            Kirigami.FormData.label: i18n("Temperature:")
            model: [i18n("Celsius (°C)"), i18n("Fahrenheit (°F)")]
        }
        QQC2.ComboBox {
            id: backgroundCombo
            Kirigami.FormData.label: i18n("Background:")
            model: [i18n("A hint of colour"), i18n("Animated sky"), i18n("Pictures from a folder")]
        }
        RowLayout {
            Kirigami.FormData.label: i18n("Picture folder:")
            enabled: backgroundCombo.currentIndex === 2
            QQC2.TextField {
                id: folderField
                Layout.preferredWidth: Kirigami.Units.gridUnit * 14
                placeholderText: i18n("~/Pictures/Weather")
            }
            QQC2.Button {
                icon.name: "document-open-folder"
                onClicked: folderDialog.open()
                Accessible.name: i18n("Choose folder")
                QQC2.ToolTip.text: Accessible.name
                QQC2.ToolTip.visible: hovered
            }
        }
        QQC2.Label {
            Layout.maximumWidth: Kirigami.Units.gridUnit * 26
            visible: backgroundCombo.currentIndex === 2
            wrapMode: Text.Wrap
            font: Kirigami.Theme.smallFont
            opacity: 0.8
            text: i18n("Name pictures after the weather: clear, partly-cloudy, cloudy, rain, storm, snow, sleet or fog, optionally followed by -day, -night, -dawn or -dusk (for example rain-night.jpg). default.jpg is used when nothing else fits; with no picture at all the animated sky is shown.")
        }
        QQC2.CheckBox {
            id: onlineBox
            Kirigami.FormData.label: i18n("Hourly forecast:")
            text: i18n("Get it from open-meteo.com")
        }
        QQC2.Label {
            Layout.maximumWidth: Kirigami.Units.gridUnit * 26
            wrapMode: Text.Wrap
            font: Kirigami.Theme.smallFont
            opacity: 0.8
            text: i18n("Adds the next hours and a note when rain is coming within the hour. This sends the place's rough position (about 1 km) to open-meteo.com about every 30 minutes while the menu is open. Sunrise, sunset and feels-like work without it.")
        }

        Kirigami.Separator { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Quick toggles") }

        ColumnLayout {
            Kirigami.FormData.label: i18n("Show, in this order:")
            Kirigami.FormData.labelAlignment: Qt.AlignTop
            spacing: 0
            Repeater {
                model: page.toggleOrder
                delegate: RowLayout {
                    required property string modelData
                    readonly property bool on: page.toggleOn(modelData)
                    QQC2.CheckBox {
                        Layout.minimumWidth: Kirigami.Units.gridUnit * 9
                        text: page.toggleNames[modelData]
                        checked: parent.on
                        onToggled: page.setToggle(modelData, checked)
                    }
                    QQC2.ToolButton {
                        icon.name: "arrow-up"; enabled: parent.on
                        onClicked: page.moveToggle(modelData, -1)
                        Accessible.name: i18n("Move up")
                    }
                    QQC2.ToolButton {
                        icon.name: "arrow-down"; enabled: parent.on
                        onClicked: page.moveToggle(modelData, 1)
                        Accessible.name: i18n("Move down")
                    }
                }
            }
        }

        Kirigami.Separator { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Clock") }

        QQC2.CheckBox {
            id: secondsBox
            text: i18n("Show seconds")
        }

        Kirigami.Separator { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("World clock") }

        ColumnLayout {
            Kirigami.FormData.label: i18n("Places:")
            Kirigami.FormData.labelAlignment: Qt.AlignTop
            spacing: 0
            QQC2.Label {
                visible: page.cfg_worldClocks.length === 0
                text: i18n("None yet")
                opacity: 0.7
            }
            Repeater {
                model: Array.from(page.cfg_worldClocks)
                delegate: RowLayout {
                    required property string modelData
                    QQC2.Label {
                        Layout.minimumWidth: Kirigami.Units.gridUnit * 12
                        text: modelData.replace(/_/g, " ")
                    }
                    QQC2.ToolButton { icon.name: "arrow-up"; onClicked: page.moveZone(modelData, -1); Accessible.name: i18n("Move up") }
                    QQC2.ToolButton { icon.name: "arrow-down"; onClicked: page.moveZone(modelData, 1); Accessible.name: i18n("Move down") }
                    QQC2.ToolButton { icon.name: "edit-delete-remove"; onClicked: page.removeZone(modelData); Accessible.name: i18n("Remove") }
                }
            }
        }
        QQC2.TextField {
            id: zoneField
            Kirigami.FormData.label: i18n("Add a place:")
            Layout.preferredWidth: Kirigami.Units.gridUnit * 14
            placeholderText: i18n("City or time zone, e.g. Tokyo")
            onAccepted: if (page.zoneMatches.length) page.addZone(page.zoneMatches[0])
        }
        ColumnLayout {
            visible: page.zoneMatches.length > 0
            spacing: 0
            Repeater {
                model: page.zoneMatches
                delegate: QQC2.Button {
                    required property string modelData
                    flat: true
                    icon.name: "list-add"
                    text: modelData.replace(/_/g, " ")
                    onClicked: page.addZone(modelData)
                }
            }
        }

        Kirigami.Separator { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Photo frame") }

        RowLayout {
            Kirigami.FormData.label: i18n("Pictures from:")
            QQC2.TextField {
                id: photoField
                Layout.preferredWidth: Kirigami.Units.gridUnit * 14
                placeholderText: i18n("Steam screenshots, else Pictures")
            }
            QQC2.Button {
                icon.name: "document-open-folder"
                onClicked: photoDialog.open()
                Accessible.name: i18n("Choose folder")
                QQC2.ToolTip.text: Accessible.name
                QQC2.ToolTip.visible: hovered
            }
        }
        RowLayout {
            Kirigami.FormData.label: i18n("Next picture every:")
            QQC2.SpinBox { id: photoSpin; from: 3; to: 600 }
            QQC2.Label { text: i18n("seconds") }
        }

        Kirigami.Separator { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("News") }

        ColumnLayout {
            Kirigami.FormData.label: i18n("Feeds:")
            Kirigami.FormData.labelAlignment: Qt.AlignTop
            spacing: 0
            QQC2.Label {
                visible: page.cfg_newsFeeds.length === 0
                text: i18n("None yet")
                opacity: 0.7
            }
            Repeater {
                model: Array.from(page.cfg_newsFeeds)
                delegate: RowLayout {
                    required property string modelData
                    QQC2.Label {
                        Layout.maximumWidth: Kirigami.Units.gridUnit * 20
                        text: modelData
                        elide: Text.ElideMiddle
                    }
                    QQC2.ToolButton { icon.name: "edit-delete-remove"; onClicked: page.removeFeed(modelData); Accessible.name: i18n("Remove") }
                }
            }
        }
        RowLayout {
            Kirigami.FormData.label: i18n("Add a feed:")
            QQC2.TextField {
                id: feedField
                Layout.preferredWidth: Kirigami.Units.gridUnit * 14
                placeholderText: i18n("RSS or Atom address")
                onAccepted: if (text.trim()) page.addFeed(text)
            }
            QQC2.Button {
                text: i18n("Add")
                icon.name: "list-add"
                enabled: feedField.text.trim().length > 0
                onClicked: page.addFeed(feedField.text)
            }
        }
        QQC2.Label {
            Layout.maximumWidth: Kirigami.Units.gridUnit * 26
            wrapMode: Text.Wrap
            font: Kirigami.Theme.smallFont
            opacity: 0.8
            text: i18n("The menu fetches these addresses when it opens, at most every 20 minutes.")
        }

        Kirigami.Separator { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Agenda") }

        ColumnLayout {
            Kirigami.FormData.label: i18n("Show:")
            Kirigami.FormData.labelAlignment: Qt.AlignTop
            spacing: 0
            Repeater {
                model: page.agendaSources
                delegate: QQC2.CheckBox {
                    required property var modelData
                    text: modelData[1]
                    checked: Array.from(page.cfg_agendaPlugins).indexOf(modelData[0]) >= 0
                    onToggled: page.setAgendaPlugin(modelData[0], checked)
                }
            }
        }
        QQC2.Label {
            Layout.maximumWidth: Kirigami.Units.gridUnit * 26
            wrapMode: Text.Wrap
            font: Kirigami.Theme.smallFont
            opacity: 0.8
            text: i18n("Which country's holidays are shown is set in the Digital Clock's settings (Calendar page).")
        }
    }
}
