// layers/pages/wellbeing/AppActivityView.qml
import QtQuick
import Quickshell
import "../../.."
import "../../../config"
import "../../../M3"
import "../../../services"
Column {
    id: activityView
    property var settingsRoot: null
    width: parent ? parent.width : 540
    spacing: Properties.sys.grid.xl

    Column {
        width: parent.width
        spacing: Properties.unionPadding

        Text {
            text: "Screen time breakdown"
            color: Colors.primary
            font.pixelSize: Properties.fontLabelSmall
            font.weight: Font.DemiBold
            leftPadding: Properties.sys.grid.xs
        }

        Text {
            visible: WellbeingService.appUsageList.length === 0
            width: parent.width
            text: "No app activity recorded yet today."
            color: Colors.surfaceVariantOn
            font.pixelSize: Properties.fontBodyMedium
            leftPadding: Properties.sys.grid.xs
        }

        Column {
            width: parent.width
            spacing: Properties.popupListSpacing

            Repeater {
                model: WellbeingService.appUsageList

                M3SegmentedItem {
                    required property var modelData
                    required property int index

                    width: parent.width
                    rowIndex: index
                    count: WellbeingService.appUsageList.length
                    title: modelData.name
                    subtitle: WellbeingService.formatDuration(modelData.seconds)
                    iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("schedule_24dp.svg"))
                    badgeColor: Qt.alpha(modelData.color, 0.22)
                    badgeIconColor: modelData.color
                }
            }
        }
    }
}
