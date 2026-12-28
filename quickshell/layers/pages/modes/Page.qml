// layers/pages/modes/Page.qml
import QtQuick
import Quickshell
import "./"
import "../../.."
import "../../../config"
import "../../../M3"
import "../../../services"
Column {
    id: pageRoot
    property var settingsRoot: null
    width: parent ? parent.width : 540
    spacing: Properties.sys.grid.xl

    // Sub-page route state ("main" | "dnd" | "game" | "game_registered")
    property string subPage: "main"

    function applyRoute(targetSubPage, payload) {
        const allowed = ["main", "dnd", "game", "game_registered"];
        const next = allowed.indexOf(targetSubPage) !== -1 ? targetSubPage : "main";
        subPage = next;
        subNav.resetImmediate(next);
    }

    onVisibleChanged: {
        if (!visible) {
            subPage = "main";
            subNav.resetImmediate("main");
        }
    }

    M3SubPageContainer {
        id: subNav
        width: parent.width
        currentPage: pageRoot.subPage
        headerTitle: {
            if (pageRoot.subPage === "dnd") return "Do Not Disturb";
            if (pageRoot.subPage === "game") return "Game Mode";
            if (pageRoot.subPage === "game_registered") return "Registered games";
            return "";
        }
        onBackRequested: {
            if (pageRoot.subPage === "game_registered") {
                pageRoot.subPage = "game";
            } else {
                pageRoot.subPage = "main";
            }
        }

        // Main Modes Overview
        Column {
            visible: pageRoot.subPage === "main"
            width: parent.width
            spacing: Properties.sys.grid.xl

            Text {
                width: parent.width
                text: "Minimize distractions and take control of your attention with modes for sleep, work, driving, and everything in between"
                color: Colors.surfaceVariantOn
                font.pixelSize: Properties.fontBodyMedium
                wrapMode: Text.WordWrap
                leftPadding: Properties.sys.grid.xs
                rightPadding: Properties.sys.grid.xs
            }

            Column {
                width: parent.width
                spacing: Properties.popupListSpacing

                M3SegmentedItem {
                    width: parent.width
                    rowIndex: 0
                    count: 2
                    title: "Do Not Disturb"
                    subtitle: {
                        if (NotificationService.dndEnabled) {
                            return NotificationService.dndScheduleEnabled
                                ? ("On • Until " + TimeService.formatTime(NotificationService.dndEndHour, NotificationService.dndEndMinute))
                                : "On";
                        }
                        return NotificationService.dndScheduleEnabled
                            ? ("Scheduled • " + TimeService.formatRange(NotificationService.dndStartHour, NotificationService.dndStartMinute, NotificationService.dndEndHour, NotificationService.dndEndMinute))
                            : "Off";
                    }
                    iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("do_not_disturb_on_fill_24dp.svg"))
                    iconFallback: "  "
                    active: NotificationService.dndEnabled
                    badgeColor: NotificationService.dndEnabled ? Colors.primary : Colors.secondaryContainer
                    badgeIconColor: NotificationService.dndEnabled ? Colors.primaryOn : Colors.secondaryContainerOn
                    showChevron: true
                    onClicked: pageRoot.subPage = "dnd"
                }

                M3SegmentedItem {
                    width: parent.width
                    rowIndex: 1
                    count: 2
                    title: "Game Mode"
                    subtitle: GameService.statusSubtitle
                    iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("sports_esports_24dp.svg"))
                    iconFallback: "  "
                    active: GameService.active
                    badgeColor: GameService.active ? Colors.primary : Colors.secondaryContainer
                    badgeIconColor: GameService.active ? Colors.primaryOn : Colors.secondaryContainerOn
                    showChevron: true
                    onClicked: pageRoot.subPage = "game"
                }
            }
        }

        // Sub-page: Do Not Disturb
        DndModeView {
            visible: pageRoot.subPage === "dnd"
            width: parent.width
            settingsRoot: pageRoot.settingsRoot
        }

        // Sub-page: Game Mode
        GameModeView {
            visible: pageRoot.subPage === "game"
            width: parent.width
            settingsRoot: pageRoot.settingsRoot
            onOpenRegisteredGames: pageRoot.subPage = "game_registered"
        }

        // Sub-page: Registered games
        RegisteredGamesView {
            visible: pageRoot.subPage === "game_registered"
            width: parent.width
            settingsRoot: pageRoot.settingsRoot
        }
    }
}
