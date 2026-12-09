import QtQuick
import QtQuick.Layouts

import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami

// Headlines from RSS or Atom feeds you add in Configure Widgets, newest first.
// Feeds are fetched when the menu opens, at most every 20 minutes. One headline per half row.
Item {
    id: tile
    property var menu
    property int cols: 2
    property int rows: 2

    readonly property var feeds: menu ? Array.from(menu.cfg.newsFeeds || []).filter(f => /^https?:\/\//.test(f)) : []
    readonly property bool live: !menu || menu.expanded || !menu.inPanel
    property var items: []            // [{title, link, date (ms), source, image}]
    property var byFeed: ({})         // feed URL → its items
    property real fetchedAt: 0
    property int pending: 0
    property bool failed: false

    onFeedsChanged: { byFeed = {}; items = []; fetchedAt = 0; refresh() }
    onLiveChanged: if (live && Date.now() - fetchedAt > 20 * 60000) refresh()
    Component.onCompleted: refresh()

    function refresh() {
        if (!feeds.length || pending > 0) return
        fetchedAt = Date.now()
        failed = false
        pending = feeds.length
        for (const url of feeds) fetch(url)
    }
    function fetch(url) {
        const xhr = new XMLHttpRequest()
        xhr.onreadystatechange = () => {
            if (xhr.readyState !== XMLHttpRequest.DONE) return
            const map = Object.assign({}, byFeed)
            if (xhr.status === 200) map[url] = parse(xhr.responseText, url)
            else if (!map[url]) failed = true
            byFeed = map
            pending = Math.max(0, pending - 1)
            merge()
        }
        xhr.open("GET", url)
        xhr.send()
    }
    function merge() {
        let all = []
        for (const url of feeds) all = all.concat(byFeed[url] || [])
        all.sort((a, b) => b.date - a.date)
        items = all.slice(0, 40)
    }

    // ---- a small RSS / Atom reader ----
    function decode(s) {
        s = String(s || "").replace(/<!\[CDATA\[([\s\S]*?)\]\]>/g, "$1")
        s = s.replace(/<[^>]+>/g, "")                     // markup inside titles
        const named = { amp: "&", lt: "<", gt: ">", quot: "\"", apos: "'", nbsp: " ", hellip: "…", mdash: "—", ndash: "–",
                        lsquo: "‘", rsquo: "’", ldquo: "“", rdquo: "”" }
        s = s.replace(/&(#x?[0-9a-fA-F]+|[a-z]+);/g, (m, e) => {
            if (e[0] === "#") {
                const n = e[1] === "x" || e[1] === "X" ? parseInt(e.slice(2), 16) : parseInt(e.slice(1), 10)
                return isNaN(n) ? m : String.fromCodePoint(n)
            }
            return named[e] !== undefined ? named[e] : m
        })
        return s.replace(/\s+/g, " ").trim()
    }
    function tag(block, name) {
        const m = block.match(new RegExp("<" + name + "(?:\\s[^>]*)?>([\\s\\S]*?)</" + name + ">", "i"))
        return m ? m[1] : ""
    }
    function attr(block, tagName, attrName, extra) {
        const re = new RegExp("<" + tagName + "\\b([^>]*)>", "gi")
        let m
        while ((m = re.exec(block))) {
            if (extra && !extra.test(m[1])) continue
            const a = m[1].match(new RegExp("\\b" + attrName + "\\s*=\\s*[\"']([^\"']*)[\"']", "i"))
            if (a) return a[1].replace(/&amp;/g, "&")
        }
        return ""
    }
    function parse(xml, url) {
        const head = xml.split(/<(?:item|entry)[\s>]/i)[0]
        const source = decode(tag(head, "title")) || url.replace(/^https?:\/\/(www\.)?/, "").split("/")[0]
        const out = []
        const re = /<(item|entry)[\s>]([\s\S]*?)<\/\1>/gi
        let m
        while ((m = re.exec(xml)) && out.length < 30) {
            const b = m[2]
            const link = decode(tag(b, "link")) || attr(b, "link", "href", /rel\s*=\s*["']alternate["']|^(?![\s\S]*rel=)/) || attr(b, "link", "href")
            const when = Date.parse(decode(tag(b, "pubDate") || tag(b, "published") || tag(b, "updated") || tag(b, "dc:date")))
            const image = attr(b, "media:thumbnail", "url") || attr(b, "media:content", "url", /image|\.(jpe?g|png|webp)/i)
                          || attr(b, "enclosure", "url", /image/i)
            const title = decode(tag(b, "title"))
            if (title) out.push({ title: title, link: link, date: isNaN(when) ? 0 : when, source: source, image: image })
        }
        return out
    }

    function ago(ms) {
        if (!ms) return ""
        const min = Math.round((Date.now() - ms) / 60000)
        if (min < 60) return i18np("%1 minute ago", "%1 minutes ago", Math.max(1, min))
        const h = Math.round(min / 60)
        if (h < 24) return i18np("%1 hour ago", "%1 hours ago", h)
        return Qt.formatDate(new Date(ms), "d MMM")
    }
    function activate() { if (items.length && items[0].link) menu.openUrl(items[0].link) }

    PlasmaComponents.Label {
        anchors.fill: parent
        anchors.margins: Kirigami.Units.smallSpacing * 2
        visible: tile.items.length === 0
        text: tile.feeds.length === 0 ? i18n("Add news feeds in Configure Widgets")
              : tile.pending > 0 ? i18n("Loading…")
              : tile.failed ? i18n("Couldn't load the news") : i18n("No headlines")
        wrapMode: Text.Wrap
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        opacity: 0.6
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Kirigami.Units.smallSpacing
        spacing: 0

        Repeater {
            model: tile.items.slice(0, tile.rows)
            delegate: PlasmaComponents.ItemDelegate {
                id: story
                required property var modelData
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredHeight: 1
                activeFocusOnTab: false
                onClicked: if (modelData.link) tile.menu.openUrl(modelData.link)
                PlasmaComponents.ToolTip.text: modelData.title
                PlasmaComponents.ToolTip.visible: hovered
                PlasmaComponents.ToolTip.delay: Kirigami.Units.toolTipDelay

                contentItem: RowLayout {
                    spacing: Kirigami.Units.smallSpacing
                    Image {
                        visible: tile.cols >= 4 && story.modelData.image !== "" && status !== Image.Error
                        Layout.fillHeight: true
                        Layout.preferredWidth: height * 1.5
                        source: tile.cols >= 4 ? story.modelData.image : ""
                        sourceSize.height: Kirigami.Units.gridUnit * 3
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        PlasmaComponents.Label {
                            Layout.fillWidth: true
                            text: story.modelData.title
                            textFormat: Text.PlainText
                            wrapMode: Text.Wrap
                            maximumLineCount: tile.cols >= 4 ? 1 : 2
                            elide: Text.ElideRight
                            font.weight: Font.DemiBold
                        }
                        PlasmaComponents.Label {
                            Layout.fillWidth: true
                            text: [story.modelData.source, tile.ago(story.modelData.date)].filter(x => x).join(" · ")
                            elide: Text.ElideRight
                            font: Kirigami.Theme.smallFont
                            opacity: 0.7
                        }
                    }
                }
            }
        }
        Item { Layout.fillHeight: true; visible: tile.items.length > 0 && tile.items.length < tile.rows }
    }
}
