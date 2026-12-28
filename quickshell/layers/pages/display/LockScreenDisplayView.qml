// layers/pages/display/LockScreenDisplayView.qml
import QtQuick
import "../../.."
import "../../../config"
import "../../../M3"
import "../../../services"

Column {
    id: lockDisplayRoot
    property var settingsRoot: null
    width: parent ? parent.width : 540
    spacing: Properties.sys.grid.xl

    // Group: What to show
    Column {
        width: parent.width
        spacing: Properties.unionPadding

        Text {
            text: "What to show"
            color: Colors.primary
            font.pixelSize: Properties.fontLabelSmall
            font.weight: Font.DemiBold
            leftPadding: Properties.sys.grid.xs
        }

        Column {
            width: parent.width
            spacing: Properties.popupListSpacing

            // Link to lock screen notification settings.
            M3SegmentedItem {
                width: parent.width
                rowIndex: 0
                count: 2
                title: "Notifications on lock screen"
                subtitle: {
                    if (!NotificationService.lockScreenEnabled) return "Don't show any notifications";
                    return NotificationService.lockScreenShowSensitive
                        ? "Show all notification content"
                        : "Show sensitive content only when unlocked";
                }
                hideIcon: true
                showChevron: true
                onClicked: Properties.openSettingsRoute("notifications", "lockscreen", null)
            }

            // 2. Add text on lock screen (opens Material 3 TextInputDialog)
            M3SegmentedItem {
                width: parent.width
                rowIndex: 1
                count: 2
                title: "Add text on lock screen"
                subtitle: DisplayService.lockScreenText.length > 0 ? DisplayService.lockScreenText : "None"
                hideIcon: true
                onClicked: {
                    if (lockDisplayRoot.settingsRoot && lockDisplayRoot.settingsRoot.openTextInput) {
                        lockDisplayRoot.settingsRoot.openTextInput({
                            title: "Add text on lock screen",
                            text: DisplayService.lockScreenText,
                            placeholder: "Enter lock screen message",
                            onAccepted: (val) => {
                                DisplayService.lockScreenText = val;
                            }
                        });
                    }
                }
            }
        }
    }
}
