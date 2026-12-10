import QtQuick
import QtQuick.Layouts

import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami

// Time and date. 1×½: time only · 2×½: time + date · 2×1: big time, weekday, date
Item {
    id: tile
    property var menu
    property int cols: 2
    property int rows: 1

    property date now: new Date()
    readonly property bool seconds: menu ? menu.cfg.clockSeconds : false
    readonly property string timeFormat: {
        const f = Qt.locale().timeFormat(Locale.ShortFormat)
        return seconds && f.indexOf("s") < 0 ? f.replace(/(m+)/, "$1:ss") : f
    }

    // tick every second while the menu is open (cheap, and seconds can be switched on any time)
    Timer {
        interval: 1000
        repeat: true
        triggeredOnStart: true
        running: !tile.menu || tile.menu.menuOpen || !tile.menu.inPanel
        onTriggered: tile.now = new Date()
    }

    ColumnLayout {
        id: column
        anchors.fill: parent
        anchors.margins: Kirigami.Units.smallSpacing * 2
        spacing: 0

        PlasmaComponents.Label {
            Layout.fillWidth: true
            Layout.fillHeight: true
            // the font follows the room the tile leaves; nothing here follows the font
            Layout.preferredHeight: 0
            Layout.minimumHeight: 0
            text: Qt.formatTime(tile.now, tile.timeFormat)
            font.pixelSize: Math.max(8, column.height - (date.visible ? date.implicitHeight : 0))
            font.weight: Font.Light
            fontSizeMode: Text.Fit
            minimumPixelSize: 8
            horizontalAlignment: tile.cols > 1 && tile.rows === 1 ? Text.AlignLeft : Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
        PlasmaComponents.Label {
            id: date
            Layout.fillWidth: true
            visible: tile.rows > 1 || tile.cols > 1
            text: tile.rows > 1 ? Qt.formatDate(tile.now, Locale.LongFormat)
                                : Qt.formatDate(tile.now, "ddd d MMM")
            elide: Text.ElideRight
            horizontalAlignment: tile.rows === 1 ? Text.AlignLeft : Text.AlignHCenter
            opacity: 0.75
            font: Kirigami.Theme.smallFont
        }
    }
}
