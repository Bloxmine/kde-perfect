import QtQuick
import QtQuick.Layouts

import org.kde.plasma.components as PlasmaComponents
import org.kde.notificationmanager as NotificationManager
import org.kde.kirigami as Kirigami

// A bell with the number of notifications that came in since you last looked. Click it for
// the latest few, Do Not Disturb and Clear All.
PlasmaComponents.ToolButton {
    id: bell
    required property var menu
    property bool vertical: true          // in the rail (popup to the side) or a row (popup above)
    property real size: Kirigami.Units.iconSizes.medium + Kirigami.Units.largeSpacing

    Layout.alignment: Qt.AlignCenter
    Layout.preferredWidth: size
    Layout.preferredHeight: size
    display: PlasmaComponents.AbstractButton.IconOnly
    icon.source: menu.sym(menu.toggles.dndOn ? "notifications-disabled-symbolic" : "notifications-symbolic")
    icon.color: Kirigami.Theme.textColor
    icon.width: Kirigami.Units.iconSizes.smallMedium
    icon.height: Kirigami.Units.iconSizes.smallMedium
    text: unread > 0 ? i18np("%1 new notification", "%1 new notifications", unread) : i18n("Notifications")
    PlasmaComponents.ToolTip.text: text
    PlasmaComponents.ToolTip.visible: hovered && !popup.visible
    PlasmaComponents.ToolTip.delay: Kirigami.Units.toolTipDelay

    readonly property int unread: history.unreadNotificationsCount

    NotificationManager.Notifications {
        id: history
        showExpired: true
        showDismissed: true
        showJobs: false
        sortMode: NotificationManager.Notifications.SortByDate
        groupMode: NotificationManager.Notifications.GroupDisabled
        limit: 30
        // what counts as new: since the bell was last opened
        lastRead: new Date(Number(bell.menu.cfg.notificationsSeen) || 0)
    }

    onClicked: {
        if (popup.visible) { popup.close(); return }
        popup.open()
        menu.cfg.notificationsSeen = String(Date.now())
    }

    // the number, on the bell
    Rectangle {
        visible: bell.unread > 0
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: Kirigami.Units.smallSpacing / 2
        width: Math.max(height, count.implicitWidth + Kirigami.Units.smallSpacing * 2)
        height: count.implicitHeight
        radius: height / 2
        color: Kirigami.Theme.highlightColor
        PlasmaComponents.Label {
            id: count
            anchors.centerIn: parent
            text: bell.unread > 99 ? "99+" : bell.unread
            font.pixelSize: Kirigami.Units.gridUnit * 0.6
            font.weight: Font.Bold
            color: Kirigami.Theme.highlightedTextColor
        }
    }

    function ago(date) {
        const min = Math.round((Date.now() - date) / 60000)
        if (min < 1) return i18n("Just now")
        if (min < 60) return i18np("%1 min ago", "%1 min ago", min)
        const h = Math.round(min / 60)
        if (h < 24) return i18np("%1 h ago", "%1 h ago", h)
        return Qt.formatDate(date, "d MMM")
    }

    PlasmaComponents.Popup {
        id: popup
        x: bell.vertical ? bell.width : bell.width - width
        y: bell.vertical ? Math.min(0, -(height - bell.height)) : -height - Kirigami.Units.smallSpacing
        width: Kirigami.Units.gridUnit * 20
        padding: Kirigami.Units.largeSpacing

        contentItem: ColumnLayout {
            spacing: Kirigami.Units.smallSpacing

            RowLayout {
                Layout.fillWidth: true
                Kirigami.Heading {
                    Layout.fillWidth: true
                    level: 4
                    text: i18n("Notifications")
                }
                PlasmaComponents.ToolButton {
                    icon.name: bell.menu.toggles.dndOn ? "notifications-disabled" : "notifications"
                    text: i18n("Do Not Disturb")
                    checkable: true
                    checked: bell.menu.toggles.dndOn
                    onClicked: bell.menu.toggles.toggleDnd()
                    display: PlasmaComponents.AbstractButton.IconOnly
                    PlasmaComponents.ToolTip.text: text
                    PlasmaComponents.ToolTip.visible: hovered
                }
                PlasmaComponents.ToolButton {
                    icon.name: "edit-clear-history"
                    text: i18n("Clear All")
                    enabled: list.count > 0
                    onClicked: history.clear(NotificationManager.Notifications.ClearExpired)
                    display: PlasmaComponents.AbstractButton.IconOnly
                    PlasmaComponents.ToolTip.text: text
                    PlasmaComponents.ToolTip.visible: hovered
                }
            }

            PlasmaComponents.Label {
                visible: list.count === 0
                Layout.fillWidth: true
                Layout.topMargin: Kirigami.Units.largeSpacing
                Layout.bottomMargin: Kirigami.Units.largeSpacing
                horizontalAlignment: Text.AlignHCenter
                text: i18n("No notifications")
                opacity: 0.6
            }

            ListView {
                id: list
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(contentHeight, Kirigami.Units.gridUnit * 18)
                clip: true
                model: history
                spacing: Kirigami.Units.smallSpacing
                boundsBehavior: Flickable.StopAtBounds
                delegate: PlasmaComponents.ItemDelegate {
                    id: note
                    required property int index
                    required property var model
                    width: ListView.view.width
                    onClicked: {
                        if (model.hasDefaultAction) {
                            history.invokeDefaultAction(history.index(index, 0), NotificationManager.Notifications.Close)
                            bell.menu.close()
                        }
                    }
                    contentItem: RowLayout {
                        spacing: Kirigami.Units.smallSpacing
                        Kirigami.Icon {
                            Layout.alignment: Qt.AlignTop
                            Layout.preferredWidth: Kirigami.Units.iconSizes.medium
                            Layout.preferredHeight: Kirigami.Units.iconSizes.medium
                            source: note.model.image || note.model.iconName || note.model.applicationIconName || "preferences-desktop-notification"
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            RowLayout {
                                Layout.fillWidth: true
                                PlasmaComponents.Label {
                                    Layout.fillWidth: true
                                    text: note.model.applicationName || ""
                                    elide: Text.ElideRight
                                    font: Kirigami.Theme.smallFont
                                    opacity: 0.7
                                }
                                PlasmaComponents.Label {
                                    text: bell.ago(note.model.updated || note.model.created)
                                    font: Kirigami.Theme.smallFont
                                    opacity: 0.7
                                }
                            }
                            PlasmaComponents.Label {
                                Layout.fillWidth: true
                                text: note.model.summary || ""
                                textFormat: Text.PlainText
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                            }
                            PlasmaComponents.Label {
                                Layout.fillWidth: true
                                visible: text !== ""
                                // the body may carry simple markup; keep it to two plain lines
                                text: String(note.model.body || "").replace(/<[^>]*>/g, "").replace(/\s+/g, " ").trim()
                                textFormat: Text.PlainText
                                wrapMode: Text.Wrap
                                maximumLineCount: 2
                                elide: Text.ElideRight
                                opacity: 0.85
                            }
                        }
                    }
                }
            }
        }
    }
}
