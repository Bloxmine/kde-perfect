import QtQuick
import org.kde.plasma.configuration

ConfigModel {
    ConfigCategory { name: i18n("General"); icon: "configure";          source: "config/ConfigStart.qml" }
    // Perfect Menu's page for its widgets: the live tiles are the same
    ConfigCategory { name: i18n("Tiles");   icon: "view-grid-symbolic"; source: "config/ConfigWidgets.qml" }
}
