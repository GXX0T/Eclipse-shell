// layers/pages/apps/AppNotificationsView.qml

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
    width: parent ? parent.width : 540
    spacing: Properties.sys.grid.xl

    signal backRequested()

    readonly property string appName: (appItem && appItem.name) ? String(appItem.name) : "App"
    readonly property string appIconUrl: (appItem && appItem.iconUrl) ? String(appItem.iconUrl) : ""

    readonly property var rule: {
        const _rules = NotificationService.appNotificationRules;
        return NotificationService.getAppNotificationRule(viewRoot.appItem, "");
    }

    readonly property bool notificationsEnabled: rule.enabled
    readonly property bool popupAllowed: rule.popup
    readonly property bool lockScreenAllowed: rule.lockScreen

    FontLoader {
        id: googleSansFlex
        source: "../../../fonts/GoogleSansFlex.ttf"
    }

    // Top bar: [ <- ]  AppName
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

        Text {
            Layout.fillWidth: true
            text: viewRoot.appName
            font.family: googleSansFlex.name
            font.pixelSize: Properties.fontTitleLarge
            font.weight: Font.Normal
            color: Colors.surfaceOn
            elide: Text.ElideRight
        }
    }

    // Centered app icon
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

    // Master hero switch ("All <App> notifications")
    M3HeroSwitch {
        width: parent.width
        text: "All " + viewRoot.appName + " notifications"
        checked: viewRoot.notificationsEnabled
        onToggled: {
            if (!viewRoot.appItem) return;
            NotificationService.setAppNotificationRule(viewRoot.appItem, {
                enabled: !viewRoot.notificationsEnabled
            });
        }
    }

    // Disabled state card when all notifications are turned off
    Rectangle {
        visible: !viewRoot.notificationsEnabled
        width: parent.width
        implicitHeight: blockedText.implicitHeight + Math.round(32 * Properties.displayScale)
        radius: Properties.popupItemOuterRadius
        color: Qt.alpha(Colors.secondary, 0.10)

        Text {
            id: blockedText
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: Properties.sys.grid.lg
            anchors.rightMargin: Properties.sys.grid.lg
            text: "You haven't allowed notifications from this app"
            font.family: googleSansFlex.name
            font.pixelSize: Properties.fontBodyMedium
            color: Colors.surfaceOn
            wrapMode: Text.WordWrap
        }
    }

    // App settings section (when enabled)
    Column {
        visible: viewRoot.notificationsEnabled
        width: parent.width
        spacing: Properties.unionPadding

        Text {
            text: "App settings"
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
                title: "Allow notification popup"
                subtitle: "Show floating popups when notifications arrive; still listed in shade"
                showSwitch: true
                checked: viewRoot.popupAllowed
                onToggled: {
                    if (!viewRoot.appItem) return;
                    NotificationService.setAppNotificationRule(viewRoot.appItem, {
                        popup: !viewRoot.popupAllowed
                    });
                }
                onClicked: {
                    if (!viewRoot.appItem) return;
                    NotificationService.setAppNotificationRule(viewRoot.appItem, {
                        popup: !viewRoot.popupAllowed
                    });
                }
            }

            M3SegmentedItem {
                width: parent.width
                rowIndex: 1
                count: 2
                hideIcon: true
                title: "Display on lock screen"
                subtitle: "Show notifications from this app while locked"
                showSwitch: true
                checked: viewRoot.lockScreenAllowed
                onToggled: {
                    if (!viewRoot.appItem) return;
                    NotificationService.setAppNotificationRule(viewRoot.appItem, {
                        lockScreen: !viewRoot.lockScreenAllowed
                    });
                }
                onClicked: {
                    if (!viewRoot.appItem) return;
                    NotificationService.setAppNotificationRule(viewRoot.appItem, {
                        lockScreen: !viewRoot.lockScreenAllowed
                    });
                }
            }
        }
    }
}
