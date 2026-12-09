import QtQuick
import QtQuick.Layouts
import QtQuick.Dialogs as QtDialogs

import org.kde.plasma.components as PlasmaComponents
import org.kde.kdeconnect as KDEConnect
import org.kde.kirigami as Kirigami

// Phones and tablets paired with KDE Connect: battery, ring (find my phone) and send files.
// One device per half row.
Item {
    id: tile
    property var menu
    property int cols: 2
    property int rows: 2

    KDEConnect.DevicesModel {
        id: devices
        displayFilter: KDEConnect.DevicesModel.Paired | KDEConnect.DevicesModel.Reachable
    }

    function activate() { KDEConnect.OpenConfig.openConfiguration(); if (menu) menu.close() }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Kirigami.Units.smallSpacing * 2
        visible: devices.count <= 0
        spacing: Kirigami.Units.smallSpacing
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Kirigami.Icon {
                Layout.preferredWidth: Kirigami.Units.iconSizes.medium
                Layout.preferredHeight: Kirigami.Units.iconSizes.medium
                source: "kdeconnect"
                opacity: 0.6
            }
            PlasmaComponents.Label {
                Layout.fillWidth: true
                text: i18n("No phone connected")
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
                opacity: 0.7
            }
            PlasmaComponents.Button {
                visible: tile.cols > 1
                text: i18n("Pair…")
                onClicked: tile.activate()
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Kirigami.Units.smallSpacing * 2
        visible: devices.count > 0
        spacing: 0

        Repeater {
            model: devices
            delegate: RowLayout {
                id: phone
                required property int index
                required property var model
                readonly property KDEConnect.DeviceDbusInterface device: KDEConnect.DeviceDbusInterfaceFactory.create(model.deviceId)
                visible: index < tile.rows
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredHeight: 1
                spacing: Kirigami.Units.smallSpacing

                KDEConnect.PluginChecker { id: hasBattery; pluginName: "battery"; device: phone.device }
                KDEConnect.PluginChecker { id: hasRing; pluginName: "findmyphone"; device: phone.device }
                KDEConnect.PluginChecker { id: hasShare; pluginName: "share"; device: phone.device }
                property KDEConnect.BatteryDbusInterface battery:
                    hasBattery.available ? KDEConnect.DeviceBatteryDbusInterfaceFactory.create(phone.model.deviceId) : null
                property KDEConnect.FindMyPhoneDbusInterface finder:
                    hasRing.available ? KDEConnect.FindMyPhoneDbusInterfaceFactory.create(phone.model.deviceId) : null
                property KDEConnect.ShareDbusInterface share:
                    hasShare.available ? KDEConnect.ShareDbusInterfaceFactory.create(phone.model.deviceId) : null
                readonly property int charge: battery ? battery.charge : -1

                Kirigami.Icon {
                    Layout.preferredWidth: Kirigami.Units.iconSizes.medium
                    Layout.preferredHeight: Kirigami.Units.iconSizes.medium
                    source: phone.model.iconName || "smartphone"
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    PlasmaComponents.Label {
                        Layout.fillWidth: true
                        text: phone.model.name || phone.model.display || ""
                        elide: Text.ElideRight
                        font.weight: Font.DemiBold
                    }
                    PlasmaComponents.Label {
                        Layout.fillWidth: true
                        visible: phone.charge > -1
                        text: phone.battery && phone.battery.isCharging ? i18n("%1% charging", phone.charge) : i18n("%1%", phone.charge)
                        elide: Text.ElideRight
                        font: Kirigami.Theme.smallFont
                        opacity: 0.7
                    }
                }
                PlasmaComponents.ToolButton {
                    visible: !!phone.finder && tile.cols > 1
                    icon.name: "irc-voice"
                    text: i18n("Ring my phone")
                    display: PlasmaComponents.AbstractButton.IconOnly
                    PlasmaComponents.ToolTip.text: text
                    PlasmaComponents.ToolTip.visible: hovered
                    onClicked: phone.finder.ring()
                }
                PlasmaComponents.ToolButton {
                    visible: !!phone.share && tile.cols > 1
                    icon.name: "document-send"
                    text: i18n("Send a file")
                    display: PlasmaComponents.AbstractButton.IconOnly
                    PlasmaComponents.ToolTip.text: text
                    PlasmaComponents.ToolTip.visible: hovered
                    onClicked: { fileDialog.target = phone.share; fileDialog.open() }
                }
            }
        }
        Item { Layout.fillHeight: true; visible: devices.count < tile.rows }
    }

    QtDialogs.FileDialog {
        id: fileDialog
        property var target: null
        title: i18n("Send to phone")
        fileMode: QtDialogs.FileDialog.OpenFiles
        onAccepted: if (target) target.shareUrls(selectedFiles)
    }
}
