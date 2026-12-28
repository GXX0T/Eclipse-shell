// layers/command_center/CommandCenterHeader.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import "../.."
import "../../config"
import "../../M3"
import "../../services"
Item {
    id: headerRoot

    property bool expanded: false
    property real expandProgress: expanded ? 1.0 : 0.0

    implicitWidth: parent ? parent.width : 400
    implicitHeight: expanded ? Math.round(92 * Properties.displayScale) : Math.round(36 * Properties.displayScale)

    Behavior on implicitHeight {
        NumberAnimation {
            duration: Animations.expressiveDefaultSpatialDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.expressiveDefaultSpatialCurve
        }
    }

    SystemClock {
        id: sysClock
        precision: SystemClock.Minutes
    }

    FontLoader { id: googleSansFlex; source: "../../fonts/GoogleSansFlex.ttf" }

    // Compact header with clock and status icons.
    RowLayout {
        id: compactRow
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        opacity: 1.0 - headerRoot.expandProgress
        visible: opacity > 0.01
        spacing: Properties.unionMargin

        Text {
            text: TimeService.formatLockTime(sysClock.date)
            font.family: googleSansFlex.name
            font.pixelSize: Properties.fontTitleSmall
            font.weight: Font.Bold
            color: Colors.surfaceOn
        }

        Text {
            text: TimeService.formatClockDate(sysClock.date)
            font.family: googleSansFlex.name
            font.pixelSize: Properties.fontTitleSmall
            font.weight: Font.Medium
            color: Colors.surfaceOn
            Layout.fillWidth: true
        }

                // Status icons and battery indicator.
        Row {
            spacing: Math.round(6 * Properties.displayScale)
            Layout.alignment: Qt.AlignVCenter

            Item {
                visible: VpnService.active
                width: Math.round(15 * Properties.displayScale)
                height: Math.round(15 * Properties.displayScale)
                anchors.verticalCenter: parent.verticalCenter
                Image {
                    id: cVpnImg
                    anchors.fill: parent
                    visible: false
                    source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("vpn_key_fill_24dp.svg"))
                    sourceSize: Qt.size(30, 30)
                }
                MultiEffect {
                    anchors.fill: cVpnImg
                    source: cVpnImg
                    autoPaddingEnabled: false
                    colorization: 1.0
                    colorizationColor: Colors.surfaceOn
                }
            }

            // DND indicator
            Item {
                visible: NotificationService.dndEnabled
                width: Math.round(15 * Properties.displayScale); height: Math.round(15 * Properties.displayScale)
                anchors.verticalCenter: parent.verticalCenter
                Image {
                    id: cDndImg; anchors.fill: parent; visible: false
                    source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("do_not_disturb_on_24dp.svg"))
                    sourceSize: Qt.size(30, 30)
                }
                MultiEffect {
                    anchors.fill: cDndImg; source: cDndImg; autoPaddingEnabled: false
                    colorization: 1.0; colorizationColor: Colors.surfaceOn
                }
            }

            // Bluetooth indicator
            Item {
                visible: BluetoothService.enabled
                width: Math.round(15 * Properties.displayScale); height: Math.round(15 * Properties.displayScale)
                anchors.verticalCenter: parent.verticalCenter
                Image {
                    id: cBtImg; anchors.fill: parent; visible: false
                    source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("bluetooth_24dp.svg"))
                    sourceSize: Qt.size(30, 30)
                }
                MultiEffect {
                    anchors.fill: cBtImg; source: cBtImg; autoPaddingEnabled: false
                    colorization: 1.0; colorizationColor: Colors.surfaceOn
                }
            }

            // Wi-Fi indicator
            Item {
                visible: WifiService.enabled
                width: Math.round(15 * Properties.displayScale); height: Math.round(15 * Properties.displayScale)
                anchors.verticalCenter: parent.verticalCenter
                Image {
                    id: cWifiImg; anchors.fill: parent; visible: false
                    source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("wifi_24dp.svg"))
                    sourceSize: Qt.size(30, 30)
                }
                MultiEffect {
                    anchors.fill: cWifiImg; source: cWifiImg; autoPaddingEnabled: false
                    colorization: 1.0; colorizationColor: Colors.surfaceOn
                }
            }

            // Battery indicator.
            M3BatteryIcon {
                visible: BatteryService.hasBattery
                anchors.verticalCenter: parent.verticalCenter
                showPercentage: true
                bodyWidth: 21
                bodyHeight: 11


                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -4
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        Properties.commandCenterOpen = false;
                        Properties.openSettingsRoute("battery", "main");
                    }
                }
            }
        }
    }

    // Expanded header with clock and status details.
    ColumnLayout {
        id: expandedCol
        anchors.fill: parent
        opacity: headerRoot.expandProgress
        visible: opacity > 0.01
        spacing: Properties.unionSpacing

        RowLayout {
            Layout.fillWidth: true

            Text {
                text: TimeService.formatLockTime(sysClock.date)
                font.family: googleSansFlex.name
                font.pixelSize: Properties.fontDisplayMedium
                font.variableAxes: ({ "wdth": 125, "wght": 800 })
                color: Colors.surfaceOn
                Layout.fillWidth: true
            }

            // Active network / host label on top-right
        Row {
            spacing: Math.round(6 * Properties.displayScale)
            Layout.alignment: Qt.AlignVCenter

                Text {
                    text: WifiService.hasConnected ? WifiService.activeSsid : (WifiService.enabled ? "Wi-Fi" : "Offline")
                    font.family: googleSansFlex.name
                    font.pixelSize: Properties.fontLabelLarge
                    font.weight: Font.Medium
                    color: Colors.surfaceOn
                    anchors.verticalCenter: parent.verticalCenter
                }

                Item {
                    width: Math.round(16 * Properties.displayScale); height: Math.round(16 * Properties.displayScale)
                    anchors.verticalCenter: parent.verticalCenter
                    Image {
                        id: expWifiImg; anchors.fill: parent; visible: false
                        source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("wifi_24dp.svg"))
                        sourceSize: Qt.size(32, 32)
                    }
                    MultiEffect {
                        anchors.fill: expWifiImg; source: expWifiImg; autoPaddingEnabled: false
                        colorization: 1.0; colorizationColor: Colors.surfaceOn
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Properties.unionPadding

            Text {
                text: TimeService.formatClockDate(sysClock.date)
                font.family: googleSansFlex.name
                font.pixelSize: Properties.fontTitleSmall
                font.weight: Font.Medium
                color: Colors.surfaceOn
                Layout.fillWidth: true
            }

            // Status icons + Battery capsule + Estimate ("Until 7:45 AM")
            Row {
                spacing: Math.round(8 * Properties.displayScale)

                Item {
                    visible: VpnService.active
                    width: Math.round(15 * Properties.displayScale)
                    height: Math.round(15 * Properties.displayScale)
                    anchors.verticalCenter: parent.verticalCenter
                    Image {
                        id: eVpnImg
                        anchors.fill: parent
                        visible: false
                        source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("vpn_key_fill_24dp.svg"))
                        sourceSize: Qt.size(30, 30)
                    }
                    MultiEffect {
                        anchors.fill: eVpnImg
                        source: eVpnImg
                        autoPaddingEnabled: false
                        colorization: 1.0
                        colorizationColor: Colors.surfaceOn
                    }
                }

                Item {
                    visible: NotificationService.dndEnabled
                    width: Math.round(15 * Properties.displayScale); height: Math.round(15 * Properties.displayScale)
                    anchors.verticalCenter: parent.verticalCenter
                    Image {
                        id: eDndImg; anchors.fill: parent; visible: false
                        source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("do_not_disturb_on_24dp.svg"))
                        sourceSize: Qt.size(30, 30)
                    }
                    MultiEffect {
                        anchors.fill: eDndImg; source: eDndImg; autoPaddingEnabled: false
                        colorization: 1.0; colorizationColor: Colors.surfaceOn
                    }
                }

                Item {
                    visible: BluetoothService.enabled
                    width: Math.round(15 * Properties.displayScale); height: Math.round(15 * Properties.displayScale)
                    anchors.verticalCenter: parent.verticalCenter
                    Image {
                        id: eBtImg; anchors.fill: parent; visible: false
                        source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("bluetooth_24dp.svg"))
                        sourceSize: Qt.size(30, 30)
                    }
                    MultiEffect {
                        anchors.fill: eBtImg; source: eBtImg; autoPaddingEnabled: false
                        colorization: 1.0; colorizationColor: Colors.surfaceOn
                    }
                }

                M3BatteryIcon {
                    visible: BatteryService.hasBattery
                    anchors.verticalCenter: parent.verticalCenter
                    showPercentage: true
                    bodyWidth: 21
                    bodyHeight: 11

                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -4
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            Properties.commandCenterOpen = false;
                            Properties.openSettingsRoute("battery", "main");
                        }
                    }
                }

                Text {
                    visible: BatteryService.hasBattery && BatteryService.timeEstimateText !== ""
                    text: BatteryService.timeEstimateText
                    font.family: googleSansFlex.name
                    font.pixelSize: Properties.fontLabelLarge
                    font.weight: Font.Medium
                    color: Colors.surfaceOn
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
        }
    }
}
