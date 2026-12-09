import QtQuick

import org.kde.plasma.workspace.calendar as PlasmaCalendar
import org.kde.kirigami as Kirigami

// Plasma's own month view (the one in the Digital Clock popup): swipe or scroll to change
// month, click the title for the year/decade view.
Item {
    id: tile
    property var menu
    property int cols: 2
    property int rows: 4

    function activate() { month.resetToToday() }

    PlasmaCalendar.MonthView {
        id: month
        anchors.fill: parent
        anchors.margins: Kirigami.Units.smallSpacing
        borderOpacity: 0.15
        showWeekNumbers: false
        today: new Date()
        // keep "today" correct when the menu stays open over midnight
        Timer {
            interval: 60000; running: true; repeat: true
            onTriggered: { const d = new Date(); if (d.getDate() !== month.today.getDate()) month.today = d }
        }
    }
}
