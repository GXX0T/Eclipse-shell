// services/VpnService.qml
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property bool active: false

    function refresh() {
        if (probeProc.running) return;
        probeProc.running = true;
    }

    Component.onCompleted: refresh()

    Timer {
        interval: 5000
        running: !GameService.active
        repeat: true
        onTriggered: root.refresh()
    }

    Process {
        id: probeProc
        command: [
            "sh", "-c",
            "if ip -brief link show up 2>/dev/null | awk '{print $1}' | grep -qE '^(tun|tap|wg|happ|tailscale|mullvad|proton|ppp)'; then " +
            "  echo 1; exit 0; " +
            "fi; " +
            "if command -v nmcli >/dev/null 2>&1 && nmcli -t -f TYPE connection show --active 2>/dev/null | grep -qE '^(vpn|wireguard)$'; then " +
            "  echo 1; exit 0; " +
            "fi; " +
            "if command -v warp-cli >/dev/null 2>&1 && LC_ALL=C warp-cli status 2>/dev/null | grep -qiE '^([[:space:]]*Status update:[[:space:]]*)?Connected([[:space:]]|$)'; then " +
            "  echo 1; exit 0; " +
            "fi; " +
            "echo 0"
        ]
        stdout: SplitParser {
            onRead: (line) => {
                const t = line.trim();
                if (t === "1" || t === "0") {
                    root.active = (t === "1");
                }
            }
        }
    }
}
