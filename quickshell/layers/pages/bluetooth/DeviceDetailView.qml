// layers/pages/bluetooth/DeviceDetailView.qml
import QtQuick
import Quickshell
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell.Bluetooth
import "../../.."
import "../../../config"
import "../../../components"
import "../../../M3"
import "../../../services"
Column {
    id: root
    property var device: null
    signal forgotten()

    width: parent ? parent.width : 500
    spacing: Properties.sys.grid.xl
    topPadding: Properties.unionPadding

    readonly property bool devConnected: device?.connected ?? false
    readonly property bool devBusy: device?.state === BluetoothDeviceState.Connecting
    readonly property bool hasBattery: device?.batteryAvailable ?? false
    readonly property real batteryRatio: Math.max(0.0, Math.min(1.0, device?.battery ?? 0.0))
    readonly property int batteryPct: Math.round(batteryRatio * 100)
    readonly property string devAddress: (device?.address || "").trim()

    onBatteryRatioChanged: batteryCanvas.requestPaint()
    onHasBatteryChanged: batteryCanvas.requestPaint()

    // Title & status
    Column {
        width: parent.width
        spacing: Properties.sys.grid.xs

        Text {
            width: parent.width
            text: root.device?.name || root.device?.deviceName || "Unknown Device"
            color: Colors.surfaceOn
            font.pixelSize: Properties.fontTitleLarge
            font.weight: Font.Medium
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
        }

        Text {
            visible: root.devConnected || root.devBusy
            width: parent.width
            text: root.devBusy ? "Connecting..." : "Active"
            color: Colors.outline
            font.pixelSize: Properties.fontBodySmall
            horizontalAlignment: Text.AlignHCenter
        }
    }

    // Hero badge + battery ring
    Column {
        width: parent.width
        spacing: Properties.unionPadding

        Item {
            width: 128
            height: 128
            anchors.horizontalCenter: parent.horizontalCenter

            Canvas {
                id: batteryCanvas
                visible: root.hasBattery
                anchors.fill: parent
                antialiasing: true

                onPaint: {
                    const ctx = getContext("2d");
                    ctx.reset();
                    const cx = width * 0.5;
                    const cy = height * 0.5;
                    const radius = 51.0;
                    const gapRad = (48 * Math.PI) / 180;
                    const startAngle = -Math.PI / 2 + gapRad * 0.5;
                    const fullSweep = (Math.PI * 2) - gapRad;

                    ctx.lineWidth = 6.0;
                    ctx.lineCap = "round";

                    ctx.beginPath();
                    ctx.strokeStyle = Qt.rgba(Colors.surfaceOn.r, Colors.surfaceOn.g, Colors.surfaceOn.b, 0.16);
                    ctx.arc(cx, cy, radius, startAngle, startAngle + fullSweep, false);
                    ctx.stroke();

                    if (root.batteryRatio > 0.01) {
                        ctx.beginPath();
                        ctx.strokeStyle = root.batteryPct <= 20 ? Colors.error : "#66BB6A";
                        ctx.arc(cx, cy, radius, startAngle, startAngle + fullSweep * root.batteryRatio, false);
                        ctx.stroke();
                    }
                }
            }

            Rectangle {
                width: root.hasBattery ? 88 : 96
                height: root.hasBattery ? 88 : 96
                radius: width / 2
                anchors.centerIn: parent
                color: root.devConnected ? Colors.primaryContainer : Colors.secondaryContainer

                Item {
                    anchors.centerIn: parent
                    width: 40
                    height: 40

                    Image {
                        id: heroDevImg
                        anchors.fill: parent
                        visible: false
                        sourceSize: Qt.size(width * 2, height * 2)
                        source: BluetoothService.deviceIcon(root.device)
                    }

                    MultiEffect {
                        anchors.fill: heroDevImg
                        source: heroDevImg
                        visible: heroDevImg.status === Image.Ready
                        autoPaddingEnabled: false
                        colorization: 1.0
                        colorizationColor: root.devConnected ? Colors.primaryContainerOn : Colors.secondaryContainerOn
                    }

                    Text {
                        anchors.fill: parent
                        visible: heroDevImg.status !== Image.Ready
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        text: BluetoothService.deviceFallback(root.device)
                        color: root.devConnected ? Colors.primaryContainerOn : Colors.secondaryContainerOn
                        font.pixelSize: 38
                    }
                }
            }

            Rectangle {
                visible: root.hasBattery
                z: 2
                width: 30
                height: 30
                radius: 15
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: -51.0
                border.width: 2.5
                border.color: Colors.surface
                color: root.batteryPct <= 20 ? Colors.error : "#66BB6A"

                Item {
                    anchors.centerIn: parent
                    width: 18
                    height: 18

                    Image {
                        id: batCapImg
                        anchors.fill: parent
                        visible: false
                        sourceSize: Qt.size(width * 2, height * 2)
                        source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("battery_full_24dp.svg"))
                    }

                    MultiEffect {
                        anchors.fill: batCapImg
                        source: batCapImg
                        visible: batCapImg.status === Image.Ready
                        autoPaddingEnabled: false
                        colorization: 1.0
                        colorizationColor: "#003910"
                    }
                }
            }
        }

        Text {
            visible: root.hasBattery
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.batteryPct + "%"
            color: Colors.surfaceOn
            font.pixelSize: Properties.fontBodyMedium
            font.weight: Font.Medium
        }
    }

    // Forget & Connect / Disconnect Pill Buttons (via M3HeroActionButton)
    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 56

        M3HeroActionButton {
            label: "Forget"
            iconFallback: "\udb80\uddb4"
            onClicked: {
                if (root.device) {
                    BluetoothService.forget(root.device);
                    root.forgotten();
                }
            }
        }

        M3HeroActionButton {
            label: root.devBusy ? "Connecting" : (root.devConnected ? "Disconnect" : "Connect")
            iconSource: root.devConnected ? Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("close_24dp.svg")) : Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("add_24dp.svg"))
            iconFallback: root.devConnected ? "\u2715" : "+"
            blocked: root.devBusy
            onClicked: {
                if (!root.devBusy && root.device) {
                    BluetoothService.setConnected(root.device, !root.devConnected);
                }
            }
        }
    }

    // MAC address footer
    Column {
        visible: root.devAddress.length > 0
        width: parent.width
        topPadding: Properties.unionMargin
        leftPadding: Properties.sys.grid.xs
        spacing: Properties.unionPadding

        Item {
            width: 20
            height: 20

            Image {
                id: addrInfoImg
                anchors.fill: parent
                visible: false
                sourceSize: Qt.size(width * 2, height * 2)
                source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("info_fill_24dp.svg"))
            }

            MultiEffect {
                anchors.fill: addrInfoImg
                source: addrInfoImg
                visible: addrInfoImg.status === Image.Ready
                autoPaddingEnabled: false
                colorization: 1.0
                colorizationColor: Colors.outline
            }
        }

        Text {
            width: parent.width
            text: "Device's Bluetooth address: " + root.devAddress
            color: Colors.outline
            font.pixelSize: Properties.fontBodySmall
            wrapMode: Text.WordWrap
        }
    }
}
