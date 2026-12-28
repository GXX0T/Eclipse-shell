// services/HotspotService.qml

pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string profileName: "Hotspot"

    property bool probed: false
    property bool supported: false
    property bool supportsConcurrentStaAp: false
    property bool hasWiredUpstream: false
    property string unsupportedReason: "Checking wireless adapter capabilities..."
    property string wifiInterface: ""
    property bool active: false
    property bool busy: false
    property string lastError: ""

    property bool supports24: true
    property bool supports5: false
    property bool supports6: false

    property string ssid: "CachyOS-Hotspot"
    property string password: ""
    property string securityMode: "wpa2_wpa3" // "wpa3" | "wpa2_wpa3" | "wpa2" | "none"

    property string bandMode: "bg" // "bg" | "a" | "6GHz"

    property bool autoTurnOff: true
    property int connectedClients: 0
    property bool _skipNextSecuritySync: false

    function refresh() {
        if (probeProc.running) return;
        probeProc.lines = [];
        probeProc.running = true;
    }

    function setEnabled(enable) {
        if (!supported || busy) return;
        lastError = "";
        if (enable && ((bandMode === "a" && !supports5) || (bandMode === "6GHz" && !supports6))) {
            bandMode = "bg";
        }
        if (enable && securityMode !== "none" && password.length < 8) {
            lastError = "Set an 8+ character hotspot password first, or switch Security to None.";
            return;
        }
        busy = true;
        toggleProc.errLines = [];
        toggleProc.targetOn = enable;
        toggleProc.running = true;
    }

    function applyConfig(nextSsid, nextPassword, nextSecurity, nextBand, nextAutoOff) {
        ssid = (nextSsid || "").trim() || "CachyOS-Hotspot";
        password = nextPassword || "";
        const validSec = ["wpa3", "wpa2_wpa3", "wpa2", "none"];
        securityMode = validSec.includes(nextSecurity) ? nextSecurity : "wpa2_wpa3";
        const validBands = ["bg", "a", "6GHz"];
        bandMode = validBands.includes(nextBand) ? nextBand : "bg";
        autoTurnOff = Boolean(nextAutoOff);
        lastError = "";
        _skipNextSecuritySync = true;

        if (!supported) return;
        saveProc.running = false;
        saveProc.running = true;
    }

    Component.onCompleted: refresh()

    Timer {
        interval: 5000
        running: root.active && !GameService.active
        repeat: true
        onTriggered: root.refresh()
    }

    Process {
        id: probeProc
        property var lines: []
        command: [
            "sh", "-c",
            "IFACE=$(nmcli -t -f DEVICE,TYPE device status 2>/dev/null | awk -F: '$2==\"wifi\" {print $1; exit}'); " +
            "echo \"IFACE:$IFACE\"; " +
            "WIRED=$(nmcli -t -f TYPE,STATE device status 2>/dev/null | grep -c '^ethernet:connected$' || echo 0); " +
            "echo \"WIRED:$WIRED\"; " +
            "AP_OK=0; STA_AP=0; " +
            "if command -v iw >/dev/null 2>&1; then " +
            "  IW_OUT=$(iw list 2>/dev/null); " +
            "  echo \"$IW_OUT\" | grep -qE '^[[:space:]]*\\* AP$' && AP_OK=1; " +
            "  echo \"$IW_OUT\" | grep -A6 'valid interface combinations' | grep -q 'AP' && echo \"$IW_OUT\" | grep -A6 'valid interface combinations' | grep -q 'managed' && STA_AP=1; " +
            "  echo \"$IW_OUT\" | grep -E '2412(\\.0)? MHz' | grep -viqE 'disabled|no IR' && echo 'B24:1' || echo 'B24:0'; " +
            "  echo \"$IW_OUT\" | grep -E '5180(\\.0)? MHz' | grep -viqE 'disabled|no IR' && echo 'B5:1' || echo 'B5:0'; " +
            "  echo \"$IW_OUT\" | grep -E '5955(\\.0)? MHz' | grep -viqE 'disabled|no IR' && echo 'B6:1' || echo 'B6:0'; " +
            "fi; " +
            "echo \"AP:$AP_OK\"; echo \"STA_AP:$STA_AP\"; " +
            "nmcli -t -f NAME,TYPE connection show --active 2>/dev/null | while IFS=: read -r n t; do " +
            "  if [ \"$t\" = \"802-11-wireless\" ]; then " +
            "    m=$(nmcli -g 802-11-wireless.mode connection show \"$n\" 2>/dev/null); " +
            "    [ \"$m\" = \"ap\" ] && echo \"ACTIVE_NAME:$n\" && break; " +
            "  fi; " +
            "done; " +
            "if nmcli connection show Hotspot >/dev/null 2>&1; then " +
            "  echo \"HAS_PROFILE:1\"; " +
            "  echo \"SSID:$(nmcli -g 802-11-wireless.ssid connection show Hotspot 2>/dev/null)\"; " +
            "  echo \"BAND:$(nmcli -g 802-11-wireless.band connection show Hotspot 2>/dev/null)\"; " +
            "  echo \"KM:$(nmcli -g 802-11-wireless-security.key-mgmt connection show Hotspot 2>/dev/null)\"; " +
            "  echo \"PMF:$(nmcli -g 802-11-wireless-security.pmf connection show Hotspot 2>/dev/null)\"; " +
            "  echo \"PSK:$(nmcli -s -g 802-11-wireless-security.psk connection show Hotspot 2>/dev/null)\"; " +
            "else " +
            "  echo \"HAS_PROFILE:0\"; " +
            "fi; " +
            "if [ -n \"$IFACE\" ] && command -v iw >/dev/null 2>&1; then " +
            "  echo \"CLIENTS:$(iw dev \"$IFACE\" station dump 2>/dev/null | grep -c '^Station ' || echo 0)\"; " +
            "fi"
        ]
        stdout: SplitParser {
            onRead: (line) => {
                const t = line.trim();
                if (t.length > 0) probeProc.lines.push(t);
            }
        }
        onExited: {
            let iface = "";
            let apOk = false;
            let activeName = "";
            let hasProfile = false;
            let km = "";
            let pmf = "";
            let hasKmLine = false;

            for (let i = 0; i < lines.length; ++i) {
                const r = lines[i];
                if (r.startsWith("IFACE:")) iface = r.slice(6).trim();
                else if (r.startsWith("WIRED:")) root.hasWiredUpstream = (parseInt(r.slice(6).trim(), 10) > 0);
                else if (r.startsWith("AP:")) apOk = (r.slice(3).trim() === "1");
                else if (r.startsWith("STA_AP:")) root.supportsConcurrentStaAp = (r.slice(7).trim() === "1");
                else if (r.startsWith("B24:")) root.supports24 = (r.slice(4).trim() === "1");
                else if (r.startsWith("B5:")) root.supports5 = (r.slice(3).trim() === "1");
                else if (r.startsWith("B6:")) root.supports6 = (r.slice(3).trim() === "1");
                else if (r.startsWith("ACTIVE_NAME:")) activeName = r.slice(12).trim();
                else if (r.startsWith("HAS_PROFILE:")) hasProfile = (r.slice(12).trim() === "1");
                else if (r.startsWith("SSID:") && r.slice(5).trim().length > 0) root.ssid = r.slice(5).trim();
                else if (r.startsWith("BAND:")) {
                    const b = r.slice(5).trim();
                    if (b === "bg" || b === "a" || b === "6GHz") root.bandMode = b;
                } else if (r.startsWith("KM:")) {
                    hasKmLine = true;
                    km = r.slice(3).trim().toLowerCase();
                } else if (r.startsWith("PMF:")) {
                    pmf = r.slice(4).trim().toLowerCase();
                } else if (r.startsWith("PSK:")) {
                    root.password = r.slice(4);
                } else if (r.startsWith("CLIENTS:")) {
                    const c = parseInt(r.slice(8).trim(), 10);
                    root.connectedClients = isNaN(c) ? 0 : c;
                }
            }

            if (hasProfile && hasKmLine && !root._skipNextSecuritySync) {
                if (km === "sae") root.securityMode = "wpa3";
                else if (km === "wpa-psk") root.securityMode = (pmf === "2" || pmf === "optional") ? "wpa2_wpa3" : "wpa2";
                else if (km === "") root.securityMode = "none";
            }
            root._skipNextSecuritySync = false;

            root.wifiInterface = iface;
            root.active = activeName.length > 0;
            root.probed = true;

            if (iface.length === 0) {
                root.supported = false;
                root.unsupportedReason = "No Wi-Fi adapter detected on this PC.";
            } else if (!apOk) {
                root.supported = false;
                root.unsupportedReason = "Your Wi-Fi adapter (" + iface + ") does not support AP (hotspot) mode.";
            } else {
                root.supported = true;
                root.unsupportedReason = "";
            }
            lines = [];
        }
    }

    Process {
        id: saveProc
        command: [
            "sh", "-c",
            "IFACE=\"$1\"; SSID=\"$2\"; PASS=\"$3\"; SEC=\"$4\"; BAND=\"$5\"; " +
            "[ -z \"$IFACE\" ] && exit 0; " +
            "if ! nmcli connection show Hotspot >/dev/null 2>&1; then " +
            "  nmcli connection add type wifi ifname \"$IFACE\" con-name Hotspot autoconnect no ssid \"$SSID\" >/dev/null 2>&1; " +
            "fi; " +
            "CHAN=6; [ \"$BAND\" = \"a\" ] && CHAN=36; [ \"$BAND\" = \"6GHz\" ] && CHAN=1; " +
            "nmcli connection modify Hotspot connection.autoconnect no 802-11-wireless.mode ap 802-11-wireless.band \"$BAND\" 802-11-wireless.channel \"$CHAN\" 802-11-wireless.ssid \"$SSID\" ipv4.method shared ipv6.method ignore 2>&1 || exit $?; " +
            "if [ \"$SEC\" = \"none\" ]; then " +
            "  nmcli connection modify Hotspot remove 802-11-wireless-security >/dev/null 2>&1; " +
            "elif [ -n \"$PASS\" ] && [ \"${#PASS}\" -ge 8 ]; then " +
            "  if [ \"$SEC\" = \"wpa3\" ]; then " +
            "    nmcli connection modify Hotspot 802-11-wireless-security.key-mgmt sae 802-11-wireless-security.pmf 3 802-11-wireless-security.psk \"$PASS\" >/dev/null 2>&1; " +
            "  elif [ \"$SEC\" = \"wpa2_wpa3\" ]; then " +
            "    nmcli connection modify Hotspot 802-11-wireless-security.key-mgmt wpa-psk 802-11-wireless-security.pmf 2 802-11-wireless-security.psk \"$PASS\" >/dev/null 2>&1; " +
            "  else " +
            "    nmcli connection modify Hotspot 802-11-wireless-security.key-mgmt wpa-psk 802-11-wireless-security.pmf 1 802-11-wireless-security.psk \"$PASS\" >/dev/null 2>&1; " +
            "  fi; " +
            "fi",
            "sh", root.wifiInterface, root.ssid, root.password, root.securityMode, root.bandMode
        ]
        onExited: {
            if (root.active) {
                toggleProc.errLines = [];
                toggleProc.targetOn = true;
                toggleProc.running = true;
            }
        }
    }

    Process {
        id: toggleProc
        property bool targetOn: false
        property var errLines: []
        command: [
            "sh", "-c",
            "IFACE=\"$2\"; SSID=\"$3\"; BAND=\"$4\"; PASS=\"$5\"; SEC=\"$6\"; " +
            "if [ \"$1\" = \"1\" ]; then " +
            "  if ! nmcli connection show Hotspot >/dev/null 2>&1; then " +
            "    nmcli connection add type wifi ifname \"$IFACE\" con-name Hotspot autoconnect no ssid \"$SSID\" 2>&1 || exit $?; " +
            "  fi; " +
            "  CHAN=6; [ \"$BAND\" = \"a\" ] && CHAN=36; [ \"$BAND\" = \"6GHz\" ] && CHAN=1; " +
            "  nmcli connection modify Hotspot connection.autoconnect no 802-11-wireless.mode ap 802-11-wireless.band \"$BAND\" 802-11-wireless.channel \"$CHAN\" 802-11-wireless.ssid \"$SSID\" ipv4.method shared ipv6.method ignore 2>&1 || exit $?; " +
            "  if [ \"$SEC\" = \"none\" ]; then " +
            "    nmcli connection modify Hotspot remove 802-11-wireless-security >/dev/null 2>&1 || true; " +
            "  elif [ \"$SEC\" = \"wpa3\" ]; then " +
            "    nmcli connection modify Hotspot 802-11-wireless-security.key-mgmt sae 802-11-wireless-security.pmf 3 802-11-wireless-security.psk \"$PASS\" 2>&1 || exit $?; " +
            "  elif [ \"$SEC\" = \"wpa2_wpa3\" ]; then " +
            "    nmcli connection modify Hotspot 802-11-wireless-security.key-mgmt wpa-psk 802-11-wireless-security.pmf 2 802-11-wireless-security.psk \"$PASS\" 2>&1 || exit $?; " +
            "  else " +
            "    nmcli connection modify Hotspot 802-11-wireless-security.key-mgmt wpa-psk 802-11-wireless-security.pmf 1 802-11-wireless-security.psk \"$PASS\" 2>&1 || exit $?; " +
            "  fi; " +
            "  timeout 15 nmcli connection up Hotspot 2>&1; " +
            "else " +
            "  timeout 8 nmcli connection down Hotspot 2>&1; " +
            "fi",
            "sh", targetOn ? "1" : "0", root.wifiInterface, root.ssid, root.bandMode, root.password, root.securityMode
        ]
        stdout: SplitParser {
            onRead: (line) => {
                const t = line.trim();
                if (t.length > 0) toggleProc.errLines.push(t);
            }
        }
        stderr: SplitParser {
            onRead: (line) => {
                const t = line.trim();
                if (t.length > 0) toggleProc.errLines.push(t);
            }
        }
        onExited: (exitCode) => {
            root.busy = false;
            if (exitCode === 124) {
                const detail = errLines.length > 0 ? " " + errLines[errLines.length - 1] : "";
                if (!targetOn) root.lastError = "Timed out stopping hotspot." + detail;
                else if (root.bandMode === "bg") root.lastError = "Timed out starting hotspot on this adapter." + detail;
                else root.lastError = "5 GHz / 6 GHz AP timed out (often blocked by regulatory rules). Try 2.4 GHz." + detail;
            } else if (exitCode !== 0) {
                root.lastError = errLines.length > 0 ? errLines[errLines.length - 1] : "Failed to change hotspot state (code " + exitCode + ").";
            } else {
                root.lastError = "";
            }
            errLines = [];
            root.refresh();
        }
    }
}
