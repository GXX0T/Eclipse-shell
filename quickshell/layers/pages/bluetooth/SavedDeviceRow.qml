// layers/pages/bluetooth/SavedDeviceRow.qml
import QtQuick
import Quickshell
import Quickshell.Bluetooth
import "../../.."
import "../../../M3"
import "../../../services"
M3SegmentedItem {
    id: rowRoot
    property var deviceData: null

    signal detailsRequested(var device)

    readonly property bool isConnecting: deviceData?.state === BluetoothDeviceState.Connecting
    readonly property bool isConnected: deviceData?.connected ?? false

    title: deviceData?.name || deviceData?.deviceName || "Unknown Device"
    subtitle: {
        if (isConnecting) return "Connecting...";
        if (isConnected) {
            return (deviceData?.batteryAvailable ?? false)
                ? Math.round((deviceData?.battery ?? 0) * 100) + "% battery"
                : "Connected";
        }
        return "";
    }
    iconSource: BluetoothService.deviceIcon(deviceData)
    iconFallback: BluetoothService.deviceFallback(deviceData)
    active: isConnected
    busy: isConnecting
    showChevron: true
    trailingActionIconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("settings_24dp.svg"))
    trailingActionFallback: "\udb81\udc93"

    onClicked: {
        if (!isConnecting && deviceData) {
            BluetoothService.setConnected(deviceData, !isConnected);
        }
    }
    onTrailingActionClicked: rowRoot.detailsRequested(deviceData)
}
