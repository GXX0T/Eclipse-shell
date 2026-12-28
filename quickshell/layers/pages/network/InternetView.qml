// layers/pages/network/InternetView.qml

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../../.."
import "../../../config"
import "../../../components"
import "../../../M3"
import "../../../services"
Column {
    id: internetRoot
    width: parent ? parent.width : 540
    spacing: Properties.sys.grid.lg

    property bool showAddNetwork: false

    property int savedCount: 0
    property string usageSummary: "Calculating..."
    property bool scanPulse: false

    signal networkDetailsRequested(string ssid)
    signal passwordPromptRequested(string ssid, string security)
    signal savedNetworksRequested()

    function handleBack() {
        if (showAddNetwork) {
            showAddNetwork = false;
            return true;
        }
        return false;
    }

    function refreshSavedCount() {
        savedCountProc.running = true;
    }

    function refreshDataUsage() {
        usageProc.running = true;
    }

    function triggerScanPulse() {
        scanPulse = true;
        scanPulseTimer.restart();
    }

    onVisibleChanged: {
        if (visible) {
            if (WifiService.enabled) WifiService.rescan();
            refreshSavedCount();
            refreshDataUsage();
        } else {
            showAddNetwork = false;
        }
    }

    Component.onCompleted: {
        if (WifiService.enabled) WifiService.rescan();
        refreshSavedCount();
        refreshDataUsage();
    }

    Connections {
        target: WifiService
        function onAvailableNetworksChanged() {
            internetRoot.triggerScanPulse();
        }
        function onScanningChanged() {
            if (WifiService.scanning) internetRoot.triggerScanPulse();
        }
        function onPasswordRequired(ssid, security) {
            if (internetRoot.visible) {
                internetRoot.refreshSavedCount();
                internetRoot.passwordPromptRequested(ssid, security);
            }
        }
    }

    Timer {
        id: scanPulseTimer
        interval: 2500
        onTriggered: internetRoot.scanPulse = false
    }

    Timer {
        interval: 8000
        running: internetRoot.visible && WifiService.enabled
        repeat: true
        onTriggered: WifiService.rescan()
    }

    // Count saved Wi-Fi profiles

    Process {
        id: savedCountProc
        command: [
            "sh", "-c",
            "nmcli -t -f TYPE connection show 2>/dev/null | grep -c '^802-11-wireless$' || echo 0"
        ]
        stdout: SplitParser {
            onRead: (line) => {
                const n = parseInt(line.trim(), 10);
                if (!isNaN(n)) internetRoot.savedCount = n;
            }
        }
    }

    // Read interface RX/TX byte counters

    Process {
        id: usageProc
        command: [
            "sh", "-c",
            "awk 'NR>2 && $1 !~ /^lo:/ {rx+=$2; tx+=$10} END {print rx+tx}' /proc/net/dev 2>/dev/null || echo 0"
        ]
        stdout: SplitParser {
            onRead: (line) => {
                const b = parseFloat(line.trim()) || 0;
                if (b >= 1073741824) internetRoot.usageSummary = (b / 1073741824).toFixed(1) + " GB used this session";
                else if (b >= 1048576) internetRoot.usageSummary = (b / 1048576).toFixed(1) + " MB used this session";
                else if (b >= 1024) internetRoot.usageSummary = Math.round(b / 1024) + " KB used this session";
                else internetRoot.usageSummary = b + " B used this session";
            }
        }
    }

    // Add hidden / manual Wi-Fi network

    Process {
        id: addHiddenProc
        property string targetSsid: ""
        property string targetPass: ""
        command: [
            "sh", "-c",
            "if [ -n \"$2\" ]; then " +
            "  nmcli device wifi connect \"$1\" password \"$2\" hidden yes; " +
            "else " +
            "  nmcli device wifi connect \"$1\" hidden yes; " +
            "fi",
            "sh", targetSsid, targetPass
        ]
        onExited: {
            internetRoot.showAddNetwork = false;
            WifiService.rescan();
            internetRoot.refreshSavedCount();
        }
    }

    // Top indeterminate linear scanning bar (minimum 2500ms visibility)

    M3LinearProgress {
        width: parent.width
        visible: WifiService.enabled
        running: WifiService.scanning || internetRoot.scanPulse
    }

    // Wi-Fi section

    Column {
        width: parent.width
        spacing: Properties.unionPadding

        Text {
            text: "Wi-Fi"
            color: Colors.primary
            font.pixelSize: Properties.fontLabelSmall
            font.weight: Font.DemiBold
            leftPadding: Properties.sys.grid.xs
        }

        Column {
            width: parent.width
            spacing: Properties.popupListSpacing

            // Use Wi-Fi toggle row

            M3SegmentedItem {
                width: parent.width
                rowIndex: 0
                count: (WifiService.enabled && WifiService.hasConnected) ? 2 : 1
                title: "Use Wi-Fi"
                hideIcon: true
                showSwitch: true
                checked: WifiService.enabled
                onToggled: WifiService.toggle()
                onClicked: WifiService.toggle()
            }

            // Connected network row with right gear icon

            M3SegmentedItem {
                id: connectedRow
                visible: WifiService.enabled && WifiService.hasConnected
                width: parent.width
                rowIndex: 1
                count: 2
                title: WifiService.activeSsid
                subtitle: "Connected"
                iconSource: WifiService.signalIcon(WifiService.activeSignal)
                plainIcon: true
                badgeIconColor: Colors.primary
                trailingIconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("settings_24dp.svg"))
                onClicked: internetRoot.networkDetailsRequested(WifiService.activeSsid)
            }
        }
    }

    // Networks section (Available Wi-Fi + Add network)

    Column {
        visible: WifiService.enabled
        width: parent.width
        spacing: Properties.unionPadding

        Text {
            text: "Networks"
            color: Colors.primary
            font.pixelSize: Properties.fontLabelSmall
            font.weight: Font.DemiBold
            leftPadding: Properties.sys.grid.xs
        }

        Column {
            id: networksStack
            width: parent.width
            spacing: Properties.popupListSpacing

            readonly property int netCount: WifiService.availableNetworks.length

            Repeater {
                model: WifiService.availableNetworks

                M3SegmentedItem {
                    required property var modelData
                    required property int index
                    readonly property bool secured: modelData.security && modelData.security.length > 0 && modelData.security !== "--"
                    readonly property bool saved: WifiService.isSaved(modelData.ssid)

                    width: networksStack.width
                    rowIndex: index
                    count: networksStack.netCount + 1
                    title: modelData.ssid
                    subtitle: saved ? "Saved" : ""
                    iconSource: WifiService.signalIcon(modelData.signal)
                    plainIcon: true
                    badgeIconColor: Colors.surfaceVariantOn
                    trailingIconSource: secured ? WifiService.lockIcon() : ""
                    busy: WifiService.connectingSsid === modelData.ssid
                    onClicked: {
                        if (secured && !saved) {
                            internetRoot.passwordPromptRequested(modelData.ssid, modelData.security);
                        } else {
                            WifiService.connect(modelData.ssid);
                        }
                    }
                }
            }

            // "+ Add network" bottom row of segmented stack

            M3SegmentedItem {
                width: networksStack.width
                rowIndex: networksStack.netCount
                count: networksStack.netCount + 1
                title: "Add network"
                iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("add_24dp.svg"))
                iconFallback: "+"
                plainIcon: true
                badgeIconColor: Colors.surfaceVariantOn
                onClicked: {
                    internetRoot.showAddNetwork = !internetRoot.showAddNetwork;
                    if (internetRoot.showAddNetwork) {
                        addSsidInput.clear();
                        addPassInput.clear();
                        addSsidInput.forceInputFocus();
                    }
                }
            }
        }

        // Inline Add Network card

        Rectangle {
            visible: internetRoot.showAddNetwork
            width: parent.width
            implicitHeight: addCol.implicitHeight + 28
            radius: Properties.popupItemOuterRadius
            color: Qt.alpha(Colors.secondary, 0.10)

            Column {
                id: addCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 14
                spacing: 10

                M3TextField {
                    id: addSsidInput
                    width: parent.width
                    label: "Network name (SSID)*"
                }

                M3TextField {
                    id: addPassInput
                    width: parent.width
                    label: "Password"
                    passwordMode: true
                    onAccepted: {
                        if (addSsidInput.text.trim().length > 0) {
                            addHiddenProc.targetSsid = addSsidInput.text.trim();
                            addHiddenProc.targetPass = addPassInput.text;
                            addHiddenProc.running = true;
                        }
                    }
                }

                RowLayout {
                    width: parent.width
                    spacing: 10

                    Item {
                        Layout.fillWidth: true
                    }

                    M3PillButton {
                        text: "Cancel"
                        variant: "outlined"
                        onClicked: internetRoot.showAddNetwork = false
                    }

                    M3PillButton {
                        text: "Save & connect"
                        variant: "filled"
                        blocked: addSsidInput.text.trim().length === 0
                        onClicked: {
                            addHiddenProc.targetSsid = addSsidInput.text.trim();
                            addHiddenProc.targetPass = addPassInput.text;
                            addHiddenProc.running = true;
                        }
                    }
                }
            }
        }
    }
    // Bottom Stack (Saved networks + Non-carrier data usage)

    Column {
        width: parent.width
        spacing: Properties.popupListSpacing

        M3SegmentedItem {
            width: parent.width
            rowIndex: 0
            count: 2
            title: "Saved networks"
            subtitle: internetRoot.savedCount + (internetRoot.savedCount === 1 ? " network" : " networks")
            hideIcon: true
            showChevron: true
            onClicked: internetRoot.savedNetworksRequested()
        }

        M3SegmentedItem {
            width: parent.width
            rowIndex: 1
            count: 2
            title: "Non-carrier data usage"
            subtitle: internetRoot.usageSummary
            hideIcon: true
            onClicked: internetRoot.refreshDataUsage()
        }
    }
}
