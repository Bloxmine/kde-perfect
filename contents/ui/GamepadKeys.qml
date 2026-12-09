import QtQuick
import QtTest as QtTest

// Turns game controller buttons into key presses for whatever has focus in the menu, so a
// controller moves around exactly like the keyboard does. (Loaded only when controller
// support is on; QtTest's event helper is what posts the key presses.)
Item {
    QtTest.TestEvent { id: events }
    function click(key, modifiers) { events.keyClick(key, modifiers || Qt.NoModifier, -1) }
}
