import QtQuick
import QtQuick.Layouts

import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami
import org.kde.kirigami.primitives as KirigamiPrimitives

// The big games row: every installed Steam game as a wide card with its full banner art and
// logo, most recently played first. Scroll it sideways with the wheel, a swipe, the arrow
// buttons, or the arrow keys.
Section {
    id: library
    key: "library"
    title: i18n("Game Library")
    readonly property var games: menu.games
    readonly property real cardHeight: Kirigami.Units.gridUnit * Math.max(6, menu.cfg.libraryCardSize)
    readonly property real cardWidth: Math.round(cardHeight * 16 / 9)

    function lastPlayedText(t) {
        if (!t) return i18n("Never played")
        const then = new Date(t * 1000), now = new Date()
        const days = Math.floor((new Date(now.getFullYear(), now.getMonth(), now.getDate()) -
                                 new Date(then.getFullYear(), then.getMonth(), then.getDate())) / 86400000)
        if (days <= 0) return i18n("Played today")
        if (days === 1) return i18n("Played yesterday")
        if (days < 30) return i18np("Played %1 day ago", "Played %1 days ago", days)
        return i18n("Last played %1", Qt.formatDate(then, Locale.ShortFormat))
    }
    // the game whose details are open below the row (null: none)
    property var openGame: null
    function toggleDetails(g) {
        openGame = openGame && openGame.appid === g.appid ? null : g
        if (openGame) Qt.callLater(gameDetails.focusPlay)
    }
    Connections {
        target: library.menu
        function onExpandedChanged() { if (!library.menu.expanded) library.openGame = null }
    }

    function page(d) {
        const target = list.contentX + d * list.width * 0.8
        scrollAnim.to = Math.max(0, Math.min(target, list.contentWidth - list.width))
        scrollAnim.restart()
    }

    headerExtras: [
        PlasmaComponents.ToolButton {
            icon.source: library.menu.sym("go-previous-symbolic")
            icon.color: Kirigami.Theme.textColor
            enabled: !list.atXBeginning
            onClicked: library.page(-1)
            Accessible.name: i18n("Scroll left")
        },
        PlasmaComponents.ToolButton {
            icon.source: library.menu.sym("go-next-symbolic")
            icon.color: Kirigami.Theme.textColor
            enabled: !list.atXEnd
            onClicked: library.page(1)
            Accessible.name: i18n("Scroll right")
        },
        PlasmaComponents.ToolButton {
            icon.name: "steam"
            text: i18n("Open Steam")
            display: PlasmaComponents.AbstractButton.IconOnly
            PlasmaComponents.ToolTip.text: text
            PlasmaComponents.ToolTip.visible: hovered
            onClicked: library.menu.openUrl("steam://open/games")
        }
    ]

    PlasmaComponents.Label {
        visible: library.games.length === 0
        width: parent.width
        opacity: 0.7
        text: i18n("No Steam games found.")
    }

    ListView {
        id: list
        visible: library.games.length > 0
        width: parent.width
        height: library.cardHeight + Kirigami.Units.smallSpacing * 2
        orientation: ListView.Horizontal
        model: library.games
        spacing: Kirigami.Units.largeSpacing
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        currentIndex: -1
        keyNavigationEnabled: true
        activeFocusOnTab: true
        highlightMoveDuration: Kirigami.Units.longDuration
        highlightRangeMode: ListView.NoHighlightRange
        cacheBuffer: library.cardWidth * 2
        onActiveFocusChanged: if (activeFocus && currentIndex < 0) currentIndex = indexAt(contentX + 1, 1)
        // Enter / Space: open the details (Play is focused there); Ctrl+Enter plays right away
        Keys.onReturnPressed: event => { if (currentItem) (event.modifiers & Qt.ControlModifier) ? library.menu.playGame(currentItem.modelData.appid) : library.toggleDetails(currentItem.modelData) }
        Keys.onEnterPressed: event => { if (currentItem) (event.modifiers & Qt.ControlModifier) ? library.menu.playGame(currentItem.modelData.appid) : library.toggleDetails(currentItem.modelData) }
        Keys.onSpacePressed: if (currentItem) library.toggleDetails(currentItem.modelData)
        Keys.onDownPressed: event => { if (library.openGame) gameDetails.focusPlay(); else event.accepted = false }
        Keys.onMenuPressed: if (currentItem) gameMenu.openFor(currentItem.modelData, currentItem, true)

        NumberAnimation { id: scrollAnim; target: list; property: "contentX"; duration: Kirigami.Units.longDuration; easing.type: Easing.OutCubic }

        // a mouse wheel scrolls the row sideways instead of the whole menu
        WheelHandler {
            acceptedDevices: PointerDevice.Mouse
            onWheel: event => {
                const d = event.angleDelta.y !== 0 ? event.angleDelta.y : event.angleDelta.x
                const max = Math.max(0, list.contentWidth - list.width)
                const x = Math.max(0, Math.min(max, list.contentX - d * 1.5))
                // at either end let the wheel scroll the menu as usual
                if (x === list.contentX) { event.accepted = false; return }
                scrollAnim.stop()
                list.contentX = x
            }
        }

        delegate: Item {
            id: card
            required property var modelData
            required property int index
            width: library.cardWidth
            height: list.height
            readonly property bool open: !!library.openGame && library.openGame.appid === modelData.appid
            readonly property bool lit: hover.hovered || open || (ListView.isCurrentItem && list.activeFocus)
            Accessible.role: Accessible.Button
            Accessible.name: modelData.name

            HoverHandler { id: hover }
            // click: details · click the Play badge or double-click: play
            TapHandler {
                onTapped: (point) => {
                    const p = badge.mapFromItem(card, point.position.x, point.position.y)
                    if (badge.opacity > 0.5 && badge.contains(p)) library.menu.playGame(card.modelData.appid)
                    else { list.currentIndex = card.index; library.toggleDetails(card.modelData) }
                }
                onDoubleTapped: library.menu.playGame(card.modelData.appid)
                onLongPressed: gameMenu.openFor(card.modelData, card, true)
            }
            TapHandler {
                acceptedButtons: Qt.RightButton
                onTapped: gameMenu.openFor(card.modelData, card, false)
            }

            Item {
                id: art
                anchors.fill: parent
                anchors.margins: Kirigami.Units.smallSpacing
                // drawn through `rounded` below, which cuts the corners round
                visible: false
                layer.enabled: true
                // the software renderer stores layers the other way up than the GPU renderers
                layer.textureMirroring: GraphicsInfo.api === GraphicsInfo.Software ? ShaderEffectSource.NoMirroring : ShaderEffectSource.MirrorVertically

                Rectangle {   // while loading, or when Steam has no art
                    anchors.fill: parent
                    color: Qt.alpha(Kirigami.Theme.textColor, 0.08)
                }
                Image {
                    id: hero
                    anchors.fill: parent
                    source: card.modelData.hero || card.modelData.cover
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    sourceSize.height: library.cardHeight * 1.5
                    smooth: true
                }
                // darken the bottom so the logo and text stay readable
                Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    height: parent.height * 0.6
                    gradient: Gradient {
                        GradientStop { position: 0; color: "transparent" }
                        GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0.75) }
                    }
                }
                Image {
                    id: logo
                    anchors.left: parent.left
                    anchors.bottom: info.top
                    anchors.margins: Kirigami.Units.largeSpacing
                    width: parent.width * 0.55
                    height: parent.height * 0.38
                    source: card.modelData.logo
                    fillMode: Image.PreserveAspectFit
                    horizontalAlignment: Image.AlignLeft
                    verticalAlignment: Image.AlignBottom
                    asynchronous: true
                    sourceSize.width: width * 2
                    opacity: status === Image.Ready ? 1 : 0
                }
                PlasmaComponents.Label {   // no logo: the name instead
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: info.top
                    anchors.margins: Kirigami.Units.largeSpacing
                    visible: logo.status !== Image.Ready
                    text: card.modelData.name
                    color: "white"
                    font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.4
                    font.weight: Font.Bold
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                }
                RowLayout {
                    id: info
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.margins: Kirigami.Units.largeSpacing
                    PlasmaComponents.Label {
                        Layout.fillWidth: true
                        text: library.lastPlayedText(card.modelData.lastPlayed)
                        color: "white"
                        opacity: 0.85
                        font: Kirigami.Theme.smallFont
                        elide: Text.ElideRight
                    }
                }
            }
            // the card, corners rounded
            KirigamiPrimitives.ShadowedTexture {
                id: rounded
                anchors.fill: art
                source: art
                radius: Kirigami.Units.cornerRadius * 2
                color: "transparent"
                shadow.size: card.lit ? Kirigami.Units.largeSpacing : 0
                shadow.color: Qt.rgba(0, 0, 0, 0.5)
                scale: card.lit ? 1.0 : 0.97
                Behavior on scale { NumberAnimation { duration: Kirigami.Units.shortDuration } }

                Rectangle {   // focus ring
                    anchors.fill: parent
                    color: "transparent"
                    radius: Kirigami.Units.cornerRadius * 2
                    border.width: card.open || (card.ListView.isCurrentItem && list.activeFocus) ? 3 : 0
                    border.color: Kirigami.Theme.highlightColor
                }
                // play badge on hover / focus; drawn on top of the card, not inside its layer
                Rectangle {
                    id: badge
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.margins: Kirigami.Units.largeSpacing
                    implicitWidth: playRow.implicitWidth + Kirigami.Units.largeSpacing * 2
                    implicitHeight: playRow.implicitHeight + Kirigami.Units.smallSpacing * 2
                    radius: height / 2
                    color: Kirigami.Theme.highlightColor
                    opacity: card.lit ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration } }
                    RowLayout {
                        id: playRow
                        anchors.centerIn: parent
                        spacing: Kirigami.Units.smallSpacing
                        Kirigami.Icon {
                            // the theme's monochrome play arrow (a full-colour icon drawn as a mask is just a blob)
                            source: library.menu.sym("media-playback-start-symbolic")
                            implicitWidth: Kirigami.Units.iconSizes.small
                            implicitHeight: implicitWidth
                            color: Kirigami.Theme.highlightedTextColor
                            isMask: true
                        }
                        PlasmaComponents.Label {
                            text: i18n("Play")
                            color: Kirigami.Theme.highlightedTextColor
                            font.weight: Font.DemiBold
                        }
                    }
                }
            }
        }
    }

    // details of the clicked game, sliding open under the row
    Item {
        y: list.visible ? list.height + Kirigami.Units.largeSpacing : 0
        width: parent.width
        height: library.openGame ? gameDetails.implicitHeight : 0
        visible: height > 0
        clip: true
        Behavior on height { NumberAnimation { duration: Kirigami.Units.longDuration; easing.type: Easing.OutCubic } }
        GameDetails {
            id: gameDetails
            menu: library.menu
            width: parent.width
            height: implicitHeight
            // keep showing the last game while the panel slides shut
            game: library.openGame || lastGame
            property var lastGame: null
            Connections {
                target: library
                function onOpenGameChanged() { if (library.openGame) gameDetails.lastGame = library.openGame }
            }
            onCloseRequested: { library.openGame = null; list.forceActiveFocus() }
            Keys.onUpPressed: list.forceActiveFocus()
        }
    }

    GameMenu { id: gameMenu; menu: library.menu }
}
