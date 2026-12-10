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
    readonly property alias board: startPage

    function opened() {
        for (const p of [startPage, recentPage, allPage, searchPage]) p.reset()
    }
    // Enter in the search field
    function activateFirst() {
        if (page === 3 && searchGroups.length) start.trigger(searchResults, searchGroups[0].items[0].row)
    }
    // Down in the search field: into the page
    function focusFirst() { current.nextItemInFocusChain(true).forceActiveFocus() }

    // the page shown comes in from the right
    // (the page from `page` itself: `current` may not have caught up yet; and a page whose
    // slide was cut short by the next one is made whole again)
    onPageChanged: {
        if (!start.animate) return
        slideIn.stop()
        for (const p of [startPage, recentPage, allPage, searchPage]) p.opacity = 1
        slide.x = 0
        slideIn.target = [startPage, recentPage, allPage, searchPage][page]
        slideIn.restart()
    }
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
        // most used: the apps you start most, first
        Loader {
            active: pages.start.cfg.allView === 2
            visible: active
            sourceComponent: ListGroup {
                title: i18n("Most used")
                items: pages.start.mostUsedModel
                empty: i18n("Apps you start show up here.")
            }
        }
        // new: installed lately and not started yet (by category and A to Z have them too)
        Loader {
            active: pages.start.cfg.allView === 2 && pages.start.newApps.length > 0
            visible: active
            sourceComponent: ListGroup {
                title: i18n("New")
                items: pages.start.newApps
            }
        }
        // A to Z: one group per letter (after the most used, every app)
        Repeater {
            model: pages.start.cfg.allView >= 1 ? pages.letters : []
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
    // the results, best first, in a group for each kind (apps, settings, files, the web…)
    readonly property var searchResults: start.runnerModel.count > 0 ? start.runnerModel.modelForRow(0) : null
    property var searchGroups: []
    Instantiator {
        id: searchInst
        model: pages.searchResults
        delegate: QtObject {
            required property int index
            required property var model
            readonly property var entry: ({ match: true, row: index, name: model.display || "", icon: model.decoration,
                                            group: model.group || i18n("Results"), description: model.description || "",
                                            favoriteId: model.favoriteId || "", url: model.url || "" })
            onEntryChanged: regroup.restart()
            function actions() { return model.hasActionList ? model.actionList : [] }
        }
        onObjectAdded: regroup.restart()
        onObjectRemoved: regroup.restart()
    }
    Timer {
        id: regroup
        interval: 30
        onTriggered: {
            const groups = [], byName = {}
            for (let i = 0; i < searchInst.count; i++) {
                const o = searchInst.objectAt(i)
                if (!o) continue
                const e = o.entry
                if (!byName[e.group]) { byName[e.group] = { title: e.group, items: [] }; groups.push(byName[e.group]) }
                byName[e.group].items.push(e)
            }
            pages.searchGroups = groups
        }
    }
    function searchActions(row) {
        const o = searchInst.objectAt(row)
        return o ? o.actions() : []
    }
    HScroller {
        id: searchPage
        anchors.fill: parent
        visible: pages.page === 3
        transform: pages.page === 3 ? [slide] : []
        start: pages.start
        side: pages.side

        Repeater {
            model: pages.searchGroups
            delegate: ListGroup {
                required property var modelData
                title: modelData.title
                items: modelData.items
                subtitles: true
            }
        }
        ListGroup {
            visible: pages.searchGroups.length === 0
            title: i18n("Results")
            items: []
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
                    onMenuRequested: at => itemMenu.openFor(tg.model, index, model.favoriteId, t, at,
                                                            { name: model.display, icon: model.decoration, url: model.url || model.favoriteId,
                                                              actions: model.hasActionList ? model.actionList : [] })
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
                    // an app from the A to Z list, a search result, or an item of a Kicker model
                    readonly property var entry: Array.isArray(lg.items) ? model.modelData : null
                    readonly property var match: entry && entry.match ? entry : null
                    readonly property var app: entry && !entry.match ? entry : null
                    readonly property string favoriteId: app ? app.id : match ? match.favoriteId : (model.favoriteId || "")
                    readonly property bool isNew: app ? !!app.isNew : !match && !!model.isNewlyInstalled
                    // where it comes from, to start it and for its menu
                    readonly property var sourceModel: match ? pages.searchResults : lg.items
                    readonly property int sourceRow: match ? match.row : index
                    // asked for when its menu opens (see appActions in main.qml)
                    function extra() {
                        if (app) return { name: app.name, actions: pages.start.appActions(app.id), isApp: true }
                        if (match) return { name: match.name, icon: match.icon, url: match.url, actions: pages.searchActions(match.row) }
                        return { name: model.display, icon: model.decoration, url: model.url || "",
                                 actions: model.hasActionList ? model.actionList : [] }
                    }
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
                            source: row.entry ? row.entry.icon : row.model.decoration
                            Layout.preferredWidth: Kirigami.Units.iconSizes.medium
                            Layout.preferredHeight: Kirigami.Units.iconSizes.medium
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            PlasmaComponents.Label {
                                id: label
                                Layout.fillWidth: true
                                text: row.entry ? row.entry.name : (row.model.display || "")
                                elide: Text.ElideRight
                            }
                            PlasmaComponents.Label {
                                Layout.fillWidth: true
                                visible: row.isNew || (lg.subtitles && text !== "")
                                color: row.isNew ? Kirigami.Theme.highlightColor : Kirigami.Theme.textColor
                                text: row.isNew ? i18nc("a newly installed app", "New")
                                    : row.app ? "" : row.match ? row.match.description
                                    : (row.model.group || row.model.description || "")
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
                        else pages.start.trigger(sourceModel, sourceRow)
                    }
                    onPressAndHold: itemMenu.openFor(sourceModel, sourceRow, favoriteId, row, null, extra())
                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.RightButton
                        onClicked: mouse => itemMenu.openFor(row.sourceModel, row.sourceRow, row.favoriteId, row, Qt.point(mouse.x, mouse.y), row.extra())
                    }
                    onActiveFocusChanged: if (activeFocus) pages.current.ensureVisible(lg.x + x, width)
                }
            }
        }
    }

    // right-click on an app or a file anywhere but the start page: its actions, pin it there
    PlasmaComponents.Menu {
        id: itemMenu
        onAboutToShow: pages.start.popupShown(this)
        onAboutToHide: pages.start.popupHidden(this)
        property string appId
        property var model
        property int row: -1
        property var extra: ({})
        readonly property bool isApp: !!pages.start.appsById[appId]
        // a file or folder: something with a URL that is not an app
        readonly property string fileUrl: !isApp && extra.url && /^(file:|\/)/.test(String(extra.url)) ? String(extra.url) : ""
        function openFor(m, r, favoriteId, atItem, at, ex) {
            model = m; row = r
            appId = pages.start.appId(favoriteId)
            extra = ex || {}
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
        // its own actions: a new window, open with…, uninstall…
        Instantiator {
            model: itemMenu.extra.isApp ? itemMenu.extra.actions : pages.start.usableActions(itemMenu.extra.actions)
            delegate: PlasmaComponents.MenuItem {
                required property var modelData
                text: modelData.text
                icon.name: typeof modelData.icon === "string" ? modelData.icon : ""
                onTriggered: {
                    if (itemMenu.model && typeof itemMenu.model.trigger === "function")
                        pages.start.trigger(itemMenu.model, itemMenu.row, modelData.actionId, modelData.actionArgument)
                    else pages.start.appAction(itemMenu.appId, modelData)
                }
            }
            onObjectAdded: (i, o) => itemMenu.insertItem(1 + i, o)
            onObjectRemoved: (i, o) => itemMenu.removeItem(o)
        }
        PlasmaComponents.MenuSeparator {}
        PlasmaComponents.MenuItem {
            visible: itemMenu.isApp
            height: visible ? implicitHeight : 0
            enabled: !pages.start.isPinned(itemMenu.appId)
            text: enabled ? i18n("Pin to Start") : i18n("Pinned to Start")
            icon.name: "window-pin"
            onTriggered: pages.start.pinApp(itemMenu.appId)
        }
        PlasmaComponents.MenuItem {
            visible: itemMenu.fileUrl !== ""
            height: visible ? implicitHeight : 0
            enabled: !pages.start.isFilePinned(itemMenu.fileUrl)
            text: enabled ? i18n("Pin to Start") : i18n("Pinned to Start")
            icon.name: "window-pin"
            onTriggered: pages.start.pinFile(itemMenu.fileUrl, itemMenu.extra.name, itemMenu.extra.icon)
        }
    }
}
