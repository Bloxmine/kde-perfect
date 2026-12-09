import QtQuick
import org.kde.plasma.components as PlasmaComponents

// Right-click menu for anything from a Kicker model (app, pinned app, search result,
// recent file): pin/unpin plus the item's own actions (new window, edit, uninstall…).
// Callers can add their own items at the top (`extras`: [{text, icon, run}]).
PlasmaComponents.Menu {
    id: ctx
    required property var menu
    property var model: null
    property int row: -1
    property string favoriteId: ""
    property var actions: []
    property var extras: []

    readonly property var favorites: menu.favoritesModel
    readonly property bool canPin: favoriteId !== "" && favoriteId.indexOf(".desktop") > 0
    property bool pinned: false

    function openFor(model, row, favoriteId, actionList, extras) {
        ctx.model = model
        ctx.row = row
        ctx.favoriteId = favoriteId || ""
        ctx.pinned = ctx.canPin && favorites.isFavorite(ctx.favoriteId)
        ctx.extras = extras || []
        ctx.actions = (actionList || []).filter(a => a && (a.type === "separator" || a.text))
        popup()
    }

    // [extras] [separator] [pin] [separator] [actions]
    Instantiator {
        model: ctx.extras
        delegate: PlasmaComponents.MenuItem {
            required property var modelData
            text: modelData.text
            icon.name: modelData.icon || ""
            onTriggered: modelData.run()
        }
        onObjectAdded: (i, o) => ctx.insertItem(i, o)
        onObjectRemoved: (i, o) => ctx.removeItem(o)
    }
    PlasmaComponents.MenuSeparator {
        id: extrasSeparator
        visible: ctx.extras.length > 0
        height: visible ? implicitHeight : 0
    }
    PlasmaComponents.MenuItem {
        id: pinItem
        visible: ctx.canPin
        height: visible ? implicitHeight : 0
        text: ctx.pinned ? i18n("Unpin from Menu") : i18n("Pin to Menu")
        icon.name: ctx.pinned ? "window-unpin" : "window-pin"
        onTriggered: ctx.pinned ? ctx.favorites.removeFavorite(ctx.favoriteId) : ctx.favorites.addFavorite(ctx.favoriteId)
    }
    PlasmaComponents.MenuSeparator {
        visible: ctx.canPin && ctx.actions.length > 0
        height: visible ? implicitHeight : 0
    }

    Instantiator {
        model: ctx.actions
        delegate: PlasmaComponents.MenuItem {
            required property var modelData
            readonly property bool separator: modelData.type === "separator"
            enabled: !separator && !modelData.disabled && modelData.type !== "title"
            text: separator ? "" : modelData.text
            icon.name: typeof modelData.icon === "string" ? modelData.icon : ""
            height: separator ? Math.round(implicitHeight / 3) : implicitHeight
            onTriggered: ctx.menu.trigger(ctx.model, ctx.row, modelData.actionId, modelData.actionArgument)
        }
        // after the extras, their separator, the pin item and its separator
        onObjectAdded: (i, o) => ctx.insertItem(ctx.extras.length + 3 + i, o)
        onObjectRemoved: (i, o) => ctx.removeItem(o)
    }
}
