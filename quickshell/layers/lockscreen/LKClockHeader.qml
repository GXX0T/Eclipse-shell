// layers/lockscreen/LKClockHeader.qml
import QtQuick
import QtQuick.Layouts
import "../.."
import "../../config"

ColumnLayout {
    id: clockBox

    required property real clampedReveal
    required property real aodProgress
    required property bool isBlackoutAod
    required property real aodShiftX
    required property real aodShiftY
    required property string timeString
    required property string dateString

    spacing: Properties.unionPadding

    transform: Translate {
        x: clockBox.aodShiftX * clockBox.aodProgress
        y: clockBox.aodShiftY * clockBox.aodProgress
    }

    FontLoader {
        id: googleSansFlex
        source: "../../fonts/GoogleSansFlex.ttf"
    }

    Item {
        Layout.alignment: Qt.AlignHCenter
        implicitWidth: timeText.implicitWidth
        implicitHeight: timeText.implicitHeight

        transform: Scale {
            origin.x: timeText.width * 0.5
            origin.y: timeText.height * 0.5
            xScale: 0.88 + (clockBox.clampedReveal * 0.22)
            yScale: 1.04 - (clockBox.clampedReveal * 0.08)
        }

        Text {
            id: timeText
            anchors.centerIn: parent
            text: clockBox.timeString
            font.family: googleSansFlex.name
            font.pixelSize: Math.max(84, 140 - (clockBox.clampedReveal * 48))
            font.variableAxes: ({
                "wdth": 72 + (clockBox.clampedReveal * 52),
                "wght": 760 - (clockBox.clampedReveal * 280),
                "ROND": 100
            })
            color: Colors.surfaceOn
            opacity: clockBox.isBlackoutAod
                ? Math.max(0.0, 1.0 - clockBox.aodProgress)
                : (1.0 - clockBox.aodProgress * 0.30)
            visible: opacity > 0.001
        }

        // OLED Blackout Border-Only Outline Clock
        Item {
            id: outlineClockLayer
            anchors.centerIn: parent
            width: timeText.implicitWidth + Math.round(24 * Properties.displayScale)
            height: timeText.implicitHeight + Math.round(24 * Properties.displayScale)
            opacity: clockBox.isBlackoutAod ? clockBox.aodProgress : 0.0
            visible: opacity > 0.001
            readonly property real borderWidth: Math.round(3.0 * Properties.displayScale)

            Text {
                id: outlineGlyphSource
                anchors.centerIn: parent
                text: timeText.text
                font.family: timeText.font.family
                font.pixelSize: timeText.font.pixelSize
                font.variableAxes: timeText.font.variableAxes
                color: Qt.alpha(Colors.surfaceOn, 0.65)
                visible: false
                layer.enabled: true
            }

            Repeater {
                model: [
                    [-1, 0], [ 1, 0], [ 0, -1], [ 0, 1],
                    [-0.71, -0.71], [ 0.71, -0.71], [-0.71, 0.71], [ 0.71, 0.71]
                ]

                ShaderEffectSource {
                    required property var modelData
                    sourceItem: outlineGlyphSource
                    width: outlineGlyphSource.width
                    height: outlineGlyphSource.height
                    x: (outlineClockLayer.width - width) * 0.5 + modelData[0] * outlineClockLayer.borderWidth
                    y: (outlineClockLayer.height - height) * 0.5 + modelData[1] * outlineClockLayer.borderWidth
                }
            }

            Text {
                anchors.centerIn: parent
                text: timeText.text
                font.family: timeText.font.family
                font.pixelSize: timeText.font.pixelSize
                font.variableAxes: timeText.font.variableAxes
                color: "#000000"
            }
        }
    }

    Rectangle {
        id: datePill
        Layout.alignment: Qt.AlignHCenter
        implicitWidth: dateText.implicitWidth + Math.round(28 * Properties.displayScale)
        implicitHeight: Math.round(34 * Properties.displayScale)
        radius: Math.round(17 * Properties.displayScale)
        color: Colors.surfaceContainerHigh
        opacity: 1.0 - (clockBox.aodProgress * (clockBox.isBlackoutAod ? 1.0 : 0.45))
        visible: opacity > 0.001

        Text {
            id: dateText
            anchors.centerIn: parent
            text: clockBox.dateString
            font.family: googleSansFlex.name
            font.pixelSize: Properties.fontBodyLarge
            font.weight: Font.DemiBold
            color: Colors.primary
        }
    }
}
