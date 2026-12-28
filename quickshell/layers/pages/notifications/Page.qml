// layers/pages/notifications/Page.qml
import QtQuick
import QtQuick.Layouts
import Quickshell
import "./"
import "../../.."
import "../../../config"
import "../../../M3"
import "../../../services"
import "../../../utils"

Column {
    id: pageRoot
    property var settingsRoot: null
    width: parent ? parent.width : 540
    spacing: Properties.sys.grid.lg

    // Sub-page navigation state ("main" | "history" | "lockscreen")
    property string subPage: "main"

    function applyRoute(targetSubPage, payload) {
        const next = (targetSubPage === "history" || targetSubPage === "lockscreen")
            ? targetSubPage
            : "main";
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
            if (pageRoot.subPage === "history") return "Notification history";
            if (pageRoot.subPage === "lockscreen") return "Notifications on lock screen";
            return "";
        }
        onBackRequested: pageRoot.subPage = "main"

        // Main notifications overview
        Column {
            visible: pageRoot.subPage === "main"
            width: parent.width
            spacing: Properties.unionPadding

            Text {
                text: "General"
                color: Colors.primary
                font.pixelSize: Properties.fontLabelSmall
                font.weight: Font.DemiBold
                leftPadding: Properties.sys.grid.xs
            }

            Column {
                width: parent.width
                spacing: Properties.popupListSpacing

                // 1. Notification history
                M3SegmentedItem {
                    width: parent.width
                    rowIndex: 0
                    count: 3
                    title: "Notification history"
                    subtitle: "Show recent and snoozed notifications"
                    hideIcon: true
                    showChevron: true
                    onClicked: pageRoot.subPage = "history"
                }

                // 2. Notifications on lock screen
                M3SegmentedItem {
                    width: parent.width
                    rowIndex: 1
                    count: 3
                    title: "Notifications on lock screen"
                    subtitle: !NotificationService.lockScreenEnabled
                        ? "Don't show notifications"
                        : (NotificationService.lockScreenStyle === "compact" ? "Compact" : "Full list")
                    hideIcon: true
                    showChevron: true
                    onClicked: pageRoot.subPage = "lockscreen"
                }

                // 3. Allow notification snoozing
                M3SegmentedItem {
                    width: parent.width
                    rowIndex: 2
                    count: 3
                    title: "Allow notification snoozing"
                    hideIcon: true
                    showSwitch: true
                    blocked: false
                    checked: NotificationService.allowSnoozing
                    onToggled: NotificationService.allowSnoozing = !NotificationService.allowSnoozing
                    onClicked: NotificationService.allowSnoozing = !NotificationService.allowSnoozing
                }
            }
        }

        // Notification history sub-page
        NotificationHistoryView {
            visible: pageRoot.subPage === "history"
            width: parent.width
        }

        // Notifications on lock screen sub-page
        LockScreenNotificationsView {
            visible: pageRoot.subPage === "lockscreen"
            width: parent.width
        }
    }
}
