import QtQuick
import QtQuick.Layouts

import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.extras as PlasmaExtras
import org.kde.kirigami as Kirigami

// Sections (widgets, pinned, games, recent) — or search results while searching.
// With pages on, the sections are split over a Home and a Games page: tabs at the top,
// swipe sideways on a touch screen, or Ctrl+Page Up/Down.
FocusScope {
    id: pane
    required property var menu
    property bool showSearchField: false
    signal focusSearch()

    // used by MenuView when this pane owns the search field (apps column hidden)
    function focusSearchField() { searchField.forceActiveFocus() }

    // key → [file, extra properties]
    readonly property var files: ({
        gamewidgets: ["WidgetsSection.qml", { key: "gamewidgets", listKey: "gamingWidgets", title: i18n("Game widgets") }],
        widgets: ["WidgetsSection.qml", {}], pinned: ["PinnedSection.qml", {}], frequent: ["FrequentSection.qml", {}],
        library: ["GameLibrarySection.qml", {}], games: ["GamesSection.qml", {}], recent: ["RecentSection.qml", {}]
    })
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
    readonly property bool usePages: menu.cfg.usePages
    readonly property var gamesKeys: Array.from(menu.cfg.gamesPageSections || [])
    readonly property var pageSections: usePages
        ? [order.filter(k => gamesKeys.indexOf(k) < 0), order.filter(k => gamesKeys.indexOf(k) >= 0)]
        : [order.filter(k => k !== "gamewidgets"), []]
    readonly property int pageCount: usePages && pageSections[1].length > 0 ? 2 : 1
    readonly property int page: Math.min(menu.currentPage, pageCount - 1)

    function setPage(p) {
        p = Math.max(0, Math.min(pageCount - 1, p))
        menu.currentPage = p
        menu.cfg.lastPage = p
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
            // a tap with a finger brings up the on-screen keyboard (unless KWin has its own)
            TapHandler {
                acceptedDevices: PointerDevice.TouchScreen
                onTapped: if (pane.menu.cfg.touchKeyboard && !pane.menu.systemKeyboard) pane.menu.keyboardOpen = true
            }
        }

        RecentSearches {
            menu: pane.menu
            Layout.fillWidth: true
            visible: pane.showSearchField && menu.cfg.rememberSearches && !menu.searching && history.length > 0
        }

        // Home · Games
        RowLayout {
            Layout.fillWidth: true
            visible: pane.pageCount > 1 && !pane.menu.searching
            spacing: Kirigami.Units.smallSpacing
            Repeater {
                model: [[i18n("Home"), "user-home-symbolic"], [i18n("Games"), "input-gaming"]]
                delegate: Chip {
                    required property var modelData
                    required property int index
                    text: modelData[0]
                    iconName: pane.menu.sym(modelData[1])
                    checked: pane.page === index
                    onClicked: pane.setPage(index)
                }
            }
            Item { Layout.fillWidth: true }
        }

        SearchResults {
            id: results
            menu: pane.menu
            visible: pane.menu.searching
            Layout.fillWidth: true
            Layout.fillHeight: true
            onFocusSearch: pane.showSearchField ? pane.focusSearchField() : pane.focusSearch()
        }

        // the pages, side by side; the one shown slides in
        Item {
            id: pages
            visible: !pane.menu.searching
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true

            property real dragOffset: 0
            readonly property real slide: -pane.page * width + dragOffset

            Repeater {
                model: pane.pageCount
                delegate: Item {
                    id: pageItem
                    required property int index
                    width: pages.width
                    height: pages.height
                    x: index * pages.width + pages.slide
                    Behavior on x {
                        enabled: pages.dragOffset === 0 && pane.menu.animate
                        NumberAnimation { duration: Kirigami.Units.longDuration; easing.type: Easing.OutCubic }
                    }
                    // pages out of sight don't take keyboard focus or work
                    visible: x > -width && x < pages.width

                    // the scroll bar fades out when not in use
                    AutoHide { view: scroll }
                    PlasmaComponents.ScrollView {
                        id: scroll
                        anchors.fill: parent
                        PlasmaComponents.ScrollBar.horizontal.policy: PlasmaComponents.ScrollBar.AlwaysOff
                        // always leave room for the scroll bar. Plasma's ScrollView only does so
                        // while the bar shows, and the sections reflow with the width: with content
                        // about as tall as the view, the bar coming and going changed the width,
                        // which changed the height, which toggled the bar… and Plasma hung.
                        leftPadding: mirrored ? PlasmaComponents.ScrollBar.vertical.width : 0
                        rightPadding: mirrored ? 0 : PlasmaComponents.ScrollBar.vertical.width
                        contentWidth: availableWidth

                        ColumnLayout {
                            width: scroll.availableWidth
                            spacing: Kirigami.Units.largeSpacing * 2

                            Repeater {
                                model: pane.pageSections[pageItem.index]
                                delegate: Loader {
                                    required property string modelData
                                    Layout.fillWidth: true
                                    // sections need `menu` at creation (required property)
                                    Component.onCompleted: {
                                        const f = pane.files[modelData]
                                        if (f) setSource(f[0], Object.assign({ menu: pane.menu }, f[1]))
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // swipe between pages with a finger
            DragHandler {
                target: null
                enabled: pane.pageCount > 1
                acceptedDevices: PointerDevice.TouchScreen
                yAxis.enabled: false
                onTranslationChanged: pages.dragOffset = Math.max(-pages.width / 2, Math.min(pages.width / 2, translation.x))
                onActiveChanged: if (!active) {
                    const d = pages.dragOffset
                    pages.dragOffset = 0
                    if (d < -pages.width / 6) pane.setPage(pane.page + 1)
                    else if (d > pages.width / 6) pane.setPage(pane.page - 1)
                }
            }
        }
    }

    Keys.onPressed: event => {
        if (!(event.modifiers & Qt.ControlModifier) || pane.pageCount < 2) return
        if (event.key === Qt.Key_PageDown || event.key === Qt.Key_Tab) { pane.setPage((pane.page + 1) % pane.pageCount); event.accepted = true }
        else if (event.key === Qt.Key_PageUp || event.key === Qt.Key_Backtab) { pane.setPage((pane.page + pane.pageCount - 1) % pane.pageCount); event.accepted = true }
    }

    Connections {
        target: pane.menu
        function onActivateFirstResult() { results.activateFirst() }
    }

    // from the apps column: → enters the results, or the first section
    onActiveFocusChanged: if (activeFocus && pane.menu.searching) results.forceActiveFocus()
}
