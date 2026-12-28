// layers/pages/about/Page.qml

import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import "./"
import "../../.."
import "../../../config"
import "../../../components"
import "../../../M3"
import "../../../services"
Column {
    id: pageRoot
    property var settingsRoot: null
    width: parent ? parent.width : 540
    spacing: Properties.sys.grid.xl

    // Sub-page route state ("main" | "eclipse_version")

    property string subPage: "main"

    // Sensitive identifiers visibility toggle (synced with global privacyMode)

    property bool showIdentifiers: !Config.appearance.privacyMode

    Connections {
        target: Config.appearance
        function onPrivacyModeChanged() {
            pageRoot.showIdentifiers = !Config.appearance.privacyMode;
        }
    }

    // Live hardware & system info state

    property string deviceName: "CachyOS Workstation"
    property string cpuName: "Detecting processor..."
    property string gpuName: "Detecting graphics..."
    property string ramText: "Detecting memory..."
    property string boardName: "Detecting motherboard..."
    property string kernelVersion: ""
    property string uptimeText: "Calculating..."
    property string ipAddress: "Unavailable"
    property string wifiMac: "Unavailable"
    property string btMac: "Unavailable"

    function applyRoute(targetSubPage, payload) {
        const next = (targetSubPage === "eclipse_version") ? "eclipse_version" : "main";
        subPage = next;
        subNav.resetImmediate(next);
    }

    onVisibleChanged: {
        if (!visible) {
            subPage = "main";
            subNav.resetImmediate("main");
            showIdentifiers = !Config.appearance.privacyMode;
        } else {
            refreshHardwareInfo();
            refreshDynamicInfo();
        }
    }

    Component.onCompleted: {
        refreshHardwareInfo();
        refreshDynamicInfo();
    }

    function refreshHardwareInfo() {
        hwProbeProc.running = false;
        hwProbeProc.running = true;
    }

    function refreshDynamicInfo() {
        dynProbeProc.running = false;
        dynProbeProc.running = true;
    }

    Timer {
        interval: 30000
        repeat: true
        running: pageRoot.visible
        onTriggered: pageRoot.refreshDynamicInfo()
    }

    // Static hardware probe (hostname, CPU, GPU, RAM, motherboard, kernel, MACs)

    Process {
        id: hwProbeProc
        command: [
            "sh", "-c",
            "host=$(hostnamectl --pretty 2>/dev/null); " +
            "[ -z \"$host\" ] && host=$(cat /etc/hostname 2>/dev/null); " +
            "cpu=$(awk -F': ' '/model name/{print $2; exit}' /proc/cpuinfo 2>/dev/null | sed -E 's/\\(R\\)|\\(TM\\)|CPU @.*|Processor//g; s/  +/ /g; s/^ | $//g'); " +
            "gpu=$(lspci 2>/dev/null | grep -iE 'vga|3d|display' | head -n1 | sed -E 's/.*: //; s/ \\(rev .*\\)//; s/.*\\[(.*)\\].*/\\1/'); " +
            "ram=$(awk '/MemTotal/{gb=int(($2 + 524288) / 1048576); if(gb>0) printf \"%d GB\", gb; else printf \"%.1f GB\", $2/1048576}' /proc/meminfo 2>/dev/null); " +
            "bv=$(cat /sys/devices/virtual/dmi/id/board_vendor 2>/dev/null | tr -d '\\n'); " +
            "bn=$(cat /sys/devices/virtual/dmi/id/board_name 2>/dev/null | tr -d '\\n'); " +
            "board=$(printf '%s %s' \"$bv\" \"$bn\" | sed 's/^ *//;s/ *$//'); " +
            "kern=$(uname -r 2>/dev/null); " +
            "wmac=''; for d in /sys/class/net/*; do [ -d \"$d/wireless\" ] && wmac=$(cat \"$d/address\" 2>/dev/null) && break; done; " +
            "[ -z \"$wmac\" ] && wmac=$(cat /sys/class/net/$(ip route show default 2>/dev/null | awk '/default/{print $5; exit}')/address 2>/dev/null); " +
            "btmac=$(bluetoothctl show 2>/dev/null | awk '/Controller /{print $2; exit}'); " +
            "printf 'HOST=%s\\nCPU=%s\\nGPU=%s\\nRAM=%s\\nBOARD=%s\\nKERN=%s\\nWMAC=%s\\nBTMAC=%s\\n' " +
            "  \"$host\" \"$cpu\" \"$gpu\" \"$ram\" \"$board\" \"$kern\" \"$wmac\" \"$btmac\""
        ]
        stdout: SplitParser {
            onRead: (line) => {
                const idx = line.indexOf("=");
                if (idx === -1) return;
                const k = line.slice(0, idx);
                const v = line.slice(idx + 1).trim();
                if (!v) return;
                if (k === "HOST") pageRoot.deviceName = v;
                else if (k === "CPU") pageRoot.cpuName = v;
                else if (k === "GPU") pageRoot.gpuName = v;
                else if (k === "RAM") pageRoot.ramText = v;
                else if (k === "BOARD") pageRoot.boardName = v;
                else if (k === "KERN") pageRoot.kernelVersion = v;
                else if (k === "WMAC") pageRoot.wifiMac = v.toUpperCase();
                else if (k === "BTMAC") pageRoot.btMac = v.toUpperCase();
            }
        }
    }

    // Dynamic probe (uptime + active IPv4 address)

    Process {
        id: dynProbeProc
        command: [
            "sh", "-c",
            "up=$(awk '{s=int($1); d=int(s/86400); h=int((s%86400)/3600); m=int((s%3600)/60); " +
            "  if(d>0) printf \"%dd %dh %dm\", d, h, m; else if(h>0) printf \"%dh %dm\", h, m; else printf \"%dm\", m}' /proc/uptime 2>/dev/null); " +
            "ip=$(ip -4 route get 1.1.1.1 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i==\"src\") {print $(i+1); exit}}'); " +
            "[ -z \"$ip\" ] && ip=$(hostname -I 2>/dev/null | awk '{print $1}'); " +
            "printf 'UP=%s\\nIP=%s\\n' \"$up\" \"$ip\""
        ]
        stdout: SplitParser {
            onRead: (line) => {
                const idx = line.indexOf("=");
                if (idx === -1) return;
                const k = line.slice(0, idx);
                const v = line.slice(idx + 1).trim();
                if (!v) return;
                if (k === "UP") pageRoot.uptimeText = v;
                else if (k === "IP") pageRoot.ipAddress = v;
            }
        }
    }

    Process {
        id: setHostnameProc
    }

    function applyDeviceName(newName) {
        const clean = (newName || "").trim();
        if (!clean || clean === deviceName) return;
        deviceName = clean;
        setHostnameProc.running = false;
        setHostnameProc.command = [
            "sh", "-c",
            "hostnamectl set-hostname --pretty \"$1\" 2>/dev/null || true",
            "sh", clean
        ];
        setHostnameProc.running = true;
    }

    FontLoader {
        id: googleSansFlex
        source: "../../../fonts/GoogleSansFlex.ttf"
    }

    M3SubPageContainer {
        id: subNav
        width: parent.width
        currentPage: pageRoot.subPage
        headerTitle: pageRoot.subPage === "eclipse_version" ? "Eclipse version" : ""
        onBackRequested: pageRoot.subPage = "main"

        // 1. Main "About device" View (clean icon-free rows)

        Column {
            visible: pageRoot.subPage === "main"
            width: parent.width
            spacing: Properties.sys.grid.xl

            // Group 1: Basic info

            Column {
                width: parent.width
                spacing: Properties.unionPadding

                Text {
                    text: "Basic info"
                    font.family: googleSansFlex.name
                    font.pixelSize: Properties.fontLabelSmall
                    font.weight: Font.DemiBold
                    color: Colors.primary
                    leftPadding: Properties.sys.grid.xs
                }

                M3SegmentedItem {
                    width: parent.width
                    rowIndex: 0
                    count: 1
                    hideIcon: true
                    title: "Device name"
                    subtitle: pageRoot.deviceName
                    showChevron: true
                    onClicked: {
                        if (pageRoot.settingsRoot && pageRoot.settingsRoot.openTextInput) {
                            pageRoot.settingsRoot.openTextInput( {
                                title: "Device name",
                                initialValue: pageRoot.deviceName,
                                placeholder: "Enter device name",
                                onAccepted: (val) => pageRoot.applyDeviceName(val)
                            });
                        }
                    }
                }
            }

            // Group 2: Device details

            Column {
                width: parent.width
                spacing: Properties.popupListSpacing

                M3SegmentedItem {
                    width: parent.width
                    rowIndex: 0
                    count: 7
                    hideIcon: true
                    title: "CPU"
                    subtitle: pageRoot.cpuName
                }

                M3SegmentedItem {
                    width: parent.width
                    rowIndex: 1
                    count: 7
                    hideIcon: true
                    title: "GPU"
                    subtitle: pageRoot.gpuName
                }

                M3SegmentedItem {
                    width: parent.width
                    rowIndex: 2
                    count: 7
                    hideIcon: true
                    title: "RAM"
                    subtitle: pageRoot.ramText
                }

                M3SegmentedItem {
                    width: parent.width
                    rowIndex: 3
                    count: 7
                    hideIcon: true
                    title: "Motherboard"
                    subtitle: pageRoot.boardName
                }

                M3SegmentedItem {
                    width: parent.width
                    rowIndex: 4
                    count: 7
                    hideIcon: true
                    title: "Eclipse version"
                    subtitle: EclipseManifest.versionLabel
                    showChevron: true
                    onClicked: pageRoot.subPage = "eclipse_version"
                }

                M3SegmentedItem {
                    width: parent.width
                    rowIndex: 5
                    count: 7
                    hideIcon: true
                    title: "Build number"
                    subtitle: EclipseManifest.buildNumber
                    onClicked: DevOptionsService.registerBuildNumberTap()
                }

                M3SegmentedItem {
                    width: parent.width
                    rowIndex: 6
                    count: 7
                    hideIcon: true
                    title: "Uptime"
                    subtitle: pageRoot.uptimeText
                }
            }
            // Group 3: Device identifiers (matching Wifi.qml privacy toggle button)

            Column {
                width: parent.width
                spacing: Properties.unionPadding

                Item {
                    width: parent.width
                    height: Math.max(28, Properties.switchHeight)

                    Text {
                        text: "Device identifiers"
                        font.family: googleSansFlex.name
                        font.pixelSize: Properties.fontLabelSmall
                        font.weight: Font.DemiBold
                        color: Colors.primary
                        anchors.left: parent.left
                        anchors.leftMargin: 4
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Rectangle {
                        id: privacyBtn
                        width: Properties.switchHeight
                        height: Properties.switchHeight
                        radius: height / 2
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        color: !pageRoot.showIdentifiers
                        ? Qt.alpha(Colors.primary, 0.20)
                        : (privacyMouse.containsMouse ? Qt.alpha(Colors.surfaceOn, 0.10) : "transparent")

                        Behavior on color {
                            ColorAnimation {
                                duration: 150
                                easing.type: Easing.OutCubic
                            }
                        }

                        Item {
                            anchors.centerIn: parent
                            width: Properties.popupIconSize
                            height: Properties.popupIconSize

                            Image {
                                id: privacyIcon
                                anchors.fill: parent
                                visible: false
                                smooth: true
                                sourceSize: Qt.size(width * 2, height * 2)
                                source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + (!pageRoot.showIdentifiers ? "visibility_off_filled_24dp.svg" : "visibility_filled_24dp.svg"))
                            }

                            MultiEffect {
                                anchors.fill: privacyIcon
                                source: privacyIcon
                                visible: privacyIcon.status === Image.Ready
                                autoPaddingEnabled: false
                                colorization: 1.0
                                colorizationColor: !pageRoot.showIdentifiers ? Colors.primary : Colors.outline
                            }
                        }

                        MouseArea {
                            id: privacyMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: pageRoot.showIdentifiers = !pageRoot.showIdentifiers
                        }
                    }
                }

                Column {
                    width: parent.width
                    spacing: Properties.popupListSpacing

                    M3SegmentedItem {
                        width: parent.width
                        rowIndex: 0
                        count: 3
                        hideIcon: true
                        title: "IP address"
                        subtitle: pageRoot.showIdentifiers ? pageRoot.ipAddress : "••••••••••••"
                    }

                    M3SegmentedItem {
                        width: parent.width
                        rowIndex: 1
                        count: 3
                        hideIcon: true
                        title: "Wi-Fi MAC address"
                        subtitle: pageRoot.showIdentifiers ? pageRoot.wifiMac : "••:••:••:••:••:••"
                    }

                    M3SegmentedItem {
                        width: parent.width
                        rowIndex: 2
                        count: 3
                        hideIcon: true
                        title: "Bluetooth address"
                        subtitle: pageRoot.showIdentifiers
                        ? ((BluetoothService.adapter && BluetoothService.adapter.address) ? BluetoothService.adapter.address : pageRoot.btMac)
                        : "••:••:••:••:••:••"
                    }
                }
            }
        }
        // 2. Eclipse version sub-page

        EclipseVersionView {
            visible: pageRoot.subPage === "eclipse_version"
            width: parent.width
            kernelVersion: pageRoot.kernelVersion
        }
    }
}
