// layers/pages/notifications/LockScreenNotificationsView.qml

import QtQuick
import "./components"
import "."
import QtQuick.Layouts
import Quickshell
import "../../.."
import "../../../config"
import "../../../components"
import "../../../M3"
import "../../../services"
import "../../../utils"

Column {
    id: lockNotifRoot
    width: parent ? parent.width : 540
    spacing: Properties.sys.grid.xl

    readonly property bool isCompact: NotificationService.lockScreenStyle === "compact"
    readonly property bool showOnLock: NotificationService.lockScreenEnabled
    readonly property bool showSensitive: NotificationService.lockScreenShowSensitive

    FontLoader {
        id: googleSansFlex
        source: "../../../fonts/GoogleSansFlex.ttf"
    }

    // 1. Top Hero Toggle Pill ("Show on lock screen")

    M3HeroSwitch {
        width: parent.width
        text: "Show on lock screen"
        checked: lockNotifRoot.showOnLock
        onToggled: NotificationService.lockScreenEnabled = !NotificationService.lockScreenEnabled
    }

    // 2. Abstract Color-Shape PC Monitor Illustration Card

    Rectangle {
        width: parent.width
        height: 264
        radius: 26
        color: Colors.surfaceContainerLowest
        opacity: lockNotifRoot.showOnLock ? 1.0 : 0.45

        Behavior on opacity {
            NumberAnimation {
                duration: Animations.expressiveFastEffectsDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveFastEffectsCurve
            }
        }

        Column {
            anchors.centerIn: parent
            width: Math.min(340, parent.width - 48)
            spacing: 0

            // Monitor Outer Frame

            Rectangle {
                width: parent.width
                height: 204
                radius: 18
                color: Colors.outlineVariant

                // Inner Colored Screen (Colors.primary)

                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 4
                    radius: 14
                    color: Colors.primary

                    // Tightly grouped Clock + Date Pill + Notification Shapes in unified Colors.primaryOn

                    Column {
                        anchors.centerIn: parent
                        width: 164
                        spacing: Properties.sys.grid.xs

                        // Centered "09:30" Clock Shape

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "09:30"
                            font.family: googleSansFlex.name
                            font.pixelSize: Properties.fontHeadlineMedium
                            font.weight: Font.Bold
                            color: Colors.primaryOn
                        }

                        // Centered Small Date Pill

                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 58
                            height: 9
                            radius: 4.5
                            color: Colors.primaryOn
                        }

                        // Compact notification preview.

                        Column {
                            visible: lockNotifRoot.showOnLock && lockNotifRoot.isCompact
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: parent.width
                            topPadding: Properties.sys.grid.micro
                            spacing: 5

                            Rectangle {
                                width: parent.width
                                height: 24
                                radius: Properties.sys.shape.small
                                color: Colors.primaryOn
                            }

                            Rectangle {
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: 48
                                height: 9
                                radius: 4.5
                                color: Colors.primaryOn
                            }
                        }

                        // Full notification list preview.

                        Column {
                            visible: lockNotifRoot.showOnLock && !lockNotifRoot.isCompact
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: parent.width
                            topPadding: Properties.sys.grid.micro
                            spacing: Properties.sys.grid.xs

                            Repeater {
                                model: 3

                                Rectangle {
                                    width: parent.width
                                    height: 16
                                    radius: 6
                                    color: Colors.primaryOn
                                }
                            }

                            Rectangle {
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: 48
                                height: 9
                                radius: 4.5
                                color: Colors.primaryOn
                            }
                        }
                    }
                }
            }

            // Monitor Stand Neck

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 40
                height: 14
                color: Colors.outlineVariant
            }

            // Monitor Stand Base

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 112
                height: 6
                radius: 3
                color: Colors.outlineVariant
            }
        }
    }

    // 3. Two Reusable SelectionTileComponent Cards (Compact vs Full list)

    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: Properties.sys.grid.xl

        SelectionTileComponent {
            label: "Compact"
            selected: lockNotifRoot.isCompact
            blocked: !lockNotifRoot.showOnLock
            onClicked: NotificationService.lockScreenStyle = "compact"
            contentDelegate: Column {
                spacing: Properties.sys.grid.xs

                Rectangle {
                    width: 24
                    height: 4
                    radius: 2
                    color: lockNotifRoot.isCompact ? Colors.primary : Colors.surfaceVariantOn
                }

                Rectangle {
                    width: 12
                    height: 4
                    radius: 2
                    color: lockNotifRoot.isCompact ? Colors.primary : Colors.surfaceVariantOn
                }
            }
        }

        SelectionTileComponent {
            label: "Full list"
            selected: !lockNotifRoot.isCompact
            blocked: !lockNotifRoot.showOnLock
            onClicked: NotificationService.lockScreenStyle = "full"
            contentDelegate: Column {
                spacing: 3

                Repeater {
                    model: 5

                    Rectangle {
                        width: 22
                        height: 2.5
                        radius: 1.25
                        color: !lockNotifRoot.isCompact ? Colors.primary : Colors.surfaceVariantOn
                    }
                }
            }
        }
    }

    // Lock screen content settings.

    Column {
        width: parent.width
        spacing: Properties.unionPadding

        Text {
            text: "What to show on lock screen"
            color: Colors.primary
            font.pixelSize: Properties.fontLabelSmall
            font.weight: Font.DemiBold
            leftPadding: Properties.sys.grid.xs
        }

        M3SegmentedItem {
            width: parent.width
            rowIndex: 0
            count: 1
            title: "Show sensitive content"
            hideIcon: true
            showSwitch: true
            blocked: !lockNotifRoot.showOnLock
            checked: lockNotifRoot.showSensitive
            onToggled: NotificationService.lockScreenShowSensitive = !NotificationService.lockScreenShowSensitive
            onClicked: NotificationService.lockScreenShowSensitive = !NotificationService.lockScreenShowSensitive
        }
    }
}
