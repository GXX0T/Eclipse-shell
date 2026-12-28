// layers/pages/network/SavedNetworksView.qml
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../../.."
import "../../../config"
import "../../../M3"
import "../../../services"
Column {
    id: savedRoot
    width: parent ? parent.width : 540
    spacing: Properties.unionMargin

    property var profiles: []

    signal networkSelected(string ssid, bool isConnected)

    function refresh() {
        listProc.lines = [];
        listProc.running = true;
    }

    onVisibleChanged: {
        if (visible) refresh();
    }

    Component.onCompleted: refresh()

    Process {
        id: listProc
        property var lines: []
        command: [
            "sh", "-c",
            "nmcli -t -f NAME,TYPE,AUTOCONNECT,ACTIVE connection show 2>/dev/null | " +
            "awk -F: '$2==\"802-11-wireless\" { " +
            "  cmd=\"nmcli -g 802-11-wireless-security.key-mgmt connection show \\\"\" $1 \"\\\" 2>/dev/null\"; " +
            "  cmd | getline sec; close(cmd); " +
            "  print $1 \"\\t\" $3 \"\\t\" $4 \"\\t\" sec; " +
            "}'"
        ]
        stdout: SplitParser {
            onRead: (line) => {
                const t = line.trim();
                if (t.length > 0) listProc.lines.push(t);
            }
        }
        onExited: {
            const out = [];
            for (let i = 0; i < lines.length; ++i) {
                const p = lines[i].split("\t");
                const ssid = p[0] || "";
                const autoConn = (p[1] || "yes") === "yes";
                const active = (p[2] || "no") === "yes";
                const keyMgmt = (p[3] || "").trim();
                if (ssid.length > 0) {
                    out.push({
                        ssid: ssid,
                        autoConnect: autoConn,
                        active: active,
                        secured: keyMgmt.length > 0 && keyMgmt !== "none"
                    });
                }
            }
            savedRoot.profiles = out;
            lines = [];
        }
    }

    Column {
        width: parent.width
        spacing: Properties.popupListSpacing

        Repeater {
            model: savedRoot.profiles

            M3SegmentedItem {
                required property var modelData
                required property int index

                width: parent.width
                rowIndex: index
                count: savedRoot.profiles.length
                title: modelData.ssid
                subtitle: {
                    if (modelData.active) return "Connected";
                    return modelData.autoConnect ? "Saved" : "Auto-connect is off";
                }
                iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("wifi_24dp.svg"))
                plainIcon: true
                badgeIconColor: modelData.active ? Colors.primary : Colors.surfaceVariantOn
                trailingIconSource: modelData.secured ? WifiService.lockIcon() : ""
                showChevron: true
                onClicked: savedRoot.networkSelected(modelData.ssid, modelData.active)
            }
        }
    }

    Text {
        visible: savedRoot.profiles.length === 0
        width: parent.width
        topPadding: Properties.sys.grid.xl
        text: "No saved Wi-Fi networks"
        color: Colors.outline
        font.pixelSize: Properties.fontBodyMedium
        horizontalAlignment: Text.AlignHCenter
    }
}
