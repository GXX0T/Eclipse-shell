// layers/pages/bluetooth/SavedDevicesView.qml
import QtQuick
import "../../../config"
import "../../../services"
import "."

Column {
    id: root
    signal deviceSelected(var device)

    width: parent ? parent.width : 500
    spacing: Properties.popupListSpacing

    Repeater {
        model: BluetoothService.allKnownDevices

        SavedDeviceRow {
            required property var modelData
            required property int index

            width: root.width
            deviceData: modelData
            rowIndex: index
            count: BluetoothService.allKnownDevices.length
            onDetailsRequested: (dev) => root.deviceSelected(dev)
        }
    }
}
