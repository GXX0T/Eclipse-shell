// layers/pages/system/Page.qml

import QtQuick
import QtQuick.Layouts
import Quickshell
import "./"
import "../../.."
import "../../../config"
import "../../../components"
import "../../../M3"
import "../../../services"
Column {
    id: pageRoot
    property var settingsRoot: null
    width: parent ? parent.width : 540
    spacing: Properties.sys.grid.xl

    property string subPage: "main"

    readonly property bool circleToSearch: Config.system?.circleToSearchEnabled ?? true

    readonly property string currentUserName: {
        if (pageRoot.settingsRoot && pageRoot.settingsRoot.userDisplayName) {
            return pageRoot.settingsRoot.userDisplayName;
        }
        return Quickshell.env("USER") || "User";
    }

    function applyRoute(targetSubPage, payload) {
        const valid = [
            "software_updates",
            "system_update",
            "system_update_installing",
            "eclipse_update",
            "language",
            "add_language",
            "navigation_mode",
            "keyboard",
            "keybinds",
            "circle_to_search",
            "date_time",
            "time_format",
            "bug_report",
            "developer_options"
        ];
        const next = valid.indexOf(targetSubPage) !== -1 ? targetSubPage : "main";
        subPage = next;
        subNav.resetImmediate(next);
    }

    onVisibleChanged: {
        if (!visible && !UpdateService.updating) {
            subPage = "main";
            subNav.resetImmediate("main");
        }
    }

    FontLoader {
        id: googleSansFlex
        source: "../../../fonts/GoogleSansFlex.ttf"
    }

    M3SubPageContainer {
        id: subNav
        width: parent.width
        currentPage: pageRoot.subPage
        hideBackButton: false
        headerTitle: {
            switch (pageRoot.subPage) {
                case "software_updates": return "Software updates";
                case "system_update": return "";
                case "system_update_installing": return "";
                case "eclipse_update": return "";
                case "language": return "Language & region";
                case "add_language": return "Add a language";
                case "navigation_mode": return "Navigation mode";
                case "keyboard": return "Keyboard";
                case "keybinds": return "Keyboard shortcuts";
                case "circle_to_search": return "Circle to Search";
                case "date_time": return "Date & time";
                case "time_format": return "12-hour / 24-hour format";
                case "bug_report": return "Report a bug";
                case "developer_options": return "Developer options";
                default: return "";
            }
        }
        onBackRequested: {
            if (pageRoot.subPage === "time_format") {
                pageRoot.subPage = "date_time";
            } else if (pageRoot.subPage === "add_language") {
                pageRoot.subPage = "language";
            } else if (pageRoot.subPage === "system_update" || pageRoot.subPage === "eclipse_update") {
                pageRoot.subPage = "software_updates";
            } else if (pageRoot.subPage === "system_update_installing") {
                if (UpdateService.restartRequired) {
                    UpdateService.state = "idle";
                }
                pageRoot.subPage = "system_update";
            } else {
                pageRoot.subPage = "main";
            }
        }

        // Main System Overview

        Column {
            visible: pageRoot.subPage === "main"
            width: subNav.width
            spacing: Properties.sys.grid.xl

            // Update device

            Column {
                width: parent.width
                spacing: Properties.unionPadding

                Text {
                    text: "Update device"
                    color: Colors.primary
                    font.family: googleSansFlex.name
                    font.pixelSize: Properties.fontLabelSmall
                    font.weight: Font.DemiBold
                    leftPadding: Properties.sys.grid.xs
                }

                M3SegmentedItem {
                    width: parent.width
                    rowIndex: 0
                    count: 1
                    title: "Software updates"
                    subtitle: UpdateService.statusHeadline
                    iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("system_update_24dp.svg"))
                    plainIcon: true
                    onClicked: pageRoot.subPage = "software_updates"
                }
            }

            // Languages & input

            Column {
                width: parent.width
                spacing: Properties.unionPadding

                Text {
                    text: "Languages & input"
                    color: Colors.primary
                    font.family: googleSansFlex.name
                    font.pixelSize: Properties.fontLabelSmall
                    font.weight: Font.DemiBold
                    leftPadding: Properties.sys.grid.xs
                }

                M3SegmentedItem {
                    width: parent.width
                    rowIndex: 0
                    count: 1
                    title: "Language & region"
                    subtitle: "System languages, app languages, regional preferences"
                    iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("translate_24dp.svg"))
                    plainIcon: true
                    onClicked: pageRoot.subPage = "language"
                }
            }

            // Interaction

            Column {
                width: parent.width
                spacing: Properties.unionPadding

                Text {
                    text: "Interaction"
                    color: Colors.primary
                    font.family: googleSansFlex.name
                    font.pixelSize: Properties.fontLabelSmall
                    font.weight: Font.DemiBold
                    leftPadding: Properties.sys.grid.xs
                }

                Column {
                    width: parent.width
                    spacing: Properties.popupListSpacing

                    M3SegmentedItem {
                        width: parent.width
                        rowIndex: 0
                        count: DevOptionsService.showNavigationMode ? 4 : 3
                        visible: DevOptionsService.showNavigationMode
                        title: "Navigation mode"
                        subtitle: (DisplayService.navigationMode === "buttons")
                        ? "3-button navigation"
                        : "Gesture navigation"
                        iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("swipe_up_24dp.svg"))
                        plainIcon: true
                        blocked: true
                        onClicked: pageRoot.subPage = "navigation_mode"
                    }

                    M3SegmentedItem {
                        width: parent.width
                        rowIndex: DevOptionsService.showNavigationMode ? 1 : 0
                        count: DevOptionsService.showNavigationMode ? 4 : 3
                        title: "Keyboard"
                        subtitle: "On-screen keyboard"
                        iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("keyboard_24dp.svg"))
                        plainIcon: true
                        onClicked: pageRoot.subPage = "keyboard"
                    }

                    M3SegmentedItem {
                        width: parent.width
                        rowIndex: DevOptionsService.showNavigationMode ? 2 : 1
                        count: DevOptionsService.showNavigationMode ? 4 : 3
                        title: "Keyboard shortcuts"
                        subtitle: "Hyprland keybinds"
                        iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("keyboard_24dp.svg"))
                        plainIcon: true
                        onClicked: pageRoot.subPage = "keybinds"
                    }

                    M3SegmentedItem {
                        width: parent.width
                        rowIndex: DevOptionsService.showNavigationMode ? 3 : 2
                        count: DevOptionsService.showNavigationMode ? 4 : 3
                        title: "Circle to Search"
                        subtitle: pageRoot.circleToSearch
                        ? ("On • " + (Config.system?.ctsImageSearchEngine === "yandex" ? "Yandex" : "Google"))
                        : "Off"
                        iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("gesture_24dp.svg"))
                        plainIcon: true
                        showSwitch: true
                        checked: pageRoot.circleToSearch
                        onToggled: {
                            if (Config.system) {
                                Config.system.circleToSearchEnabled = !Config.system.circleToSearchEnabled;
                                Config.save();
                            }
                        }
                        onClicked: pageRoot.subPage = "circle_to_search"
                    }
                }
            }

            // System management

            Column {
                width: parent.width
                spacing: Properties.unionPadding

                Text {
                    text: "System management"
                    color: Colors.primary
                    font.family: googleSansFlex.name
                    font.pixelSize: Properties.fontLabelSmall
                    font.weight: Font.DemiBold
                    leftPadding: Properties.sys.grid.xs
                }

                Column {
                    width: parent.width
                    spacing: Properties.popupListSpacing

                    M3SegmentedItem {
                        width: parent.width
                        rowIndex: 0
                        count: 2
                        title: "Date & time"
                        subtitle: Config.system?.autoTimeZone ? "Automatic date & time" : String(TimeService.timeZone || "Europe/Moscow").replace(/\x1b\[[0-9;]*[A-Za-z]/g, "").trim()
                        iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("schedule_24dp.svg"))
                        plainIcon: true
                        onClicked: pageRoot.subPage = "date_time"
                    }

                    M3SegmentedItem {
                        width: parent.width
                        rowIndex: 1
                        count: 2
                        title: "Account"
                        subtitle: "Signed in as " + pageRoot.currentUserName
                        iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("person_24dp.svg"))
                        plainIcon: true
                        onClicked: {
                            if (pageRoot.settingsRoot && pageRoot.settingsRoot.navigateToSetting) {
                                pageRoot.settingsRoot.navigateToSetting("account", "main", null);
                            }
                        }
                    }
                }
            }
            // Feedback & support (always shown above Developer options)

            Column {
                width: parent.width
                spacing: Properties.unionPadding

                Text {
                    text: "Feedback & support"
                    color: Colors.primary
                    font.family: googleSansFlex.name
                    font.pixelSize: Properties.fontLabelSmall
                    font.weight: Font.DemiBold
                    leftPadding: Properties.sys.grid.xs
                }

                M3SegmentedItem {
                    width: parent.width
                    rowIndex: 0
                    count: 1
                    title: "Report a bug"
                    subtitle: "Send diagnostics & open an issue on GitHub"
                    iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("bug_report_24dp.svg"))
                    plainIcon: true
                    onClicked: pageRoot.subPage = "bug_report"
                }
            }

            // Advanced

            Column {
                width: parent.width
                spacing: Properties.unionPadding
                visible: DevOptionsService.devOptionsUnlocked

                Text {
                    text: "Advanced"
                    color: Colors.primary
                    font.family: googleSansFlex.name
                    font.pixelSize: Properties.fontLabelSmall
                    font.weight: Font.DemiBold
                    leftPadding: Properties.sys.grid.xs
                }

                M3SegmentedItem {
                    width: parent.width
                    rowIndex: 0
                    count: 1
                    title: "Developer options"
                    iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("code_24dp.svg"))
                    plainIcon: true
                    onClicked: pageRoot.subPage = "developer_options"
                }
            }
        }
        // Lazy-loaded Sub-pages (prevents upfront compilation & process overhead when opening System)

        Loader {
            id: subPageLoader
            visible: pageRoot.subPage !== "main"
            width: subNav.width
            active: pageRoot.subPage !== "main"
            sourceComponent: {
                switch (pageRoot.subPage) {
                    case "date_time": return dateTimeComp;
                    case "time_format": return timeFormatComp;
                    case "language": return languageComp;
                    case "add_language": return addLanguageComp;
                    case "software_updates": return softwareUpdatesComp;
                    case "system_update": return systemUpdateComp;
                    case "eclipse_update": return eclipseUpdateComp;
                    case "system_update_installing": return installingUpdateComp;
                    case "keyboard": return keyboardComp;
                    case "keybinds": return keybindsComp;
                    case "circle_to_search": return circleToSearchComp;
                    case "bug_report": return bugReportComp;
                    case "developer_options": return developerOptionsComp;
                    default: return placeholderComp;
                }
            }
        }

        Component {
            id: dateTimeComp

            DateTimeView {
                width: subNav.width
                settingsRoot: pageRoot.settingsRoot
                onOpenTimeFormatRequested: pageRoot.subPage = "time_format"
            }
        }

        Component {
            id: timeFormatComp

            TimeFormatView {
                width: subNav.width
            }
        }

        Component {
            id: languageComp

            LanguageRegionView {
                width: subNav.width
                onOpenAddLanguageRequested: pageRoot.subPage = "add_language"
            }
        }

        Component {
            id: addLanguageComp

            AddLanguageView {
                width: subNav.width
                activeLanguages: {
                    const raw = Config.system?.preferredLanguagesJson;
                    if (!raw) return [];
                    try {
                        const arr = JSON.parse(raw);
                        return Array.isArray(arr) ? arr : [];
                    } catch (e) {
                        return [];
                    }
                }
                onLanguageSelected: (code, title) => {
                    let list = [];
                    try {
                        const arr = JSON.parse(Config.system?.preferredLanguagesJson || "[]");
                        if (Array.isArray(arr)) list = arr;
                    } catch (e) {}
                    if (!list.some(item => item && item.code === code)) {
                        list.push( {
                            code: code, title: title
                        });
                        if (Config.system) {
                            Config.system.preferredLanguagesJson = JSON.stringify(list);
                            Config.save();
                        }
                    }
                    pageRoot.subPage = "language";
                }
            }
        }

        Component {
            id: softwareUpdatesComp

            SoftwareUpdatesView {
                width: subNav.width
                onOpenSystemUpdateRequested: pageRoot.subPage = "system_update"
                onOpenEclipseUpdateRequested: pageRoot.subPage = "eclipse_update"
            }
        }

        Component {
            id: systemUpdateComp

            SystemUpdateView {
                width: subNav.width
                settingsRoot: pageRoot.settingsRoot
                onStartInstallRequested: pageRoot.subPage = "system_update_installing"
            }
        }

        Component {
            id: eclipseUpdateComp

            EclipseUpdateView {
                width: subNav.width
                settingsRoot: pageRoot.settingsRoot
                onStartInstallRequested: pageRoot.subPage = "system_update_installing"
            }
        }

        Component {
            id: installingUpdateComp

            InstallingUpdateView {
                width: subNav.width
                onFinishedAndClosed: pageRoot.subPage = "system_update"
            }
        }

        Component {
            id: keyboardComp

            KeyboardView {
                width: subNav.width
            }
        }

        Component {
            id: keybindsComp

            KeybindsView {
                width: subNav.width
                settingsRoot: pageRoot.settingsRoot
            }
        }

        Component {
            id: circleToSearchComp

            CircleToSearchView {
                width: subNav.width
                settingsRoot: pageRoot.settingsRoot
            }
        }

        Component {
            id: developerOptionsComp

            DeveloperOptionsView {
                width: subNav.width
                settingsRoot: pageRoot.settingsRoot
            }
        }

        Component {
            id: bugReportComp

            BugReportView {
                width: subNav.width
                settingsRoot: pageRoot.settingsRoot
            }
        }

        Component {
            id: placeholderComp

            Column {
                width: subNav.width
                spacing: Properties.sys.grid.lg

                Text {
                    width: parent.width
                    text: subNav.headerTitle + " settings coming soon"
                    font.family: googleSansFlex.name
                    font.pixelSize: Properties.fontBodyMedium
                    color: Colors.outline
                }
            }
        }
    }
}
