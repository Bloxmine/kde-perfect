import QtQuick
import QtQuick.Layouts
import QtCore

import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami
import org.kde.kirigami.primitives as KirigamiPrimitives
import org.kde.coreaddons as KCoreAddons

// The opened game in the Game Library: big art, logo and title, what its launcher knows about
// it (for Steam: play time, achievements, size, storage, Proton, updates, developer), its other
// art and your screenshots, and Play (or Install).
FocusScope {
    id: details
    required property var menu
    property var game: null          // an entry of menu.games
    property var info: null          // menu.steamDetails() result, null while loading
    signal closeRequested()

    implicitHeight: Kirigami.Units.gridUnit * 19

    // art shown behind everything; click a thumbnail to change it
    property string backdrop: ""
    onGameChanged: {
        info = null
        backdrop = ""
        if (!game) return
        const key = game.key
        if (game.source === "steam")
            menu.steamDetails(game.appid, d => { if (details.game && details.game.key === key) details.info = d })
        else
            info = { shots: [], store: {}, playtime: game.playtime, cover: game.cover, hero: game.hero }
    }
    function focusPlay() { playButton.forceActiveFocus() }
    readonly property bool steam: !!game && game.source === "steam"
    readonly property bool installed: !!game && game.installed

    readonly property var store: info ? info.store : ({})
    readonly property var achievements: store.achievements || null
    readonly property string developers: {
        const a = store.associations
        if (!a) return ""
        const names = (a.rgDevelopers || []).map(x => x.strName)
        for (const p of (a.rgPublishers || [])) if (names.indexOf(p.strName) < 0) names.push(p.strName)
        return names.join(" · ")
    }
    readonly property var artList: {
        if (!info) return []
        const l = []
        for (const k of ["hero", "cover", "header"]) if (info[k]) l.push({ url: info[k], shot: false })
        for (const s of info.shots) l.push({ url: s, shot: true })
        return l
    }

    function playtimeText(min) {
        min = Number(min || 0)
        if (min <= 0) return i18n("None yet")
        if (min < 60) return i18np("%1 minute", "%1 minutes", min)
        const h = min / 60
        return i18np("%1 hour", "%1 hours", h < 10 ? Math.round(h * 10) / 10 : Math.round(h))
    }
    // "Internal" for the home folder's library, else the drive's folder name (an SD card, say)
    function storageName(path) {
        if (String(path).indexOf(StandardPaths.writableLocation(StandardPaths.HomeLocation).toString().replace("file://", "")) === 0)
            return i18n("Internal")
        const parts = String(path).split("/").filter(p => p)
        return parts.length ? parts[parts.length - 1] : path
    }
    function dateText(t) {
        t = Number(t || 0)
        return t > 0 ? Qt.formatDate(new Date(t * 1000), Locale.ShortFormat) : i18n("Never")
    }

    Keys.onEscapePressed: closeRequested()

    // ---- backdrop, corners rounded -------------------------------------------
    Item {
        id: art
        anchors.fill: parent
        visible: false
        layer.enabled: true
        // the software renderer stores layers the other way up than the GPU renderers
        layer.textureMirroring: GraphicsInfo.api === GraphicsInfo.Software ? ShaderEffectSource.NoMirroring : ShaderEffectSource.MirrorVertically

        Rectangle { anchors.fill: parent; color: "#16181d" }
        Image {
            id: bg
            anchors.fill: parent
            source: details.backdrop || (details.info && details.info.hero) || (details.game ? (details.game.hero || details.game.cover) : "")
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            sourceSize.width: 1600
            opacity: status === Image.Ready ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Kirigami.Units.longDuration } }
        }
        Rectangle {   // dark on the left where the text is
            anchors.fill: parent
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: Qt.rgba(0.04, 0.05, 0.07, 0.92) }
                GradientStop { position: 0.55; color: Qt.rgba(0.04, 0.05, 0.07, 0.7) }
                GradientStop { position: 1.0; color: Qt.rgba(0.04, 0.05, 0.07, 0.25) }
            }
        }
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.5; color: "transparent" }
                GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.55) }
            }
        }
    }
    KirigamiPrimitives.ShadowedTexture {
        anchors.fill: parent
        source: art
        radius: Kirigami.Units.cornerRadius * 2
        color: "transparent"
    }

    // ---- content: light text on the dark art ---------------------------------
    RowLayout {
        id: columns
        anchors.fill: parent
        anchors.margins: Kirigami.Units.largeSpacing * 2
        spacing: Kirigami.Units.largeSpacing * 3
        Kirigami.Theme.colorSet: Kirigami.Theme.Complementary
        Kirigami.Theme.inherit: false

        // left: who, what, stats, buttons
        ColumnLayout {
            readonly property real share: Math.round((columns.width - columns.spacing) * 0.6)
            Layout.preferredWidth: share
            Layout.maximumWidth: share
            Layout.fillHeight: true
            spacing: Kirigami.Units.smallSpacing

            Image {
                id: logo
                Layout.preferredHeight: Kirigami.Units.gridUnit * 3
                Layout.maximumWidth: Kirigami.Units.gridUnit * 14
                Layout.fillWidth: true
                source: details.game ? details.game.logo : ""
                fillMode: Image.PreserveAspectFit
                horizontalAlignment: Image.AlignLeft
                asynchronous: true
                sourceSize.height: height * 2
                visible: String(source) !== "" && status !== Image.Error
            }
            Kirigami.Heading {
                Layout.fillWidth: true
                level: logo.visible ? 3 : 1
                text: details.game ? details.game.name : ""
                elide: Text.ElideRight
                font.weight: Font.Bold
            }
            PlasmaComponents.Label {
                Layout.fillWidth: true
                visible: text.length > 0
                text: details.developers
                elide: Text.ElideRight
                opacity: 0.75
                font: Kirigami.Theme.smallFont
            }
            PlasmaComponents.Label {
                Layout.fillWidth: true
                Layout.fillHeight: true
                text: details.store.descriptions ? (details.store.descriptions.strSnippet || "") : ""
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                elide: Text.ElideRight
                verticalAlignment: Text.AlignTop
                opacity: 0.9
            }

            // stats (wrap onto a second line when narrow)
            Flow {
                Layout.fillWidth: true
                spacing: Kirigami.Units.largeSpacing * 2
                Stat {
                    visible: !details.steam && !!details.game
                    label: i18n("From")
                    value: details.game ? (details.menu.storeNames[details.game.source] || details.game.source) : ""
                }
                Stat {
                    visible: !details.info || Number(details.info.playtime === undefined ? 0 : details.info.playtime) >= 0
                    label: i18n("Play time")
                    value: details.info ? details.playtimeText(details.info.playtime) : "…"
                    hint: details.info && Number(details.info.playtime2wks) > 0
                          ? i18n("%1 in the past two weeks", details.playtimeText(details.info.playtime2wks)) : ""
                }
                Stat {
                    label: i18n("Last played")
                    value: details.game ? details.dateText(details.game.lastPlayed) : ""
                }
                Stat {
                    visible: !!details.achievements && details.achievements.nTotal > 0
                    label: i18n("Achievements")
                    value: details.achievements ? i18nc("achieved of total", "%1 / %2", details.achievements.nAchieved, details.achievements.nTotal) : ""
                    progress: details.achievements && details.achievements.nTotal > 0
                              ? details.achievements.nAchieved / details.achievements.nTotal : -1
                }
                Stat {
                    // where it is installed, and the room left there
                    visible: !!details.info && !!details.info.library
                    label: i18n("Storage")
                    value: details.info && details.info.library ? details.storageName(details.info.library) : ""
                    hint: details.info && Number(details.info.free) > 0
                          ? i18n("%1 free", KCoreAddons.Format.formatByteSize(Number(details.info.free), 1)) : ""
                }
                Stat {
                    visible: !!details.info && (!!details.info.compat || !!details.info.protonversion)
                    label: i18n("Compatibility")
                    value: details.info ? (details.info.compat || i18n("Proton")) : ""
                    hint: details.info && details.info.protonversion ? i18n("Last ran with %1", details.info.protonversion) : ""
                }
                Stat {
                    readonly property int flags: details.info ? Number(details.info.state || 0) : 0
                    readonly property real todo: details.info ? Number(details.info.todownload || 0) : 0
                    readonly property real done: details.info ? Number(details.info.downloaded || 0) : 0
                    visible: (flags & 2) !== 0 || (flags & 1024) !== 0
                    label: i18n("Update")
                    value: (flags & 1024) ? i18n("Downloading") : i18n("Waiting")
                    progress: todo > 0 && done < todo ? done / todo : -1
                    hint: todo > 0 ? i18n("%1 of %2", KCoreAddons.Format.formatByteSize(done, 1), KCoreAddons.Format.formatByteSize(todo, 1)) : ""
                }
                Stat {
                    visible: !!details.info && Number(details.info.size) > 0
                    label: i18n("Size")
                    value: details.info ? KCoreAddons.Format.formatByteSize(Number(details.info.size), 1) : ""
                    hint: details.info && Number(details.info.lastupdated) > 0
                          ? i18n("Updated %1", details.dateText(details.info.lastupdated)) : ""
                }
            }

            // actions
            RowLayout {
                spacing: Kirigami.Units.smallSpacing
                PlasmaComponents.Button {
                    id: playButton
                    text: details.installed ? i18n("Play") : i18n("Install")
                    icon.name: details.installed ? "media-playback-start" : "download"
                    font.weight: Font.Bold
                    highlighted: true
                    Layout.preferredWidth: Kirigami.Units.gridUnit * 7
                    Layout.preferredHeight: implicitHeight * 1.2
                    focus: true
                    onClicked: details.menu.playGame(details.game)
                    Keys.onReturnPressed: clicked()
                    Keys.onEnterPressed: clicked()
                }
                PlasmaComponents.ToolButton {
                    visible: details.steam
                    icon.name: "steam"
                    text: i18n("Show in Steam")
                    display: PlasmaComponents.AbstractButton.IconOnly
                    PlasmaComponents.ToolTip.text: text
                    PlasmaComponents.ToolTip.visible: hovered
                    onClicked: details.menu.openUrl("steam://nav/games/details/" + details.game.appid)
                }
                PlasmaComponents.ToolButton {
                    visible: details.steam
                    icon.name: "internet-web-browser"
                    text: i18n("Store Page")
                    display: PlasmaComponents.AbstractButton.IconOnly
                    PlasmaComponents.ToolTip.text: text
                    PlasmaComponents.ToolTip.visible: hovered
                    onClicked: details.menu.openUrl("steam://store/" + details.game.appid)
                }
                PlasmaComponents.ToolButton {
                    icon.name: "folder-open"
                    text: i18n("Browse Game Files")
                    display: PlasmaComponents.AbstractButton.IconOnly
                    visible: !!details.info && !!details.info.installdir
                    PlasmaComponents.ToolTip.text: text
                    PlasmaComponents.ToolTip.visible: hovered
                    onClicked: details.menu.openUrl("file://" + details.info.installdir)
                }
                PlasmaComponents.ToolButton {
                    visible: details.steam && details.installed
                    icon.name: "security-high"
                    text: i18n("Verify Game Files")
                    display: PlasmaComponents.AbstractButton.IconOnly
                    PlasmaComponents.ToolTip.text: text
                    PlasmaComponents.ToolTip.visible: hovered
                    onClicked: details.menu.openUrl("steam://validate/" + details.game.appid)
                }
                PlasmaComponents.ToolButton {
                    visible: !!details.game && !details.steam && details.game.source !== "bottles"
                    icon.name: details.game ? (details.menu.storeIcons[details.game.source] || "applications-games") : ""
                    text: details.game ? i18n("Open %1", details.menu.storeNames[details.game.source] || "") : ""
                    display: PlasmaComponents.AbstractButton.IconOnly
                    PlasmaComponents.ToolTip.text: text
                    PlasmaComponents.ToolTip.visible: hovered
                    onClicked: details.menu.openLauncher(details.game.source)
                }
                PlasmaComponents.ToolButton {
                    visible: details.steam && details.installed
                    icon.name: "configure"
                    text: i18n("Properties")
                    display: PlasmaComponents.AbstractButton.IconOnly
                    PlasmaComponents.ToolTip.text: text
                    PlasmaComponents.ToolTip.visible: hovered
                    onClicked: details.menu.openUrl("steam://gameproperties/" + details.game.appid)
                }
            }
        }

        // right: achievements you've earned, other art and screenshots
        ColumnLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            Layout.preferredWidth: 0
            Layout.fillHeight: true
            spacing: Kirigami.Units.smallSpacing

            PlasmaComponents.ToolButton {
                Layout.alignment: Qt.AlignRight
                icon.name: "window-close"
                text: i18n("Close")
                display: PlasmaComponents.AbstractButton.IconOnly
                onClicked: details.closeRequested()
                PlasmaComponents.ToolTip.text: text
                PlasmaComponents.ToolTip.visible: hovered
            }
            Item { Layout.fillHeight: true }

            PlasmaComponents.Label {
                visible: achievementIcons.count > 0
                text: i18n("Recent achievements")
                font: Kirigami.Theme.smallFont
                opacity: 0.75
            }
            Flow {
                Layout.fillWidth: true
                visible: achievementIcons.count > 0
                spacing: Kirigami.Units.smallSpacing
                Repeater {
                    id: achievementIcons
                    model: details.achievements ? (details.achievements.vecHighlight || []).filter(a => a.bAchieved).slice(0, 10) : []
                    delegate: Image {
                        required property var modelData
                        width: Kirigami.Units.gridUnit * 1.8
                        height: width
                        source: modelData.strImage || ""
                        asynchronous: true
                        sourceSize.width: width * 2
                        HoverHandler { id: achHover }
                        PlasmaComponents.ToolTip.text: (modelData.strName || "") + (modelData.strDescription ? "\n" + modelData.strDescription : "")
                        PlasmaComponents.ToolTip.visible: achHover.hovered
                    }
                }
            }

            PlasmaComponents.Label {
                visible: details.artList.length > 0
                text: details.info && details.info.shots.length > 0 ? i18n("Art and your screenshots") : i18n("Art")
                font: Kirigami.Theme.smallFont
                opacity: 0.75
            }
            ListView {
                id: thumbs
                Layout.fillWidth: true
                Layout.preferredHeight: Kirigami.Units.gridUnit * 3.5
                visible: details.artList.length > 0
                orientation: ListView.Horizontal
                spacing: Kirigami.Units.smallSpacing
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: details.artList
                WheelHandler {
                    acceptedDevices: PointerDevice.Mouse
                    onWheel: event => {
                        const max = Math.max(0, thumbs.contentWidth - thumbs.width)
                        const x = Math.max(0, Math.min(max, thumbs.contentX - event.angleDelta.y))
                        if (x === thumbs.contentX) { event.accepted = false; return }
                        thumbs.contentX = x
                    }
                }
                delegate: Item {
                    id: thumb
                    required property var modelData
                    height: ListView.view.height
                    width: img.status === Image.Ready && img.implicitHeight > 0
                           ? Math.min(height * 2.4, Math.max(height * 0.66, height * img.implicitWidth / img.implicitHeight)) : height * 1.6
                    readonly property bool chosen: String(bg.source) === modelData.url
                    Image {
                        id: img
                        anchors.fill: parent
                        anchors.margins: 1
                        source: thumb.modelData.url
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        sourceSize.height: thumb.height * 2
                    }
                    Rectangle {
                        anchors.fill: parent
                        color: "transparent"
                        border.width: thumb.chosen ? 2 : (tap.hovered ? 1 : 0)
                        border.color: thumb.chosen ? Kirigami.Theme.highlightColor : "white"
                    }
                    HoverHandler { id: tap }
                    TapHandler {
                        onTapped: details.backdrop = thumb.modelData.url
                        onDoubleTapped: details.menu.openUrl(thumb.modelData.url)   // open the picture itself
                    }
                    PlasmaComponents.ToolTip.text: thumb.modelData.shot ? i18n("Your screenshot. Double-click to open it.") : i18n("Click to show it behind the details")
                    PlasmaComponents.ToolTip.visible: tap.hovered
                    PlasmaComponents.ToolTip.delay: Kirigami.Units.toolTipDelay * 2
                }
            }
        }
    }

    // one number with its caption, e.g. "Play time / 286 hours"
    component Stat: ColumnLayout {
        property string label
        property string value
        property string hint
        property real progress: -1
        spacing: 0
        PlasmaComponents.Label {
            text: parent.label
            font: Kirigami.Theme.smallFont
            opacity: 0.7
        }
        PlasmaComponents.Label {
            text: parent.value
            font.weight: Font.DemiBold
            font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.1
        }
        PlasmaComponents.ProgressBar {
            visible: parent.progress >= 0
            Layout.preferredWidth: Kirigami.Units.gridUnit * 5
            from: 0; to: 1
            value: Math.max(0, parent.progress)
        }
        PlasmaComponents.Label {
            visible: text.length > 0
            text: parent.hint
            font: Kirigami.Theme.smallFont
            opacity: 0.6
        }
    }
}
