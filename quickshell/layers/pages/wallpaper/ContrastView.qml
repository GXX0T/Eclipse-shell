// layers/pages/wallpaper/ContrastView.qml
import QtQuick
import "../../.."
import "../../../config"
import "../../../M3"
import "../../../services"
import "../../../utils"

Column {
    id: contrastRoot
    width: parent ? parent.width : 540
    spacing: Properties.sys.grid.lg

    readonly property string selectedContrast: ColorService.colorContrast

    FontLoader {
        id: googleSansFlex
        source: "../../../fonts/GoogleSansFlex.ttf"
    }

    Text {
        width: parent.width
        text: "Adjust color contrast across buttons, text, and cards."
        color: Colors.surfaceVariantOn
        font.family: googleSansFlex.name
        font.pixelSize: Properties.fontBodySmall
        wrapMode: Text.WordWrap
        leftPadding: Properties.sys.grid.xs
        rightPadding: Properties.sys.grid.xs
    }

    Column {
        width: parent.width
        spacing: Properties.popupListSpacing

        M3SegmentedItem {
            width: parent.width
            rowIndex: 0
            count: 3
            title: "Default"
            subtitle: "Standard Material You contrast"
            hideIcon: true
            active: contrastRoot.selectedContrast === "default"
            showRadio: true
            radioSelected: contrastRoot.selectedContrast === "default"
            onClicked: ColorService.colorContrast = "default"
        }

        M3SegmentedItem {
            width: parent.width
            rowIndex: 1
            count: 3
            title: "Medium"
            subtitle: "Slightly stronger borders and text contrast"
            hideIcon: true
            active: contrastRoot.selectedContrast === "medium"
            showRadio: true
            radioSelected: contrastRoot.selectedContrast === "medium"
            onClicked: ColorService.colorContrast = "medium"
        }

        M3SegmentedItem {
            width: parent.width
            rowIndex: 2
            count: 3
            title: "High"
            subtitle: "Maximum contrast for readability"
            hideIcon: true
            active: contrastRoot.selectedContrast === "high"
            showRadio: true
            radioSelected: contrastRoot.selectedContrast === "high"
            onClicked: ColorService.colorContrast = "high"
        }
    }
}
