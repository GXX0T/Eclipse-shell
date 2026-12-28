// layers/pages/apps/Page.qml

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

    // Sub-page route state ("main" | "all_apps" | "app_info" | "app_notifications")
    property string subPage: "main"
    property string appInfoReturnPage: "all_apps"
    property var selectedAppItem: null
    property var selectedPermission: null
    property var selectedSpecialAccess: null
    property var selectedDefaultRole: null

    function openAppInfo(appItem, returnTo) {
        if (!appItem) return;
        selectedAppItem = appItem;
        appInfoReturnPage = returnTo || "all_apps";
        subPage = "app_info";
    }

    function applyRoute(targetSubPage, payload) {
        if (targetSubPage === "app_info" && payload) {
            selectedAppItem = payload;
            appInfoReturnPage = "main";
            subPage = "app_info";
            subNav.resetImmediate("app_info");
            return;
        }
        const next = (targetSubPage === "all_apps") ? "all_apps" : "main";
        subPage = next;
        subNav.resetImmediate(next);
    }

    onVisibleChanged: {
        if (!visible) {
            subPage = "main";
            selectedAppItem = null;
            subNav.resetImmediate("main");
        } else {
            AppService.nowMs = Date.now();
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
        showHeader: false
        headerTitle: ""
        onBackRequested: pageRoot.subPage = "main"

        // 1. Main "Apps" View
        Column {
            visible: pageRoot.subPage === "main"
            width: parent.width
            spacing: Properties.sys.grid.xl

            // Group 1: Recently opened apps + "See all N apps"
            Column {
                width: parent.width
                spacing: Properties.unionPadding

                Text {
                    text: "Recently opened apps"
                    font.family: googleSansFlex.name
                    font.pixelSize: Properties.fontLabelSmall
                    font.weight: Font.DemiBold
                    color: Colors.primary
                    leftPadding: Properties.sys.grid.xs
                }

                Column {
                    id: recentGroup
                    width: parent.width
                    spacing: Properties.popupListSpacing

                    readonly property var recentApps: AppService.recentlyOpenedApps
                    readonly property int totalRows: recentApps.length + 1

                    Repeater {
                        model: recentGroup.recentApps

                        M3SegmentedItem {
                            required property var modelData
                            required property int index

                            width: recentGroup.width
                            rowIndex: index
                            count: recentGroup.totalRows
                            title: modelData.name
                            subtitle: modelData.subtitle
                            iconSource: modelData.iconUrl
                            iconFallback: modelData.name.charAt(0).toUpperCase()
                            onClicked: pageRoot.openAppInfo(modelData, "main")
                        }
                    }

                    M3SegmentedItem {
                        width: recentGroup.width
                        rowIndex: recentGroup.recentApps.length
                        count: recentGroup.totalRows
                        title: "See all " + AppService.totalAppsCount + " apps"
                        iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("chevron_right_24dp.svg"))
                        plainIcon: true
                        onClicked: pageRoot.subPage = "all_apps"
                    }
                }
            }

            // Group 2: General
            Column {
                width: parent.width
                spacing: Properties.unionPadding

                Text {
                    text: "General"
                    font.family: googleSansFlex.name
                    font.pixelSize: Properties.fontLabelSmall
                    font.weight: Font.DemiBold
                    color: Colors.primary
                    leftPadding: Properties.sys.grid.xs
                }

                Column {
                    width: parent.width
                    spacing: Properties.popupListSpacing

                    M3SegmentedItem {
                        width: parent.width
                        rowIndex: 0
                        count: 3
                        hideIcon: true
                        title: "Default apps"
                        subtitle: AppService.defaultAppsSummary
                        onClicked: pageRoot.subPage = "default_apps"
                    }

                    M3SegmentedItem {
                        width: parent.width
                        rowIndex: 1
                        count: 3
                        hideIcon: true
                        title: "Screen time"
                        subtitle: WellbeingService.formatDuration(WellbeingService.totalSeconds) + " today"
                        onClicked: {
                            if (pageRoot.settingsRoot && pageRoot.settingsRoot.navigateToSetting) {
                                pageRoot.settingsRoot.navigateToSetting("wellbeing", "main", null);
                            }
                        }
                    }

                    M3SegmentedItem {
                        width: parent.width
                        rowIndex: 2
                        count: 3
                        hideIcon: true
                        title: "Special app access"
                        onClicked: pageRoot.subPage = "special_access"
                    }
                }
            }
        }

        // 2. "See all N apps" Sub-Page View (Lazy Virtualized)
        Loader {
            active: pageRoot.subPage === "all_apps"
            visible: active
            width: parent.width
            sourceComponent: AllAppsView {
                width: parent ? parent.width : pageRoot.width
                settingsRoot: pageRoot.settingsRoot
                onBackRequested: pageRoot.subPage = "main"
                onAppSelected: (appItem) => pageRoot.openAppInfo(appItem, "all_apps")
            }
        }

        // 3. "App info" Sub-Page View
        Loader {
            active: pageRoot.subPage === "app_info"
            visible: active
            width: parent.width
            sourceComponent: AppInfoView {
                width: parent ? parent.width : pageRoot.width
                settingsRoot: pageRoot.settingsRoot
                appItem: pageRoot.selectedAppItem
                onBackRequested: pageRoot.subPage = pageRoot.appInfoReturnPage
                onNotificationsRequested: pageRoot.subPage = "app_notifications"
                onPermissionsRequested: pageRoot.subPage = "app_permissions"
                onStorageRequested: pageRoot.subPage = "app_storage"
            }
        }

        // 4. Per-app "Notifications" Sub-Page View
        Loader {
            active: pageRoot.subPage === "app_notifications"
            visible: active
            width: parent.width
            sourceComponent: AppNotificationsView {
                width: parent ? parent.width : pageRoot.width
                appItem: pageRoot.selectedAppItem
                onBackRequested: pageRoot.subPage = "app_info"
            }
        }

        Loader {
            active: pageRoot.subPage === "app_permissions"
            visible: active
            width: parent.width
            sourceComponent: AppPermissionsView {
                width: parent ? parent.width : pageRoot.width
                appsPage: pageRoot
                appItem: pageRoot.selectedAppItem
            }
        }

        Loader {
            active: pageRoot.subPage === "app_permission_detail"
            visible: active
            width: parent.width
            sourceComponent: AppPermissionDetailView {
                width: parent ? parent.width : pageRoot.width
                appsPage: pageRoot
                appItem: pageRoot.selectedAppItem
                permissionMeta: pageRoot.selectedPermission
            }
        }

        Loader {
            active: pageRoot.subPage === "app_storage"
            visible: active
            width: parent.width
            sourceComponent: AppStorageView {
                width: parent ? parent.width : pageRoot.width
                settingsRoot: pageRoot.settingsRoot
                appsPage: pageRoot
                appItem: pageRoot.selectedAppItem
            }
        }

        Loader {
            active: pageRoot.subPage === "special_access"
            visible: active
            width: parent.width
            sourceComponent: SpecialAppAccessView {
                width: parent ? parent.width : pageRoot.width
                appsPage: pageRoot
            }
        }

        Loader {
            active: pageRoot.subPage === "special_access_apps"
            visible: active
            width: parent.width
            sourceComponent: SpecialAccessAppsView {
                width: parent ? parent.width : pageRoot.width
                appsPage: pageRoot
                accessMeta: pageRoot.selectedSpecialAccess
            }
        }

        Loader {
            active: pageRoot.subPage === "default_apps"
            visible: active
            width: parent.width
            sourceComponent: DefaultAppsView {
                width: parent ? parent.width : pageRoot.width
                appsPage: pageRoot
            }
        }

        Loader {
            active: pageRoot.subPage === "default_app_picker"
            visible: active
            width: parent.width
            sourceComponent: DefaultAppPickerView {
                width: parent ? parent.width : pageRoot.width
                appsPage: pageRoot
            }
        }
    }
}
