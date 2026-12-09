import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2

import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

// Which of Plasma's search plugins (KRunner) the menu asks. None ticked = Plasma's defaults.
KCM.SimpleKCM {
    id: page
    property var cfg_searchRunners: []
    property alias cfg_searchAnswers: answersBox.checked
    property alias cfg_searchActions: actionsBox.checked
    property alias cfg_searchFuzzy: fuzzyBox.checked
    property alias cfg_searchGames: gamesBox.checked
    property alias cfg_rememberSearches: rememberBox.checked
    property var cfg_searchHistory: []

    readonly property var known: [
        ["krunner_services",         i18n("Applications")],
        ["krunner_systemsettings",   i18n("System Settings")],
        ["calculator",               i18n("Calculator")],
        ["unitconverter",            i18n("Unit converter")],
        ["krunner_recentdocuments",  i18n("Recent files")],
        ["krunner_placesrunner",     i18n("Places")],
        ["locations",                i18n("Locations (paths and URLs)")],
        ["baloosearch",              i18n("File search (Baloo)")],
        ["windows",                  i18n("Open windows")],
        ["browsertabs",              i18n("Browser tabs")],
        ["browserhistory",           i18n("Browser history")],
        ["krunner_bookmarksrunner",  i18n("Browser bookmarks")],
        ["krunner_webshortcuts",     i18n("Web search keywords")],
        ["krunner_shell",            i18n("Command line")],
        ["krunner_sessions",         i18n("Sessions")],
        ["krunner_powerdevil",       i18n("Power (sleep, brightness…)")],
        ["krunner_kwin",             i18n("KWin")],
        ["krunner_plasma-desktop",   i18n("Plasma desktop console")],
        ["krunner_kill",             i18n("Terminate apps")],
        ["krunner_konsoleprofiles",  i18n("Konsole profiles")],
        ["krunner_katesessions",     i18n("Kate sessions")],
        ["krunner_charrunner",       i18n("Special characters")],
        ["krunner_colors",           i18n("Colors")],
        ["krunner_dictionary",       i18n("Dictionary")],
        ["krunner_spellcheck",       i18n("Spell checker")],
        ["krunner_keys",             i18n("Keyboard shortcuts")],
        ["krunner_appstream",        i18n("Software Center")],
        ["org.kde.datetime",         i18n("Date and time")],
        ["krunnerkweather",          i18n("Weather")],
        ["helprunner",               i18n("Help")],
        ["krunner_pimcontacts",      i18n("Contacts")]
    ]
    readonly property var defaults: ["krunner_services", "krunner_systemsettings", "calculator", "unitconverter",
        "krunner_recentdocuments", "krunner_placesrunner", "locations", "baloosearch", "krunner_bookmarksrunner",
        "krunner_webshortcuts", "krunner_shell", "krunner_sessions", "krunner_powerdevil"]
    readonly property bool usingDefault: Array.from(cfg_searchRunners || []).length === 0
    function isOn(id) { return Array.from(usingDefault ? defaults : cfg_searchRunners).indexOf(id) >= 0 }
    function setOn(id, on) {
        let list = Array.from(usingDefault ? defaults : cfg_searchRunners).filter(x => x !== id)
        if (on) list.push(id)
        cfg_searchRunners = list
    }

    Kirigami.FormLayout {
        QQC2.Label {
            Layout.maximumWidth: Kirigami.Units.gridUnit * 26
            wrapMode: Text.Wrap
            text: i18n("Search uses Plasma's search plugins. Pick the ones the menu should use; their own settings are in System Settings → Search → Plasma Search.")
        }
        QQC2.CheckBox {
            id: answersBox
            Kirigami.FormData.label: i18n("Above the results:")
            text: i18n("Calculator and unit answers (Enter copies them)")
        }
        QQC2.CheckBox {
            id: actionsBox
            text: i18n("Actions and toggles (\"lock\", \"restart\", \"wifi\")")
        }
        QQC2.CheckBox {
            id: gamesBox
            text: i18n("Games")
        }
        QQC2.CheckBox {
            id: fuzzyBox
            text: i18n("Apps you may have misspelt (\"dolpin\" → Dolphin)")
        }
        RowLayout {
            Kirigami.FormData.label: i18n("History:")
            QQC2.CheckBox {
                id: rememberBox
                text: i18n("Remember recent searches")
            }
            QQC2.Button {
                text: i18n("Forget")
                icon.name: "edit-clear-history"
                enabled: Array.from(page.cfg_searchHistory || []).length > 0
                onClicked: page.cfg_searchHistory = []
            }
        }
        Kirigami.Separator { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Search plugins") }
        QQC2.Button {
            text: i18n("Use Recommended Set")
            icon.name: "edit-undo"
            enabled: !page.usingDefault
            onClicked: page.cfg_searchRunners = []
        }
        Item { Kirigami.FormData.isSection: true }
        Repeater {
            model: page.known
            delegate: QQC2.CheckBox {
                required property var modelData
                text: modelData[1]
                checked: page.isOn(modelData[0])
                onToggled: page.setOn(modelData[0], checked)
            }
        }
    }
}
