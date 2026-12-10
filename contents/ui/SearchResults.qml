import QtQuick
import QtQuick.Layouts
import QtQml.Models

import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.extras as PlasmaExtras
import org.kde.kirigami as Kirigami

import "search.js" as S

// Results from Plasma's search plugins (KRunner): apps, files, settings, web shortcuts… —
// which plugins is set under Configure → Search. Above them: the calculator's answer,
// matching actions and toggles ("lock", "wifi"), games, and apps you may have misspelt;
// chips narrow the list to one kind of result.
FocusScope {
    id: results
    required property var menu
    signal focusSearch()

    readonly property string query: menu.searchText
    readonly property var matches: menu.runnerModel.count > 0 ? menu.runnerModel.modelForRow(0) : null
    readonly property var answers: menu.answerModel.count > 0 ? menu.answerModel.modelForRow(0) : null

    // ---- the extras --------------------------------------------------------------------
    property var answer: null          // {display, description, group}
    property var answerGroups: []
    Instantiator {
        id: answerInst
        model: results.answers
        delegate: QtObject {
            required property int index
            required property var model
            readonly property var entry: ({ display: model.display || "", description: model.description || "", group: model.group || "" })
        }
        onObjectAdded: Qt.callLater(results.readAnswers)
        onObjectRemoved: Qt.callLater(results.readAnswers)
    }
    function readAnswers() {
        const first = answerInst.count > 0 && answerInst.objectAt(0) ? answerInst.objectAt(0).entry : null
        const groups = []
        for (let i = 0; i < answerInst.count; i++) {
            const o = answerInst.objectAt(i)
            if (o && groups.indexOf(o.entry.group) < 0) groups.push(o.entry.group)
        }
        answer = menu.cfg.searchAnswers && first && first.display ? first : null
        answerGroups = groups
        refilter()
    }

    readonly property var actions: {
        if (!menu.cfg.searchActions || query.length < 2) return []
        const out = S.powerMatches(query, menu.powerList).map(p => ({
            kind: "power", row: p.row, label: p.name, icon: p.icon }))
        if (!menu.powerList.some(p => p.id === "lock-screen") && S.names(query, ["lock", "lock screen"]))
            out.unshift({ kind: "lock", label: i18n("Lock"), icon: "system-lock-screen" })
        if (menu.hasGameMode && S.names(query, ["game mode", "gaming mode", "steam deck"]))
            out.push({ kind: "gamemode", label: i18n("Return to Game Mode"), icon: "steamdeck-gaming-return" })
        for (const k of menu.toggles.all) {
            if (S.names(query, menu.toggles.keywords[k])) out.push({ kind: "toggle", key: k })
        }
        return out
    }
    readonly property var games: menu.cfg.searchGames ? S.gameMatches(query, menu.allGames, 6) : []
    property bool foundApps: false     // the plugins found apps: then it isn't a typo
    readonly property var closeApps: menu.cfg.searchFuzzy && !foundApps ? S.closeApps(query, menu.appList, 3) : []

    // ---- the list, narrowed to one kind of result by the chips ---------------------------
    property string filter: ""
    property var chipGroups: []
    onQueryChanged: filter = ""
    onFilterChanged: refilter()
    Connections {
        target: results.menu
        function onAppListChanged() { Qt.callLater(results.refilter) }
    }

    DelegateModel {
        id: visual
        model: results.matches
        groups: [ DelegateModelGroup { id: shownGroup; name: "shown"; includeByDefault: false } ]
        filterOnGroup: "shown"
        items.onChanged: Qt.callLater(results.refilter)
        delegate: matchDelegate
    }
    function refilter() {
        const groups = []
        const appNames = menu.appList.map(a => a.name)
        let apps = false
        for (let i = 0; i < visual.items.count; i++) {
            const it = visual.items.get(i)
            const g = it.model.group || ""
            if (!apps && appNames.indexOf(it.model.display) >= 0) apps = true
            const isAnswer = answer !== null && answerGroups.indexOf(g) >= 0     // already on the card
            if (!isAnswer && groups.indexOf(g) < 0) groups.push(g)
            it.inShown = !isAnswer && (filter === "" || g === filter)
        }
        chipGroups = groups
        foundApps = apps
        if (filter !== "" && groups.indexOf(filter) < 0) filter = ""
        if (list.count > 0 && list.currentIndex < 0) list.currentIndex = 0
    }
    function triggerShown(i) {
        if (i < 0 || i >= shownGroup.count) return
        menu.rememberSearch(query)
        menu.trigger(matches, shownGroup.get(i).itemsIndex)
    }

    // Enter in the search field: the answer, else the selected result, else the extras
    function activateFirst() {
        if (answer) { copyAnswer(); return }
        if (list.count > 0) { triggerShown(Math.max(0, list.currentIndex)); return }
        if (closeApps.length > 0) { openApp(closeApps[0]); return }
        if (games.length > 0) { playGame(games[0]); return }
        if (actions.length > 0 && actions[0].kind !== "toggle") runAction(actions[0])
    }

    function copyAnswer() {
        if (!answer) return
        // "= 42" or "42 mi" → the bare answer
        clipboard.text = String(answer.display).replace(/^=\s*/, "")
        clipboard.selectAll()
        clipboard.copy()
        copied.restart()
        menu.rememberSearch(query)
    }
    TextEdit { id: clipboard; visible: false }
    Timer { id: copied; interval: 1500 }

    function runAction(a) {
        menu.rememberSearch(query)
        if (a.kind === "power") menu.trigger(menu.systemModel, a.row)
        else if (a.kind === "lock") { menu.run(["lock"]); menu.close() }
        else if (a.kind === "gamemode") menu.openTarget("/usr/share/applications/steamos-gamemode.desktop")
    }
    function openApp(a) { menu.rememberSearch(query); menu.trigger(menu.allAppsModel, a.row) }
    function playGame(g) { menu.rememberSearch(query); menu.playGame(g) }

    onActiveFocusChanged: if (activeFocus) { list.forceActiveFocus(); if (list.currentIndex < 0) list.currentIndex = 0 }

    // the scroll bar fades out when not in use
    AutoHide { view: resultsScroll }
    PlasmaComponents.ScrollView {
        // room for the scroll bar whether it shows or not (see RightPane)
        leftPadding: mirrored ? PlasmaComponents.ScrollBar.vertical.width : 0
        rightPadding: mirrored ? 0 : PlasmaComponents.ScrollBar.vertical.width
        id: resultsScroll
        anchors.fill: parent
        PlasmaComponents.ScrollBar.horizontal.policy: PlasmaComponents.ScrollBar.AlwaysOff

        ListView {
            id: list
            model: visual
            clip: true
            currentIndex: count > 0 ? 0 : -1
            keyNavigationEnabled: true
            highlightMoveDuration: 0
            boundsBehavior: Flickable.StopAtBounds
            highlight: PlasmaExtras.Highlight {}
            section.property: results.filter === "" ? "group" : ""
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

            header: extrasComponent

            Keys.onReturnPressed: results.triggerShown(currentIndex)
            Keys.onEnterPressed: results.triggerShown(currentIndex)
            Keys.onUpPressed: event => {
                if (currentIndex <= 0) { positionViewAtBeginning(); results.focusSearch() }
                else decrementCurrentIndex()
            }
            // ← → move between the chips
            Keys.onLeftPressed: results.stepFilter(-1)
            Keys.onRightPressed: results.stepFilter(1)

            PlasmaExtras.PlaceholderMessage {
                anchors.centerIn: parent
                width: parent.width - Kirigami.Units.gridUnit * 4
                visible: list.count === 0 && results.menu.searching && !results.answer && results.actions.length === 0
                         && results.games.length === 0 && results.closeApps.length === 0
                         && !results.menu.runnerModel.querying
                iconName: "edit-none"
                text: i18n("No results")
            }
        }
    }
    function stepFilter(d) {
        if (chipGroups.length < 2) return
        const all = [""].concat(chipGroups)
        filter = all[(all.indexOf(filter) + d + all.length) % all.length]
        list.currentIndex = 0
    }

    Component {
        id: matchDelegate
        PlasmaComponents.ItemDelegate {
            id: match
            required property int index
            required property var model
            width: ListView.view.width
            highlighted: ListView.isCurrentItem
            hoverEnabled: true
            onHoveredChanged: if (hovered && !list.moving) list.currentIndex = index
            onClicked: results.triggerShown(index)
            onPressAndHold: ctx.openFor(results.matches, shownGroup.get(index).itemsIndex, model.favoriteId, model.actionList)
            TapHandler {
                acceptedButtons: Qt.RightButton
                onTapped: ctx.openFor(results.matches, shownGroup.get(match.index).itemsIndex, match.model.favoriteId, match.model.actionList)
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
    }

    // ---- above the list --------------------------------------------------------------------
    Component {
        id: extrasComponent
        ColumnLayout {
            width: ListView.view ? ListView.view.width : 0
            spacing: Kirigami.Units.largeSpacing
            // the extras arrive after the results; keep them in view while the first result is selected
            onHeightChanged: if (list.currentIndex <= 0) Qt.callLater(list.positionViewAtBeginning)

            // the answer: "= 42", "16.09 km"; Enter or a click copies it
            PlasmaComponents.ItemDelegate {
                id: answerCard
                visible: !!results.answer
                Layout.fillWidth: true
                onClicked: results.copyAnswer()
                Accessible.name: results.answer ? results.answer.display : ""
                background: Rectangle {
                    radius: Kirigami.Units.cornerRadius * 2
                    color: Qt.alpha(Kirigami.Theme.highlightColor, answerCard.hovered ? 0.28 : 0.18)
                    border.width: 1
                    border.color: Qt.alpha(Kirigami.Theme.highlightColor, 0.5)
                }
                contentItem: RowLayout {
                    spacing: Kirigami.Units.largeSpacing
                    Kirigami.Icon {
                        source: "accessories-calculator"
                        Layout.preferredWidth: Kirigami.Units.iconSizes.medium
                        Layout.preferredHeight: Layout.preferredWidth
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        PlasmaComponents.Label {
                            Layout.fillWidth: true
                            text: results.query
                            elide: Text.ElideRight
                            font: Kirigami.Theme.smallFont
                            opacity: 0.75
                        }
                        PlasmaComponents.Label {
                            Layout.fillWidth: true
                            text: results.answer ? results.answer.display : ""
                            elide: Text.ElideRight
                            font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.6
                            textFormat: Text.PlainText
                        }
                    }
                    PlasmaComponents.Label {
                        text: copied.running ? i18n("Copied") : i18n("Enter to copy")
                        font: Kirigami.Theme.smallFont
                        opacity: 0.75
                    }
                }
            }

            // actions and toggles
            Flow {
                visible: results.actions.length > 0
                Layout.fillWidth: true
                spacing: Kirigami.Units.smallSpacing
                Repeater {
                    model: results.actions
                    delegate: PlasmaComponents.Button {
                        id: action
                        required property var modelData
                        readonly property var t: modelData.kind === "toggle" ? results.menu.toggles.info(modelData.key) : null
                        icon.name: t ? t.icon : ""
                        icon.source: t ? "" : modelData.icon
                        text: t ? i18nc("toggle: name, state", "%1: %2", t.label, t.on ? i18n("On") : i18n("Off")) : modelData.label
                        enabled: !t || t.available
                        checkable: !!t
                        checked: !!t && t.on
                        onClicked: {
                            if (t) {
                                t.toggle()
                                checked = Qt.binding(() => !!action.t && action.t.on)
                            } else {
                                results.runAction(modelData)
                            }
                        }
                    }
                }
            }

            // games
            ColumnLayout {
                visible: results.games.length > 0
                Layout.fillWidth: true
                spacing: Kirigami.Units.smallSpacing
                Kirigami.Heading {
                    level: 5
                    leftPadding: Kirigami.Units.smallSpacing
                    text: i18n("Games")
                    opacity: 0.7
                }
                Row {
                    spacing: Kirigami.Units.smallSpacing
                    Repeater {
                        model: results.games
                        delegate: PlasmaComponents.ItemDelegate {
                            id: gameCard
                            required property var modelData
                            width: Kirigami.Units.gridUnit * 4.5
                            padding: Kirigami.Units.smallSpacing
                            onClicked: results.playGame(modelData)
                            Accessible.name: modelData.installed ? i18n("Play %1", modelData.name) : i18n("Install %1", modelData.name)
                            opacity: modelData.installed ? 1 : 0.6
                            PlasmaComponents.ToolTip.text: Accessible.name
                            PlasmaComponents.ToolTip.visible: hovered
                            PlasmaComponents.ToolTip.delay: Kirigami.Units.toolTipDelay
                            contentItem: ColumnLayout {
                                spacing: Kirigami.Units.smallSpacing
                                Image {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: width * 1.5
                                    source: gameCard.modelData.cover
                                    fillMode: Image.PreserveAspectCrop
                                    asynchronous: true
                                    sourceSize.width: width * 2
                                }
                                PlasmaComponents.Label {
                                    Layout.fillWidth: true
                                    text: gameCard.modelData.name
                                    elide: Text.ElideRight
                                    font: Kirigami.Theme.smallFont
                                    horizontalAlignment: Text.AlignHCenter
                                }
                            }
                        }
                    }
                }
            }

            // misspelt apps
            ColumnLayout {
                visible: results.closeApps.length > 0
                Layout.fillWidth: true
                spacing: 0
                Kirigami.Heading {
                    level: 5
                    leftPadding: Kirigami.Units.smallSpacing
                    bottomPadding: Kirigami.Units.smallSpacing
                    text: i18n("Did you mean")
                    opacity: 0.7
                }
                Repeater {
                    model: results.closeApps
                    delegate: PlasmaComponents.ItemDelegate {
                        required property var modelData
                        Layout.fillWidth: true
                        text: modelData.name
                        icon.source: modelData.icon
                        icon.width: Kirigami.Units.iconSizes.medium
                        icon.height: Kirigami.Units.iconSizes.medium
                        onClicked: results.openApp(modelData)
                    }
                }
            }

            // one kind of result at a time
            Flow {
                visible: results.chipGroups.length > 1
                Layout.fillWidth: true
                spacing: Kirigami.Units.smallSpacing
                Repeater {
                    model: [""].concat(results.chipGroups)
                    delegate: Chip {
                        required property string modelData
                        text: modelData || i18nc("all search results", "All")
                        checkable: true
                        checked: results.filter === modelData
                        onClicked: { results.filter = modelData; list.currentIndex = 0 }
                    }
                }
            }
        }
    }

    AppContextMenu { id: ctx; menu: results.menu }
}
