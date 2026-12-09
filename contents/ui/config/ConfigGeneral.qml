import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2

import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.iconthemes as KIconThemes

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

    readonly property var sectionNames: ({
        widgets: i18n("Widgets"), pinned: i18n("Pinned"), frequent: i18n("Most used"), library: i18n("Game Library (large cards)"),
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
            id: newBox
            text: i18n("Mark newly installed apps with a dot")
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
