// layers/pages/system/DeveloperOptionsView.qml
import QtQuick
import QtQuick.Layouts
import "../../.."
import "../../../config"
import "../../../M3"
import "../../../services"

Column {
    id: devRoot
    property var settingsRoot: null
    width: parent ? parent.width : 540
    spacing: Properties.sys.grid.xl

    FontLoader {
        id: googleSansFlex
        source: "../../../fonts/GoogleSansFlex.ttf"
    }

    Text {
        width: parent.width
        text: "Development settings and experimental feature flags."
        color: Colors.surfaceVariantOn
        font.family: googleSansFlex.name
        font.pixelSize: Properties.fontBodyMedium
        wrapMode: Text.WordWrap
        leftPadding: Properties.sys.grid.xs
    }

    Column {
        width: parent.width
        spacing: Properties.unionPadding

        Text {
            text: "Feature flags"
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
                count: 4
                title: "Show Navigation mode"
                subtitle: "Enable Navigation mode setting in System > Interaction"
                hideIcon: true
                showSwitch: true
                checked: DevOptionsService.showNavigationMode
                onToggled: DevOptionsService.showNavigationMode = !DevOptionsService.showNavigationMode
                onClicked: DevOptionsService.showNavigationMode = !DevOptionsService.showNavigationMode
            }

            M3SegmentedItem {
                width: parent.width
                rowIndex: 1
                count: 4
                title: "Show Display slider"
                subtitle: "Enable Display size slider in Display > Display size & text"
                hideIcon: true
                showSwitch: true
                checked: DevOptionsService.showDisplaySlider
                onToggled: DevOptionsService.showDisplaySlider = !DevOptionsService.showDisplaySlider
                onClicked: DevOptionsService.showDisplaySlider = !DevOptionsService.showDisplaySlider
            }

            M3SegmentedItem {
                width: parent.width
                rowIndex: 2
                count: 4
                title: "Show Accessibility"
                subtitle: "Show Accessibility category in Settings main menu"
                hideIcon: true
                showSwitch: true
                checked: DevOptionsService.showAccessibility
                onToggled: DevOptionsService.showAccessibility = !DevOptionsService.showAccessibility
                onClicked: DevOptionsService.showAccessibility = !DevOptionsService.showAccessibility
            }

            M3SegmentedItem {
                width: parent.width
                rowIndex: 3
                count: 4
                title: "Disable opacity"
                subtitle: "Make shell transparency fully opaque"
                hideIcon: true
                showSwitch: true
                checked: DevOptionsService.disableOpacity
                onToggled: DevOptionsService.disableOpacity = !DevOptionsService.disableOpacity
                onClicked: DevOptionsService.disableOpacity = !DevOptionsService.disableOpacity
            }
        }
    }
}
