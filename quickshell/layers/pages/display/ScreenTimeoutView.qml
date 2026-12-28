// layers/pages/display/ScreenTimeoutView.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import "../../.."
import "../../../config"
import "../../../M3"
import "../../../services"
import "../../../utils"

Column {
    id: timeoutRoot
    width: parent ? parent.width : 540
    spacing: Properties.sys.grid.xl

    readonly property var timeoutOptions: [
        { label: "15 seconds", seconds: 15 },
        { label: "30 seconds", seconds: 30 },
        { label: "1 minute", seconds: 60 },
        { label: "2 minutes", seconds: 120 },
        { label: "5 minutes", seconds: 300 },
        { label: "10 minutes", seconds: 600 },
        { label: "30 minutes", seconds: 1800 }
    ]

    // Segmented Radio List of Timeout Durations
    Column {
        width: parent.width
        spacing: Properties.popupListSpacing

        Repeater {
            model: timeoutRoot.timeoutOptions

            M3SegmentedItem {
                required property var modelData
                required property int index

                readonly property bool isSelected: DisplayService.screenTimeoutSeconds === modelData.seconds

                width: timeoutRoot.width
                rowIndex: index
                count: timeoutRoot.timeoutOptions.length
                title: modelData.label
                hideIcon: true
                active: isSelected
                showRadio: true
                radioSelected: isSelected
                onClicked: DisplayService.screenTimeoutSeconds = modelData.seconds
            }
        }
    }
}
