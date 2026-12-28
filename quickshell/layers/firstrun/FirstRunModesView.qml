import QtQuick
import "components"
import Quickshell
import "../../config"
import "../../M3"
import "../../services"

Item {
    id: root
    signal backRequested()
    signal nextRequested()

    Item {
        anchors.fill: parent
        Column {
            id: topCol
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            spacing: 10
            Text { width: parent.width; text: "Modes & sound"; color: "#E3E3E3"; font.pixelSize: 32; wrapMode: Text.WordWrap }
            Text { width: parent.width; text: "Set up Game Mode, lock screen alerts, and your notification chime."; color: "#C4C7C5"; font.pixelSize: 15; wrapMode: Text.WordWrap }
        }
        Column {
            anchors.top: topCol.bottom
            anchors.topMargin: 24
            anchors.left: parent.left
            anchors.right: parent.right
            spacing: 14
            Column {
                width: parent.width
                spacing: Properties.popupListSpacing
                FirstRunToggleRow {
                    width: parent.width
                    rowIndex: 0
                    count: 2
                    showSwitch: true
                    checked: GameService.autoEnable
                    title: "Automatic Game Mode"
                    subtitle: "Suppresses non-critical popups while gaming"
                    onToggled: GameService.setAutoEnable(!GameService.autoEnable)
                }
                FirstRunToggleRow {
                    width: parent.width
                    rowIndex: 1
                    count: 2
                    showSwitch: true
                    checked: NotificationService.lockScreenEnabled
                    title: "Lock screen notifications"
                    subtitle: "Show incoming alerts while locked"
                    onToggled: NotificationService.lockScreenEnabled = !NotificationService.lockScreenEnabled
                }
            }
            FirstRunToggleRow {
                width: parent.width
                rowIndex: 0
                count: 1
                title: "Preview notification chime"
                subtitle: AudioService.notificationSoundName + " • " + Math.round(AudioService.notificationVolume * 100) + "%"
                onClicked: {
                    if (AudioService.notificationMuted) AudioService.notificationMuted = false;
                    if (AudioService.notificationVolume < 0.1) AudioService.setNotificationVolume(0.85);
                    Quickshell.execDetached([
                        "python3", "-c",
                        "import os, subprocess, sys\n" +
                        "vol, base = sys.argv[1], sys.argv[2]\n" +
                        "candidates = [base + '/sounds/notification.mp3', base + '/sounds/notification/notification.mp3']\n" +
                        "ndir = base + '/sounds/notification'\n" +
                        "if os.path.isdir(ndir):\n" +
                        "    for f in sorted(os.listdir(ndir)):\n" +
                        "        candidates.append(os.path.join(ndir, f))\n" +
                        "hit = next((p for p in candidates if os.path.isfile(p)), '')\n" +
                        "if hit:\n" +
                        "    subprocess.Popen(['pw-play', '--volume', vol, hit])\n",
                        String(AudioService.notificationVolume),
                        Quickshell.shellDir
                    ]);
                }
            }
        }
        Row {
            width: parent.width
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            spacing: 12
            FirstRunButton { width: Math.floor((parent.width - 12) / 2); text: "Back"; variant: "outlined"; onClicked: root.backRequested() }
            FirstRunButton { width: Math.floor((parent.width - 12) / 2); text: "Next"; variant: "filled"; onClicked: root.nextRequested() }
        }
    }
}
