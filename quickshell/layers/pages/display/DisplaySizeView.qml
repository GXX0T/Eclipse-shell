import QtQuick
import QtQuick.Layouts
import "./"
import "../../.."
import "../../../config"
import "../../../M3"
import "../../../services"
import "../../../utils"

Column {
    id: viewRoot
    property var settingsRoot: null
    width: parent ? parent.width : 540
    spacing: Properties.sys.grid.xl

    function scaleToRatio(s) {
        if (s < 0.92) return 0.0;
        if (s > 1.08) return 1.0;
        return 0.5;
    }

    Text {
        width: parent.width
        text: "Adjust text and display size"
        color: Colors.surfaceVariantOn
        font.pixelSize: Properties.fontBodyMedium
        wrapMode: Text.WordWrap
        leftPadding: Properties.sys.grid.xs
    }

    Column {
        width: parent.width
        spacing: Properties.unionPadding

        Text {
            text: "Text size"
            color: Colors.primary
            font.pixelSize: Properties.fontLabelSmall
            font.weight: Font.DemiBold
            leftPadding: Properties.sys.grid.xs
        }

        Rectangle {
            width: parent.width
            height: Math.round(96 * Properties.displayScale)
            radius: Properties.popupItemOuterRadius
            color: Qt.alpha(Colors.secondary, 0.10)

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 18
                spacing: Properties.unionMargin

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Properties.unionPadding
                    Text { text: "Small"; color: Colors.surfaceVariantOn; font.pixelSize: Properties.fontBodySmall }
                    Item { Layout.fillWidth: true }
                    Text { text: "Default"; color: Colors.surfaceVariantOn; font.pixelSize: Properties.fontBodySmall }
                    Item { Layout.fillWidth: true }
                    Text { text: "Large"; color: Colors.surfaceVariantOn; font.pixelSize: Properties.fontBodySmall }
                }

                M3Slider {
                    Layout.fillWidth: true
                    value: viewRoot.scaleToRatio(DisplayService.fontScale)
                    steps: 3
                    showValue: false
                    onMoved: (newValue) => {
                        const idx = Math.round(newValue * 2);
                        const scales = [0.85, 1.0, 1.15];
                        DisplayService.fontScale = scales[idx];
                    }
                }
            }
        }
    }

    Column {
        width: parent.width
        spacing: Properties.unionPadding
        visible: DevOptionsService.showDisplaySlider

        Text {
            text: "Display size"
            color: Colors.primary
            font.pixelSize: Properties.fontLabelSmall
            font.weight: Font.DemiBold
            leftPadding: Properties.sys.grid.xs
        }

        Rectangle {
            width: parent.width
            height: Math.round(96 * Properties.displayScale)
            radius: Properties.popupItemOuterRadius
            color: Qt.alpha(Colors.secondary, 0.10)

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 18
                spacing: Properties.unionMargin

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Properties.unionPadding
                    Text { text: "Small"; color: Colors.surfaceVariantOn; font.pixelSize: Properties.fontBodySmall }
                    Item { Layout.fillWidth: true }
                    Text { text: "Default"; color: Colors.surfaceVariantOn; font.pixelSize: Properties.fontBodySmall }
                    Item { Layout.fillWidth: true }
                    Text { text: "Large"; color: Colors.surfaceVariantOn; font.pixelSize: Properties.fontBodySmall }
                }

                M3Slider {
                    Layout.fillWidth: true
                    value: viewRoot.scaleToRatio(DisplayService.displayScale)
                    steps: 3
                    showValue: false
                    blocked: true
                    onMoved: (newValue) => {
                        const idx = Math.round(newValue * 2);
                        const scales = [0.85, 1.0, 1.15];
                        DisplayService.displayScale = scales[idx];
                    }
                }
            }
        }
    }
}
