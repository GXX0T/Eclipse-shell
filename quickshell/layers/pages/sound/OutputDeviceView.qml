// layers/pages/sound/OutputDeviceView.qml
import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../.."
import "../../../config"
import "../../../M3"
import "../../../services"
Column {
    id: outputRoot
    width: parent ? parent.width : 540
    spacing: Properties.sys.grid.xl

    // Available audio output devices
    Column {
        width: parent.width
        spacing: Properties.unionPadding

        Text {
            text: "Output devices"
            color: Colors.primary
            font.pixelSize: Properties.fontLabelSmall
            font.weight: Font.DemiBold
            leftPadding: Properties.sys.grid.xs
        }

        Column {
            id: devicesStack
            width: parent.width
            spacing: Properties.popupListSpacing

            readonly property var list: AudioService.outputDevices

            Repeater {
                model: devicesStack.list

                M3SegmentedItem {
                    required property var modelData
                    required property int index

                    readonly property bool isSelected: AudioService.sink && modelData && AudioService.sink.id === modelData.id

                    width: devicesStack.width
                    rowIndex: index
                    count: devicesStack.list.length
                    title: AudioService.deviceLabel(modelData)
                    subtitle: isSelected ? "Active" : ""
                    iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + (AudioService.deviceIcon(modelData)))
                    iconFallback: "  "
                    active: isSelected
                    showRadio: true
                    radioSelected: isSelected
                    onClicked: AudioService.setDefaultOutput(modelData)
                }
            }
        }

        Text {
            visible: devicesStack.list.length === 0
            width: parent.width
            topPadding: Properties.sys.grid.lg
            text: "No audio output devices found"
            color: Colors.outline
            font.pixelSize: Properties.fontBodyMedium
            horizontalAlignment: Text.AlignHCenter
        }
    }

    // Shortcut to pair / connect Bluetooth audio devices
    M3SegmentedItem {
        width: parent.width
        rowIndex: 0
        count: 1
        title: "Pair new device"
        subtitle: "Open Bluetooth settings"
        iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("add_24dp.svg"))
        iconFallback: "+"
        showChevron: true
        onClicked: Properties.openSettingsRoute("bluetooth", "main", null)
    }
}
