// layers/pages/network/Page.qml
import QtQuick
import QtQuick.Layouts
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
    spacing: Properties.sys.grid.lg

    // Current network settings sub-page.
    property string subPage: "main"
    property string detailReturnPage: "internet"

    property string hotspotSummary: "Off"

    function applyRoute(targetSubPage, payload) {
        if (targetSubPage === "network_detail" && payload && payload.ssid) {
            detailReturnPage = "internet";
            netDetailView.openFor(payload.ssid, payload.connected);
            subPage = "network_detail";
            subNav.resetImmediate("network_detail");
            return;
        }
        if (targetSubPage === "wifi_password" && payload && payload.ssid) {
            wifiPassView.openFor(payload.ssid, payload.security || "");
            subPage = "wifi_password";
            subNav.resetImmediate("wifi_password");
            return;
        }
        const next = (targetSubPage === "internet" || targetSubPage === "hotspot" || targetSubPage === "wifi_hotspot" || targetSubPage === "hotspot_security" || targetSubPage === "hotspot_band")
            ? targetSubPage
            : "main";
        subPage = next;
        subNav.resetImmediate(next);
    }


    function openNetworkDetail(ssid, isConnected, returnTo) {
        detailReturnPage = returnTo || "internet";
        netDetailView.openFor(ssid, isConnected);
        subPage = "network_detail";
    }

    function refreshNetworkStatus() {
        netStatusProc.lines = [];
        netStatusProc.running = true;
    }

    onVisibleChanged: {
        if (visible) {
            refreshNetworkStatus();
        } else {
            subPage = "main";
            subNav.resetImmediate("main");
        }
    }

    Component.onCompleted: refreshNetworkStatus()

    Timer {
        interval: 4000
        running: pageRoot.visible
        repeat: true
        onTriggered: pageRoot.refreshNetworkStatus()
    }

    // Live hotspot status probe
    Process {
        id: netStatusProc
        property var lines: []
        command: [
            "sh", "-c",
            "HS=$(nmcli -t -f NAME,TYPE connection show --active 2>/dev/null | while IFS=: read -r n t; do " +
            "  if [ \"$t\" = \"802-11-wireless\" ]; then " +
            "    m=$(nmcli -g 802-11-wireless.mode connection show \"$n\" 2>/dev/null); " +
            "    [ \"$m\" = \"ap\" ] && echo \"$n\" && break; " +
            "  fi; " +
            "done); " +
            "echo \"HS:$HS\""
        ]
        stdout: SplitParser {
            onRead: (line) => {
                const t = line.trim();
                if (t.length > 0) netStatusProc.lines.push(t);
            }
        }
        onExited: {
            let hsName = "";

            for (let i = 0; i < lines.length; ++i) {
                const row = lines[i];
                if (row.startsWith("HS:")) hsName = row.slice(3).trim();
            }

            pageRoot.hotspotSummary = hsName.length > 0 ? hsName : "Off";
            lines = [];
        }
    }

    M3SubPageContainer {
        id: subNav
        width: parent.width
        currentPage: pageRoot.subPage
        headerTitle: {
            if (pageRoot.subPage === "internet") return "Internet";
            if (pageRoot.subPage === "wifi_password") return wifiPassView.targetSsid;
            if (pageRoot.subPage === "saved_networks") return "Saved networks";
            if (pageRoot.subPage === "network_detail") return "Network details";
            if (pageRoot.subPage === "hotspot") return "Hotspot & tethering";
            if (pageRoot.subPage === "wifi_hotspot") return "Wi-Fi hotspot";
            if (pageRoot.subPage === "hotspot_security") return "Security";
            if (pageRoot.subPage === "hotspot_band") return "Speed & compatibility";
            return "";
        }
        onBackRequested: {
            if (pageRoot.subPage === "network_detail") {
                if (pageRoot.detailReturnPage === "saved_networks") savedNetsView.refresh();
                internetView.refreshSavedCount();
                pageRoot.subPage = pageRoot.detailReturnPage;
                return;
            }
            if (pageRoot.subPage === "saved_networks") {
                internetView.refreshSavedCount();
                pageRoot.subPage = "internet";
                return;
            }
            if (pageRoot.subPage === "wifi_password") {
                pageRoot.subPage = "internet";
                return;
            }
            if (pageRoot.subPage === "wifi_hotspot") {
                pageRoot.subPage = "hotspot";
                return;
            }
            if (pageRoot.subPage === "hotspot_security" || pageRoot.subPage === "hotspot_band") {
                pageRoot.subPage = "wifi_hotspot";
                return;
            }
            if (pageRoot.subPage === "internet" && internetView.handleBack()) {
                return;
            }
            pageRoot.subPage = "main";
            pageRoot.refreshNetworkStatus();
        }

        // Main network overview
        Column {
            visible: pageRoot.subPage === "main"
            width: parent.width
            spacing: Properties.popupListSpacing

            M3SegmentedItem {
                width: parent.width
                rowIndex: 0
                count: 2
                title: "Internet"
                subtitle: {
                    if (!WifiService.enabled) return "Off";
                    return WifiService.hasConnected ? WifiService.activeSsid : "Not connected";
                }
                iconSource: WifiService.statusIcon(WifiService.enabled, WifiService.hasConnected, WifiService.activeSignal)
                iconFallback: "  "
                badgeColor: "transparent"
                badgeIconColor: Colors.surfaceVariantOn
                showChevron: true
                onClicked: pageRoot.subPage = "internet"
            }

            M3SegmentedItem {
                width: parent.width
                rowIndex: 1
                count: 2
                title: "Hotspot & tethering"
                subtitle: !HotspotService.supported && HotspotService.probed
                    ? "Unsupported"
                    : pageRoot.hotspotSummary
                iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("wifi_tethering_24dp.svg"))
                iconFallback: "  "
                badgeColor: "transparent"
                badgeIconColor: Colors.surfaceVariantOn
                blocked: false
                opacity: (!HotspotService.supported && HotspotService.probed) ? 0.6 : 1.0
                showChevron: true
                onClicked: pageRoot.subPage = "hotspot"
            }

        }

        // Internet sub-page
        InternetView {
            id: internetView
            visible: pageRoot.subPage === "internet"
            width: parent.width
            onPasswordPromptRequested: (ssid, security) => {
                wifiPassView.openFor(ssid, security);
                pageRoot.subPage = "wifi_password";
            }
            onNetworkDetailsRequested: (ssid) => {
                pageRoot.openNetworkDetail(ssid, true, "internet");
            }
            onSavedNetworksRequested: {
                savedNetsView.refresh();
                pageRoot.subPage = "saved_networks";
            }
        }

        // Wi-Fi password sub-sub-page
        WifiPasswordView {
            id: wifiPassView
            visible: pageRoot.subPage === "wifi_password"
            width: parent.width
            onCancelled: pageRoot.subPage = "internet"
            onConnected: {
                internetView.refreshSavedCount();
                pageRoot.subPage = "internet";
            }
        }

        // Saved networks sub-sub-page
        SavedNetworksView {
            id: savedNetsView
            visible: pageRoot.subPage === "saved_networks"
            width: parent.width
            onNetworkSelected: (ssid, isConnected) => {
                pageRoot.openNetworkDetail(ssid, isConnected, "saved_networks");
            }
        }

        // Network details sub-sub-page
        NetworkDetailView {
            id: netDetailView
            visible: pageRoot.subPage === "network_detail"
            width: parent.width
            onForgotten: {
                internetView.refreshSavedCount();
                if (pageRoot.detailReturnPage === "saved_networks") savedNetsView.refresh();
                pageRoot.subPage = pageRoot.detailReturnPage;
            }
            onConnectionStateChanged: {
                internetView.refreshSavedCount();
                if (pageRoot.detailReturnPage === "saved_networks") savedNetsView.refresh();
            }
        }

        // Hotspot sub-page
        HotspotView {
            visible: pageRoot.subPage === "hotspot"
            width: parent.width
            onWifiHotspotDetailsRequested: pageRoot.subPage = "wifi_hotspot"
        }

        WifiHotspotView {
            visible: pageRoot.subPage === "wifi_hotspot"
            width: parent.width
            settingsRoot: pageRoot.settingsRoot
            onSecurityRequested: pageRoot.subPage = "hotspot_security"
            onSpeedCompatibilityRequested: pageRoot.subPage = "hotspot_band"
        }

        HotspotSecurityView {
            visible: pageRoot.subPage === "hotspot_security"
            width: parent.width
        }

        HotspotBandView {
            visible: pageRoot.subPage === "hotspot_band"
            width: parent.width
        }

    }
}
