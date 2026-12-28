// layers/pages/apps/AppInfoView.qml

import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import "../../.."
import "../../../config"
import "../../../components"
import "../../../M3"
import "../../../services"
Item {
    id: viewRoot
    property var settingsRoot: null
    property var appItem: null
    width: parent ? parent.width : 540
    implicitHeight: contentCol.implicitHeight
    height: implicitHeight

    signal backRequested()
    signal notificationsRequested()
    signal permissionsRequested()
    signal storageRequested()

    readonly property string appName: (appItem && appItem.name) ? appItem.name : "App"
    readonly property string appIconUrl: (appItem && appItem.iconUrl) ? appItem.iconUrl : ""
    readonly property string appId: (appItem && appItem.id) ? String(appItem.id) : ""
    readonly property bool isMatchingInspection: appId.length > 0 && AppService.inspectedAppId === appId
    readonly property bool canForceStop: isMatchingInspection && AppService.inspectedRunning

    readonly property string appVersion: isMatchingInspection ? AppService.inspectedVersion : ""
    readonly property string storageSubtitle: {
        const sz = (isMatchingInspection && AppService.inspectedSizeLabel.length > 0)
            ? AppService.inspectedSizeLabel
            : ((appItem && appItem.sizeLabel) ? String(appItem.sizeLabel) : "");
        return sz.length > 0 ? (sz + " used in internal storage") : "Internal storage";
    }
    readonly property string screenTimeSubtitle: {
        const map = WellbeingService.appSecondsMap || {};
        const secs = map[appName] || map[appId] || 0;
        return secs > 0
            ? (WellbeingService.formatDuration(secs) + " today")
            : "0 minutes today";
    }
    readonly property string storeSubtitle: isMatchingInspection
        ? AppService.inspectedSourceLabel
        : "Installed locally"
    readonly property string internetSubtitle: {
        const _totals = AppService._networkTotals;
        return appItem ? AppService.lookupAppNetworkLabel(appItem) : "No internet usage recorded";
    }

    onAppItemChanged: {
        if (visible && appItem) {
            AppService.inspectApp(appItem);
        }
    }

    onVisibleChanged: {
        if (visible && appItem) {
            AppService.inspectApp(appItem);
        }
    }

    Timer {
        interval: 2500
        running: viewRoot.visible && viewRoot.appItem !== null
        repeat: true
        onTriggered: AppService.refreshRunningState(viewRoot.appItem)
    }

    FontLoader {
        id: googleSansFlex
        source: "../../../fonts/GoogleSansFlex.ttf"
    }

    Column {
        id: contentCol
        width: parent.width
        spacing: Properties.sys.grid.xl

        // Top bar: [ <- ]  ...  [ Launch app ]
        RowLayout {
            width: parent.width
            spacing: Properties.sys.grid.md

            Rectangle {
                Layout.preferredWidth: Properties.pillHeight
                Layout.preferredHeight: Properties.pillHeight
                radius: Properties.radius
                clip: true
                color: backMouse.containsMouse ? Qt.alpha(Colors.surfaceOn, 0.10) : Colors.surfaceContainerHigh

                Ripple {
                    id: backRipple
                    anchors.fill: parent
                    rippleColor: Qt.alpha(Colors.surfaceOn, 0.18)
                }

                Item {
                    anchors.centerIn: parent
                    width: Math.round(Properties.sys.grid.xl * Properties.displayScale)
                    height: Math.round(Properties.sys.grid.xl * Properties.displayScale)

                    Image {
                        id: backIconImg
                        anchors.fill: parent
                        visible: false
                        sourceSize: Qt.size(width * 2, height * 2)
                        source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("arrow_back_24dp.svg"))
                    }

                    MultiEffect {
                        anchors.fill: backIconImg
                        source: backIconImg
                        visible: backIconImg.status === Image.Ready
                        autoPaddingEnabled: false
                        colorization: 1.0
                        colorizationColor: Colors.surfaceOn
                    }

                    Text {
                        anchors.fill: parent
                        visible: backIconImg.status !== Image.Ready
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        text: "\u2190"
                        color: Colors.surfaceOn
                        font.pixelSize: Math.round(18 * Properties.displayScale)
                    }
                }

                MouseArea {
                    id: backMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onPressed: (mouse) => backRipple.burst(mouse.x, mouse.y)
                    onClicked: viewRoot.backRequested()
                }
            }

            Item {
                Layout.fillWidth: true
            }

            // Top-right Launch App icon button
            Rectangle {
                Layout.preferredWidth: Properties.pillHeight
                Layout.preferredHeight: Properties.pillHeight
                radius: Properties.radius
                clip: true
                color: launchMouse.containsMouse ? Qt.alpha(Colors.surfaceOn, 0.10) : "transparent"

                Ripple {
                    id: launchRipple
                    anchors.fill: parent
                    rippleColor: Qt.alpha(Colors.primary, 0.22)
                }

                Item {
                    anchors.centerIn: parent
                    width: Math.round(Properties.sys.grid.xl * Properties.displayScale)
                    height: Math.round(Properties.sys.grid.xl * Properties.displayScale)

                    Image {
                        id: launchIconImg
                        anchors.fill: parent
                        visible: false
                        sourceSize: Qt.size(width * 2, height * 2)
                        source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("open_in_new_24dp.svg"))
                    }

                    MultiEffect {
                        anchors.fill: launchIconImg
                        source: launchIconImg
                        visible: launchIconImg.status === Image.Ready
                        autoPaddingEnabled: false
                        colorization: 1.0
                        colorizationColor: Colors.primary
                    }

                    Text {
                        anchors.fill: parent
                        visible: launchIconImg.status !== Image.Ready
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        text: "\u2197"
                        color: Colors.primary
                        font.pixelSize: Math.round(18 * Properties.displayScale)
                    }
                }

                MouseArea {
                    id: launchMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onPressed: (mouse) => launchRipple.burst(mouse.x, mouse.y)
                    onClicked: {
                        if (viewRoot.appItem) {
                            AppService.launchApp(viewRoot.appItem);
                        }
                    }
                }
            }
        }

        // Page title
        Text {
            width: parent.width
            text: "App info"
            font.family: googleSansFlex.name
            font.pixelSize: Properties.fontHeadlineLarge
            font.weight: Font.Normal
            color: Colors.surfaceOn
            leftPadding: Properties.sys.grid.xs
        }

        // Centered app icon + app name
        Column {
            width: parent.width
            spacing: Properties.sys.grid.md

            Item {
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.round(56 * Properties.displayScale)
                height: Math.round(56 * Properties.displayScale)

                Image {
                    id: heroAppImg
                    anchors.fill: parent
                    source: viewRoot.appIconUrl
                    sourceSize: Qt.size(width * 2, height * 2)
                    fillMode: Image.PreserveAspectFit
                    smooth: true
                    mipmap: true
                    visible: viewRoot.appIconUrl.length > 0 && status === Image.Ready
                }

                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: Colors.surfaceContainerHigh
                    visible: !heroAppImg.visible

                    Text {
                        anchors.centerIn: parent
                        text: viewRoot.appName.charAt(0).toUpperCase()
                        font.family: googleSansFlex.name
                        font.pixelSize: Properties.fontHeadlineSmall
                        font.weight: Font.DemiBold
                        color: Colors.surfaceOn
                    }
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.min(implicitWidth, parent.width)
                horizontalAlignment: Text.AlignHCenter
                text: viewRoot.appName
                font.family: googleSansFlex.name
                font.pixelSize: Properties.fontTitleLarge
                font.weight: Font.Normal
                color: Colors.surfaceOn
                elide: Text.ElideRight
            }
        }

        // Hero actions: Uninstall + Force stop
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Properties.sys.grid.xxl

            M3HeroActionButton {
                label: "Uninstall"
                iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("delete_24dp.svg"))
                iconFallback: "\u{1F5D1}"
                onClicked: {
                    if (!viewRoot.appItem) return;
                    const target = viewRoot.appItem;
                    if (viewRoot.settingsRoot && viewRoot.settingsRoot.openConfirm) {
                        viewRoot.settingsRoot.openConfirm({
                            title: "Uninstall " + viewRoot.appName + "?",
                            message: "Do you want to uninstall this app?",
                            confirmText: "OK",
                            cancelText: "Cancel",
                            onAccepted: () => AppService.uninstallApp(target)
                        });
                    }
                }
}
            M3HeroActionButton {
                id: forceStopBtn
                label: "Force stop"
                enabled: viewRoot.canForceStop
                iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("dangerous_24dp.svg"))
                iconFallback: "!"
                containerColor: viewRoot.canForceStop
                    ? Colors.primary
                    : Colors.surfaceContainerLowest
                contentColor: viewRoot.canForceStop
                    ? Colors.primaryOn
                    : Colors.outline
                onClicked: {
                    if (!viewRoot.canForceStop || !viewRoot.appItem) return;
                    const target = viewRoot.appItem;
                    if (viewRoot.settingsRoot && viewRoot.settingsRoot.openConfirm) {
                        viewRoot.settingsRoot.openConfirm({
                            title: "Force stop?",
                            message: "If you force stop an app, it may misbehave.",
                            confirmText: "OK",
                            cancelText: "Cancel",
                            onAccepted: () => AppService.forceStopApp(target)
                        });
                    }
                }
            }
}
// Main app info group
Column {
width: parent.width
spacing: Properties.popupListSpacing
M3SegmentedItem {
width: parent.width
rowIndex: 0
count: 5
hideIcon: true
title: "Notifications"
subtitle: {
    const _rules = NotificationService.appNotificationRules;
    const r = NotificationService.getAppNotificationRule(viewRoot.appItem, "");
    return (NotificationService.dndEnabled || !r.enabled) ? "Off" : "Allowed";
}
onClicked: viewRoot.notificationsRequested()
}
M3SegmentedItem {
width: parent.width
rowIndex: 1
count: 5
hideIcon: true
title: "Permissions"
subtitle: "Camera, microphone, notifications, files, network"
onClicked: viewRoot.permissionsRequested()
}
M3SegmentedItem {
width: parent.width
rowIndex: 2
count: 5
hideIcon: true
title: "Storage & cache"
subtitle: viewRoot.storageSubtitle
onClicked: viewRoot.storageRequested()
}
M3SegmentedItem {
width: parent.width
rowIndex: 3
count: 5
hideIcon: true
title: "Internet usage"
subtitle: viewRoot.internetSubtitle
onClicked: {}
}
M3SegmentedItem {
width: parent.width
rowIndex: 4
count: 5
hideIcon: true
title: "Screen time"
subtitle: viewRoot.screenTimeSubtitle
onClicked: {
if (viewRoot.settingsRoot && viewRoot.settingsRoot.navigateToSetting) {
viewRoot.settingsRoot.navigateToSetting("wellbeing", "main", viewRoot.appItem);
}
}
}
}
// Store section
Column {
width: parent.width
spacing: Properties.unionPadding
Text {
text: "Store"
font.family: googleSansFlex.name
font.pixelSize: Properties.fontLabelSmall
font.weight: Font.DemiBold
color: Colors.primary
leftPadding: Properties.sys.grid.xs
}
M3SegmentedItem {
width: parent.width
rowIndex: 0
count: 1
hideIcon: true
title: "App details"
subtitle: viewRoot.storeSubtitle
onClicked: {}
}
}
// Version & identifier footer
Column {
width: parent.width
spacing: 2
leftPadding: Properties.sys.grid.xs
visible: viewRoot.appVersion.length > 0 || viewRoot.appId.length > 0
Text {
width: parent.width
visible: viewRoot.appVersion.length > 0
text: "version " + viewRoot.appVersion
font.family: googleSansFlex.name
font.pixelSize: Properties.fontBodySmall
color: Colors.surfaceVariantOn
}
Text {
width: parent.width
visible: viewRoot.appId.length > 0
text: viewRoot.appId
font.family: googleSansFlex.name
font.pixelSize: Properties.fontBodySmall
color: Colors.surfaceVariantOn
elide: Text.ElideRight
}
}
}
}
