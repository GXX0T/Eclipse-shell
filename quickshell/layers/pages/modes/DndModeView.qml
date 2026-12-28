// layers/pages/modes/DndModeView.qml
import QtQuick
import Quickshell
import QtQuick.Layouts
import "../../.."
import "../../../config"
import "../../../components"
import "../../../M3"
import "../../../services"
Column {
    id: dndView
    property var settingsRoot: null
    width: parent ? parent.width : 540
    spacing: Properties.sys.grid.xl

    // Hero Toggle Pill ("Turn on now" / "On")
    M3HeroSwitch {
        width: parent.width
        text: NotificationService.dndEnabled ? "On" : "Turn on now"
        checked: NotificationService.dndEnabled
        onToggled: {
            NotificationService.dndEnabled = !NotificationService.dndEnabled;
            if (NotificationService.dndEnabled) NotificationService.activeToasts = [];
        }
    }

    // Schedule Section
    Column {
        width: parent.width
        spacing: Properties.unionPadding

        Text {
            text: "Schedule"
            color: Colors.primary
            font.pixelSize: Properties.fontLabelSmall
            font.weight: Font.DemiBold
            leftPadding: Properties.sys.grid.xs
        }

        Column {
            width: parent.width
            spacing: Properties.popupListSpacing

            M3SegmentedItem {
                width: parent.width
                rowIndex: 0
                count: NotificationService.dndScheduleEnabled ? 3 : 1
                title: "Automatic schedule"
                subtitle: NotificationService.dndScheduleEnabled
                    ? ("Daily, " + TimeService.formatRange(NotificationService.dndStartHour, NotificationService.dndStartMinute, NotificationService.dndEndHour, NotificationService.dndEndMinute))
                    : "Off"
                iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("schedule_24dp.svg"))
                iconFallback: "  "
                plainIcon: true
                badgeIconColor: Colors.surfaceVariantOn
                showSwitch: true
                checked: NotificationService.dndScheduleEnabled
                onToggled: NotificationService.dndScheduleEnabled = !NotificationService.dndScheduleEnabled
                onClicked: NotificationService.dndScheduleEnabled = !NotificationService.dndScheduleEnabled
            }

            M3SegmentedItem {
                visible: NotificationService.dndScheduleEnabled
                width: parent.width
                rowIndex: 1
                count: 3
                title: "Start time"
                subtitle: TimeService.formatTime(NotificationService.dndStartHour, NotificationService.dndStartMinute)
                hideIcon: true
                onClicked: {
                    if (dndView.settingsRoot && dndView.settingsRoot.openTimePicker) {
                        dndView.settingsRoot.openTimePicker({
                            title: "Select start time",
                            hour24: NotificationService.dndStartHour,
                            minute: NotificationService.dndStartMinute,
                            use24Hour: TimeService.use24Hour,
                            onAccepted: (h24, m) => {
                                NotificationService.dndStartHour = h24;
                                NotificationService.dndStartMinute = m;
                            }
                        });
                    }
                }
            }

            M3SegmentedItem {
                visible: NotificationService.dndScheduleEnabled
                width: parent.width
                rowIndex: 2
                count: 3
                title: "End time"
                subtitle: TimeService.formatTime(NotificationService.dndEndHour, NotificationService.dndEndMinute)
                hideIcon: true
                onClicked: {
                    if (dndView.settingsRoot && dndView.settingsRoot.openTimePicker) {
                        dndView.settingsRoot.openTimePicker({
                            title: "Select end time",
                            hour24: NotificationService.dndEndHour,
                            minute: NotificationService.dndEndMinute,
                            use24Hour: TimeService.use24Hour,
                            onAccepted: (h24, m) => {
                                NotificationService.dndEndHour = h24;
                                NotificationService.dndEndMinute = m;
                            }
                        });
                    }
                }
            }
        }
    }
}
