import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2

import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.extras as PlasmaExtras
import org.kde.kirigami as Kirigami

// Pick a Plasma widget to put in the grid: every widget installed, with a search field.
PlasmaComponents.Popup {
    id: picker
    required property var menu
    property string listKey: "widgets"     // the widget list it goes into

    parent: QQC2.Overlay.overlay
    anchors.centerIn: parent
    width: Math.min(parent ? parent.width - Kirigami.Units.gridUnit * 2 : 0, Kirigami.Units.gridUnit * 26)
    height: Math.min(parent ? parent.height - Kirigami.Units.gridUnit * 2 : 0, Kirigami.Units.gridUnit * 30)
    modal: true
    focus: true
    onOpened: { filter.text = ""; filter.forceActiveFocus() }
    // the list of widgets is only loaded while the picker is open
    onAboutToShow: menu.listPlasmaWidgets = true
    onClosed: menu.listPlasmaWidgets = false

    readonly property string query: filter.text.trim().toLowerCase()

    contentItem: ColumnLayout {
        spacing: Kirigami.Units.smallSpacing
        Kirigami.Heading {
            level: 3
            text: i18n("Add a Plasma Widget")
        }
        PlasmaExtras.SearchField {
            id: filter
            Layout.fillWidth: true
            Keys.onDownPressed: { list.forceActiveFocus(); list.currentIndex = list.firstShown() }
            Keys.onReturnPressed: { const i = list.firstShown(); if (i >= 0) list.itemAtIndex(i).pick() }
        }
        PlasmaComponents.ScrollView {
            // room for the scroll bar whether it shows or not (see RightPane)
            leftPadding: mirrored ? PlasmaComponents.ScrollBar.vertical.width : 0
            rightPadding: mirrored ? 0 : PlasmaComponents.ScrollBar.vertical.width
            Layout.fillWidth: true
            Layout.fillHeight: true
            ListView {
                id: list
                clip: true
                model: picker.menu.plasmaWidgets ? picker.menu.plasmaWidgets.widgetsModel : null
                keyNavigationEnabled: true
                highlight: PlasmaExtras.Highlight {}
                highlightMoveDuration: 0
                function firstShown() {
                    for (let i = 0; i < count; i++) { const it = itemAtIndex(i); if (it && it.shown) return i }
                    return -1
                }
                delegate: PlasmaComponents.ItemDelegate {
                    id: row
                    required property int index
                    required property var model
                    // not the menu itself; and what the search asks for
                    readonly property bool shown: model.pluginName !== "io.github.bloxmine.perfectmenu"
                        && (picker.query === "" || (model.name || "").toLowerCase().indexOf(picker.query) >= 0
                            || (model.description || "").toLowerCase().indexOf(picker.query) >= 0)
                    visible: shown
                    height: shown ? implicitHeight : 0
                    width: ListView.view.width
                    enabled: model.isSupported !== false
                    function pick() {
                        picker.menu.addPlasmaWidget(model.pluginName, picker.listKey)
                        picker.close()
                    }
                    onClicked: pick()
                    Keys.onReturnPressed: pick()
                    Keys.onEnterPressed: pick()
                    contentItem: RowLayout {
                        spacing: Kirigami.Units.largeSpacing
                        Kirigami.Icon {
                            source: row.model.decoration
                            Layout.preferredWidth: Kirigami.Units.iconSizes.medium
                            Layout.preferredHeight: Kirigami.Units.iconSizes.medium
                        }
                        ColumnLayout {
                            spacing: 0
                            Layout.fillWidth: true
                            PlasmaComponents.Label {
                                Layout.fillWidth: true
                                text: row.model.name || ""
                                elide: Text.ElideRight
                            }
                            PlasmaComponents.Label {
                                Layout.fillWidth: true
                                text: row.model.isSupported === false ? (row.model.unsupportedMessage || "") : (row.model.description || "")
                                font: Kirigami.Theme.smallFont
                                opacity: 0.7
                                elide: Text.ElideRight
                                visible: text !== ""
                            }
                        }
                    }
                }
            }
        }
    }
}
