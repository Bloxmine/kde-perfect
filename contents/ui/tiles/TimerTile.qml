import QtQuick
import QtQuick.Layouts

import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami

import ".."

// Countdown timer, Pomodoro (25 min work, 5 min break, 15 after every fourth round) and
// stopwatch. The time itself lives in the menu (main.qml), so it rings with the menu closed.
// 1×½ / 2×½: time and start/pause · 2×1 and up: mode chips, presets, reset
Item {
    id: tile
    property var menu
    property int cols: 2
    property int rows: 2

    readonly property var st: menu ? menu.timerState : ({})
    readonly property string mode: st.mode || "timer"
    readonly property bool stopwatch: mode === "stopwatch"
    readonly property bool running: stopwatch ? !!st.start : !!st.end
    readonly property bool paused: !running && (stopwatch ? (st.acc || 0) > 0 : st.left !== undefined)
    readonly property real total: mode === "pomodoro" && !st.length ? 25 * 60000 : (st.length || 300000)

    property real now: Date.now()
    onStChanged: now = Date.now()
    Timer {
        interval: tile.stopwatch ? 100 : 250
        repeat: true
        running: tile.running && (!tile.menu || tile.menu.expanded || !tile.menu.inPanel)
        onTriggered: tile.now = Date.now()
    }
    readonly property real shownMs: stopwatch ? (st.acc || 0) + (st.start ? now - st.start : 0)
                                  : st.end ? Math.max(0, st.end - now)
                                  : st.left !== undefined ? st.left : total
    readonly property string shownText: {
        const base = menu ? menu.formatDuration(stopwatch ? Math.floor(shownMs / 1000) * 1000 : Math.ceil(shownMs / 1000) * 1000) : ""
        // tenths on the stopwatch while it is under an hour
        return stopwatch && shownMs < 3600000 ? base + "." + Math.floor(shownMs / 100) % 10 : base
    }
    readonly property real fraction: stopwatch ? (shownMs % 60000) / 60000 : (total > 0 ? shownMs / total : 0)

    function save(s) { menu.setTimerState(s) }
    function start() {
        if (stopwatch) save(Object.assign({}, st, { start: Date.now() }))
        else {
            const s = Object.assign({}, st, { mode: mode, length: total, end: Date.now() + (st.left !== undefined ? st.left : total) })
            delete s.left
            if (mode === "pomodoro" && !s.phase) { s.phase = "work"; s.round = 1 }
            save(s)
        }
    }
    function pause() {
        const s = Object.assign({}, st)
        if (stopwatch) { s.acc = (s.acc || 0) + Date.now() - s.start; delete s.start }
        else { s.left = Math.max(0, s.end - Date.now()); delete s.end }
        save(s)
    }
    function reset() {
        if (stopwatch) save({ mode: "stopwatch" })
        else if (mode === "pomodoro") save({ mode: "pomodoro", length: 25 * 60000, phase: "work", round: 1 })
        else save({ mode: "timer", length: total })
    }
    function setMode(m) {
        if (m === mode) return
        save(m === "pomodoro" ? { mode: m, length: 25 * 60000, phase: "work", round: 1 }
             : m === "timer" ? { mode: m, length: 300000 } : { mode: m })
    }
    // a preset starts straight away
    function startMinutes(min) { save({ mode: "timer", length: min * 60000, end: Date.now() + min * 60000 }) }
    function addMinute() {
        const s = Object.assign({}, st)
        if (s.end) s.end += 60000; else if (s.left !== undefined) s.left += 60000
        s.length = (s.length || total) + 60000
        save(s)
    }
    function activate() { if (running) pause(); else start() }

    // progress along the bottom edge
    Rectangle {
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        height: 3
        width: parent.width * Math.max(0, Math.min(1, tile.fraction))
        color: tile.mode === "pomodoro" && tile.st.phase === "break" ? Kirigami.Theme.positiveTextColor : Kirigami.Theme.highlightColor
        visible: tile.running || tile.paused
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Kirigami.Units.smallSpacing * 2
        spacing: Kirigami.Units.smallSpacing

        // Timer · Pomodoro · Stopwatch
        RowLayout {
            Layout.fillWidth: true
            visible: tile.rows > 1 && tile.cols > 1
            spacing: Kirigami.Units.smallSpacing
            Repeater {
                model: [["timer", i18n("Timer")], ["pomodoro", i18n("Pomodoro")], ["stopwatch", i18n("Stopwatch")]]
                delegate: Chip {
                    required property var modelData
                    text: modelData[1]
                    checked: tile.mode === modelData[0]
                    onClicked: tile.setMode(modelData[0])
                }
            }
            Item { Layout.fillWidth: true }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: Kirigami.Units.smallSpacing
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 0
                PlasmaComponents.Label {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    text: tile.shownText
                    font.pixelSize: height
                    font.weight: Font.Light
                    font.features: { "tnum": 1 }
                    fontSizeMode: Text.Fit
                    minimumPixelSize: 8
                    verticalAlignment: Text.AlignVCenter
                }
                PlasmaComponents.Label {
                    Layout.fillWidth: true
                    visible: tile.rows > 1 && tile.mode === "pomodoro"
                    text: (tile.st.phase === "break" ? i18n("Break") : i18n("Focus")) + " · " + i18n("Round %1", tile.st.round || 1)
                    font: Kirigami.Theme.smallFont
                    opacity: 0.7
                    elide: Text.ElideRight
                }
            }
            PlasmaComponents.ToolButton {
                visible: tile.rows > 1 && !tile.stopwatch && tile.running
                text: i18n("+1 min")
                onClicked: tile.addMinute()
            }
            PlasmaComponents.ToolButton {
                visible: tile.cols > 1 && (tile.running || tile.paused)
                icon.source: tile.menu ? tile.menu.sym("view-refresh-symbolic") : "view-refresh"
                icon.color: Kirigami.Theme.textColor
                text: i18n("Reset")
                display: PlasmaComponents.AbstractButton.IconOnly
                PlasmaComponents.ToolTip.text: text
                PlasmaComponents.ToolTip.visible: hovered
                onClicked: tile.reset()
            }
            PlasmaComponents.ToolButton {
                icon.source: tile.menu ? tile.menu.sym(tile.running ? "media-playback-pause-symbolic" : "media-playback-start-symbolic")
                                       : (tile.running ? "media-playback-pause" : "media-playback-start")
                icon.color: Kirigami.Theme.textColor
                icon.width: Kirigami.Units.iconSizes.medium
                icon.height: Kirigami.Units.iconSizes.medium
                text: tile.running ? i18n("Pause") : i18n("Start")
                display: PlasmaComponents.AbstractButton.IconOnly
                PlasmaComponents.ToolTip.text: text
                PlasmaComponents.ToolTip.visible: hovered
                onClicked: tile.activate()
            }
        }

        // presets
        RowLayout {
            Layout.fillWidth: true
            visible: tile.rows > 2 && tile.mode === "timer"
            spacing: Kirigami.Units.smallSpacing
            Repeater {
                model: tile.cols >= 4 ? [1, 3, 5, 10, 15, 30, 60] : [1, 5, 10, 25]
                delegate: Chip {
                    required property int modelData
                    text: modelData >= 60 ? i18n("%1 h", modelData / 60) : i18n("%1 min", modelData)
                    checked: !tile.running && !tile.paused && tile.total === modelData * 60000
                    onClicked: tile.startMinutes(modelData)
                }
            }
            Item { Layout.fillWidth: true }
        }
    }
}
