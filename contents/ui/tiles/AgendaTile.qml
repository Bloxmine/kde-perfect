import QtQuick
import QtQuick.Layouts

import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.workspace.calendar as PlasmaCalendar
import org.kde.kirigami as Kirigami

// What's coming up in the next two weeks: your calendars (through KOrganizer/Merkuro's
// accounts), holidays and, if you like, moon phases. Scrolls when there is more.
Item {
    id: tile
    property var menu
    property int cols: 2
    property int rows: 4

    readonly property int daysAhead: 14
    property var agenda: []          // [{day: Date, events: [...]}] for days with something on
    readonly property bool live: !menu || menu.expanded || !menu.inPanel

    PlasmaCalendar.EventPluginsManager {
        id: plugins
        enabledPlugins: tile.menu ? Array.from(tile.menu.cfg.agendaPlugins || []) : ["holidaysevents"]
    }
    // this month and the next, so two weeks ahead are always loaded
    PlasmaCalendar.Calendar {
        id: thisMonth
        days: 7; weeks: 6
        today: new Date()
        Component.onCompleted: { daysModel.setPluginsManager(plugins); displayedDate = new Date() }
    }
    PlasmaCalendar.Calendar {
        id: nextMonth
        days: 7; weeks: 6
        today: new Date()
        Component.onCompleted: {
            daysModel.setPluginsManager(plugins)
            const d = new Date(); displayedDate = new Date(d.getFullYear(), d.getMonth() + 1, 1)
        }
    }
    Connections { target: thisMonth.daysModel; function onAgendaUpdated() { rebuild.restart() } }
    Connections { target: nextMonth.daysModel; function onAgendaUpdated() { rebuild.restart() } }
    Timer { id: rebuild; interval: 200; onTriggered: tile.build() }
    onLiveChanged: if (live) rebuild.restart()
    Component.onCompleted: rebuild.restart()

    function build() {
        const out = []
        const start = new Date(); start.setHours(0, 0, 0, 0)
        const now = new Date()
        for (let i = 0; i < daysAhead; i++) {
            const day = new Date(start.getFullYear(), start.getMonth(), start.getDate() + i)
            const model = day.getMonth() === start.getMonth() ? thisMonth.daysModel : nextMonth.daysModel
            const events = Array.from(model.eventsForDate(day) || [])
                .filter(e => !(i === 0 && !e.isAllDay && e.endDateTime && e.endDateTime < now))   // over already
                .sort((a, b) => (b.isAllDay - a.isAllDay) || (a.startDateTime - b.startDateTime))
                .map(e => ({ title: e.title, allDay: e.isAllDay, start: e.startDateTime, end: e.endDateTime,
                             color: e.eventColor, minor: e.isMinor || e.eventType === "Events" }))
            if (events.length) out.push({ day: day, offset: i, events: events })
        }
        agenda = out
    }
    function dayName(d) {
        return d.offset === 0 ? i18n("Today") : d.offset === 1 ? i18n("Tomorrow")
             : d.offset < 7 ? Qt.formatDate(d.day, "dddd")
             : Qt.formatDate(d.day, "ddd d MMM")
    }
    // Merkuro, else KOrganizer
    function activate() {
        const merkuro = "/usr/share/applications/org.kde.merkuro.calendar.desktop"
        menu.run(["exists", merkuro], out => menu.openTarget(out.trim() === "1" ? merkuro : "/usr/share/applications/org.kde.korganizer.desktop"))
    }

    PlasmaComponents.Label {
        anchors.fill: parent
        anchors.margins: Kirigami.Units.smallSpacing * 2
        visible: tile.agenda.length === 0
        text: i18n("Nothing planned for the next two weeks")
        wrapMode: Text.Wrap
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        opacity: 0.6
    }

    ListView {
        id: list
        anchors.fill: parent
        anchors.margins: Kirigami.Units.smallSpacing * 2
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        spacing: Kirigami.Units.smallSpacing
        model: tile.agenda
        delegate: ColumnLayout {
            id: day
            required property var modelData
            width: ListView.view.width
            spacing: 2
            PlasmaComponents.Label {
                Layout.fillWidth: true
                text: tile.dayName(day.modelData)
                font.weight: Font.DemiBold
                color: day.modelData.offset === 0 ? Kirigami.Theme.highlightColor : Kirigami.Theme.textColor
                elide: Text.ElideRight
            }
            Repeater {
                model: day.modelData.events
                delegate: RowLayout {
                    id: ev
                    required property var modelData
                    Layout.fillWidth: true
                    spacing: Kirigami.Units.smallSpacing
                    Rectangle {
                        Layout.preferredWidth: 3
                        Layout.fillHeight: true
                        radius: 1.5
                        color: ev.modelData.color && String(ev.modelData.color) !== "#000000" ? ev.modelData.color
                               : Qt.alpha(Kirigami.Theme.textColor, ev.modelData.minor ? 0.3 : 0.6)
                    }
                    PlasmaComponents.Label {
                        visible: !ev.modelData.allDay
                        text: Qt.formatTime(ev.modelData.start, Qt.locale().timeFormat(Locale.ShortFormat))
                        font.features: { "tnum": 1 }
                        opacity: 0.8
                    }
                    PlasmaComponents.Label {
                        Layout.fillWidth: true
                        text: ev.modelData.title
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        opacity: ev.modelData.minor ? 0.7 : 1
                    }
                }
            }
        }
    }
}
