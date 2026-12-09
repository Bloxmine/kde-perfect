import QtQuick
import org.kde.plasma.components as PlasmaComponents

// Right-click menu for anything from a Kicker model (app, pinned app, search result,
// recent file): pin/unpin plus the item's own actions (new window, edit, uninstall…).
PlasmaComponents.Menu {
    id: ctx
    required property var menu
    property var model: null
    property int row: -1
    property string favoriteId: ""
    property var actions: []

    readonly property var favorites: menu.favoritesModel
    readonly property bool canPin: favoriteId !== "" && favoriteId.indexOf(".desktop") > 0
    property bool pinned: false

    function openFor(model, row, favoriteId, actionList) {
        ctx.model = model
        ctx.row = row
        ctx.favoriteId = favoriteId || ""
        ctx.pinned = ctx.canPin && favorites.isFavorite(ctx.favoriteId)
        ctx.actions = (actionList || []).filter(a => a && (a.type === "separator" || a.text))
        popup()
    }

    PlasmaComponents.MenuItem {
        visible: ctx.canPin
        height: visible ? implicitHeight : 0
        text: ctx.pinned ? i18n("Unpin from Menu") : i18n("Pin to Menu")
        icon.name: ctx.pinned ? "window-unpin" : "window-pin"
        onTriggered: ctx.pinned ? ctx.favorites.removeFavorite(ctx.favoriteId) : ctx.favorites.addFavorite(ctx.favoriteId)
    }
    PlasmaComponents.MenuSeparator { visible: ctx.canPin && ctx.actions.length > 0 }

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
        onObjectAdded: (i, o) => ctx.insertItem(2 + i, o)
        onObjectRemoved: (i, o) => ctx.removeItem(o)
    }
}
