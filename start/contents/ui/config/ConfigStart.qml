import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2

import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.iconthemes as KIconThemes

KCM.SimpleKCM {
    id: page
    property string cfg_icon
    property string cfg_groups
    property alias cfg_startPage: startCombo.currentIndex
    property alias cfg_allView: allCombo.currentIndex
    property alias cfg_tileSize: sizeSpin.value
    property alias cfg_rows: rowsSpin.value
    property alias cfg_background: backgroundCombo.currentIndex
    property alias cfg_tintOpacity: tintSlider.value
    property alias cfg_accentColor: accentCombo.currentIndex
    property alias cfg_textColor: textCombo.currentIndex
    property alias cfg_animations: animBox.checked
    property alias cfg_charms: charmsBox.checked
    property alias cfg_badges: badgesBox.checked

    Kirigami.FormLayout {
        QQC2.Button {
            Kirigami.FormData.label: i18n("Icon:")
            icon.name: page.cfg_icon || "start-here-kde-symbolic"
            text: i18n("Choose…")
            onClicked: iconDialog.open()
            KIconThemes.IconDialog {
                id: iconDialog
                onIconNameChanged: name => page.cfg_icon = name || "start-here-kde-symbolic"
            }
        }
        QQC2.ComboBox {
            id: startCombo
            Kirigami.FormData.label: i18n("Open on:")
            model: [i18n("Start (your tiles)"), i18n("Recent"), i18n("All apps")]
        }
        QQC2.ComboBox {
            id: allCombo
            Kirigami.FormData.label: i18n("All apps:")
            model: [i18n("By category"), i18n("A to Z"), i18n("Most used")]
        }
        RowLayout {
            Kirigami.FormData.label: i18n("Rows of tiles:")
            QQC2.SpinBox { id: rowsSpin; from: 0; to: 10; textFromValue: v => v === 0 ? i18n("As many as fit") : String(v) }
        }
        RowLayout {
            Kirigami.FormData.label: i18n("Tile size:")
            QQC2.SpinBox { id: sizeSpin; from: 5; to: 20 }
            QQC2.Label { text: i18n("grid units (smaller when the rows don't fit)") }
        }
        QQC2.Button {
            Kirigami.FormData.label: i18n("Tiles:")
            text: i18n("Start Over")
            icon.name: "edit-reset"
            onClicked: page.cfg_groups = ""
            QQC2.ToolTip.text: i18n("Back to the tiles it started with (after Apply)")
            QQC2.ToolTip.visible: hovered
        }
        QQC2.CheckBox {
            id: badgesBox
            text: i18n("Show unread notifications on app tiles")
        }
        QQC2.CheckBox {
            id: charmsBox
            Kirigami.FormData.label: i18n("Charms:")
            text: i18n("Show the charms in the right-hand corners")
        }

        Item { Kirigami.FormData.isSection: true }
        QQC2.ComboBox {
            id: backgroundCombo
            Kirigami.FormData.label: i18n("Background:")
            model: [i18n("Your wallpaper, blurred"), i18n("Plain colour")]
        }
        RowLayout {
            Kirigami.FormData.label: i18n("Colour over the wallpaper:")
            enabled: backgroundCombo.currentIndex === 0
            QQC2.Slider { id: tintSlider; from: 0; to: 100; stepSize: 1 }
            QQC2.Label { text: i18n("%1%", tintSlider.value) }
        }
        QQC2.ComboBox {
            id: accentCombo
            Kirigami.FormData.label: i18n("Highlight colour:")
            model: [i18n("From the colour scheme"), i18n("White")]
        }
        QQC2.ComboBox {
            id: textCombo
            Kirigami.FormData.label: i18n("Text colour:")
            model: [i18n("From the colour scheme"), i18n("White")]
        }
        QQC2.CheckBox {
            id: animBox
            Kirigami.FormData.label: i18n("Animations:")
            text: i18n("Tiles fly in, pages slide")
        }
    }
}
