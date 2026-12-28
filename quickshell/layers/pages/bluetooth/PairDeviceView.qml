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
    property string hostDeviceName: "This device"
    width: parent ? parent.width : 500
    spacing: Properties.sys.grid.lg

    // Device name card
    Rectangle {
        width: parent.width
        height: 64
        radius: Properties.popupItemOuterRadius
        color: Qt.alpha(Colors.secondary, 0.10)

        Column {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: Properties.popupItemPadding + 6
            anchors.rightMargin: Properties.popupItemPadding
            anchors.verticalCenter: parent.verticalCenter
            spacing: Properties.sys.grid.micro

            Text {
                text: "Device name"
                color: Colors.surfaceOn
                font.pixelSize: Properties.fontBodyMedium
                font.weight: Font.Medium
            }

            Text {
                text: root.hostDeviceName
                color: Colors.outline
                font.pixelSize: Properties.fontBodySmall
            }
        }
    }

    // Available devices header + M3CircularProgressIndicator
    RowLayout {
        width: parent.width

        Text {
            Layout.fillWidth: true
            text: "Available devices"
            color: Colors.primary
            font.pixelSize: Properties.fontLabelSmall
            font.weight: Font.DemiBold
            leftPadding: Properties.sys.grid.xs
        }

        M3CircularProgressIndicator {
            Layout.preferredWidth: 18
            Layout.preferredHeight: 18
            Layout.rightMargin: 4
            size: 18
            strokeWidth: 2.2
            color: Colors.primary
            running: BluetoothService.discovering
            visible: BluetoothService.discovering
        }
    }

    // Discovered devices
    Column {
        visible: BluetoothService.nearbyDevices.length > 0
        width: parent.width
        spacing: Properties.popupListSpacing

        Repeater {
            model: BluetoothService.nearbyDevices

            M3SegmentedItem {
                required property var modelData
                required property int index
                readonly property bool isPairing: (modelData?.pairing ?? false) || modelData?.state === BluetoothDeviceState.Connecting

                width: parent.width
                rowIndex: index
                count: BluetoothService.nearbyDevices.length
                title: modelData?.name || modelData?.deviceName || "Unknown Device"
                subtitle: isPairing ? "Pairing..." : "Tap to pair"
                iconSource: BluetoothService.deviceIcon(modelData)
                iconFallback: BluetoothService.deviceFallback(modelData)
                busy: isPairing
                onClicked: if (!isPairing) BluetoothService.pair(modelData)
            }
        }
    }

    // Adapter Bluetooth address footer
    Column {
        visible: (BluetoothService.adapter?.address || "").length > 0
        width: parent.width
        topPadding: Properties.unionPadding
        leftPadding: Properties.sys.grid.xs
        spacing: Properties.unionPadding

        Item {
            width: 20
            height: 20

            Image {
                id: infoImg
                anchors.fill: parent
                visible: false
                sourceSize: Qt.size(width * 2, height * 2)
                source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("info_fill_24dp.svg"))
            }

            MultiEffect {
                anchors.fill: infoImg
                source: infoImg
                visible: infoImg.status === Image.Ready
                autoPaddingEnabled: false
                colorization: 1.0
                colorizationColor: Colors.outline
            }
        }

        Text {
            width: parent.width
            text: "Device's Bluetooth address: " + (BluetoothService.adapter?.address || "")
            color: Colors.outline
            font.pixelSize: Properties.fontBodySmall
            wrapMode: Text.WordWrap
        }
    }
}
