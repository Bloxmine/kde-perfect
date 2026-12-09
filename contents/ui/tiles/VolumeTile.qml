import QtQuick
import QtQuick.Layouts

import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.private.volume as Vol
import org.kde.plasma.private.brightnesscontrolplugin as Brightness
import org.kde.kirigami as Kirigami

// Volume of the output in use (with a menu to switch outputs) and screen brightness.
// ½ tall: volume only · 1 tall: volume and brightness · taller: a slider per screen
Item {
    id: tile
    property var menu
    property int cols: 2
    property int rows: 2

    readonly property var sink: Vol.PreferredDevice.sink
    readonly property int normal: Vol.PulseAudio.NormalVolume
    readonly property int percent: sink ? Math.round(sink.volume / normal * 100) : 0

    Vol.SinkModel { id: sinks }
    Brightness.ScreenBrightnessControl {
        id: screens
        isSilent: true      // no on-screen display while dragging
    }

    function activate() { if (sink) sink.muted = !sink.muted }

    function volumeIcon() {
        if (!sink || sink.muted || percent === 0) return "audio-volume-muted-symbolic"
        return "audio-volume-high-symbolic"
    }
    function icon(name) { return menu ? menu.sym(name) : name }

    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: Kirigami.Units.smallSpacing * 2
        anchors.rightMargin: Kirigami.Units.smallSpacing * 2
        spacing: 0

        // ---- volume ----
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: Kirigami.Units.smallSpacing
            PlasmaComponents.ToolButton {
                enabled: !!tile.sink
                icon.source: tile.icon(tile.volumeIcon())
                icon.color: Kirigami.Theme.textColor
                text: tile.sink && tile.sink.muted ? i18n("Unmute") : i18n("Mute")
                display: PlasmaComponents.AbstractButton.IconOnly
                PlasmaComponents.ToolTip.text: text
                PlasmaComponents.ToolTip.visible: hovered
                onClicked: tile.activate()
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                PlasmaComponents.Label {
                    Layout.fillWidth: true
                    visible: tile.rows > 1
                    text: tile.sink ? tile.sink.description : i18n("No sound output")
                    elide: Text.ElideRight
                    font: Kirigami.Theme.smallFont
                    opacity: 0.7
                }
                PlasmaComponents.Slider {
                    id: volumeSlider
                    Layout.fillWidth: true
                    enabled: !!tile.sink
                    from: 0
                    to: tile.normal
                    stepSize: tile.normal / 50
                    value: tile.sink ? tile.sink.volume : 0
                    opacity: tile.sink && tile.sink.muted ? 0.5 : 1
                    onMoved: if (tile.sink) { tile.sink.volume = value; if (tile.sink.muted) tile.sink.muted = false }
                    Accessible.name: i18n("Volume")
                }
            }
            PlasmaComponents.Label {
                Layout.minimumWidth: Kirigami.Units.gridUnit * 2
                horizontalAlignment: Text.AlignRight
                text: tile.percent + "%"
                font.features: { "tnum": 1 }
            }
            // other outputs
            PlasmaComponents.ToolButton {
                visible: outputs.count > 1 && tile.cols > 1
                icon.source: tile.icon("arrow-down-symbolic")
                icon.color: Kirigami.Theme.textColor
                text: i18n("Choose output")
                display: PlasmaComponents.AbstractButton.IconOnly
                PlasmaComponents.ToolTip.text: text
                PlasmaComponents.ToolTip.visible: hovered
                onClicked: outputMenu.popup(this, 0, height)
            }
        }

        // ---- brightness, one row per screen that can do it ----
        Repeater {
            model: tile.rows > 1 && screens.isBrightnessAvailable ? screens.displays : null
            delegate: RowLayout {
                id: screen
                required property int index
                required property string displayName
                required property string label
                required property int brightness
                required property int maxBrightness
                // a half row each from the second row on; the first screen only on a 1-tall tile
                visible: index < tile.rows - 1
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: Kirigami.Units.smallSpacing
                Kirigami.Icon {
                    Layout.preferredWidth: Kirigami.Units.iconSizes.smallMedium
                    Layout.preferredHeight: Kirigami.Units.iconSizes.smallMedium
                    Layout.leftMargin: Kirigami.Units.smallSpacing
                    Layout.rightMargin: Kirigami.Units.smallSpacing
                    source: tile.icon("brightness-high-symbolic")
                    color: Kirigami.Theme.textColor
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    PlasmaComponents.Label {
                        Layout.fillWidth: true
                        visible: tile.rows > 2
                        text: screen.label
                        elide: Text.ElideRight
                        font: Kirigami.Theme.smallFont
                        opacity: 0.7
                    }
                    PlasmaComponents.Slider {
                        Layout.fillWidth: true
                        from: Math.max(1, Math.round(screen.maxBrightness / 100))   // never quite dark
                        to: screen.maxBrightness
                        stepSize: Math.max(1, screen.maxBrightness / 50)
                        value: screen.brightness
                        onMoved: screens.setBrightness(screen.displayName, Math.round(value))
                        Accessible.name: i18n("Brightness of %1", screen.label)
                    }
                }
                PlasmaComponents.Label {
                    Layout.minimumWidth: Kirigami.Units.gridUnit * 2
                    horizontalAlignment: Text.AlignRight
                    text: Math.round(screen.brightness / Math.max(1, screen.maxBrightness) * 100) + "%"
                    font.features: { "tnum": 1 }
                }
            }
        }
        Item { Layout.fillHeight: true; visible: tile.rows > 1 && !screens.isBrightnessAvailable }
    }

    PlasmaComponents.Menu {
        id: outputMenu
        Instantiator {
            id: outputs
            model: sinks
            delegate: PlasmaComponents.MenuItem {
                required property var model
                text: model.Description
                checkable: true
                checked: model.Default
                onTriggered: model.PulseObject.default = true
            }
            onObjectAdded: (i, o) => outputMenu.insertItem(i, o)
            onObjectRemoved: (i, o) => outputMenu.removeItem(o)
        }
    }
}
