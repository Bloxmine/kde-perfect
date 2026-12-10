import QtQuick
import QtQuick.Layouts

import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami

// A slideshow: pictures from a folder, or your Steam screenshots when none is chosen.
// Pictures cross-fade while the menu is open; click to open the one shown.
Item {
    id: tile
    property var menu
    property int cols: 2
    property int rows: 2

    property var photos: []
    property int current: -1
    property bool frontA: true          // which of the two images is on top
    readonly property bool live: !menu || menu.menuOpen || !menu.inPanel
    readonly property string folder: menu ? menu.cfg.photoFolder : ""
    onFolderChanged: load()
    Component.onCompleted: load()
    onLiveChanged: if (live && photos.length === 0) load()

    function load() {
        if (!menu) return
        menu.run(["photos", folder], out => {
            if (!tile || !tile.menu) return          // gone meanwhile (its group was changed)
            photos = out.split("\n").filter(l => l)
            // start somewhere different each time
            current = -1
            if (photos.length) show(Math.floor(Math.random() * Math.min(photos.length, 30)))
        })
    }
    function fileUrl(p) { return "file://" + p.split("/").map(encodeURIComponent).join("/") }
    function show(i) {
        if (!photos.length) return
        current = (i + photos.length) % photos.length
        const url = fileUrl(photos[current])
        if (frontA) imgB.source = url; else imgA.source = url
        frontA = !frontA
    }
    function activate() { if (current >= 0) menu.openTarget(photos[current]) }

    Timer {
        interval: Math.max(3, tile.menu ? tile.menu.cfg.photoInterval : 12) * 1000
        repeat: true
        running: tile.live && tile.photos.length > 1
        onTriggered: tile.show(tile.current + 1)
    }

    Image {
        id: imgA
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        sourceSize.width: tile.width * 1.5
        asynchronous: true
        opacity: tile.frontA && status === Image.Ready ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Kirigami.Units.veryLongDuration * 2 } }
    }
    Image {
        id: imgB
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        sourceSize.width: tile.width * 1.5
        asynchronous: true
        opacity: !tile.frontA && status === Image.Ready ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Kirigami.Units.veryLongDuration * 2 } }
    }

    PlasmaComponents.Label {
        anchors.fill: parent
        anchors.margins: Kirigami.Units.smallSpacing * 2
        visible: tile.photos.length === 0
        text: i18n("No pictures found. Choose a folder in Configure Widgets.")
        wrapMode: Text.Wrap
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        opacity: 0.6
    }

    // previous / next on hover
    HoverHandler { id: hover }
    Repeater {
        model: tile.photos.length > 1 && tile.cols > 1 ? [-1, 1] : []
        delegate: PlasmaComponents.ToolButton {
            required property int modelData
            anchors.verticalCenter: parent.verticalCenter
            x: modelData < 0 ? Kirigami.Units.smallSpacing : tile.width - width - Kirigami.Units.smallSpacing
            opacity: hover.hovered ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration } }
            icon.name: modelData < 0 ? "go-previous" : "go-next"
            icon.color: "white"
            text: modelData < 0 ? i18n("Previous picture") : i18n("Next picture")
            display: PlasmaComponents.AbstractButton.IconOnly
            background: Rectangle { radius: height / 2; color: Qt.rgba(0, 0, 0, 0.45) }
            onClicked: tile.show(tile.current + modelData)
        }
    }
    TapHandler { onTapped: tile.activate() }
}
