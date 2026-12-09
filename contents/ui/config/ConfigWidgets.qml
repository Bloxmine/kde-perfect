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
    }
}
