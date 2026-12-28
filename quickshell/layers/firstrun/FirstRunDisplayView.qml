import QtQuick
import "components"
import Quickshell
import Quickshell.Io
import "../../config"
import "../../M3"
import "../../services"

Item {
    id: root
    property string kbFullName: "English (US)"
    property bool kbHasMultiple: false
    signal backRequested()
    signal nextRequested()

    Component.onCompleted: kbProbeProc.running = true
    Process {
        id: kbProbeProc
        command: ["python3", "-c",
            "import json, subprocess\n" +
            "try:\n" +
            "    data = json.loads(subprocess.check_output(['hyprctl', '-j', 'devices'], text=True))\n" +
            "    kbs = data.get('keyboards', [])\n" +
            "    main = next((k for k in kbs if k.get('main')), kbs[0] if kbs else {})\n" +
            "    print(json.dumps({'name': main.get('active_keymap', 'English (US)'), 'multi': ',' in main.get('layout', '')}))\n" +
            "except Exception:\n" +
            "    print(json.dumps({'name': 'English (US)', 'multi': False}))\n"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const info = JSON.parse(this.text || "{}");
                    root.kbFullName = info.name || "English (US)";
                    root.kbHasMultiple = Boolean(info.multi);
                } catch (e) {}
            }
        }
    }

    Item {
        anchors.fill: parent
        Column {
            id: topCol
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            spacing: 10
            Text { width: parent.width; text: "Display & input"; color: "#E3E3E3"; font.pixelSize: 32; wrapMode: Text.WordWrap }
            Text { width: parent.width; text: "Configure your clock, Night Light, and keyboard layout switching."; color: "#C4C7C5"; font.pixelSize: 15; wrapMode: Text.WordWrap }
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
                    checked: TimeService.use24Hour
                    title: "24-hour clock"
                    subtitle: checked ? "Showing 24-hour time" : "Showing 12-hour AM/PM time"
                    onToggled: TimeService.use24Hour = !TimeService.use24Hour
                }
                FirstRunToggleRow {
                    width: parent.width
                    rowIndex: 1
                    count: 2
                    showSwitch: true
                    checked: DisplayService.nightLightEnabled
                    title: "Night Light"
                    subtitle: DisplayService.nightLightSubtitle
                    onToggled: DisplayService.nightLightEnabled = !DisplayService.nightLightEnabled
                }
            }
            FirstRunToggleRow {
                width: parent.width
                rowIndex: 0
                count: 1
                title: "Keyboard layout: " + root.kbFullName
                subtitle: root.kbHasMultiple ? "Tap to test cycling layouts (Win + Space)" : "Single layout configured"
                onClicked: {
                    if (root.kbHasMultiple) {
                        Quickshell.execDetached(["hyprctl", "switchxkblayout", "all", "next"]);
                        kbProbeProc.running = true;
                    }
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
