import QtQuick
import org.kde.plasma.configuration

ConfigModel {
    ConfigCategory { name: i18n("General");    icon: "configure";                 source: "config/ConfigGeneral.qml" }
    ConfigCategory { name: i18n("Widgets");    icon: "view-grid-symbolic";        source: "config/ConfigWidgets.qml" }
    ConfigCategory { name: i18n("Search");     icon: "search";                    source: "config/ConfigSearch.qml" }
    ConfigCategory { name: i18n("Appearance"); icon: "preferences-desktop-theme"; source: "config/ConfigAppearance.qml" }
}
