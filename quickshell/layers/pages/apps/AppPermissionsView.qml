// layers/pages/apps/AppPermissionsView.qml

import QtQuick
import Quickshell
import QtQuick.Layouts
import QtQuick.Effects
import "../../.."
import "../../../config"
import "../../../components"
import "../../../M3"
import "../../../services"
Column {
    id: viewRoot
    property var appItem: null
    property var appsPage: null
    width: parent ? parent.width : 540
    spacing: Properties.sys.grid.xl

    signal backRequested()
    signal permissionSelected(var permMeta)

    readonly property string appName: (appItem && appItem.name) ? String(appItem.name) : "App"
    readonly property string appIconUrl: (appItem && appItem.iconUrl) ? String(appItem.iconUrl) : ""

    readonly property var relevantPermissions: {
        const _perms = AppService.appPermissions;
        const _rules = NotificationService.appNotificationRules;
        const _net = AppService._networkTotals;
        const _history = NotificationService.history;
        return AppService.requiredPermissionsForApp(viewRoot.appItem);
    }

    readonly property var allowedList: {
        const _perms = AppService.appPermissions;
        const _rules = NotificationService.appNotificationRules;
        const out = [];
        for (let i = 0; i < relevantPermissions.length; ++i) {
            const p = relevantPermissions[i];
            if (AppService.isAppPermissionAllowed(viewRoot.appItem, p.key)) {
                out.push(p);
            }
        }
        return out;
    }

    readonly property var deniedList: {
        const _perms = AppService.appPermissions;
        const _rules = NotificationService.appNotificationRules;
        const out = [];
        for (let i = 0; i < relevantPermissions.length; ++i) {
            const p = relevantPermissions[i];
            if (!AppService.isAppPermissionAllowed(viewRoot.appItem, p.key)) {
                out.push(p);
            }
        }
        return out;
    }

    FontLoader {
        id: googleSansFlex
        source: "../../../fonts/GoogleSansFlex.ttf"
    }

    // Top bar: [ <- ]  App permissions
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
                onClicked: {
                    if (viewRoot.appsPage) viewRoot.appsPage.subPage = "app_info";
                    else viewRoot.backRequested();
                }
            }
        }

        Text {
            Layout.fillWidth: true
            text: "App permissions"
            font.family: googleSansFlex.name
            font.pixelSize: Properties.fontTitleLarge
            font.weight: Font.Normal
            color: Colors.surfaceOn
            elide: Text.ElideRight
        }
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

    // Allowed group
    Column {
        visible: viewRoot.allowedList.length > 0
        width: parent.width
        spacing: Properties.unionPadding

        Text {
            text: "Allowed"
            font.family: googleSansFlex.name
            font.pixelSize: Properties.fontLabelSmall
            font.weight: Font.DemiBold
            color: Colors.primary
            leftPadding: Properties.sys.grid.xs
        }

        Column {
            width: parent.width
            spacing: Properties.popupListSpacing

            Repeater {
                model: viewRoot.allowedList

                M3SegmentedItem {
                    required property var modelData
                    required property int index

                    width: parent.width
                    rowIndex: index
                    count: viewRoot.allowedList.length
                    plainIcon: true
                    title: modelData.label
                    iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + (modelData.icon))
                    iconFallback: modelData.fallback
                    trailingActionIconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("info_24dp.svg"))
                    trailingActionFallback: "i"
                    onClicked: {
                        if (viewRoot.appsPage) {
                            viewRoot.appsPage.selectedPermission = modelData;
                            viewRoot.appsPage.subPage = "app_permission_detail";
                        } else viewRoot.permissionSelected(modelData);
                    }
                    onTrailingActionClicked: {
                        if (viewRoot.appsPage) {
                            viewRoot.appsPage.selectedPermission = modelData;
                            viewRoot.appsPage.subPage = "app_permission_detail";
                        } else viewRoot.permissionSelected(modelData);
                    }
                }
            }
        }
    }

    // Not allowed group
    Column {
        visible: viewRoot.deniedList.length > 0
        width: parent.width
        spacing: Properties.unionPadding

        Text {
            text: "Not allowed"
            font.family: googleSansFlex.name
            font.pixelSize: Properties.fontLabelSmall
            font.weight: Font.DemiBold
            color: Colors.primary
            leftPadding: Properties.sys.grid.xs
        }

        Column {
            width: parent.width
            spacing: Properties.popupListSpacing

            Repeater {
                model: viewRoot.deniedList

                M3SegmentedItem {
                    required property var modelData
                    required property int index

                    width: parent.width
                    rowIndex: index
                    count: viewRoot.deniedList.length
                    plainIcon: true
                    title: modelData.label
                    iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + (modelData.icon))
                    iconFallback: modelData.fallback
                    trailingActionIconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("info_24dp.svg"))
                    trailingActionFallback: "i"
                    onClicked: {
                        if (viewRoot.appsPage) {
                            viewRoot.appsPage.selectedPermission = modelData;
                            viewRoot.appsPage.subPage = "app_permission_detail";
                        } else viewRoot.permissionSelected(modelData);
                    }
                    onTrailingActionClicked: {
                        if (viewRoot.appsPage) {
                            viewRoot.appsPage.selectedPermission = modelData;
                            viewRoot.appsPage.subPage = "app_permission_detail";
                        } else viewRoot.permissionSelected(modelData);
                    }
                }
            }
        }
    }

    Text {
        visible: viewRoot.relevantPermissions.length === 0
        width: parent.width
        topPadding: Properties.sys.grid.lg
        text: "No permissions required for this app"
        font.family: googleSansFlex.name
        font.pixelSize: Properties.fontBodyMedium
        color: Colors.surfaceVariantOn
        horizontalAlignment: Text.AlignHCenter
    }
}
