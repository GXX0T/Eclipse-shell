// layers/pages/display/DarkThemeView.qml
import QtQuick
import Quickshell
import QtQuick.Layouts
import "../../.."
import "../../../config"
import "../../../components"
import "../../../M3"
import "../../../services"
Column {
    id: darkThemeRoot
    property var settingsRoot: null
    width: parent ? parent.width : 540
    spacing: Properties.sys.grid.xl

    // Description
    Text {
        width: parent.width
        text: "Dark theme uses a black background to help keep battery alive longer on some screens."
        color: Colors.surfaceVariantOn
        font.pixelSize: Properties.fontBodySmall
        wrapMode: Text.WordWrap
        leftPadding: Properties.sys.grid.xs
        rightPadding: Properties.sys.grid.xs
    }

    // Hero Toggle Pill ("Use Dark theme")
    M3HeroSwitch {
        width: parent.width
        text: "Use Dark theme"
        checked: DisplayService.darkTheme
        onToggled: DisplayService.darkTheme = !DisplayService.darkTheme
    }

    // Schedule Section: transforms into a 3-item segmented list when enabled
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
                count: DisplayService.darkThemeScheduleEnabled ? 3 : 1
                title: "Turns on at custom time"
                subtitle: DisplayService.darkThemeScheduleEnabled
                    ? ("Daily, " + TimeService.formatRange(DisplayService.darkThemeStartHour, DisplayService.darkThemeStartMinute, DisplayService.darkThemeEndHour, DisplayService.darkThemeEndMinute))
                    : "Off"
                iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("schedule_24dp.svg"))
                iconFallback: "  "
                plainIcon: true
                badgeIconColor: Colors.surfaceVariantOn
                showSwitch: true
                checked: DisplayService.darkThemeScheduleEnabled
                onToggled: DisplayService.darkThemeScheduleEnabled = !DisplayService.darkThemeScheduleEnabled
                onClicked: DisplayService.darkThemeScheduleEnabled = !DisplayService.darkThemeScheduleEnabled
            }

            M3SegmentedItem {
                visible: DisplayService.darkThemeScheduleEnabled
                width: parent.width
                rowIndex: 1
                count: 3
                title: "Start time"
                subtitle: TimeService.formatTime(DisplayService.darkThemeStartHour, DisplayService.darkThemeStartMinute)
                hideIcon: true
                onClicked: {
                    if (darkThemeRoot.settingsRoot && darkThemeRoot.settingsRoot.openTimePicker) {
                        darkThemeRoot.settingsRoot.openTimePicker({
                            title: "Select start time",
                            hour24: DisplayService.darkThemeStartHour,
                            minute: DisplayService.darkThemeStartMinute,
                            use24Hour: TimeService.use24Hour,
                            onAccepted: (h24, m) => {
                                DisplayService.darkThemeStartHour = h24;
                                DisplayService.darkThemeStartMinute = m;
                            }
                        });
                    }
                }
            }

            M3SegmentedItem {
                visible: DisplayService.darkThemeScheduleEnabled
                width: parent.width
                rowIndex: 2
                count: 3
                title: "End time"
                subtitle: TimeService.formatTime(DisplayService.darkThemeEndHour, DisplayService.darkThemeEndMinute)
                hideIcon: true
                onClicked: {
                    if (darkThemeRoot.settingsRoot && darkThemeRoot.settingsRoot.openTimePicker) {
                        darkThemeRoot.settingsRoot.openTimePicker({
                            title: "Select end time",
                            hour24: DisplayService.darkThemeEndHour,
                            minute: DisplayService.darkThemeEndMinute,
                            use24Hour: TimeService.use24Hour,
                            onAccepted: (h24, m) => {
                                DisplayService.darkThemeEndHour = h24;
                                DisplayService.darkThemeEndMinute = m;
                            }
                        });
                    }
                }
            }
        }
    }
}
