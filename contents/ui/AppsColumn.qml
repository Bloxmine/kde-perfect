import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2

import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.extras as PlasmaExtras
import org.kde.kirigami as Kirigami

// Search field and every app: A–Z (click a letter to jump) or by category.
// Drag an app to Pinned, the desktop or a panel.
FocusScope {
    id: column
    required property var menu
    signal moveRight()

    function focusSearch() { search.forceActiveFocus() }

    readonly property bool byCategory: menu.cfg.appsView === 1
    // the categories opened in the category view, outermost first ({model, name}); a category
    // can hold more categories (Games → Board Games)
    property var trail: []
    readonly property var category: trail.length ? trail[trail.length - 1].model : null
    readonly property string categoryName: trail.length ? trail[trail.length - 1].name : ""
    function openCategory(model, name) { trail = trail.concat([{ model: model, name: name }]); slide(1) }
    function categoryBack() { trail = trail.slice(0, -1); slide(-1) }
    // the new list slides in: from the right when a category opens, from the left going back
    property int slideFrom: 0
    function slide(dir) {
        if (!menu.animate) return
        slideFrom = catScroll.mirrored ? -dir : dir
        catSlide.restart()
    }
    onByCategoryChanged: trail = []
    readonly property var view: byCategory ? catList : list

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
                else { column.view.forceActiveFocus(); column.view.currentIndex = 0 }
            }
            Keys.onReturnPressed: column.menu.activateFirstResult()
            Keys.onEnterPressed: column.menu.activateFirstResult()
            // a tap with a finger brings up the on-screen keyboard (unless KWin has its own)
            TapHandler {
                acceptedDevices: PointerDevice.TouchScreen
                onTapped: if (column.menu.cfg.touchKeyboard && !column.menu.systemKeyboard) column.menu.keyboardOpen = true
            }
            // the Plasma frame draws its focus glow from the theme's own colours; cover it
            // with the chosen highlight colour
            Rectangle {
                visible: column.menu.customAccent && search.activeFocus
                anchors.fill: parent
                anchors.margins: -2
                color: "transparent"
                radius: Kirigami.Units.cornerRadius + 2
                border.width: 3
                border.color: column.menu.accent
            }
        }

        RecentSearches {
            menu: column.menu
            Layout.fillWidth: true
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Kirigami.Units.smallSpacing
            PlasmaComponents.ToolButton {
                visible: column.byCategory && column.category !== null
                icon.source: column.menu.sym("go-previous-symbolic")
                icon.color: Kirigami.Theme.textColor
                display: PlasmaComponents.AbstractButton.IconOnly
                text: column.trail.length > 1 ? i18n("Back") : i18n("All categories")
                onClicked: column.categoryBack()
                PlasmaComponents.ToolTip.text: text
                PlasmaComponents.ToolTip.visible: hovered
            }
            Kirigami.Heading {
                id: catTitle
                Layout.fillWidth: true
                level: 3
                text: column.byCategory && column.category ? column.categoryName : i18n("All apps")
                elide: Text.ElideRight
                color: Kirigami.Theme.textColor
            }
            Chip {
                text: i18nc("apps sorted alphabetically", "A–Z")
                checkable: true
                checked: !column.byCategory
                onClicked: column.menu.cfg.appsView = 0
            }
            Chip {
                text: i18n("Categories")
                checkable: true
                checked: column.byCategory
                onClicked: column.menu.cfg.appsView = 1
            }
        }

        // ---- A–Z ------------------------------------------------------------------------------
        // the scroll bar fades out when not in use
        AutoHide { view: appsScroll }
        PlasmaComponents.ScrollView {
            // room for the scroll bar whether it shows or not (see RightPane)
            leftPadding: mirrored ? PlasmaComponents.ScrollBar.vertical.width : 0
            rightPadding: mirrored ? 0 : PlasmaComponents.ScrollBar.vertical.width
            id: appsScroll
            visible: !column.byCategory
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
                section.delegate: PlasmaComponents.ItemDelegate {
                    required property string section
                    width: ListView.view.width
                    topPadding: Kirigami.Units.largeSpacing
                    bottomPadding: Kirigami.Units.smallSpacing
                    leftPadding: Kirigami.Units.smallSpacing
                    background: null
                    text: column.letter(section)
                    font.weight: Font.DemiBold
                    opacity: hovered ? 1 : 0.8
                    onClicked: jump.open()
                    Accessible.description: i18n("Jump to a letter")
                    PlasmaComponents.ToolTip.text: Accessible.description
                    PlasmaComponents.ToolTip.visible: hovered
                    PlasmaComponents.ToolTip.delay: Kirigami.Units.toolTipDelay * 2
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
                Keys.onMenuPressed: if (currentItem) currentItem.openMenu()

                delegate: AppRow {
                    view: list
                    onActivated: column.menu.trigger(list.model, index)
                }
            }
        }

        // ---- by category --------------------------------------------------------------------
        AutoHide { view: catScroll }
        PlasmaComponents.ScrollView {
            // room for the scroll bar whether it shows or not (see RightPane)
            leftPadding: mirrored ? PlasmaComponents.ScrollBar.vertical.width : 0
            rightPadding: mirrored ? 0 : PlasmaComponents.ScrollBar.vertical.width
            id: catScroll
            visible: column.byCategory
            Layout.fillWidth: true
            Layout.fillHeight: true
            PlasmaComponents.ScrollBar.horizontal.policy: PlasmaComponents.ScrollBar.AlwaysOff

            ListView {
                id: catList
                model: column.category || column.menu.categoriesModel
                clip: true
                currentIndex: -1
                keyNavigationEnabled: true
                highlightMoveDuration: 0
                boundsBehavior: Flickable.StopAtBounds
                highlight: PlasmaExtras.Highlight {}
                // only the rows move, so they stay inside the list's clip
                Translate { id: catShift }
                Component.onCompleted: contentItem.transform = [catShift]
                ParallelAnimation {
                    id: catSlide
                    NumberAnimation { target: catShift; property: "x"; from: column.slideFrom * Kirigami.Units.gridUnit * 4; to: 0; duration: Kirigami.Units.longDuration; easing.type: Easing.OutCubic }
                    NumberAnimation { target: catList; property: "opacity"; from: 0; to: 1; duration: Kirigami.Units.longDuration; easing.type: Easing.OutQuad }
                    NumberAnimation { target: catTitle; property: "opacity"; from: 0; to: 1; duration: Kirigami.Units.longDuration; easing.type: Easing.OutQuad }
                }
                function activate(i) {
                    // a category (or a category inside one): open it; an app: start it
                    const sub = model.modelForRow ? model.modelForRow(i) : null
                    if (sub) {
                        column.openCategory(sub, model.labelForRow(i))
                        currentIndex = activeFocus ? 0 : -1
                    } else if (column.category) {
                        column.menu.trigger(model, i)
                    }
                }
                Keys.onReturnPressed: if (currentIndex >= 0) activate(currentIndex)
                Keys.onEnterPressed: if (currentIndex >= 0) activate(currentIndex)
                Keys.onRightPressed: { if (currentItem && currentItem.isCategory) activate(currentIndex); else column.moveRight() }
                Keys.onLeftPressed: if (column.category) { column.categoryBack(); currentIndex = 0 }
                Keys.onBackPressed: if (column.category) column.categoryBack()
                Keys.onUpPressed: event => {
                    if (currentIndex <= 0) column.focusSearch()
                    else decrementCurrentIndex()
                }
                Keys.onMenuPressed: if (currentItem && column.category) currentItem.openMenu()

                delegate: AppRow {
                    view: catList
                    isCategory: !column.category || model.hasChildren === true
                    onActivated: catList.activate(index)
                }
            }
        }
    }

    function letter(s) { return /[0-9]/.test(s) ? "#" : String(s).toUpperCase() }

    // ---- an app (or a category) in either list ------------------------------------------------
    component AppRow: PlasmaComponents.ItemDelegate {
        id: row
        required property int index
        required property var model
        property ListView view
        property bool isCategory: false
        signal activated()
        function openMenu() { if (!isCategory) ctx.openFor(view.model, index, model.favoriteId, model.actionList) }

        width: ListView.view.width
        hoverEnabled: true
        highlighted: ListView.isCurrentItem
        // hovering moves the highlight, like Kickoff
        onHoveredChanged: { if (hovered && !view.moving) view.currentIndex = index; else if (!hovered && !view.activeFocus && view.currentIndex === index) view.currentIndex = -1 }
        PlasmaComponents.ToolTip.text: model.description || ""
        PlasmaComponents.ToolTip.visible: hovered && !isCategory && !!model.description
        PlasmaComponents.ToolTip.delay: Kirigami.Units.toolTipDelay * 3
        onClicked: activated()
        onPressAndHold: openMenu()
        TapHandler {
            acceptedButtons: Qt.RightButton
            onTapped: row.openMenu()
        }
        Accessible.name: model.display + (newDot.visible ? ", " + i18n("new") : "")

        contentItem: RowLayout {
            spacing: Kirigami.Units.largeSpacing
            Kirigami.Icon {
                id: rowIcon
                source: row.model.decoration
                Layout.preferredWidth: Kirigami.Units.iconSizes.medium
                Layout.preferredHeight: Kirigami.Units.iconSizes.medium
                animated: false
            }
            PlasmaComponents.Label {
                Layout.fillWidth: true
                text: row.model.display
                elide: Text.ElideRight
            }
            // installed in the last few days
            Rectangle {
                id: newDot
                visible: !row.isCategory && !!row.model.isNewlyInstalled && column.menu.cfg.markNewApps
                Layout.preferredWidth: Kirigami.Units.smallSpacing * 2
                Layout.preferredHeight: Layout.preferredWidth
                Layout.rightMargin: Kirigami.Units.smallSpacing
                radius: width / 2
                color: Kirigami.Theme.highlightColor
            }
            Kirigami.Icon {
                visible: row.isCategory
                source: column.menu.sym("go-next-symbolic")
                color: Kirigami.Theme.textColor
                Layout.preferredWidth: Kirigami.Units.iconSizes.small
                Layout.preferredHeight: Layout.preferredWidth
            }
        }

        AppDrag {
            menu: column.menu
            favoriteId: row.isCategory ? "" : (row.model.favoriteId || "")
            url: row.isCategory ? "" : (row.model.url || "")
            iconItem: rowIcon
        }
    }

    // ---- jump to a letter -----------------------------------------------------------------
    Rectangle {
        id: jump
        anchors.fill: parent
        visible: false
        color: Kirigami.Theme.backgroundColor
        radius: Kirigami.Units.cornerRadius
        function open() { visible = true; letters.forceActiveFocus() }
        function close() { visible = false; list.forceActiveFocus() }
        // first app under each letter
        readonly property var firstRow: {
            const m = {}
            for (const a of column.menu.appList) {
                const l = column.letter(a.name.charAt(0))
                if (m[l] === undefined) m[l] = a.row
            }
            return m
        }
        TapHandler { onTapped: jump.close() }

        Grid {
            id: letters
            anchors.centerIn: parent
            columns: 4
            spacing: Kirigami.Units.smallSpacing
            focus: true
            Keys.onEscapePressed: jump.close()
            Repeater {
                model: ["#"].concat("ABCDEFGHIJKLMNOPQRSTUVWXYZ".split(""))
                delegate: PlasmaComponents.ToolButton {
                    required property string modelData
                    width: Kirigami.Units.gridUnit * 2.6
                    height: width
                    text: modelData
                    font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.3
                    enabled: jump.firstRow[modelData] !== undefined
                    onClicked: {
                        list.positionViewAtIndex(jump.firstRow[modelData], ListView.Beginning)
                        // keep the letter heading in view as well
                        list.contentY = Math.max(list.originY, list.contentY - Kirigami.Units.gridUnit * 2)
                        jump.close()
                    }
                }
            }
        }
    }

    AppContextMenu { id: ctx; menu: column.menu }
}
