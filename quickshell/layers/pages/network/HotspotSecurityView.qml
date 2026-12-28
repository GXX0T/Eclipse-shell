// layers/pages/network/HotspotSecurityView.qml
import QtQuick
import Quickshell
import "../../.."
import "../../../config"
import "../../../M3"
import "../../../services"
Column {
    id: securityRoot
    width: parent ? parent.width : 540
    spacing: Properties.sys.grid.xl

    readonly property var securityOptions: [
        { id: "wpa3", label: "WPA3-Personal" },
        { id: "wpa2_wpa3", label: "WPA2/WPA3-Personal" },
        { id: "wpa2", label: "WPA2-Personal" },
        { id: "none", label: "None" }
    ]

    Column {
        width: parent.width
        spacing: Properties.popupListSpacing

        Repeater {
            model: securityRoot.securityOptions

            M3SegmentedItem {
                required property var modelData
                required property int index

                width: parent.width
                rowIndex: index
                count: securityRoot.securityOptions.length
                title: modelData.label
                hideIcon: true
                showRadio: true
                radioSelected: HotspotService.securityMode === modelData.id
                blocked: !HotspotService.supported
                onClicked: {
                    if (!HotspotService.supported) return;
                    HotspotService.applyConfig(
                        HotspotService.ssid,
                        HotspotService.password,
                        modelData.id,
                        HotspotService.bandMode,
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
            text: "Security settings may change if you change the hotspot's frequency"
            color: Colors.surfaceVariantOn
            font.pixelSize: Properties.fontBodySmall
            wrapMode: Text.WordWrap
        }
    }
}
