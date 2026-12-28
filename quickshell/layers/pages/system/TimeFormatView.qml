// layers/pages/system/TimeFormatView.qml
import QtQuick
import "../../.."
import "../../../config"
import "../../../components"
import "../../../M3"
import "../../../services"

Column {
    id: fmtRoot
    width: parent ? parent.width : 540
    spacing: Properties.sys.grid.xl

    readonly property var formatOptions: [
        {
            is24Hour: false,
            title: "12-hour format",
            subtitle: "1:00 PM"
        },
        {
            is24Hour: true,
            title: "24-hour format",
            subtitle: "13:00"
        }
    ]

    Column {
        id: fmtList
        width: parent.width
        spacing: Properties.popupListSpacing

        Repeater {
            model: fmtRoot.formatOptions

            M3SegmentedItem {
                required property var modelData
                required property int index

                width: fmtList.width
                rowIndex: index
                count: fmtRoot.formatOptions.length
                title: modelData.title
                subtitle: modelData.subtitle
                hideIcon: true
                showRadio: true
                radioSelected: TimeService.use24Hour === modelData.is24Hour
                onClicked: TimeService.use24Hour = modelData.is24Hour
            }
        }
    }
}
