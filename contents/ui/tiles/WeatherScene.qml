import QtQuick

import org.kde.kirigami as Kirigami
import org.kde.kirigami.primitives as KirigamiPrimitives

// A small animated sky behind the weather tile: sun and rays, moon and stars, drifting
// clouds, rain, snow, fog and lightning, for day, dawn, dusk and night. Plain QML items
// (no particles or shaders), cut to the tile's round corners. Still when `running` is false.
Item {
    id: scene
    property string kind: "clear"      // clear, partly, cloudy, rain, storm, snow, sleet, fog
    property string phase: "day"       // day, dawn, dusk, night
    property bool light: false         // scattered showers: fewer drops
    property bool running: true
    property real radius: 0
    property url photo: ""             // when set, a picture instead of the drawn sky

    readonly property bool night: phase === "night"
    readonly property bool lowSun: phase === "dawn" || phase === "dusk"
    readonly property bool wet: kind === "rain" || kind === "storm" || kind === "sleet"
    readonly property bool snowy: kind === "snow" || kind === "sleet"
    readonly property bool drawn: photo.toString() === ""

    // seconds since the scene started moving; everything animates off this one clock
    property real t: 0
    NumberAnimation on t {
        from: 0; to: 3600; duration: 3600 * 1000
        loops: Animation.Infinite
        running: scene.running && scene.visible && Kirigami.Units.longDuration > 0
    }

    // repeatable "random" numbers, so the sky looks the same every time it is drawn
    function rnd(i, salt) {
        const x = Math.sin(i * 12.9898 + salt * 78.233) * 43758.5453
        return x - Math.floor(x)
    }
    function fract(x) { return x - Math.floor(x) }

    // [top, bottom] colour of the sky
    readonly property var sky: {
        const k = kind
        if (night) {
            if (k === "clear") return ["#081230", "#1f2f63"]
            if (k === "partly") return ["#0d1634", "#2a3866"]
            if (k === "storm") return ["#0c0d16", "#262a3a"]
            if (k === "snow" || k === "sleet") return ["#1a2236", "#3e4a64"]
            if (k === "fog") return ["#1c2028", "#3d434d"]
            return ["#121726", "#2c3447"]                       // cloudy, rain
        }
        if (phase === "dawn") {
            if (k === "clear" || k === "partly") return ["#33488a", "#f2a36e"]
            return ["#4a5068", "#b08a7e"]
        }
        if (phase === "dusk") {
            if (k === "clear" || k === "partly") return ["#2a2f6e", "#ea7d5e"]
            return ["#3c3d58", "#9c7270"]
        }
        if (k === "clear") return ["#2a7fd6", "#7fbdf0"]
        if (k === "partly") return ["#3b7cc4", "#94bfe6"]
        if (k === "cloudy") return ["#5d6f84", "#98a6b5"]
        if (k === "rain") return ["#3f4f63", "#6f7f90"]
        if (k === "storm") return ["#252836", "#4b5064"]
        if (k === "snow" || k === "sleet") return ["#6f849d", "#a4b4c5"]
        if (k === "fog") return ["#7b838c", "#aeb4ba"]
        return ["#3b7cc4", "#94bfe6"]
    }

    // ---- everything is drawn here, then cut to round corners below ---------------
    Item {
        id: canvas
        anchors.fill: parent
        visible: false
        layer.enabled: true
        // the software renderer stores layers the other way up than the GPU renderers
        layer.textureMirroring: GraphicsInfo.api === GraphicsInfo.Software ? ShaderEffectSource.NoMirroring : ShaderEffectSource.MirrorVertically

        Rectangle {
            anchors.fill: parent
            visible: scene.drawn
            gradient: Gradient {
                GradientStop { position: 0; color: scene.sky[0] }
                GradientStop { position: 1; color: scene.sky[1] }
            }
        }

        Image {
            anchors.fill: parent
            visible: !scene.drawn
            source: scene.photo
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            sourceSize.width: scene.width * Screen.devicePixelRatio * 1.5
        }

        Item {
            anchors.fill: parent
            visible: scene.drawn

            // ---- stars -----------------------------------------------------------
            Repeater {
                model: scene.night && (scene.kind === "clear" || scene.kind === "partly")
                       ? (scene.kind === "clear" ? 34 : 16) : 0
                delegate: Rectangle {
                    required property int index
                    readonly property real size: 1 + scene.rnd(index, 3) * 1.8
                    readonly property real speed: 0.3 + scene.rnd(index, 4) * 0.9
                    x: scene.rnd(index, 1) * scene.width
                    y: scene.rnd(index, 2) * scene.height * 0.75
                    width: size; height: size; radius: size / 2
                    color: "white"
                    opacity: 0.35 + 0.55 * (0.5 + 0.5 * Math.sin(scene.t * speed * 2 + index))
                }
            }

            // ---- sun -------------------------------------------------------------
            Item {
                id: sun
                visible: !scene.night && (scene.kind === "clear" || scene.kind === "partly")
                readonly property real size: Math.min(scene.width, scene.height, Kirigami.Units.gridUnit * 8) * 0.42
                width: size; height: size
                // high in the corner by day, sinking at dawn and dusk
                x: scene.width - size * 0.85
                y: scene.lowSun ? scene.height - size * 0.75 : -size * 0.25
                readonly property color tint: scene.lowSun ? "#ffb35c" : "#ffe27a"

                // rays turning slowly
                Item {
                    anchors.centerIn: parent
                    width: sun.size * 2.2; height: width
                    rotation: scene.t * 4
                    Repeater {
                        model: 12
                        delegate: Rectangle {
                            required property int index
                            x: parent.width / 2 - width / 2
                            y: parent.height / 2
                            width: sun.size * 0.09
                            height: parent.height / 2
                            radius: width / 2
                            transformOrigin: Item.Top
                            rotation: index * 30
                            gradient: Gradient {
                                GradientStop { position: 0; color: Qt.alpha(sun.tint, 0.35) }
                                GradientStop { position: 1; color: "transparent" }
                            }
                        }
                    }
                }
                // glow and disc
                Repeater {
                    model: 3
                    delegate: Rectangle {
                        required property int index
                        anchors.centerIn: parent
                        width: sun.size * (1.6 - index * 0.25)
                        height: width; radius: width / 2
                        color: Qt.alpha(sun.tint, 0.10 + index * 0.06 + 0.03 * Math.sin(scene.t * 1.5))
                    }
                }
                Rectangle {
                    anchors.centerIn: parent
                    width: sun.size * 0.7; height: width; radius: width / 2
                    color: sun.tint
                }
            }

            // ---- moon ------------------------------------------------------------
            Item {
                id: moon
                visible: scene.night && (scene.kind === "clear" || scene.kind === "partly")
                readonly property real size: Math.min(scene.width, scene.height, Kirigami.Units.gridUnit * 8) * 0.26
                width: size; height: size
                x: scene.width - size * 1.6
                y: size * 0.45
                Rectangle {
                    anchors.centerIn: parent
                    width: moon.size * 1.8; height: width; radius: width / 2
                    color: Qt.alpha("#e8ecff", 0.08)
                }
                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: "#eef1ff"
                }
                // the shadow that makes it a crescent, in the colour of the sky behind it
                Rectangle {
                    width: moon.size; height: width; radius: width / 2
                    x: moon.size * 0.32; y: -moon.size * 0.12
                    color: Qt.tint(scene.sky[0], Qt.alpha(scene.sky[1], 0.15))
                }
            }

            // ---- clouds ----------------------------------------------------------
            Repeater {
                model: {
                    switch (scene.kind) {
                    case "partly": return 3
                    case "fog": return 2
                    case "clear": return 0
                    default: return 6
                    }
                }
                delegate: Item {
                    id: cloud
                    required property int index
                    readonly property real size: scene.height * (0.38 + scene.rnd(index, 5) * 0.32)
                                                 * (scene.kind === "partly" ? 0.85 : 1)
                    readonly property real speed: 0.006 + scene.rnd(index, 6) * 0.008     // screen widths per second
                    readonly property real start: scene.rnd(index, 7)
                    readonly property color tone: {
                        let c
                        if (scene.kind === "storm") c = scene.night ? "#30323e" : "#5a5e6e"
                        else if (scene.kind === "rain") c = scene.night ? "#3a4152" : "#8592a1"
                        else if (scene.kind === "cloudy" || scene.kind === "fog") c = scene.night ? "#454c5e" : "#b3bdc8"
                        else if (scene.snowy) c = scene.night ? "#4a5268" : "#c6d0db"
                        else c = scene.night ? "#4a5270" : "#ffffff"
                        if (scene.lowSun) c = Qt.tint(c, Qt.alpha("#ff9a6a", 0.25))
                        return c
                    }
                    width: size * 1.8; height: size
                    x: -width + (scene.width + width) * scene.fract(start + scene.t * speed * scene.width / (scene.width + width))
                    // the heavier the sky, the more the clouds fill it
                    y: (scene.kind === "partly" ? 0.05 + scene.rnd(index, 8) * 0.35
                                                : -0.25 + scene.rnd(index, 8) * 0.55) * scene.height
                    // see-through only in fog; drawn as one piece so the puffs don't show through each other
                    opacity: scene.kind === "fog" ? 0.35 : 1
                    layer.enabled: opacity < 1

                    Rectangle {   // flat bottom
                        x: cloud.width * 0.08; y: cloud.height * 0.5
                        width: cloud.width * 0.84; height: cloud.height * 0.42
                        radius: height / 2
                        color: cloud.tone
                    }
                    Rectangle {
                        x: cloud.width * 0.12; y: cloud.height * 0.32
                        width: cloud.height * 0.55; height: width; radius: width / 2
                        color: cloud.tone
                    }
                    Rectangle {
                        x: cloud.width * 0.32; y: cloud.height * 0.08
                        width: cloud.height * 0.8; height: width; radius: width / 2
                        color: cloud.tone
                    }
                    Rectangle {
                        x: cloud.width * 0.58; y: cloud.height * 0.26
                        width: cloud.height * 0.6; height: width; radius: width / 2
                        color: cloud.tone
                    }
                }
            }

            // ---- rain --------------------------------------------------------------
            Repeater {
                model: scene.wet ? (scene.kind === "storm" ? 70 : scene.light ? 22 : (scene.kind === "sleet" ? 26 : 48)) : 0
                delegate: Rectangle {
                    required property int index
                    readonly property real speed: 0.9 + scene.rnd(index, 9) * 0.5      // heights per second
                    readonly property real fall: scene.fract(scene.rnd(index, 10) + scene.t * speed)
                    width: 1.5
                    height: 7 + scene.rnd(index, 11) * 7
                    radius: 1
                    rotation: 12
                    color: Qt.alpha(scene.night ? "#9fb4d8" : "#e4eefc", 0.55)
                    y: -height + fall * (scene.height + height * 2)
                    x: scene.rnd(index, 12) * (scene.width + 20) - fall * scene.height * 0.2
                }
            }

            // ---- snow --------------------------------------------------------------
            Repeater {
                model: scene.snowy ? (scene.light ? 22 : 40) : 0
                delegate: Rectangle {
                    required property int index
                    readonly property real speed: 0.08 + scene.rnd(index, 13) * 0.1
                    readonly property real fall: scene.fract(scene.rnd(index, 14) + scene.t * speed)
                    readonly property real size: 2 + scene.rnd(index, 15) * 3
                    width: size; height: size; radius: size / 2
                    color: "white"
                    opacity: 0.6 + scene.rnd(index, 16) * 0.4
                    y: -size + fall * (scene.height + size * 2)
                    x: scene.rnd(index, 17) * scene.width + Math.sin(scene.t * (0.8 + scene.rnd(index, 18)) + index) * 6
                }
            }

            // ---- fog: soft bands drifting to and fro ---------------------------------
            Repeater {
                model: scene.kind === "fog" ? 4 : 0
                delegate: Item {
                    id: band
                    required property int index
                    width: scene.width * 1.6
                    height: scene.height * 0.3
                    y: scene.height * (0.12 + index * 0.2)
                    x: -scene.width * 0.3 + Math.sin(scene.t * (0.08 + index * 0.03) + index * 2) * scene.width * 0.15
                    // stacked thinner and thinner, so the band fades out at the top and bottom too
                    Repeater {
                        model: 4
                        delegate: Rectangle {
                            required property int index
                            width: band.width
                            height: band.height * (1 - index * 0.24)
                            y: (band.height - height) / 2
                            radius: height / 2
                            opacity: 0.16
                            gradient: Gradient {
                                orientation: Gradient.Horizontal
                                GradientStop { position: 0; color: "transparent" }
                                GradientStop { position: 0.5; color: scene.night ? "#8a909c" : "#f2f4f6" }
                                GradientStop { position: 1; color: "transparent" }
                            }
                        }
                    }
                }
            }

            // ---- lightning -------------------------------------------------------------
            Rectangle {
                id: flash
                anchors.fill: parent
                color: "#f4f2ff"
                opacity: 0
                SequentialAnimation {
                    id: strike
                    NumberAnimation { target: flash; property: "opacity"; to: 0.75; duration: 40 }
                    NumberAnimation { target: flash; property: "opacity"; to: 0.1; duration: 90 }
                    NumberAnimation { target: flash; property: "opacity"; to: 0.55; duration: 40 }
                    NumberAnimation { target: flash; property: "opacity"; to: 0; duration: 380; easing.type: Easing.OutQuad }
                }
                Timer {
                    running: scene.kind === "storm" && scene.running && scene.visible && Kirigami.Units.longDuration > 0
                    repeat: true
                    interval: 5000
                    onTriggered: {
                        interval = 3500 + Math.random() * 7000
                        strike.restart()
                    }
                }
            }
        }

        // a darker band where the text sits, so it reads on any sky or photo
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Qt.alpha("black", scene.drawn ? 0.28 : 0.45) }
                GradientStop { position: 0.7; color: Qt.alpha("black", scene.drawn ? 0.06 : 0.2) }
                GradientStop { position: 1; color: Qt.alpha("black", scene.drawn ? 0 : 0.12) }
            }
        }
    }

    KirigamiPrimitives.ShadowedTexture {
        anchors.fill: parent
        source: canvas
        radius: scene.radius
        color: "transparent"
    }
}
