// layers/pages/display/AlwaysOnDisplayView.qml
import QtQuick
import QtQuick.Layouts
import "../../.."
import "../../../config"
import "../../../components"
import "../../../M3"
import "../../../services"
import "../../../utils"

Column {
    id: aodRoot
    width: parent ? parent.width : 540
    spacing: Properties.sys.grid.xl

    readonly property string activeMode: (DisplayService.aodMode === "dim" || DisplayService.aodMode === "blackout")
        ? DisplayService.aodMode
        : "blackout"

    Text {
        width: parent.width
        text: "After 5 minutes of inactivity on the lock screen, Always-on display reduces screen brightness or switches to an OLED-safe clock view."
        color: Colors.surfaceVariantOn
        font.pixelSize: Properties.fontBodySmall
        wrapMode: Text.WordWrap
        leftPadding: Properties.sys.grid.xs
        rightPadding: Properties.sys.grid.xs
    }

    M3HeroSwitch {
        width: parent.width
        text: "Always-on display"
        checked: DisplayService.alwaysOnDisplay
        onToggled: {
            DisplayService.alwaysOnDisplay = !DisplayService.alwaysOnDisplay;
            if (DisplayService.alwaysOnDisplay && DisplayService.aodMode !== "dim" && DisplayService.aodMode !== "blackout") {
                DisplayService.aodMode = "blackout";
            }
        }
    }

    Column {
        visible: DisplayService.alwaysOnDisplay
        width: parent.width
        spacing: Properties.unionPadding

        Text {
            text: "Idle behavior (after 5 minutes)"
            color: Colors.primary
            font.pixelSize: Properties.fontLabelSmall
            font.weight: Font.DemiBold
            leftPadding: Properties.sys.grid.xs
        }

        Column {
            width: parent.width
            spacing: Properties.popupListSpacing

            M3SegmentedItem {
                readonly property bool isSelected: aodRoot.activeMode === "dim"
                width: parent.width
                rowIndex: 0
                count: 2
                title: "Dim screen"
                subtitle: "Dims the lock screen wallpaper and widgets with a dark overlay"
                hideIcon: true
                active: isSelected
                showRadio: true
                radioSelected: isSelected
                onClicked: DisplayService.aodMode = "dim"
            }

            M3SegmentedItem {
                readonly property bool isSelected: aodRoot.activeMode === "blackout"
                width: parent.width
                rowIndex: 1
                count: 2
                title: "Blackout"
                subtitle: "Turns the screen pitch black and leaves only a dimmed clock to prevent OLED burn-in"
                hideIcon: true
                active: isSelected
                showRadio: true
                radioSelected: isSelected
                onClicked: DisplayService.aodMode = "blackout"
            }
        }
    }
}
