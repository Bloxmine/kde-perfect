import QtQuick
import QtQuick.Layouts

import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.extras as PlasmaExtras
import org.kde.kirigami as Kirigami

// Sections (widgets, pinned, games, recent) — or search results while searching.
FocusScope {
    id: pane
    required property var menu
    property bool showSearchField: false
    signal focusSearch()

    // used by MenuView when this pane owns the search field (apps column hidden)
    function focusSearchField() { searchField.forceActiveFocus() }

    readonly property var files: ({ widgets: "WidgetsSection.qml", pinned: "PinnedSection.qml", frequent: "FrequentSection.qml",
                                    library: "GameLibrarySection.qml", games: "GamesSection.qml", recent: "RecentSection.qml" })
    // configured order, plus sections added in later versions (after the one they follow by
    // default), minus hidden ones
    readonly property var order: {
        const o = Array.from(menu.cfg.sectionOrder || []).filter(k => files[k])
        const keys = Object.keys(files)
        keys.forEach((k, i) => {
            if (o.indexOf(k) >= 0) return
            const after = i > 0 ? o.indexOf(keys[i - 1]) : -1
            o.splice(after + 1, 0, k)
        })
        return o.filter(k => Array.from(menu.cfg.hiddenSections || []).indexOf(k) < 0)
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Kirigami.Units.largeSpacing
        spacing: Kirigami.Units.largeSpacing

        PlasmaExtras.SearchField {
            id: searchField
            visible: pane.showSearchField
            Layout.fillWidth: true
            placeholderText: i18n("Type to search")
            text: pane.menu.searchText
            onTextEdited: pane.menu.searchText = text
            Keys.onDownPressed: results.forceActiveFocus()
            Keys.onReturnPressed: pane.menu.activateFirstResult()
            Keys.onEnterPressed: pane.menu.activateFirstResult()
        }

        RecentSearches {
            menu: pane.menu
            Layout.fillWidth: true
            visible: pane.showSearchField && menu.cfg.rememberSearches && !menu.searching && history.length > 0
        }

        SearchResults {
            id: results
            menu: pane.menu
            visible: pane.menu.searching
            Layout.fillWidth: true
            Layout.fillHeight: true
            onFocusSearch: pane.showSearchField ? pane.focusSearchField() : pane.focusSearch()
        }

        // the scroll bar fades out when not in use
        AutoHide { view: scroll }
        PlasmaComponents.ScrollView {
            id: scroll
            visible: !pane.menu.searching
            Layout.fillWidth: true
            Layout.fillHeight: true
            PlasmaComponents.ScrollBar.horizontal.policy: PlasmaComponents.ScrollBar.AlwaysOff
            contentWidth: availableWidth

            ColumnLayout {
                width: scroll.availableWidth
                spacing: Kirigami.Units.largeSpacing * 2

                Repeater {
                    model: pane.order
                    delegate: Loader {
                        required property string modelData
                        Layout.fillWidth: true
                        // sections need `menu` at creation (required property)
                        Component.onCompleted: {
                            const file = pane.files[modelData]
                            if (file) setSource(file, { menu: pane.menu })
                        }
                    }
                }
            }
        }
    }

    Connections {
        target: pane.menu
        function onActivateFirstResult() { results.activateFirst() }
    }

    // from the apps column: → enters the results, or the first section
    onActiveFocusChanged: if (activeFocus && pane.menu.searching) results.forceActiveFocus()
}
