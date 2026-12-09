import org.kde.plasma.private.shell as Shell

// Plasma's widget explorer (a private API, hence its own file, loaded by main.qml while the
// picker is open): the list of every widget installed. Deliberately without a containment:
// tied to one inside a panel it recurses until Plasma crashes.
Shell.WidgetExplorer {}
