import QtQuick
import QtQuick.Layouts

import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.extras as PlasmaExtras
import org.kde.kirigami as Kirigami

// Results from Plasma's search plugins (KRunner): apps, files, settings, calculator,
// unit conversion, web shortcuts… — which plugins is set under Configure → Search.
FocusScope {
    id: results
    required property var menu
    signal focusSearch()

    readonly property var matches: menu.runnerModel.count > 0 ? menu.runnerModel.modelForRow(0) : null

    function activateFirst() {
        if (matches && list.count > 0) menu.trigger(matches, Math.max(0, list.currentIndex))
    }

    onActiveFocusChanged: if (activeFocus) { list.forceActiveFocus(); if (list.currentIndex < 0) list.currentIndex = 0 }

    // the scroll bar fades out when not in use
    AutoHide { view: resultsScroll }
    PlasmaComponents.ScrollView {
        id: resultsScroll
        anchors.fill: parent
        PlasmaComponents.ScrollBar.horizontal.policy: PlasmaComponents.ScrollBar.AlwaysOff

        ListView {
            id: list
            model: results.matches
            clip: true
            currentIndex: count > 0 ? 0 : -1
            keyNavigationEnabled: true
            highlightMoveDuration: 0
            boundsBehavior: Flickable.StopAtBounds
            highlight: PlasmaExtras.Highlight {}
            section.property: "group"
            section.delegate: Kirigami.Heading {
                required property string section
                level: 5
                width: ListView.view.width
                topPadding: Kirigami.Units.largeSpacing
                bottomPadding: Kirigami.Units.smallSpacing
                leftPadding: Kirigami.Units.smallSpacing
                text: section
                opacity: 0.7
                visible: section.length > 0
            }

            Keys.onReturnPressed: results.menu.trigger(model, currentIndex)
            Keys.onEnterPressed: results.menu.trigger(model, currentIndex)
            Keys.onUpPressed: event => {
                if (currentIndex <= 0) results.focusSearch()
                else decrementCurrentIndex()
            }

            delegate: PlasmaComponents.ItemDelegate {
                id: match
                required property int index
                required property var model
                width: ListView.view.width
                highlighted: ListView.isCurrentItem
                hoverEnabled: true
                onHoveredChanged: if (hovered && !list.moving) list.currentIndex = index
                onClicked: results.menu.trigger(list.model, index)
                onPressAndHold: ctx.openFor(list.model, index, model.favoriteId, model.actionList)
                TapHandler {
                    acceptedButtons: Qt.RightButton
                    onTapped: ctx.openFor(list.model, match.index, match.model.favoriteId, match.model.actionList)
                }

                contentItem: RowLayout {
                    spacing: Kirigami.Units.largeSpacing
                    Kirigami.Icon {
                        source: match.model.decoration
                        Layout.preferredWidth: Kirigami.Units.iconSizes.medium
                        Layout.preferredHeight: Kirigami.Units.iconSizes.medium
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        PlasmaComponents.Label {
                            Layout.fillWidth: true
                            text: match.model.display
                            elide: Text.ElideRight
                        }
                        PlasmaComponents.Label {
                            Layout.fillWidth: true
                            text: match.model.description || ""
                            visible: text.length > 0 && text !== match.model.display
                            elide: Text.ElideMiddle
                            font: Kirigami.Theme.smallFont
                            opacity: 0.7
                        }
                    }
                }
            }

            PlasmaExtras.PlaceholderMessage {
                anchors.centerIn: parent
                width: parent.width - Kirigami.Units.gridUnit * 4
                visible: list.count === 0 && results.menu.searching
                iconName: "edit-none"
                text: i18n("No results")
            }
        }
    }

    AppContextMenu { id: ctx; menu: results.menu }
}
