// services/WifiService.qml
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../config"

Singleton {
    id: root

    property bool enabled: Config.network.wifiEnabled
    property bool scanning: false
    property string wifiDevice: ""
    property string activeSsid: ""
    property int activeSignal: 0
    property string activeSecurity: ""
    property string connectingSsid: ""
    property var availableNetworks: []
    property var savedSsids: ({})
    property var apSsids: ({})
    property var apNames: ({})

    readonly property bool hasConnected: activeSsid.length > 0

    signal passwordRequired(string ssid, string security)

    function statusIcon(enabled, connected, signal) {
        if (!enabled) return Qt.resolvedUrl("../icons/wifi_off_24dp.svg");
        if (!connected) return Qt.resolvedUrl("../icons/wifi_alert_24dp.svg");
        if (signal >= 67) return Qt.resolvedUrl("../icons/wifi_24dp.svg");
        if (signal >= 34) return Qt.resolvedUrl("../icons/wifi_2_bar_24dp.svg");
        return Qt.resolvedUrl("../icons/wifi_1_bar_24dp.svg");
    }

    function signalIcon(signal) {
        if (signal >= 67) return Qt.resolvedUrl("../icons/wifi_24dp.svg");
        if (signal >= 34) return Qt.resolvedUrl("../icons/wifi_2_bar_24dp.svg");
        return Qt.resolvedUrl("../icons/wifi_1_bar_24dp.svg");
    }

    function lockIcon() {
        return Qt.resolvedUrl("../icons/wifi_password_24dp.svg");
    }

    onEnabledChanged: {
        if (Config.network.wifiEnabled !== enabled) {
            Config.network.wifiEnabled = enabled;
            Config.save();
        }
    }

    Connections {
        target: Config.network
        function onWifiEnabledChanged() {
            if (root.enabled !== Config.network.wifiEnabled) {
                root.enabled = Config.network.wifiEnabled;
                execProc.command = ["nmcli", "radio", "wifi", root.enabled ? "on" : "off"];
                execProc.running = true;
            }
        }
    }

    Component.onCompleted: {
        refresh();
        rescan();
    }

    function refresh() {
        radioProc.running = true;
        devProc.running = true;
        savedProc.running = true;
        listProc.running = true;
    }

    function toggle() {
        const nextState = !enabled;
        enabled = nextState;
        if (!nextState) {
            activeSsid = "";
            activeSignal = 0;
            activeSecurity = "";
            availableNetworks = [];
        }
        execProc.command = ["nmcli", "radio", "wifi", nextState ? "on" : "off"];
        execProc.running = true;
    }

    function rescan() {
        if (!enabled || scanning) return;
        scanning = true;
        scanProc.running = true;
    }

    function securityForSsid(ssid) {
        const net = availableNetworks.find(n => n.ssid === ssid);
        return net ? (net.security || "") : "";
    }

    function connect(ssid) {
        if (!ssid || connectingSsid === ssid) return;
        connectingSsid = ssid;
        connectProc.targetSsid = ssid;
        connectProc.targetSecurity = securityForSsid(ssid);
        if (isSaved(ssid)) {
            connectProc.command = ["nmcli", "connection", "up", "id", ssid];
        } else {
            connectProc.command = ["nmcli", "device", "wifi", "connect", ssid];
        }
        connectProc.running = true;
    }

    function disconnect() {
        if (!activeSsid || !wifiDevice) return;
        execProc.command = ["nmcli", "device", "disconnect", wifiDevice];
        execProc.running = true;
    }

    function isSaved(ssid) {
        return !!savedSsids[ssid];
    }

    function isHotspotEntry(ssid) {
        if (!ssid) return false;
        if (HotspotService.active && ssid === HotspotService.ssid) return true;
        return Boolean(apSsids[ssid] || apNames[ssid]);
    }

    function forget(ssid) {
        if (!ssid) return;
        const copy = Object.assign({}, savedSsids);
        delete copy[ssid];
        savedSsids = copy;
        execProc.command = ["nmcli", "connection", "delete", "id", ssid];
        execProc.running = true;
    }

    // Detect Wi-Fi radio state
    Process {
        id: radioProc
        command: ["nmcli", "radio", "wifi"]
        running: true
        stdout: SplitParser {
            onRead: (data) => {
                root.enabled = data.trim() === "enabled";
            }
        }
    }

    // Detect active Wi-Fi interface name
        // Detect active Wi-Fi interface name
    Process {
        id: devProc
        command: ["nmcli", "-t", "-f", "DEVICE,TYPE", "device"]
        running: true
        stdout: SplitParser {
            onRead: (line) => {
                const parts = line.trim().split(":");
                if (parts.length >= 2 && parts[1] === "wifi") {
                    root.wifiDevice = parts[0];
                }
            }
        }
    }

    // List all visible Wi-Fi networks
    Process {
        id: listProc
        command: ["nmcli", "-t", "-f", "IN-USE,SSID,SIGNAL,SECURITY", "device", "wifi", "list", "--rescan", "no"]
        running: true
        property var buffer: []

        stdout: SplitParser {
            onRead: (line) => {
                const parts = line.replace(/\\:/g, "\u0000").split(":");
                if (parts.length < 4) return;

                const inUse = parts[0].trim() === "*";
                const ssid = parts[1].replace(/\u0000/g, ":").trim();
                const signal = parseInt(parts[2]) || 0;
                const security = parts[3].trim();

                if (!ssid || root.isHotspotEntry(ssid)) return;

                listProc.buffer.push({
                    inUse: inUse,
                    ssid: ssid,
                    signal: signal,
                    security: security
                });
            }
        }

        onExited: {
            const bySsid = {};
            let foundActive = null;

            for (const net of listProc.buffer) {
                if (root.isHotspotEntry(net.ssid)) continue;
                if (net.inUse) {
                    foundActive = net;
                } else if (!bySsid[net.ssid] || net.signal > bySsid[net.ssid].signal) {
                    bySsid[net.ssid] = net;
                }
            }

            if (foundActive) {
                root.activeSsid = foundActive.ssid;
                root.activeSignal = foundActive.signal;
                root.activeSecurity = foundActive.security;
                delete bySsid[foundActive.ssid];
            } else {
                root.activeSsid = "";
                root.activeSignal = 0;
                root.activeSecurity = "";
            }

            root.availableNetworks = Object.values(bySsid).sort((a, b) => b.signal - a.signal);
            listProc.buffer = [];
        }
    }

    Process {
        id: savedProc
        command: ["sh", "-c",
            "nmcli -t -f UUID,TYPE connection show | while IFS=: read -r uuid type; do " +
            "  [ \"$type\" = 802-11-wireless ] || continue; " +
            "  name=$(nmcli -g connection.id connection show uuid \"$uuid\"); " +
            "  mode=$(nmcli -g 802-11-wireless.mode connection show uuid \"$uuid\"); " +
            "  if [ \"$mode\" = ap ]; then " +
            "    ssid=$(nmcli -g 802-11-wireless.ssid connection show uuid \"$uuid\"); " +
            "    printf 'AP_NAME:%s\\nAP_SSID:%s\\n' \"$name\" \"$ssid\"; " +
            "  else printf 'SAVED:%s\\n' \"$name\"; fi; " +
            "done"]
        running: true
        property var buffer: ({})
        property var apSsidBuffer: ({})
        property var apNameBuffer: ({})

        stdout: SplitParser {
            onRead: (line) => {
                if (line.startsWith("SAVED:")) {
                    const name = line.slice(6).trim();
                    if (name) savedProc.buffer[name] = true;
                } else if (line.startsWith("AP_NAME:")) {
                    const name = line.slice(8).trim();
                    if (name) savedProc.apNameBuffer[name] = true;
                } else if (line.startsWith("AP_SSID:")) {
                    const ssid = line.slice(8).trim();
                    if (ssid) savedProc.apSsidBuffer[ssid] = true;
                }
            }
        }

        onExited: {
            root.apNames = savedProc.apNameBuffer;
            root.apSsids = savedProc.apSsidBuffer;
            const saved = {};
            for (const name of Object.keys(savedProc.buffer)) {
                if (!root.isHotspotEntry(name)) saved[name] = true;
            }
            root.savedSsids = saved;
            root.availableNetworks = root.availableNetworks.filter(net => !root.isHotspotEntry(net.ssid));
            if (root.isHotspotEntry(root.activeSsid)) {
                root.activeSsid = "";
                root.activeSignal = 0;
                root.activeSecurity = "";
            }
            savedProc.buffer = ({});
            savedProc.apNameBuffer = ({});
            savedProc.apSsidBuffer = ({});
        }
    }


    // Active scan on startup and when popup opens
    Process {
        id: scanProc
        command: ["nmcli", "device", "wifi", "rescan"]
        onExited: {
            root.scanning = false;
            listProc.running = true;
        }
    }

    // Connect to network (applies Config defaults on success; falls back to password page on failure)
    Process {
        id: connectProc
        property string targetSsid: ""
        property string targetSecurity: ""
        onExited: (exitCode) => {
            const ssid = targetSsid;
            const sec = targetSecurity;
            root.connectingSsid = "";

            if (exitCode !== 0 && ssid.length > 0) {
                root.forget(ssid);
                root.passwordRequired(ssid, sec);
            } else {
                if (ssid.length > 0) {
                    Quickshell.execDetached([
                        "nmcli", "connection", "modify", ssid,
                        "802-11-wireless.cloned-mac-address", Config.network.defaultMacMode,
                        "ipv4.dhcp-send-hostname", Config.network.defaultSendHostname ? "yes" : "no"
                    ]);
                }
                root.refresh();
            }
        }
    }

    // Toggle / disconnect / forget command runner
    Process {
        id: execProc
        onExited: refreshDelay.restart()
    }

    Timer {
        id: refreshDelay
        interval: 600
        onTriggered: root.refresh()
    }

    Timer {
        interval: 10000
        running: true
        repeat: true
        onTriggered: root.refresh()
    }
}
