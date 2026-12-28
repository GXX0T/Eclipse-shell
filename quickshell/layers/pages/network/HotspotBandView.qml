// layers/pages/network/HotspotBandView.qml
import QtQuick
import Quickshell
import "../../.."
import "../../../config"
import "../../../M3"
import "../../../services"
Column {
    id: bandRoot
    width: parent ? parent.width : 540
    spacing: Properties.sys.grid.xl

    Text {
        width: parent.width
        text: "Choose a frequency for your hotspot. The frequency affects the connection speed and what types of devices can find your hotspot."
        color: Colors.surfaceVariantOn
        font.pixelSize: Properties.fontBodyMedium
        wrapMode: Text.WordWrap
    }

    Column {
        width: parent.width
        spacing: Properties.unionPadding

        Text {
            text: "Preferred frequency"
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
                count: 3
                title: "2.4 GHz"
                subtitle: HotspotService.supports24
                    ? "Slower speeds. Compatible with most devices."
                    : "Not available in your country or region"
                hideIcon: true
                showRadio: true
                blocked: !HotspotService.supported || !HotspotService.supports24
                radioSelected: HotspotService.bandMode === "bg"
                onClicked: {
                    if (!HotspotService.supported || !HotspotService.supports24) return;
                    HotspotService.applyConfig(
                        HotspotService.ssid,
                        HotspotService.password,
                        HotspotService.securityMode,
                        "bg",
                        HotspotService.autoTurnOff
                    );
                }
            }

            M3SegmentedItem {
                width: parent.width
                rowIndex: 1
                count: 3
                title: "5 GHz"
                subtitle: HotspotService.supports5
                    ? "Faster speeds. Compatible with newer devices."
                    : "Not available in your country or region"
                hideIcon: true
                showRadio: true
                blocked: !HotspotService.supported || !HotspotService.supports5
                radioSelected: HotspotService.bandMode === "a"
                onClicked: {
                    if (!HotspotService.supported || !HotspotService.supports5) return;
                    HotspotService.applyConfig(
                        HotspotService.ssid,
                        HotspotService.password,
                        HotspotService.securityMode,
                        "a",
                        HotspotService.autoTurnOff
                    );
                }
            }

            M3SegmentedItem {
                width: parent.width
                rowIndex: 2
                count: 3
                title: "6 GHz"
                subtitle: HotspotService.supports6
                    ? "Fastest speeds. Compatible with few devices."
                    : "Not available in your country or region"
                hideIcon: true
                showRadio: true
                blocked: !HotspotService.supported || !HotspotService.supports6
                radioSelected: HotspotService.bandMode === "6GHz"
                onClicked: {
                    if (!HotspotService.supported || !HotspotService.supports6) return;
                    HotspotService.applyConfig(
                        HotspotService.ssid,
                        HotspotService.password,
                        HotspotService.securityMode,
                        "6GHz",
                        HotspotService.autoTurnOff
                    );
                }
            }
        }
    }

    Column {
        width: parent.width
        spacing: Properties.sys.grid.sm

        Image {
            width: Math.round(20 * Properties.displayScale)
            height: width
            source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("info_24dp.svg"))
            sourceSize: Qt.size(40, 40)
        }

        Text {
            width: parent.width
            text: "If your preferred frequency isn't available, your hotspot may use a different one. Hotspot security settings may change if you change the frequency."
            color: Colors.surfaceVariantOn
            font.pixelSize: Properties.fontBodySmall
            wrapMode: Text.WordWrap
        }
    }
}
