import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2

import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.extras as PlasmaExtras
import org.kde.kirigami as Kirigami

// Search field and the A–Z list of every app.
FocusScope {
    id: column
    required property var menu
    signal moveRight()

    function focusSearch() { search.forceActiveFocus() }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Kirigami.Units.largeSpacing
        spacing: Kirigami.Units.largeSpacing

        PlasmaExtras.SearchField {
            id: search
            Layout.fillWidth: true
            placeholderText: i18n("Type to search")
            text: column.menu.searchText
            onTextEdited: column.menu.searchText = text
            Keys.onDownPressed: event => {
                if (column.menu.searching) column.moveRight()
                else { list.forceActiveFocus(); list.currentIndex = 0 }
            }
            Keys.onReturnPressed: column.menu.activateFirstResult()
            Keys.onEnterPressed: column.menu.activateFirstResult()
        }

        RecentSearches {
            menu: column.menu
            Layout.fillWidth: true
        }

        Kirigami.Heading {
            level: 3
            text: i18n("All apps")
            color: Kirigami.Theme.textColor
        }

        // the scroll bar fades out when not in use
        AutoHide { view: appsScroll }
        PlasmaComponents.ScrollView {
            id: appsScroll
            Layout.fillWidth: true
            Layout.fillHeight: true
            PlasmaComponents.ScrollBar.horizontal.policy: PlasmaComponents.ScrollBar.AlwaysOff

            ListView {
                id: list
                model: column.menu.allAppsModel
                clip: true
                currentIndex: -1
                keyNavigationEnabled: true
                highlightMoveDuration: 0
                boundsBehavior: Flickable.StopAtBounds
                section.property: "display"
                section.criteria: ViewSection.FirstCharacter
                section.delegate: Kirigami.Heading {
                    required property string section
                    level: 4
                    width: ListView.view.width
                    topPadding: Kirigami.Units.largeSpacing
                    bottomPadding: Kirigami.Units.smallSpacing
                    leftPadding: Kirigami.Units.smallSpacing
                    text: /[0-9]/.test(section) ? "#" : section.toUpperCase()
                    opacity: 0.8
                }
                highlight: PlasmaExtras.Highlight {}

                // back at the first app: show its letter heading too, not just the app
                onCurrentIndexChanged: if (currentIndex === 0) positionViewAtBeginning()
                Keys.onReturnPressed: if (currentIndex >= 0) column.menu.trigger(model, currentIndex)
                Keys.onEnterPressed: if (currentIndex >= 0) column.menu.trigger(model, currentIndex)
                Keys.onRightPressed: column.moveRight()
                Keys.onUpPressed: event => {
                    if (currentIndex <= 0) column.focusSearch()
                    else decrementCurrentIndex()
                }

                delegate: PlasmaComponents.ItemDelegate {
                    id: app
                    required property int index
                    required property var model
                    width: ListView.view.width
                    text: model.display
                    icon.source: model.decoration
                    icon.width: Kirigami.Units.iconSizes.medium
                    icon.height: Kirigami.Units.iconSizes.medium
                    hoverEnabled: true
                    highlighted: ListView.isCurrentItem
                    // hovering moves the highlight, like Kickoff
                    onHoveredChanged: { if (hovered && !list.moving) list.currentIndex = index; else if (!hovered && !list.activeFocus && list.currentIndex === index) list.currentIndex = -1 }
                    PlasmaComponents.ToolTip.text: model.description || ""
                    PlasmaComponents.ToolTip.visible: hovered && !!model.description
                    PlasmaComponents.ToolTip.delay: Kirigami.Units.toolTipDelay * 3
                    onClicked: column.menu.trigger(list.model, index)

                    TapHandler {
                        acceptedButtons: Qt.RightButton
                        onTapped: ctx.openFor(list.model, app.index, app.model.favoriteId, app.model.actionList)
                    }
                    // touch: press and hold for the menu
                    onPressAndHold: ctx.openFor(list.model, index, model.favoriteId, model.actionList)
                }
            }
        }
    }

    AppContextMenu { id: ctx; menu: column.menu }
}
