import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2

import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.iconthemes as KIconThemes
import org.kde.plasma.plasma5support as P5Support

KCM.SimpleKCM {
    id: page
    property string cfg_icon
    property alias cfg_popupWidth: widthSpin.value
    property alias cfg_popupHeight: heightSpin.value
    property alias cfg_showAppsColumn: appsBox.checked
    property alias cfg_markNewApps: newBox.checked
    property var cfg_sectionOrder: []
    property var cfg_hiddenSections: []
    property alias cfg_pinnedColumns: pinColsSpin.value
    property alias cfg_pinnedRows: pinRowsSpin.value
    property alias cfg_gamesShown: gamesSpin.value
    property alias cfg_libraryCardSize: cardSpin.value
    property alias cfg_recentShown: recentSpin.value
    property alias cfg_usePages: pagesBox.checked
    property var cfg_gamesPageSections: []
    property alias cfg_startPage: startCombo.currentIndex
    property alias cfg_compactMode: compactBox.checked
    property alias cfg_fullScreen: fullCombo.currentIndex
    property alias cfg_gamepad: padBox.checked
    property alias cfg_touchKeyboard: oskBox.checked
    property alias cfg_showBell: bellBox.checked
    property alias cfg_showGameModeButton: gameModeBox.checked
    property alias cfg_showBatteryByPower: batteryBox.checked

    // runs the menu's helper (to add the Game Library launcher)
    readonly property string helper: {
        const s = String(Qt.resolvedUrl("../../code/perfect.sh")).replace(/^file:\/\//, "")
        try { return decodeURIComponent(s) } catch (e) { return s }
    }
    property string launcherState: ""
    P5Support.DataSource {
        id: exec
        engine: "executable"
        onNewData: (source, data) => {
            disconnectSource(source)
            page.launcherState = String(data["stdout"] || "").trim() ? "done" : "failed"
        }
    }

    readonly property var sectionNames: ({
        gamewidgets: i18n("Game widgets"), widgets: i18n("Widgets"), pinned: i18n("Pinned"), frequent: i18n("Most used"), library: i18n("Game Library (large cards)"),
        games: i18n("Games (cover grid)"), recent: i18n("Recent")
    })
    // the order, with any section missing from the config added after the one it follows by default
    readonly property var order: {
        const o = Array.from(cfg_sectionOrder || []).filter(k => sectionNames[k])
        const keys = Object.keys(sectionNames)
        keys.forEach((k, i) => {
            if (o.indexOf(k) >= 0) return
            const after = i > 0 ? o.indexOf(keys[i - 1]) : -1
            o.splice(after + 1, 0, k)
        })
        return o
    }
    function move(i, d) {
        const o = order.slice(); const t = o[i]; o[i] = o[i + d]; o[i + d] = t
        cfg_sectionOrder = o
    }
    function onGamesPage(k) { return Array.from(cfg_gamesPageSections || []).indexOf(k) >= 0 }
    function setGamesPage(k, on) {
        const l = Array.from(cfg_gamesPageSections || []).filter(x => x !== k)
        if (on) l.push(k)
        cfg_gamesPageSections = l
    }
    function setHidden(k, hidden) {
        const h = Array.from(cfg_hiddenSections || []).filter(x => x !== k)
        if (hidden) h.push(k)
        cfg_hiddenSections = h
    }

    KIconThemes.IconDialog {
        id: iconDialog
        onIconNameChanged: name => page.cfg_icon = name || "start-here-kde-symbolic"
    }

    Kirigami.FormLayout {
        QQC2.Button {
            Kirigami.FormData.label: i18n("Panel icon:")
            icon.name: page.cfg_icon || "start-here-kde-symbolic"
            icon.width: Kirigami.Units.iconSizes.large
            icon.height: Kirigami.Units.iconSizes.large
            onClicked: iconDialog.open()
            QQC2.ToolTip.text: i18n("Choose an icon")
            QQC2.ToolTip.visible: hovered
        }
        QQC2.Button {
            text: i18n("Use Default Icon")
            visible: page.cfg_icon !== "start-here-kde-symbolic"
            onClicked: page.cfg_icon = "start-here-kde-symbolic"
        }

        Item { Kirigami.FormData.isSection: true }

        RowLayout {
            Kirigami.FormData.label: i18n("Menu size:")
            QQC2.SpinBox { id: widthSpin; from: 30; to: 120 }
            QQC2.Label { text: "×" }
            QQC2.SpinBox { id: heightSpin; from: 24; to: 90 }
            QQC2.Label { text: i18n("grid units"); opacity: 0.7 }
        }
        QQC2.CheckBox {
            id: appsBox
            Kirigami.FormData.label: i18n("Layout:")
            text: i18n("Show the search field and all-apps list on the left")
        }
        QQC2.CheckBox {
            id: compactBox
            text: i18n("Compact: sections only, without the side rail and app list")
        }
        QQC2.CheckBox {
            id: newBox
            text: i18n("Mark newly installed apps with a dot")
        }
        QQC2.CheckBox {
            id: bellBox
            Kirigami.FormData.label: i18n("Beside power:")
            text: i18n("Notifications bell")
        }
        QQC2.CheckBox {
            id: gameModeBox
            text: i18n("Game Mode button (when Game Mode is installed)")
        }
        QQC2.CheckBox {
            id: batteryBox
            text: i18n("Battery charge and time left")
        }
        QQC2.ComboBox {
            id: fullCombo
            Kirigami.FormData.label: i18n("Fill the screen:")
            model: [i18n("Never"), i18n("Always"), i18n("On small screens, like the Steam Deck's")]
        }

        Item { Kirigami.FormData.isSection: true }

        QQC2.CheckBox {
            id: padBox
            Kirigami.FormData.label: i18n("Game controllers:")
            text: i18n("Move around the menu with a controller")
        }
        QQC2.Label {
            Layout.maximumWidth: Kirigami.Units.gridUnit * 26
            wrapMode: Text.Wrap
            font: Kirigami.Theme.smallFont
            opacity: 0.8
            text: i18n("D-pad or left stick: move · A: open · B: back · X: options · Y: on-screen keyboard · LB/RB: pages · View: next area · Menu: close. Reads controllers directly while the menu is open. Leave it off when Steam's desktop layout already drives the menu, or both will act on each press.")
        }
        QQC2.CheckBox {
            id: oskBox
            Kirigami.FormData.label: i18n("On-screen keyboard:")
            text: i18n("Show it when the search field is tapped on a touch screen")
        }
        QQC2.Label {
            Layout.maximumWidth: Kirigami.Units.gridUnit * 26
            wrapMode: Text.Wrap
            font: Kirigami.Theme.smallFont
            opacity: 0.8
            text: i18n("Not when Plasma's own on-screen keyboard is turned on (System Settings → Keyboard → Virtual Keyboard).")
        }
        RowLayout {
            Kirigami.FormData.label: i18n("Shortcut to Games:")
            QQC2.Button {
                text: i18n("Add “Game Library” Launcher")
                icon.name: "input-gaming"
                onClicked: { page.launcherState = "busy"; exec.connectSource("bash '" + page.helper.replace(/'/g, "'\\''") + "' gameslauncher") }
            }
            QQC2.Label {
                visible: page.launcherState === "done"
                text: i18n("Added")
            }
        }
        QQC2.Label {
            Layout.maximumWidth: Kirigami.Units.gridUnit * 26
            wrapMode: Text.Wrap
            font: Kirigami.Theme.smallFont
            opacity: 0.8
            text: i18n("“Game Library” opens the menu on its Games page. Give it a shortcut such as Meta+G in System Settings → Keyboard → Shortcuts → Add New → Application. Long-press or middle-click the panel button does the same.")
        }

        Item { Kirigami.FormData.isSection: true }

        QQC2.CheckBox {
            id: pagesBox
            Kirigami.FormData.label: i18n("Pages:")
            text: i18n("Split the sections over a Home and a Games page")
        }
        QQC2.ComboBox {
            id: startCombo
            Kirigami.FormData.label: i18n("Open on:")
            enabled: pagesBox.checked
            model: [i18n("The page used last"), i18n("Home"), i18n("Games"), i18n("Games when a game controller is connected")]
        }
        QQC2.Label {
            Layout.maximumWidth: Kirigami.Units.gridUnit * 26
            visible: pagesBox.checked
            wrapMode: Text.Wrap
            font: Kirigami.Theme.smallFont
            opacity: 0.8
            text: i18n("Switch pages with the tabs at the top, by swiping sideways on a touch screen, or with Ctrl+Page Up and Ctrl+Page Down. Tick “Games page” below for the sections that go there.")
        }

        Item { Kirigami.FormData.isSection: true }

        ColumnLayout {
            Kirigami.FormData.label: i18n("Sections:")
            Kirigami.FormData.labelAlignment: Qt.AlignTop
            spacing: 0
            Repeater {
                model: page.order
                delegate: RowLayout {
                    required property string modelData
                    required property int index
                    QQC2.CheckBox {
                        Layout.minimumWidth: Kirigami.Units.gridUnit * 12
                        text: page.sectionNames[modelData]
                        checked: Array.from(page.cfg_hiddenSections || []).indexOf(modelData) < 0
                        onToggled: page.setHidden(modelData, !checked)
                    }
                    QQC2.CheckBox {
                        visible: page.cfg_usePages
                        text: i18n("Games page")
                        checked: page.onGamesPage(modelData)
                        onToggled: page.setGamesPage(modelData, checked)
                    }
                    QQC2.ToolButton {
                        icon.name: "arrow-up"
                        enabled: index > 0
                        onClicked: page.move(index, -1)
                        Accessible.name: i18n("Move up")
                    }
                    QQC2.ToolButton {
                        icon.name: "arrow-down"
                        enabled: index < page.order.length - 1
                        onClicked: page.move(index, 1)
                        Accessible.name: i18n("Move down")
                    }
                }
            }
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Pinned apps:")
            QQC2.SpinBox { id: pinColsSpin; from: 3; to: 12 }
            QQC2.Label { text: i18n("per row,") }
            QQC2.SpinBox { id: pinRowsSpin; from: 1; to: 8 }
            QQC2.Label { text: i18n("rows before “More”") }
        }
        RowLayout {
            Kirigami.FormData.label: i18n("Game Library cards:")
            QQC2.SpinBox { id: cardSpin; from: 6; to: 20 }
            QQC2.Label { text: i18n("grid units tall") }
        }
        RowLayout {
            Kirigami.FormData.label: i18n("Game covers:")
            QQC2.SpinBox { id: gamesSpin; from: 2; to: 12 }
            QQC2.Label { text: i18n("per row") }
        }
        RowLayout {
            Kirigami.FormData.label: i18n("Recent files:")
            QQC2.SpinBox { id: recentSpin; from: 2; to: 20; stepSize: 2 }
            QQC2.Label { text: i18n("before “More”") }
        }
    }
}
