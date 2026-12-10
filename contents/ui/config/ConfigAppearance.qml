import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2

import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.kquickcontrols as KQControls

KCM.SimpleKCM {
    property alias cfg_tintColor: tintButton.color
    property alias cfg_tintOpacity: tintSlider.value
    property alias cfg_tileOpacity: tileSlider.value
    property alias cfg_tileStyle: styleCombo.currentIndex
    property alias cfg_accentColor: accentCombo.currentIndex
    property alias cfg_textColor: textCombo.currentIndex
    property alias cfg_animations: animBox.checked

    Kirigami.FormLayout {
        QQC2.Label {
            Layout.maximumWidth: Kirigami.Units.gridUnit * 26
            wrapMode: Text.Wrap
            text: i18n("The menu uses your Plasma style's popup background, and its blur when the style is translucent (KWin's blur, or Better Blur when installed). A tint can be laid on top.")
        }
        Item { Kirigami.FormData.isSection: true }
        QQC2.ComboBox {
            id: accentCombo
            Kirigami.FormData.label: i18n("Highlight colour:")
            model: [i18n("From the colour scheme"), i18n("White"), i18n("From the wallpaper (tint too)")]
        }
        QQC2.ComboBox {
            id: textCombo
            Kirigami.FormData.label: i18n("Text colour:")
            model: [i18n("From the colour scheme"), i18n("White")]
        }
        KQControls.ColorButton {
            id: tintButton
            Kirigami.FormData.label: i18n("Tint:")
            showAlphaChannel: false
            enabled: accentCombo.currentIndex !== 2
        }
        RowLayout {
            Kirigami.FormData.label: i18n("Tint strength:")
            QQC2.Slider { id: tintSlider; from: 0; to: 100; stepSize: 1 }
            QQC2.Label { text: i18n("%1%", tintSlider.value) }
        }
        QQC2.ComboBox {
            id: styleCombo
            Kirigami.FormData.label: i18n("Widget tiles:")
            model: [i18n("Flat"), i18n("Frosted glass")]
        }
        RowLayout {
            Kirigami.FormData.label: i18n("Tile strength:")
            QQC2.Slider { id: tileSlider; from: 0; to: 40; stepSize: 1 }
            QQC2.Label { text: i18n("%1%", tileSlider.value) }
        }
        QQC2.CheckBox {
            id: animBox
            Kirigami.FormData.label: i18n("Animations:")
            text: i18n("Slide in on opening, fade in tiles")
        }
    }
}
