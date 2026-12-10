import QtQuick
import QtQuick.Layouts

import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami

// A sticky note. What you type is kept in the menu's settings.
Item {
    id: tile
    property var menu
    property int cols: 2
    property int rows: 2

    function activate() { area.forceActiveFocus() }

    Rectangle {
        anchors.fill: parent
        radius: Kirigami.Units.cornerRadius * 2   // same as the tile
        color: "#f5d76e"
        opacity: 0.12
    }
    PlasmaComponents.ScrollView {
        // room for the scroll bar whether it shows or not (see RightPane)
        leftPadding: mirrored ? PlasmaComponents.ScrollBar.vertical.width : 0
        rightPadding: mirrored ? 0 : PlasmaComponents.ScrollBar.vertical.width
        anchors.fill: parent
        anchors.margins: Kirigami.Units.smallSpacing
        PlasmaComponents.TextArea {
            id: area
            text: tile.menu ? tile.menu.cfg.notes : ""
            placeholderText: i18n("Write a note…")
            wrapMode: TextEdit.Wrap
            background: null
            // save shortly after typing stops
            onTextChanged: if (activeFocus) saveTimer.restart()
            onActiveFocusChanged: if (!activeFocus) save()
            function save() { if (tile.menu && tile.menu.cfg.notes !== text) tile.menu.cfg.notes = text }
            // keep Esc for the menu; Tab leaves the note
            Keys.onTabPressed: event => { event.accepted = false }
            Timer { id: saveTimer; interval: 800; onTriggered: area.save() }
        }
    }
}
