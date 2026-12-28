// layers/pages/apps/AppPermissionDetailView.qml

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
    property var permissionMeta: null
    property var appsPage: null
    width: parent ? parent.width : 540
    spacing: Properties.sys.grid.xl

    signal backRequested()

    readonly property string appName: (appItem && appItem.name) ? String(appItem.name) : "App"
    readonly property string appIconUrl: (appItem && appItem.iconUrl) ? String(appItem.iconUrl) : ""
    readonly property string permKey: (permissionMeta && permissionMeta.key) ? String(permissionMeta.key) : ""
    readonly property string permLabel: (permissionMeta && permissionMeta.label) ? String(permissionMeta.label) : "Permission"

    readonly property bool isAllowed: {
        const _perms = AppService.appPermissions;
        const _rules = NotificationService.appNotificationRules;
        return AppService.isAppPermissionAllowed(viewRoot.appItem, viewRoot.permKey);
    }

    readonly property bool isFlatpak: AppService.isFlatpakApp(viewRoot.appItem)

    FontLoader {
        id: googleSansFlex
        source: "../../../fonts/GoogleSansFlex.ttf"
    }

    // Top bar: [ <- ]  <Permission> permission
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
                    if (viewRoot.appsPage) viewRoot.appsPage.subPage = "app_permissions";
                    else viewRoot.backRequested();
                }
            }
        }

        Text {
            Layout.fillWidth: true
            text: viewRoot.permLabel + " permission"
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

    // Radio group: Allow / Don't allow
    Column {
        width: parent.width
        spacing: Properties.unionPadding

        Text {
            text: viewRoot.permLabel + " access for this app"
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
                count: 2
                hideIcon: true
                title: "Allow"
                showRadio: true
                radioSelected: viewRoot.isAllowed
                onClicked: AppService.setAppPermissionAllowed(viewRoot.appItem, viewRoot.permKey, true)
            }

            M3SegmentedItem {
                width: parent.width
                rowIndex: 1
                count: 2
                hideIcon: true
                title: "Don't allow"
                showRadio: true
                radioSelected: !viewRoot.isAllowed
                onClicked: AppService.setAppPermissionAllowed(viewRoot.appItem, viewRoot.permKey, false)
            }
        }

        Text {
            visible: !viewRoot.isFlatpak && viewRoot.permKey !== "notifications"
            width: parent.width
            topPadding: Properties.sys.grid.sm
            leftPadding: Properties.sys.grid.xs
            rightPadding: Properties.sys.grid.xs
            text: "Native packages run unsandboxed; changes apply to shell rules and active audio streams."
            font.family: googleSansFlex.name
            font.pixelSize: Properties.fontBodySmall
            color: Colors.surfaceVariantOn
            wrapMode: Text.WordWrap
        }
    }
}
