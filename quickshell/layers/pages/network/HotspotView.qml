// layers/pages/network/HotspotView.qml
import QtQuick
import "../../.."
import "../../../config"
import "../../../M3"
import "../../../services"

Column {
    id: hotspotRoot
    width: parent ? parent.width : 540
    spacing: Properties.sys.grid.lg

    signal wifiHotspotDetailsRequested()

    onVisibleChanged: {
        if (visible) HotspotService.refresh();
    }

    Text {
        width: parent.width
        text: HotspotService.supported
            ? "Use Wi-Fi hotspot to share this PC's internet connection with nearby devices."
            : HotspotService.unsupportedReason
        color: HotspotService.supported ? Colors.surfaceVariantOn : Colors.error
        font.pixelSize: Properties.fontBodyMedium
        wrapMode: Text.WordWrap
    }

    Column {
        width: parent.width
        spacing: Properties.popupListSpacing

        M3SegmentedItem {
            width: parent.width
            rowIndex: 0
            count: 1
            title: "Wi-Fi hotspot"
            subtitle: {
                if (!HotspotService.supported) return "Not supported on this PC";
                if (!HotspotService.active) return "Not sharing internet with other devices";
                const c = HotspotService.connectedClients;
                return c === 1 ? "1 device connected" : (c + " devices connected");
            }
            hideIcon: true
            showChevron: true
            showSwitch: true
            checked: HotspotService.supported && HotspotService.active
            opacity: HotspotService.supported ? 1.0 : 0.55
            onToggled: {
                if (HotspotService.supported) {
                    HotspotService.setEnabled(!HotspotService.active);
                }
            }
            onClicked: hotspotRoot.wifiHotspotDetailsRequested()
        }
    }
}
