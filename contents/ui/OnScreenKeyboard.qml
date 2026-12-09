import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T

import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami

// A keyboard for typing a search with a game controller or a finger: move with the d-pad
// or arrow keys, A or Enter types the key, B or Esc closes it. Typing goes straight into the
// search.
FocusScope {
    id: keyboard
    required property var menu
    signal done()

    readonly property var rows: [
        "1234567890".split(""),
        "qwertyuiop".split(""),
        "asdfghjkl'".split(""),
        "zxcvbnm,.-".split(""),
        ["⌫", "space", "clear", "done"]
    ]
    // the key the cursor is on
    property int row: 1
    property int col: 0
    readonly property var current: rows[row][Math.min(col, rows[row].length - 1)]

    implicitHeight: layout.implicitHeight + Kirigami.Units.largeSpacing * 2
    activeFocusOnTab: true

    function press(k) {
        if (k === "⌫") menu.searchText = menu.searchText.slice(0, -1)
        else if (k === "space") menu.searchText += " "
        else if (k === "clear") menu.searchText = ""
        else if (k === "done") done()
        else menu.searchText += k
    }
    function move(dr, dc) {
        if (dr !== 0) {
            // keep roughly the same place across rows of different lengths
            const from = rows[row].length, r = (row + dr + rows.length) % rows.length
            col = Math.min(rows[r].length - 1, Math.round(col * rows[r].length / from))
            row = r
        } else {
            col = (Math.min(col, rows[row].length - 1) + dc + rows[row].length) % rows[row].length
        }
    }

    Keys.onPressed: event => {
        switch (event.key) {
        case Qt.Key_Up: move(-1, 0); break
        case Qt.Key_Down: move(1, 0); break
        case Qt.Key_Left: move(0, -1); break
        case Qt.Key_Right: move(0, 1); break
        case Qt.Key_Return: case Qt.Key_Enter: case Qt.Key_Space: press(current); break
        case Qt.Key_Escape: done(); break
        case Qt.Key_Backspace: press("⌫"); break
        default:
            // a real keyboard still types
            if (event.text.length && event.text.trim().length && !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier))) {
                menu.searchText += event.text
                break
            }
            return
        }
        event.accepted = true
    }

    Rectangle {
        anchors.fill: parent
        radius: Kirigami.Units.cornerRadius * 2
        color: Qt.rgba(Kirigami.Theme.backgroundColor.r, Kirigami.Theme.backgroundColor.g, Kirigami.Theme.backgroundColor.b, 1)
        border.width: 1
        border.color: Qt.alpha(Kirigami.Theme.textColor, 0.15)
    }

    ColumnLayout {
        id: layout
        anchors.fill: parent
        anchors.margins: Kirigami.Units.largeSpacing
        spacing: Kirigami.Units.smallSpacing

        Repeater {
            model: keyboard.rows.length
            delegate: RowLayout {
                id: keyRow
                required property int index
                readonly property int r: index
                Layout.fillWidth: true
                spacing: Kirigami.Units.smallSpacing
                Repeater {
                    model: keyboard.rows[keyRow.r]
                    delegate: T.AbstractButton {
                        id: key
                        required property string modelData
                        required property int index
                        readonly property bool cursor: keyboard.row === keyRow.r && Math.min(keyboard.col, keyboard.rows[keyRow.r].length - 1) === index
                        readonly property bool wide: modelData.length > 1
                        Layout.fillWidth: true
                        Layout.preferredWidth: wide ? 3 : 1
                        Layout.preferredHeight: Kirigami.Units.gridUnit * 2.2
                        focusPolicy: Qt.NoFocus
                        hoverEnabled: true
                        text: modelData === "space" ? i18nc("on-screen keyboard key", "Space")
                            : modelData === "clear" ? i18nc("on-screen keyboard key", "Clear")
                            : modelData === "done" ? i18nc("on-screen keyboard key", "Done") : modelData
                        Accessible.name: modelData === "⌫" ? i18n("Backspace") : text
                        onClicked: { keyboard.row = keyRow.r; keyboard.col = index; keyboard.press(modelData) }
                        background: Rectangle {
                            radius: Kirigami.Units.cornerRadius
                            color: key.cursor && keyboard.activeFocus ? Qt.alpha(Kirigami.Theme.highlightColor, 0.45)
                                 : Qt.alpha(Kirigami.Theme.textColor, key.down ? 0.25 : key.hovered ? 0.16 : 0.09)
                            border.width: key.cursor && keyboard.activeFocus ? 2 : 0
                            border.color: Kirigami.Theme.highlightColor
                        }
                        contentItem: PlasmaComponents.Label {
                            text: key.text
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            font.pointSize: Kirigami.Theme.defaultFont.pointSize * (key.wide ? 1 : 1.2)
                        }
                    }
                }
            }
        }
        PlasmaComponents.Label {
            Layout.fillWidth: true
            visible: keyboard.menu.cfg.gamepad
            text: i18n("A: type · B: close · Y: hide keyboard")
            horizontalAlignment: Text.AlignHCenter
            font: Kirigami.Theme.smallFont
            opacity: 0.6
        }
    }
}
