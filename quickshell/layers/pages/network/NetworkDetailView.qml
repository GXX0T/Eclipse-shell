// layers/pages/network/NetworkDetailView.qml
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../../.."
import "../../../config"
import "../../../M3"
import "../../../services"
Column {
    id: detailRoot
    width: parent ? parent.width : 540
    spacing: Properties.sys.grid.xl
    topPadding: Properties.unionPadding

    property string targetSsid: ""
    property bool isConnected: WifiService.hasConnected && WifiService.activeSsid === targetSsid
    readonly property bool isBusy: WifiService.connectingSsid === targetSsid
    property bool autoConnect: true
    property bool sendHostname: true
    property string securityLabel: "Open"
    property string macMode: "random" // "random" | "permanent"

    signal forgotten()
    signal connectionStateChanged()

    function openFor(ssid, connectedHint) {
        targetSsid = ssid || "";
        autoConnect = true;
        sendHostname = true;
        securityLabel = "Checking...";
        macMode = "random";
        loadProc.lines = [];
        loadProc.ssid = targetSsid;
        loadProc.running = true;
    }

    function applyModify(propName, propVal) {
        modProc.running = false;
        modProc.ssid = targetSsid;
        modProc.key = propName;
        modProc.val = propVal;
        modProc.running = true;
    }

    Process {
        id: modProc
        property string ssid: ""
        property string key: ""
        property string val: ""
        command: ["nmcli", "connection", "modify", ssid, key, val]
    }

    Process {
        id: loadProc
        property string ssid: ""
        property var lines: []
        command: [
            "sh", "-c",
            "AC=$(nmcli -g connection.autoconnect connection show \"$1\" 2>/dev/null); " +
            "echo \"AC:$AC\"; " +
            "HN=$(nmcli -g ipv4.dhcp-send-hostname connection show \"$1\" 2>/dev/null); " +
            "echo \"HN:$HN\"; " +
            "KM=$(nmcli -g 802-11-wireless-security.key-mgmt connection show \"$1\" 2>/dev/null); " +
            "echo \"KM:$KM\"; " +
            "MAC=$(nmcli -g 802-11-wireless.cloned-mac-address connection show \"$1\" 2>/dev/null); " +
            "echo \"MAC:$MAC\"",
            "sh", ssid
        ]
        stdout: SplitParser {
            onRead: (line) => {
                const t = line.trim();
                if (t.length > 0) loadProc.lines.push(t);
            }
        }
        onExited: {
            for (let i = 0; i < lines.length; ++i) {
                const r = lines[i];
                if (r.startsWith("AC:")) {
                    detailRoot.autoConnect = (r.slice(3).trim() !== "no");
                } else if (r.startsWith("HN:")) {
                    detailRoot.sendHostname = (r.slice(3).trim() !== "no");
                } else if (r.startsWith("KM:")) {
                    const km = r.slice(3).trim().toLowerCase();
                    if (km === "wpa-psk") detailRoot.securityLabel = "WPA/WPA2-Personal";
                    else if (km === "sae") detailRoot.securityLabel = "WPA3-Personal";
                    else if (km === "wpa-eap") detailRoot.securityLabel = "WPA/WPA2-Enterprise";
                    else if (km.length === 0 || km === "none") detailRoot.securityLabel = "Open";
                    else detailRoot.securityLabel = km.toUpperCase();
                } else if (r.startsWith("MAC:")) {
                    const m = r.slice(4).trim().toLowerCase();
                    detailRoot.macMode = (m === "permanent" || m === "preserve") ? "permanent" : "random";
                }
            }
            lines = [];
        }
    }

    // Centered Hero Title & Status
    Column {
        width: parent.width
        spacing: Properties.sys.grid.xs

        Text {
            width: parent.width
            text: detailRoot.targetSsid
            color: Colors.surfaceOn
            font.pixelSize: Properties.fontTitleLarge
            font.weight: Font.Medium
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
        }

        Text {
            width: parent.width
            text: detailRoot.isBusy ? "Connecting..." : (detailRoot.isConnected ? "Connected" : "Disconnected")
            color: detailRoot.isConnected ? Colors.primary : Colors.outline
            font.pixelSize: Properties.fontBodySmall
            horizontalAlignment: Text.AlignHCenter
        }
    }

    // Centered M3HeroActionButton Pill Pair
    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 56

        M3HeroActionButton {
            label: "Forget"
            iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("delete_24dp.svg"))
            iconFallback: "\udb80\uddb4"
            onClicked: {
                WifiService.forget(detailRoot.targetSsid);
                detailRoot.forgotten();
            }
        }

        M3HeroActionButton {
            label: detailRoot.isBusy ? "Connecting" : (detailRoot.isConnected ? "Disconnect" : "Connect")
            iconSource: detailRoot.isConnected ? Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("close_24dp.svg")) : Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("wifi_24dp.svg"))
            iconFallback: detailRoot.isConnected ? "\u2715" : "  "
            blocked: detailRoot.isBusy
            onClicked: {
                if (detailRoot.isConnected) {
                    WifiService.disconnect();
                } else {
                    WifiService.connect(detailRoot.targetSsid);
                }
                detailRoot.connectionStateChanged();
            }
        }
    }

    // Security, Auto-connect & Send device name Grouped Segmented List
    Column {
        width: parent.width
        spacing: Properties.popupListSpacing

        M3SegmentedItem {
            width: parent.width
            rowIndex: 0
            count: 3
            title: "Security"
            subtitle: detailRoot.securityLabel
            iconSource: WifiService.lockIcon()
            iconFallback: "  "
            plainIcon: true
            badgeIconColor: Colors.surfaceVariantOn
        }

        M3SegmentedItem {
            width: parent.width
            rowIndex: 1
            count: 3
            title: "Auto-connect"
            iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("wifi_24dp.svg"))
            iconFallback: "  "
            plainIcon: true
            badgeIconColor: Colors.surfaceVariantOn
            showSwitch: true
            checked: detailRoot.autoConnect
            onToggled: {
                detailRoot.autoConnect = !detailRoot.autoConnect;
                detailRoot.applyModify("connection.autoconnect", detailRoot.autoConnect ? "yes" : "no");
            }
            onClicked: {
                detailRoot.autoConnect = !detailRoot.autoConnect;
                detailRoot.applyModify("connection.autoconnect", detailRoot.autoConnect ? "yes" : "no");
            }
        }

        M3SegmentedItem {
            width: parent.width
            rowIndex: 2
            count: 3
            title: "Send device name"
            subtitle: "Share this device's name with the network"
            iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("devices_24dp.svg"))
            iconFallback: "  "
            plainIcon: true
            badgeIconColor: Colors.surfaceVariantOn
            showSwitch: true
            checked: detailRoot.sendHostname
            onToggled: {
                detailRoot.sendHostname = !detailRoot.sendHostname;
                detailRoot.applyModify("ipv4.dhcp-send-hostname", detailRoot.sendHostname ? "yes" : "no");
            }
            onClicked: {
                detailRoot.sendHostname = !detailRoot.sendHostname;
                detailRoot.applyModify("ipv4.dhcp-send-hostname", detailRoot.sendHostname ? "yes" : "no");
            }
        }
    }

    // Privacy / MAC Address Segmented Radio List
    Column {
        width: parent.width
        spacing: Properties.unionPadding

        Text {
            text: "Privacy"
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
                count: 2
                title: "Use randomized MAC"
                subtitle: "Recommended for privacy on public networks"
                hideIcon: true
                showRadio: true
                radioSelected: detailRoot.macMode === "random"
                onClicked: {
                    detailRoot.macMode = "random";
                    detailRoot.applyModify("802-11-wireless.cloned-mac-address", "random");
                }
            }

            M3SegmentedItem {
                width: parent.width
                rowIndex: 1
                count: 2
                title: "Use device MAC"
                subtitle: "Use hardware MAC address"
                hideIcon: true
                showRadio: true
                radioSelected: detailRoot.macMode === "permanent"
                onClicked: {
                    detailRoot.macMode = "permanent";
                    detailRoot.applyModify("802-11-wireless.cloned-mac-address", "permanent");
                }
            }
        }
    }
}
