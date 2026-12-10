import QtQuick
import QtQuick.Layouts

import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.clock as PlasmaClock
import org.kde.kirigami as Kirigami

// The time in other places (Configure Widgets → World clock). One place per half row;
// 4 wide shows them side by side.
Item {
    id: tile
    property var menu
    property int cols: 2
    property int rows: 2

    readonly property var zones: menu ? Array.from(menu.cfg.worldClocks || []).filter(z => z) : []
    readonly property int perRow: cols >= 4 ? 2 : 1
    readonly property int shown: Math.min(zones.length, rows * perRow)
    readonly property bool live: !menu || menu.menuOpen || !menu.inPanel

    property date now: new Date()
    Timer {
        interval: 10000
        repeat: true
        triggeredOnStart: true
        running: tile.live
        onTriggered: tile.now = new Date()
    }

    function activate() { menu.configureWidgets() }

    // "Europe/London" → "London", "America/Argentina/Buenos_Aires" → "Buenos Aires"
    function cityOf(zone) {
        const parts = String(zone).split("/")
        return parts[parts.length - 1].replace(/_/g, " ")
    }

    PlasmaComponents.Label {
        anchors.fill: parent
        anchors.margins: Kirigami.Units.smallSpacing * 2
        visible: tile.zones.length === 0
        text: i18n("Choose places in Configure Widgets")
        wrapMode: Text.Wrap
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        opacity: 0.6
    }

    GridLayout {
        anchors.fill: parent
        anchors.margins: Kirigami.Units.smallSpacing * 2
        columns: tile.perRow
        columnSpacing: Kirigami.Units.largeSpacing * 2
        rowSpacing: 0

        Repeater {
            model: tile.shown
            delegate: RowLayout {
                id: place
                required property int index
                readonly property string zone: tile.zones[index]
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 1
                Layout.preferredHeight: 1
                spacing: Kirigami.Units.smallSpacing

                PlasmaClock.Clock {
                    id: clock
                    timeZone: place.zone
                }
                // the zone's wall time, shown as a local date (that is how the Clock hands it over)
                readonly property date there: { tile.now; return clock.dateTime }
                readonly property int dayDiff: {
                    const a = new Date(there.getFullYear(), there.getMonth(), there.getDate())
                    const b = new Date(tile.now.getFullYear(), tile.now.getMonth(), tile.now.getDate())
                    return Math.round((a - b) / 86400000)
                }
                readonly property bool night: there.getHours() < 6 || there.getHours() >= 20

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    PlasmaComponents.Label {
                        Layout.fillWidth: true
                        text: tile.cityOf(place.zone)
                        elide: Text.ElideRight
                        font.weight: Font.DemiBold
                    }
                    PlasmaComponents.Label {
                        Layout.fillWidth: true
                        visible: tile.rows > 1 || tile.zones.length === 1
                        text: (place.dayDiff > 0 ? i18n("Tomorrow") : place.dayDiff < 0 ? i18n("Yesterday") : i18n("Today"))
                              + " · " + clock.timeZoneOffset
                        elide: Text.ElideRight
                        font: Kirigami.Theme.smallFont
                        opacity: 0.7
                    }
                }
                Kirigami.Icon {
                    Layout.preferredWidth: Kirigami.Units.iconSizes.small
                    Layout.preferredHeight: Kirigami.Units.iconSizes.small
                    source: tile.menu ? tile.menu.sym(place.night ? "weather-clear-night-symbolic" : "weather-clear-symbolic")
                                      : (place.night ? "weather-clear-night" : "weather-clear")
                    color: Kirigami.Theme.textColor
                    opacity: 0.7
                }
                PlasmaComponents.Label {
                    text: Qt.formatTime(place.there, Qt.locale().timeFormat(Locale.ShortFormat))
                    font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.5
                    font.weight: Font.Light
                }
            }
        }
    }
}
