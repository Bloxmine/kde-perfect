import QtQuick

import org.kde.notificationmanager as NotificationManager

// How many unread notifications each app has, by its desktop file's name
// ("org.kde.dolphin": 2): the number on its tile, as start screens of old showed mail.
// Unread: newer than when you last looked at Plasma's notifications, and not dismissed.
Item {
    id: badges
    property var counts: ({})

    NotificationManager.Notifications {
        id: notifications
        showExpired: true
        showDismissed: false
        showJobs: false
        groupMode: NotificationManager.Notifications.GroupDisabled
        expandUnread: false
    }
    Instantiator {
        id: inst
        model: notifications
        delegate: QtObject {
            required property var model
            readonly property string app: model.desktopEntry || ""
            readonly property bool unread: !model.read && (notifications.lastRead.getTime ? (model.updated || model.created) > notifications.lastRead : true)
        }
        onObjectAdded: recount.restart()
        onObjectRemoved: recount.restart()
    }
    Connections {
        target: notifications
        function onLastReadChanged() { recount.restart() }
        function onDataChanged() { recount.restart() }
    }
    Timer {
        id: recount
        interval: 200
        onTriggered: {
            const c = {}
            for (let i = 0; i < inst.count; i++) {
                const o = inst.objectAt(i)
                if (o && o.app && o.unread) c[o.app] = (c[o.app] || 0) + 1
            }
            badges.counts = c
        }
    }
}
