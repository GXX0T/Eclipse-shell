// layers/pages/bluetooth/Page.qml
import QtQuick
import Quickshell
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell.Bluetooth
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

    property string subPage: "main"
    property var selectedDevice: null

    readonly property string hostName: settingsRoot?.deviceSummary || BluetoothService.adapter?.name || "This device"

    function applyRoute(target, payload) {
        const next = target && target.length > 0 ? target : "main";
        selectedDevice = payload !== undefined ? payload : null;
        if (next === "pair") BluetoothService.startDiscovery();
        else BluetoothService.stopDiscovery();
        subPage = next;
        subNav.resetImmediate(next);
    }

    Component.onCompleted: {
        if (Properties.settingsTargetPage === "bluetooth" && Properties.settingsTargetSubPage.length > 0) {
            applyRoute(Properties.settingsTargetSubPage, Properties.settingsTargetPayload);
            Properties.settingsTargetSubPage = "";
            Properties.settingsTargetPayload = null;
        }
    }

        onVisibleChanged: {
        if (!visible) {
            BluetoothService.stopDiscovery();
            selectedDevice = null;
            subPage = "main";
            subNav.resetImmediate("main");
        }
    }


    function openSubPage(target, dev) {
        if (dev !== undefined) selectedDevice = dev;
        if (target === "pair") BluetoothService.startDiscovery();
        else BluetoothService.stopDiscovery();
        subPage = target;
    }

    // Bluetooth off toggle
    M3SegmentedItem {
        visible: !BluetoothService.enabled
        width: parent.width
        rowIndex: 0
        count: 1
        title: "Use Bluetooth"
        subtitle: "Turn on to connect and pair devices"
        iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("bluetooth_24dp.svg"))
        iconFallback: "\udb80\udcaf"
        onClicked: BluetoothService.toggle()
    }

    // Reusable M3 Animated Sub-Page Container
    M3SubPageContainer {
        id: subNav
        visible: BluetoothService.enabled
        width: parent.width
        currentPage: pageRoot.subPage
        headerTitle: {
            if (pageRoot.subPage === "pair") return "Pair new device";
            if (pageRoot.subPage === "saved") return "Saved devices";
            if (pageRoot.subPage === "detail") return "Device details";
            return "";
        }
        onBackRequested: pageRoot.openSubPage("main", null)

        // =====================================================================
        // MAIN VIEW
        // =====================================================================
        Column {
            visible: pageRoot.subPage === "main"
            width: parent.width
            spacing: Properties.sys.grid.lg

            // Connected devices (now uses SavedDeviceRow with ">" + settings gear)
            Column {
                visible: BluetoothService.connectedDevices.length > 0
                width: parent.width
                spacing: Properties.unionPadding

                Text {
                    text: "Connected devices"
                    color: Colors.primary
                    font.pixelSize: Properties.fontLabelSmall
                    font.weight: Font.DemiBold
                    leftPadding: Properties.sys.grid.xs
                }

                Column {
                    id: connectedStack
                    width: parent.width
                    spacing: Properties.popupListSpacing

                    Repeater {
                        model: BluetoothService.connectedDevices

                        SavedDeviceRow {
                            required property var modelData
                            required property int index
                            width: connectedStack.width
                            deviceData: modelData
                            rowIndex: index
                            count: BluetoothService.connectedDevices.length
                            onDetailsRequested: (dev) => pageRoot.openSubPage("detail", dev)
                        }
                    }
                }
            }

            // "+ Pair new device" card
            M3SegmentedItem {
                width: parent.width
                rowIndex: 0
                count: 1
                title: "Pair new device"
                iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("add_24dp.svg"))
                iconFallback: "+"
                onClicked: pageRoot.openSubPage("pair", null)
            }

            // Saved devices stack (top 3 + "> See all")
            Column {
                visible: BluetoothService.allKnownDevices.length > 0
                width: parent.width
                spacing: Properties.unionPadding

                Text {
                    text: "Saved devices"
                    color: Colors.primary
                    font.pixelSize: Properties.fontLabelSmall
                    font.weight: Font.DemiBold
                    leftPadding: Properties.sys.grid.xs
                }

                Column {
                    id: savedStack
                    width: parent.width
                    spacing: Properties.popupListSpacing

                    readonly property var previewDevices: BluetoothService.savedDevices.length > 0
                        ? BluetoothService.savedDevices.slice(0, 3)
                        : BluetoothService.allKnownDevices.slice(0, 3)

                    Repeater {
                        model: savedStack.previewDevices

                        SavedDeviceRow {
                            required property var modelData
                            required property int index
                            width: savedStack.width
                            deviceData: modelData
                            rowIndex: index
                            count: savedStack.previewDevices.length + 1
                            onDetailsRequested: (dev) => pageRoot.openSubPage("detail", dev)
                        }
                    }

                    // "> See all" bottom segmented row
                    M3SegmentedItem {
                        width: savedStack.width
                        rowIndex: savedStack.previewDevices.length
                        count: savedStack.previewDevices.length + 1
                        title: "See all"
                        iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("chevron_right_24dp.svg"))
                        iconFallback: "\u203A"
                        onClicked: pageRoot.openSubPage("saved", null)
                    }
                }
            }

            // Visibility footer
            Column {
                width: parent.width
                topPadding: Properties.unionPadding
                leftPadding: Properties.sys.grid.xs
                spacing: Properties.unionPadding

                Item {
                    width: 20
                    height: 20

                    Image {
                        id: infoImg
                        anchors.fill: parent
                        visible: false
                        sourceSize: Qt.size(width * 2, height * 2)
                        source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("info_fill_24dp.svg"))
                    }

                    MultiEffect {
                        anchors.fill: infoImg
                        source: infoImg
                        visible: infoImg.status === Image.Ready
                        autoPaddingEnabled: false
                        colorization: 1.0
                        colorizationColor: Colors.outline
                    }
                }

                Text {
                    width: parent.width
                    text: "Visible as \u201C" + pageRoot.hostName + "\u201D to other devices"
                    color: Colors.outline
                    font.pixelSize: Properties.fontBodySmall
                    wrapMode: Text.WordWrap
                }
            }
        }

        // =====================================================================
        // SUB-VIEWS
        // =====================================================================
        PairDeviceView {
            visible: pageRoot.subPage === "pair"
            width: parent.width
            hostDeviceName: pageRoot.hostName
        }

        Column {
            id: allSavedView
            visible: pageRoot.subPage === "saved"
            width: parent.width
            spacing: Properties.popupListSpacing

            Repeater {
                model: BluetoothService.allKnownDevices

                SavedDeviceRow {
                    required property var modelData
                    required property int index

                    width: allSavedView.width
                    deviceData: modelData
                    rowIndex: index
                    count: BluetoothService.allKnownDevices.length
                    onDetailsRequested: (dev) => pageRoot.openSubPage("detail", dev)
                }
            }
        }

        DeviceDetailView {
            visible: pageRoot.subPage === "detail" && pageRoot.selectedDevice !== null
            width: parent.width
            device: pageRoot.selectedDevice
            onForgotten: pageRoot.openSubPage("main", null)
        }
    }
}
