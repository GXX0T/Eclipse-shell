// @widget id: bold_numerals_clock
// @widget title: Bold Numerals Clock
// @widget category: Clock
// @widget icon: schedule_fill_24dp.svg
// @widget defaultCols: 2
// @widget defaultRows: 2
// @widget minCols: 1
// @widget minRows: 1
// @widget maxCols: 6
// @widget maxRows: 4
// @widget settingsPage: system
// @widget settingsSubPage: dateTime
// @widget configView: ClockFaceView.qml
// @widget configTitle: Select a Clock Face
// @widget description: Round analog clock with oversized cardinal numerals
// @widget hiddenInPicker: true
import QtQuick
import ".."
import "../config"
import "../M3"

Item {
    id: root

    property var gameService: null
    property bool previewMode: false
    property int cols: 2
    property int rows: 2
    property date currentTime: new Date()

    readonly property real dialSize: Math.min(width, height)
    readonly property color dialBgColor: Colors.surfaceContainerHigh

    implicitWidth: Math.round(196 * Properties.displayScale)
    implicitHeight: Math.round(196 * Properties.displayScale)

    Timer {
        interval: 1000
        running: !root.previewMode && root.visible && !(root.gameService && root.gameService.active)
        repeat: true
        triggeredOnStart: true
        onTriggered: root.currentTime = new Date()
    }

    readonly property int displayHour: previewMode ? 10 : currentTime.getHours()
    readonly property int displayMinute: previewMode ? 35 : currentTime.getMinutes()
    readonly property int displaySecond: previewMode ? 38 : currentTime.getSeconds()

    readonly property real hourAngle: ((displayHour % 12) + displayMinute / 60.0) * 30.0
    readonly property real minuteAngle: (displayMinute + displaySecond / 60.0) * 6.0
    readonly property real secondAngle: displaySecond * 6.0

    FontLoader {
        id: googleSansFlex
        source: "../fonts/GoogleSansFlex.ttf"
    }

    Item {
        id: dialStage
        anchors.centerIn: parent
        width: root.dialSize
        height: root.dialSize

        M3Shape {
            anchors.fill: parent
            shape: M3Shapes.circle
            color: root.dialBgColor
        }

        // Oversized cardinal numerals scaled proportionally at every grid size
        Item {
            anchors.fill: parent

            readonly property int numeralPx: Math.max(12, Math.round(dialStage.height * 0.35))

            Text {
                text: "12"
                renderType: Text.NativeRendering
                font.family: googleSansFlex.name
                font.pixelSize: parent.numeralPx
                font.weight: Font.Black
                font.variableAxes: ({ "wght": 900, "wdth": 110 })
                font.letterSpacing: -parent.numeralPx * 0.06
                color: Colors.primaryContainerOn
                anchors.horizontalCenter: parent.horizontalCenter
                y: -dialStage.height * 0.015
            }

            Text {
                text: "6"
                renderType: Text.NativeRendering
                font.family: googleSansFlex.name
                font.pixelSize: parent.numeralPx
                font.weight: Font.Black
                font.variableAxes: ({ "wght": 900, "wdth": 110 })
                color: Colors.primaryContainerOn
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: -dialStage.height * 0.015
            }

            Text {
                text: "9"
                renderType: Text.NativeRendering
                font.family: googleSansFlex.name
                font.pixelSize: parent.numeralPx
                font.weight: Font.Black
                font.variableAxes: ({ "wght": 900, "wdth": 110 })
                color: Colors.primaryContainerOn
                x: dialStage.width * 0.045
                anchors.verticalCenter: parent.verticalCenter
            }

            Text {
                text: "3"
                renderType: Text.NativeRendering
                font.family: googleSansFlex.name
                font.pixelSize: parent.numeralPx
                font.weight: Font.Black
                font.variableAxes: ({ "wght": 900, "wdth": 110 })
                color: Colors.primaryContainerOn
                anchors.right: parent.right
                anchors.rightMargin: dialStage.width * 0.045
                anchors.verticalCenter: parent.verticalCenter
            }
        }

        // Filled pill hour hand
        Item {
            anchors.fill: parent
            rotation: root.hourAngle

            Rectangle {
                readonly property real handW: Math.max(5, dialStage.width * 0.068)
                readonly property real handL: dialStage.height * 0.27

                width: handW
                height: handL
                radius: handW * 0.5
                color: Colors.primary
                anchors.horizontalCenter: parent.horizontalCenter
                y: (dialStage.height * 0.5) - handL + (handW * 0.5)
            }
        }

        // Thin rounded minute hand
        Item {
            anchors.fill: parent
            rotation: root.minuteAngle

            Rectangle {
                readonly property real handW: Math.max(2, dialStage.width * 0.018)
                readonly property real handL: dialStage.height * 0.36

                width: handW
                height: handL
                radius: handW * 0.5
                color: Colors.primaryContainerOn
                anchors.horizontalCenter: parent.horizontalCenter
                y: (dialStage.height * 0.5) - handL + (handW * 0.5)
            }
        }

        // Fine hairline second hand
        Item {
            anchors.fill: parent
            rotation: root.secondAngle

            Rectangle {
                readonly property real handW: Math.max(1, dialStage.width * 0.0065)
                readonly property real handL: dialStage.height * 0.36

                width: handW
                height: handL
                radius: handW * 0.5
                color: Colors.surfaceOn
                anchors.horizontalCenter: parent.horizontalCenter
                y: (dialStage.height * 0.5) - handL + (handW * 0.5)
            }
        }

        // Center pivot dot
        Rectangle {
            width: Math.max(3, dialStage.width * 0.024)
            height: width
            radius: width * 0.5
            color: Colors.surfaceOn
            anchors.centerIn: parent
        }
    }
}
