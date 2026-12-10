import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2

import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.iconthemes as KIconThemes

KCM.SimpleKCM {
    id: page
    property string cfg_icon
    property alias cfg_showLibrary: libraryBox.checked
    property alias cfg_showCovers: coversBox.checked
    property alias cfg_libraryCardSize: cardSpin.value
    property alias cfg_gamesShown: gamesSpin.value
    property alias cfg_popupWidth: widthSpin.value
    property alias cfg_popupHeight: heightSpin.value
    property alias cfg_accentColor: accentCombo.currentIndex
    property alias cfg_textColor: textCombo.currentIndex
    property alias cfg_animations: animBox.checked

    Kirigami.FormLayout {
        QQC2.CheckBox {
            id: libraryBox
            Kirigami.FormData.label: i18n("Show:")
            text: i18n("Game Library (cards with banner art)")
        }
        QQC2.CheckBox {
            id: coversBox
            text: i18n("Game covers")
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

        Item { Kirigami.FormData.isSection: true }
        QQC2.Button {
            Kirigami.FormData.label: i18n("Panel icon:")
            icon.name: page.cfg_icon || "input-gaming"
            text: i18n("Choose…")
            onClicked: iconDialog.open()
            KIconThemes.IconDialog {
                id: iconDialog
                onIconNameChanged: name => page.cfg_icon = name || "input-gaming"
            }
        }
        RowLayout {
            Kirigami.FormData.label: i18n("Size when opened from a panel:")
            QQC2.SpinBox { id: widthSpin; from: 24; to: 80 }
            QQC2.Label { text: "×" }
            QQC2.SpinBox { id: heightSpin; from: 16; to: 60 }
            QQC2.Label { text: i18n("grid units") }
        }

        Item { Kirigami.FormData.isSection: true }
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
            text: i18n("Fade in games")
        }
    }
}
