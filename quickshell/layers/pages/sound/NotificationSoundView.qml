// layers/pages/sound/NotificationSoundView.qml
import QtQuick
import Quickshell
import Quickshell.Io
import "../../.."
import "../../../config"
import "../../../M3"
import "../../../services"
Column {
    id: soundPickerRoot
    width: parent ? parent.width : 540
    spacing: Properties.sys.grid.lg

    onVisibleChanged: {
        if (visible) {
            NotificationService.scanNotificationSounds();
        } else {
            NotificationService.stopPreviewSound();
        }
    }

    Process {
        id: openDolphinProc
        command: [
            "sh", "-c",
            "mkdir -p \"$1\" && exec dolphin \"$1\"",
            "sh", NotificationService.notificationSoundsDir
        ]
        onExited: NotificationService.scanNotificationSounds()
    }

    Text {
        visible: NotificationService.availableNotificationSounds.length === 0
        width: parent.width
        text: "No sound files found in sounds/notification/"
        color: Colors.surfaceVariantOn
        font.pixelSize: Properties.fontBodyMedium
        wrapMode: Text.WordWrap
    }

    Column {
        visible: NotificationService.availableNotificationSounds.length > 0
        width: parent.width
        spacing: Properties.popupListSpacing

        Repeater {
            model: NotificationService.availableNotificationSounds

            M3SegmentedItem {
                required property var modelData
                required property int index

                width: parent.width
                rowIndex: index
                count: NotificationService.availableNotificationSounds.length
                title: modelData.label
                hideIcon: true
                showRadio: true
                radioSelected: NotificationService.notificationSound === modelData.path
                onClicked: NotificationService.setNotificationSound(modelData.path, true)
            }
        }
    }

    M3PillButton {
        text: "Add sounds"
        iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("add_24dp.svg"))
        iconFallback: "+"
        variant: "filled"
        onClicked: {
            if (!openDolphinProc.running) {
                openDolphinProc.running = true;
            }
        }
    }

}
