// layers/pages/battery/Page.qml
import QtQuick
import Quickshell
import QtQuick.Layouts
import QtQuick.Effects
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

    // Sub-page state ("main" | "battery_saver")
    property string subPage: "main"

    function applyRoute(targetSubPage, payload) {
        const next = (targetSubPage === "battery_saver") ? "battery_saver" : "main";
        subPage = next;
        subNav.resetImmediate(next);
    }

    onVisibleChanged: {
        if (!visible) {
            subPage = "main";
            subNav.resetImmediate("main");
        } else {
            BatteryService.refresh();
        }
    }

    readonly property var performanceProfiles: [
        {
            id: "performance",
            title: "Performance",
            subtitle: "Prioritize maximum speed and responsiveness"
        },
        {
            id: "balanced",
            title: "Balanced",
            subtitle: "Automatically balance performance and energy use"
        },
        {
            id: "power-saver",
            title: "Power Saver",
            subtitle: "Reduce power usage to extend battery life"
        }
    ]

    FontLoader {
        id: googleSansFlex
        source: "../../../fonts/GoogleSansFlex.ttf"
    }

    M3SubPageContainer {
        id: subNav
        width: parent.width
        currentPage: pageRoot.subPage
        headerTitle: pageRoot.subPage === "battery_saver" ? "Battery Saver" : ""
        onBackRequested: pageRoot.subPage = "main"

        // 1. Main Battery & performance view
        Column {
            visible: pageRoot.subPage === "main"
            width: subNav.width
            spacing: Properties.sys.grid.xl

            // Hero Battery Status (grayed out when no battery is present)
            Column {
                width: parent.width
                spacing: Properties.unionMargin
                opacity: BatteryService.hasBattery ? 1.0 : 0.45

                RowLayout {
                    width: parent.width
                    spacing: Properties.sys.grid.micro

                    Text {
                        Layout.alignment: Qt.AlignBaseline
                        text: BatteryService.hasBattery ? String(BatteryService.percentage) : "--"
                        font.family: googleSansFlex.name
                        font.pixelSize: 44
                        font.weight: Font.Normal
                        color: Colors.surfaceOn
                    }

                    Text {
                        Layout.alignment: Qt.AlignBaseline
                        text: "%"
                        font.family: googleSansFlex.name
                        font.pixelSize: Properties.fontBodySmall
                        font.weight: Font.Medium
                        color: Colors.surfaceVariantOn
                    }

                    Item { Layout.fillWidth: true }
                }

                M3SegmentedProgress {
                    width: parent.width
                    barHeight: 36
                    barRadius: 16
                    innerRadius: 4
                    gapWidth: 4
                    value: BatteryService.hasBattery ? (BatteryService.percentage / 100.0) : 0.0
                }

                Text {
                    visible: text.length > 0
                    text: BatteryService.timeEstimateText
                    font.family: googleSansFlex.name
                    font.pixelSize: Properties.fontBodySmall
                    color: Colors.surfaceVariantOn
                }
            }

            // Battery Section (sub-page leader stays clickable; unsupported toggle grays out)
            Column {
                width: parent.width
                spacing: Properties.unionPadding

                Text {
                    text: "Battery"
                    color: Colors.primary
                    font.family: googleSansFlex.name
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
                        count: 2
                        title: "Battery Saver"
                        subtitle: BatteryService.hasBattery ? BatteryService.batterySaverSubtitle : "Battery unavailable"
                        hideIcon: true
                        showChevron: true
                        onClicked: pageRoot.subPage = "battery_saver"
                    }

                    M3SegmentedItem {
                        width: parent.width
                        rowIndex: 1
                        count: 2
                        title: "Battery percentage"
                        subtitle: "Show battery percentage in status bar"
                        hideIcon: true
                        showSwitch: true
                        blocked: !BatteryService.hasBattery
                        checked: BatteryService.hasBattery && BatteryService.batteryPercentageInBar
                        onToggled: BatteryService.batteryPercentageInBar = !BatteryService.batteryPercentageInBar
                        onClicked: BatteryService.batteryPercentageInBar = !BatteryService.batteryPercentageInBar
                    }
                }
            }

            // Performance Section (3 radio segmented items; grayed out if power-profiles-daemon unavailable)
            Column {
                width: parent.width
                spacing: Properties.unionPadding

                Text {
                    text: "Performance"
                    color: Colors.primary
                    font.family: googleSansFlex.name
                    font.pixelSize: Properties.fontLabelSmall
                    font.weight: Font.DemiBold
                    leftPadding: Properties.sys.grid.xs
                }

                Column {
                    id: perfList
                    width: parent.width
                    spacing: Properties.popupListSpacing

                    Repeater {
                        model: pageRoot.performanceProfiles

                        M3SegmentedItem {
                            required property var modelData
                            required property int index

                            width: perfList.width
                            rowIndex: index
                            count: pageRoot.performanceProfiles.length
                            title: modelData.title
                            subtitle: modelData.subtitle
                            hideIcon: true
                            showRadio: true
                            blocked: !BatteryService.hasPowerProfiles
                            radioSelected: (BatteryService.powerProfile || "balanced") === modelData.id
                            onClicked: BatteryService.setPowerProfile(modelData.id)
                        }
                    }
                }
            }

            // Footer Info Note
            Column {
                width: parent.width
                topPadding: Properties.sys.grid.xs
                spacing: 10
                opacity: BatteryService.hasBattery ? 1.0 : 0.45

                Item {
                    width: Math.round(20 * Properties.displayScale)
                    height: Math.round(20 * Properties.displayScale)

                    Image {
                        id: infoSvg
                        anchors.fill: parent
                        visible: false
                        sourceSize: Qt.size(Math.round(40 * Properties.displayScale), Math.round(40 * Properties.displayScale))
                        source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("info_24dp.svg"))
                    }

                    MultiEffect {
                        anchors.fill: infoSvg
                        source: infoSvg
                        autoPaddingEnabled: false
                        colorization: 1.0
                        colorizationColor: Colors.surfaceVariantOn
                    }
                }

                Text {
                    width: parent.width
                    text: "Remaining battery life is approximate and can change based on usage"
                    font.family: googleSansFlex.name
                    font.pixelSize: Properties.fontLabelSmall
                    color: Colors.surfaceVariantOn
                    wrapMode: Text.WordWrap
                }
            }
        }

        // 2. Battery Saver sub-page placeholder
        Loader {
            width: subNav.width
            active: pageRoot.subPage === "battery_saver"
            sourceComponent: BatterySaverView {
                settingsRoot: pageRoot.settingsRoot
            }
        }

    }
}
