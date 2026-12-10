import QtQuick
import QtQuick.Layouts

import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami

// The pages under the header, each scrolling sideways:
//   0 start   your tiles (TileBoard)
//   1 recent  the apps and files you used last, as tiles
//   2 all     every app, by category or A to Z, in columns
//   3         search results, while you type
Item {
    id: pages
    required property var start
    property int page: 0
    property real side: 0

    readonly property real gu: Kirigami.Units.gridUnit
    readonly property real gap: Math.max(4, Math.round(gu * 0.45))
    readonly property real titleHeight: gu * 2.2
    // the rows asked for (or as many as fit) at the chosen size; smaller tiles when they don't fit
    readonly property real wanted: Math.max(4, start.cfg.tileSize) * gu
    readonly property int fitRows: Math.max(2, Math.floor((height - titleHeight + gap) / (wanted + gap)))
    readonly property int rows: start.cfg.rows > 0 ? start.cfg.rows : fitRows
    readonly property real cell: Math.max(gu * 3, Math.floor(Math.min(wanted, (height - titleHeight + gap) / rows - gap)))
    readonly property real step: cell + gap
    // the lists of the all and search pages
    readonly property real rowHeight: Math.round(gu * 2.8)
    readonly property int perColumn: Math.max(1, Math.floor((height - titleHeight) / rowHeight))
    readonly property real columnWidth: gu * 16

    readonly property var current: [startPage, recentPage, allPage, searchPage][page]

    function opened() {
        for (const p of [startPage, recentPage, allPage, searchPage]) p.reset()
    }
    // Enter in the search field
    function activateFirst() {
        if (page === 3 && searchResults && searchResults.count > 0) start.trigger(searchResults, 0)
    }
    // Down in the search field: into the page
    function focusFirst() { current.nextItemInFocusChain(true).forceActiveFocus() }

    // the page shown comes in from the right
    onPageChanged: if (start.animate) { slideIn.target = current; slideIn.restart() }
    SequentialAnimation {
        id: slideIn
        property Item target
        PropertyAction { target: slide; property: "x"; value: pages.gu * 5 }
        PropertyAction { target: slideIn.target; property: "opacity"; value: 0 }
        ParallelAnimation {
            NumberAnimation { target: slide; property: "x"; to: 0; duration: Kirigami.Units.longDuration * 1.5; easing.type: Easing.OutCubic }
            NumberAnimation { target: slideIn.target; property: "opacity"; to: 1; duration: Kirigami.Units.longDuration; easing.type: Easing.OutQuad }
        }
    }
    Translate { id: slide }

    // ---- start -------------------------------------------------------------------------------
    TileBoard {
        id: startPage
        anchors.fill: parent
        visible: pages.page === 0
        transform: pages.page === 0 ? [slide] : []
        start: pages.start
        side: pages.side
        cell: pages.cell
        gap: pages.gap
        rows: pages.rows
    }

    // ---- recent -------------------------------------------------------------------------------
    HScroller {
        id: recentPage
        anchors.fill: parent
        visible: pages.page === 1
        transform: pages.page === 1 ? [slide] : []
        start: pages.start
        side: pages.side

        TileGroup {
            title: i18n("Apps")
            model: pages.start.recentAppsModel
            limit: pages.rows * 4
            empty: i18n("Apps you start show up here.")
        }
        TileGroup {
            title: i18n("Files")
            model: pages.start.recentDocsModel
            tileWidth: 2
            limit: pages.rows * 4
            empty: i18n("Files you open show up here.")
        }
    }

    // ---- all ----------------------------------------------------------------------------------
    HScroller {
        id: allPage
        anchors.fill: parent
        visible: pages.page === 2
        transform: pages.page === 2 ? [slide] : []
        start: pages.start
        side: pages.side
        spacing: Kirigami.Units.gridUnit * 2

        // by category: Kicker's categories, their subcategories folded in
        Repeater {
            model: pages.start.cfg.allView === 0 ? pages.start.categoriesModel : null
            delegate: ListGroup {
                required property int index
                required property var model
                title: model.display || ""
                items: pages.start.categoriesModel.modelForRow(index)
            }
        }
        // A to Z: one group per letter
        Repeater {
            model: pages.start.cfg.allView === 1 ? pages.letters : []
            delegate: ListGroup {
                required property var modelData
                title: modelData.letter
                items: modelData.apps
            }
        }
    }
    readonly property var letters: {
        const out = []
        for (const a of start.appList) {
            const c = a.name.charAt(0).toUpperCase()
            const l = /[0-9]/.test(c) ? "#" : c
            if (!out.length || out[out.length - 1].letter !== l) out.push({ letter: l, apps: [] })
            out[out.length - 1].apps.push(a)
        }
        return out
    }
    // ---- search ---------------------------------------------------------------------------------
    readonly property var searchResults: start.runnerModel.count > 0 ? start.runnerModel.modelForRow(0) : null
    HScroller {
        id: searchPage
        anchors.fill: parent
        visible: pages.page === 3
        transform: pages.page === 3 ? [slide] : []
        start: pages.start
        side: pages.side

        ListGroup {
            title: i18n("Results")
            items: pages.searchResults
            subtitles: true
            empty: pages.start.runnerModel.querying ? i18n("Searching…") : i18n("Nothing found")
        }
    }

    // ---- the parts --------------------------------------------------------------------------------
    // a group title, as the start page has them
    component GroupTitle: PlasmaComponents.Label {
        height: pages.titleHeight
        verticalAlignment: Text.AlignVCenter
        font.pixelSize: Math.round(Kirigami.Units.gridUnit * 1.15)
        opacity: 0.85
    }

    // a Kicker model's items as tiles, top to bottom, then the next column
    component TileGroup: Column {
        id: tg
        property string title
        property var model
        property int tileWidth: 1
        property int limit: 20
        property string empty
        readonly property int shown: Math.min(rep.count, limit)
        GroupTitle { text: tg.title }
        Item {
            width: Math.max(pages.cell * 2, Math.ceil(tg.shown / pages.rows) * pages.step * tg.tileWidth - pages.gap)
            height: pages.rows * pages.step - pages.gap
            PlasmaComponents.Label {
                visible: tg.shown === 0
                width: parent.width
                wrapMode: Text.Wrap
                opacity: 0.6
                text: tg.empty
            }
            Repeater {
                id: rep
                model: tg.model
                delegate: Tile {
                    id: t
                    required property var model
                    required property int index
                    readonly property int col: Math.floor(index / pages.rows)
                    visible: index < tg.limit
                    start: pages.start
                    spec: ({ type: "item", w: tg.tileWidth, h: 1 })
                    item: ({ name: model.display || "", icon: model.decoration })
                    editable: false
                    column: col * tg.tileWidth
                    x: col * pages.step * tg.tileWidth
                    y: (index % pages.rows) * pages.step
                    width: pages.step * tg.tileWidth - pages.gap
                    height: pages.cell
                    onActivated: pages.start.trigger(tg.model, index)
                    onMenuRequested: at => itemMenu.openFor(tg.model, index, model.favoriteId, t, at)
                }
            }
        }
    }

    // a list of apps (or results), top to bottom, then the next column
    component ListGroup: Column {
        id: lg
        property string title
        property var items                     // a Kicker model, or [{row, name, icon, id}]
        property bool subtitles: false
        property string empty
        readonly property int columns: Math.max(1, Math.ceil(rep.count / pages.perColumn))
        GroupTitle { text: lg.title }
        Item {
            width: (rep.count === 0 ? 1 : lg.columns) * pages.columnWidth
            height: pages.perColumn * pages.rowHeight
            PlasmaComponents.Label {
                visible: rep.count === 0 && lg.empty !== ""
                width: pages.columnWidth
                opacity: 0.6
                text: lg.empty
            }
            Repeater {
                id: rep
                model: lg.items
                delegate: PlasmaComponents.ItemDelegate {
                    id: row
                    required property var model
                    required property int index
                    // an app from the A to Z list, or an item of a Kicker model
                    readonly property var app: Array.isArray(lg.items) ? model.modelData : null
                    readonly property string favoriteId: app ? app.id : (model.favoriteId || "")
                    x: Math.floor(index / pages.perColumn) * pages.columnWidth
                    y: (index % pages.perColumn) * pages.rowHeight
                    width: pages.columnWidth - pages.gap
                    height: pages.rowHeight - Kirigami.Units.smallSpacing
                    hoverEnabled: true
                    highlighted: activeFocus
                    activeFocusOnTab: true
                    Accessible.name: label.text
                    contentItem: RowLayout {
                        spacing: Kirigami.Units.largeSpacing
                        Kirigami.Icon {
                            source: row.app ? row.app.icon : row.model.decoration
                            Layout.preferredWidth: Kirigami.Units.iconSizes.medium
                            Layout.preferredHeight: Kirigami.Units.iconSizes.medium
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            PlasmaComponents.Label {
                                id: label
                                Layout.fillWidth: true
                                text: row.app ? row.app.name : (row.model.display || "")
                                elide: Text.ElideRight
                            }
                            PlasmaComponents.Label {
                                Layout.fillWidth: true
                                visible: lg.subtitles && text !== ""
                                text: row.app ? "" : (row.model.group || row.model.description || "")
                                font: Kirigami.Theme.smallFont
                                opacity: 0.7
                                elide: Text.ElideRight
                            }
                        }
                    }
                    onClicked: activate()
                    Keys.onReturnPressed: activate()
                    Keys.onEnterPressed: activate()
                    function activate() {
                        if (app) pages.start.launchApp(app.id)
                        else pages.start.trigger(lg.items, index)
                    }
                    onPressAndHold: itemMenu.openFor(lg.items, index, favoriteId, row)
                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.RightButton
                        onClicked: mouse => itemMenu.openFor(lg.items, row.index, row.favoriteId, row, Qt.point(mouse.x, mouse.y))
                    }
                    onActiveFocusChanged: if (activeFocus) pages.current.ensureVisible(lg.x + x, width)
                }
            }
        }
    }

    // right-click on an app anywhere but the start page: pin it there
    PlasmaComponents.Menu {
        id: itemMenu
        onAboutToShow: pages.start.popupShown(this)
        onAboutToHide: pages.start.popupHidden(this)
        property string appId
        property var model
        property int row: -1
        function openFor(m, r, favoriteId, atItem, at) {
            model = m; row = r
            appId = pages.start.appId(favoriteId)
            popup(atItem, at ? at.x : 0, at ? at.y : atItem.height)
        }
        PlasmaComponents.MenuItem {
            text: i18n("Open")
            icon.name: "document-open"
            // a Kicker model's item, or an app of the A to Z list
            onTriggered: {
                if (itemMenu.model && typeof itemMenu.model.trigger === "function") pages.start.trigger(itemMenu.model, itemMenu.row)
                else pages.start.launchApp(itemMenu.appId)
            }
        }
        PlasmaComponents.MenuItem {
            readonly property bool isApp: !!pages.start.appsById[itemMenu.appId]
            visible: isApp
            height: visible ? implicitHeight : 0
            enabled: !pages.start.isPinned(itemMenu.appId)
            text: enabled ? i18n("Pin to Start") : i18n("Pinned to Start")
            icon.name: "window-pin"
            onTriggered: pages.start.pinApp(itemMenu.appId)
        }
    }
}
