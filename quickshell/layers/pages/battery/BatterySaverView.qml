// layers/pages/battery/BatterySaverView.qml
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
    id: saverRoot
    property var settingsRoot: null
    width: parent ? parent.width : 540
    spacing: Properties.sys.grid.xl

    readonly property var saverModes: [
        {
            id: "standard",
            title: "Standard Battery Saver",
            subtitle: "Limits visual effects and background activity. Turns on dark theme, if not already on."
        },
        {
            id: "extreme",
            title: "Extreme Battery Saver",
            subtitle: "Includes all changes listed above. Also pauses Hyprland blur & animations and silences notifications."
        }
    ]

    FontLoader {
        id: googleSansFlex
        source: "../../../fonts/GoogleSansFlex.ttf"
    }

    // Description
    Text {
        width: parent.width
        text: "Save power to help your battery last longer between charges"
        color: Colors.surfaceVariantOn
        font.family: googleSansFlex.name
        font.pixelSize: Properties.fontBodyMedium
        wrapMode: Text.WordWrap
        leftPadding: Properties.sys.grid.xs
        rightPadding: Properties.sys.grid.xs
    }

    // Hero Switch Banner ("Use Battery Saver")
    M3HeroSwitch {
        width: parent.width
        text: "Use Battery Saver"
        blocked: !BatteryService.hasBattery
        checked: BatteryService.hasBattery && BatteryService.batterySaverEnabled
        onToggled: BatteryService.batterySaverEnabled = !BatteryService.batterySaverEnabled
    }

    // Standard vs Extreme Battery Saver Radio Segmented List
    Column {
        id: modesList
        width: parent.width
        spacing: Properties.popupListSpacing

        Repeater {
            model: saverRoot.saverModes

            M3SegmentedItem {
                required property var modelData
                required property int index

                width: modesList.width
                rowIndex: index
                count: saverRoot.saverModes.length
                title: modelData.title
                subtitle: modelData.subtitle
                hideIcon: true
                showRadio: true
                blocked: !BatteryService.hasBattery
                radioSelected: (BatteryService.batterySaverMode || "standard") === modelData.id
                onClicked: BatteryService.batterySaverMode = modelData.id
            }
        }
    }

    // Footer Info Note
    Column {
        width: parent.width
        topPadding: Properties.sys.grid.xs
        spacing: 10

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
            text: "Battery Saver turns on dark theme, lowers power usage, and limits background visual effects"
            font.family: googleSansFlex.name
            font.pixelSize: Properties.fontLabelSmall
            color: Colors.surfaceVariantOn
            wrapMode: Text.WordWrap
        }
    }
}
