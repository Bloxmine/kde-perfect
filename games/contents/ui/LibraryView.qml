import QtQuick
import QtQuick.Layouts

import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami

// The games in one scrolling list: the Game Library row (cards with banner art, details below
// the one you open) and the cover grid. Same sections, same look as in the menu.
FocusScope {
    id: view
    required property var menu
    readonly property var cfg: menu.cfg

    Layout.preferredWidth: Kirigami.Units.gridUnit * cfg.popupWidth
    Layout.preferredHeight: Kirigami.Units.gridUnit * cfg.popupHeight
    Layout.minimumWidth: Kirigami.Units.gridUnit * 18
    Layout.minimumHeight: Kirigami.Units.gridUnit * 12

    // white highlight and text, when chosen (see the menu's MenuView): Plasma's theme only
    // hands changed colours down when this item stops inheriting its own
    Kirigami.Theme.inherit: !menu.customAccent && menu.cfg.textColor !== 1
    Kirigami.Theme.highlightColor: menu.customAccent ? menu.accent : menu.Kirigami.Theme.highlightColor
    Kirigami.Theme.focusColor: menu.customAccent ? menu.accent : menu.Kirigami.Theme.focusColor
    Kirigami.Theme.hoverColor: menu.customAccent ? menu.accent : menu.Kirigami.Theme.hoverColor
    Kirigami.Theme.highlightedTextColor: menu.customAccent ? "#1b1e20" : menu.Kirigami.Theme.highlightedTextColor
    Kirigami.Theme.textColor: menu.textColor
    Kirigami.Theme.disabledTextColor: menu.Kirigami.Theme.disabledTextColor
    Kirigami.Theme.backgroundColor: menu.Kirigami.Theme.backgroundColor
    Kirigami.Theme.alternateBackgroundColor: menu.Kirigami.Theme.alternateBackgroundColor
    Kirigami.Theme.activeTextColor: menu.Kirigami.Theme.activeTextColor
    Kirigami.Theme.linkColor: menu.Kirigami.Theme.linkColor
    Kirigami.Theme.visitedLinkColor: menu.Kirigami.Theme.visitedLinkColor
    Kirigami.Theme.negativeTextColor: menu.Kirigami.Theme.negativeTextColor
    Kirigami.Theme.neutralTextColor: menu.Kirigami.Theme.neutralTextColor
    Kirigami.Theme.positiveTextColor: menu.Kirigami.Theme.positiveTextColor
    // Plasma sets the text colour back once after the view is built: put ours back (a few
    // times at most, so the two can never keep at it)
    property int textFixes: 0
    function applyTextColor() {
        if (Qt.colorEqual(Kirigami.Theme.textColor, menu.textColor) || textFixes >= 5) return
        textFixes++
        textFixReset.restart()
        Kirigami.Theme.textColor = Qt.binding(() => view.menu.textColor)
    }
    Timer { id: textFixReset; interval: 2000; onTriggered: view.textFixes = 0 }
    Connections {
        target: view.Kirigami.Theme
        function onColorsChanged() { Qt.callLater(view.applyTextColor) }
    }
    Connections {
        target: view.menu
        function onTextColorChanged() { Qt.callLater(view.applyTextColor) }
    }
    Component.onCompleted: Qt.callLater(applyTextColor)

    // the scroll bar fades out when not in use
    AutoHide { view: scroll }
    PlasmaComponents.ScrollView {
        id: scroll
        anchors.fill: parent
        PlasmaComponents.ScrollBar.horizontal.policy: PlasmaComponents.ScrollBar.AlwaysOff
        // always room for the scroll bar: the sections reflow with the width, and a bar that
        // comes and goes would change it (Plasma hangs on that; see the menu's RightPane)
        leftPadding: mirrored ? PlasmaComponents.ScrollBar.vertical.width : 0
        rightPadding: mirrored ? 0 : PlasmaComponents.ScrollBar.vertical.width
        contentWidth: availableWidth

        ColumnLayout {
            width: scroll.availableWidth
            spacing: Kirigami.Units.largeSpacing * 2

            GameLibrarySection {
                menu: view.menu
                visible: view.cfg.showLibrary
                Layout.fillWidth: true
            }
            GamesSection {
                menu: view.menu
                visible: view.cfg.showCovers
                Layout.fillWidth: true
            }
            PlasmaComponents.Label {
                visible: !view.cfg.showLibrary && !view.cfg.showCovers
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                opacity: 0.7
                text: i18n("Nothing to show: choose the Game Library, game covers or both in the settings.")
            }
        }
    }
}
