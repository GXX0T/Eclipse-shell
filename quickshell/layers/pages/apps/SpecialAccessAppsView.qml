// layers/pages/apps/SpecialAccessAppsView.qml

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
    property var appsPage: null
    property var accessMeta: null
    width: parent ? parent.width : 540
    spacing: Properties.sys.grid.xl

    readonly property string accessKey: (accessMeta && accessMeta.key) ? String(accessMeta.key) : ""
    readonly property string accessTitle: (accessMeta && accessMeta.title) ? String(accessMeta.title) : "Special access"

    readonly property var categoryApps: {
        const _all = AppService.allApps;
        return accessKey.length > 0 ? AppService.appsForSpecialAccess(accessKey) : [];
    }

    FontLoader {
        id: googleSansFlex
        source: "../../../fonts/GoogleSansFlex.ttf"
    }

    // Top bar: [ <- ]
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
                    if (viewRoot.appsPage) {
                        viewRoot.appsPage.subPage = "special_access";
                    }
                }
            }
        }

        Item {
            Layout.fillWidth: true
        }
    }

    // Selected category title
    Text {
        width: parent.width
        text: viewRoot.accessTitle
        font.family: googleSansFlex.name
        font.pixelSize: Properties.fontHeadlineLarge
        font.weight: Font.Normal
        color: Colors.surfaceOn
        wrapMode: Text.WordWrap
        leftPadding: Properties.sys.grid.xs
    }

    // Apps under this category ("Allowed" / "Not allowed", toggles on click)
    Column {
        width: parent.width
        spacing: Properties.popupListSpacing

        Repeater {
            model: viewRoot.categoryApps

            M3SegmentedItem {
                required property var modelData
                required property int index

                readonly property bool isAllowed: {
                    const _perms = AppService.appPermissions;
                    const _rules = NotificationService.appNotificationRules;
                    return AppService.isAppPermissionAllowed(modelData, viewRoot.accessKey);
                }

                width: parent.width
                rowIndex: index
                count: viewRoot.categoryApps.length
                title: modelData.name
                subtitle: isAllowed ? "Allowed" : "Not allowed"
                iconSource: modelData.iconUrl
                iconFallback: modelData.name.charAt(0).toUpperCase()
                showSwitch: true
                checked: isAllowed
                onToggled: AppService.setAppPermissionAllowed(modelData, viewRoot.accessKey, !isAllowed)
                onClicked: AppService.setAppPermissionAllowed(modelData, viewRoot.accessKey, !isAllowed)
            }
        }
    }
}
