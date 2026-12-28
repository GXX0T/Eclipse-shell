// layers/pages/network/WifiHotspotView.qml
import QtQuick
import QtQuick.Layouts
import "../../.."
import "../../../config"
import "../../../M3"
import "../../../services"

Column {
    id: wifiHotspotRoot
    width: parent ? parent.width : 540
    spacing: Properties.sys.grid.lg

    property var settingsRoot: null
    signal securityRequested()
    signal speedCompatibilityRequested()

    readonly property bool isBlocked: !HotspotService.supported
    readonly property string securityLabel: {
        if (HotspotService.securityMode === "wpa3") return "WPA3-Personal";
        if (HotspotService.securityMode === "wpa2") return "WPA2-Personal";
        if (HotspotService.securityMode === "none") return "None";
        return "WPA2/WPA3-Personal";
    }
    readonly property string bandLabel: {
        if (HotspotService.bandMode === "a") return "5 GHz / Faster speed";
        if (HotspotService.bandMode === "6GHz") return "6 GHz / Fastest speed";
        return "2.4 GHz / Compatible with most devices";
    }

    onVisibleChanged: {
        if (visible) HotspotService.refresh();
    }

    Text {
        visible: wifiHotspotRoot.isBlocked
        width: parent.width
        text: HotspotService.unsupportedReason
        color: Colors.error
        font.pixelSize: Properties.fontBodyMedium
        wrapMode: Text.WordWrap
    }

    M3HeroSwitch {
        width: parent.width
        text: "Use Wi-Fi hotspot"
        checked: !wifiHotspotRoot.isBlocked && HotspotService.active
        enabled: !wifiHotspotRoot.isBlocked
        opacity: wifiHotspotRoot.isBlocked ? 0.45 : 1.0
        onToggled: {
            if (wifiHotspotRoot.isBlocked || HotspotService.busy) return;
            HotspotService.setEnabled(!HotspotService.active);
        }
    }

    Text {
        visible: HotspotService.busy || HotspotService.lastError.length > 0 || (HotspotService.supported && !HotspotService.supportsConcurrentStaAp)
        width: parent.width
        text: {
            if (HotspotService.busy) return HotspotService.active ? "Stopping hotspot..." : "Starting hotspot...";
            if (HotspotService.lastError.length > 0) return HotspotService.lastError;
            if (!HotspotService.hasWiredUpstream) {
                return "This Wi-Fi adapter cannot stay connected to Wi-Fi while hosting a hotspot. Connect Ethernet to share internet.";
            }
            return "Turning on the hotspot will disconnect Wi-Fi on this adapter and share your Ethernet connection.";
        }
        color: !HotspotService.busy && HotspotService.lastError.length > 0 ? Colors.error : Colors.surfaceVariantOn
        font.pixelSize: Properties.fontBodySmall
        wrapMode: Text.WordWrap
    }

    Column {
        id: settingsRows
        width: parent.width
        spacing: Properties.popupListSpacing

        readonly property bool showPasswordRow: HotspotService.securityMode !== "none"
        readonly property int rowTotal: showPasswordRow ? 4 : 3

        M3SegmentedItem {
            width: parent.width
            rowIndex: 0
            count: parent.rowTotal
            title: "Hotspot name"
            subtitle: HotspotService.ssid
            hideIcon: true
            blocked: wifiHotspotRoot.isBlocked
            onClicked: {
                if (wifiHotspotRoot.isBlocked || !wifiHotspotRoot.settingsRoot) return;
                wifiHotspotRoot.settingsRoot.openTextInput({
                    title: "Hotspot name",
                    text: HotspotService.ssid,
                    placeholder: "Hotspot name",
                    onAccepted: (val) => {
                        if (val.length > 0) {
                            HotspotService.applyConfig(
                                val,
                                HotspotService.password,
                                HotspotService.securityMode,
                                HotspotService.bandMode,
                                HotspotService.autoTurnOff
                            );
                        }
                    }
                });
            }
        }

        M3SegmentedItem {
            width: parent.width
            rowIndex: 1
            count: parent.rowTotal
            title: "Security"
            subtitle: wifiHotspotRoot.securityLabel
            hideIcon: true
            blocked: wifiHotspotRoot.isBlocked
            onClicked: {
                if (!wifiHotspotRoot.isBlocked) wifiHotspotRoot.securityRequested();
            }
        }

        M3SegmentedItem {
            visible: parent.showPasswordRow
            width: parent.width
            rowIndex: 2
            count: parent.rowTotal
            title: "Hotspot password"
            subtitle: HotspotService.password.length > 0
                ? "\u2022".repeat(Math.min(16, HotspotService.password.length))
                : "Set password"
            hideIcon: true
            blocked: wifiHotspotRoot.isBlocked
            onClicked: {
                if (wifiHotspotRoot.isBlocked || !wifiHotspotRoot.settingsRoot) return;
                wifiHotspotRoot.settingsRoot.openPasswordInput({
                    title: "Hotspot password",
                    password: HotspotService.password,
                    onAccepted: (val) => {
                        HotspotService.applyConfig(
                            HotspotService.ssid,
                            val,
                            HotspotService.securityMode,
                            HotspotService.bandMode,
                            HotspotService.autoTurnOff
                        );
                    }
                });
            }
        }

        M3SegmentedItem {
            width: parent.width
            rowIndex: parent.showPasswordRow ? 3 : 2
            count: parent.rowTotal
            title: "Speed & compatibility"
            subtitle: wifiHotspotRoot.bandLabel
            hideIcon: true
            blocked: wifiHotspotRoot.isBlocked
            onClicked: {
                if (!wifiHotspotRoot.isBlocked) wifiHotspotRoot.speedCompatibilityRequested();
            }
        }
    }
}
