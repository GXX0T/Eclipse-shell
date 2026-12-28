// @widget id: date_badge_clock
// @widget title: Date Pill Analog Clock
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
// @widget description: Round analog clock with outlined pill hour hand and day pill badge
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

    readonly property bool isCompact: cols < 2 || rows < 2
    readonly property real dialSize: Math.min(width, height)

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
    readonly property int displaySecond: previewMode ? 10 : currentTime.getSeconds()

    readonly property real hourAngle: ((displayHour % 12) + displayMinute / 60.0) * 30.0
    readonly property real minuteAngle: (displayMinute + displaySecond / 60.0) * 6.0
    readonly property real secondAngle: displaySecond * 6.0
    readonly property string dayNumber: String(currentTime.getDate())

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
            color: Colors.surfaceContainerHigh
        }

        // Rounded day pill at 3 o'clock
        Rectangle {
            visible: !root.isCompact
            width: Math.round(dialStage.width * 0.22)
            height: Math.round(dialStage.height * 0.15)
            radius: Math.round(height * 0.36)
            color: Colors.primaryContainerOn
            x: dialStage.width * 0.71
            anchors.verticalCenter: parent.verticalCenter

            Text {
                anchors.centerIn: parent
                text: root.dayNumber
                font.family: googleSansFlex.name
                font.pixelSize: Math.max(11, Math.round(dialStage.height * 0.078))
                font.weight: Font.Bold
                color: Colors.surfaceContainerHigh
            }
        }

        // Hollow outlined pill hour hand
        Item {
            anchors.fill: parent
            rotation: root.hourAngle

            Rectangle {
                readonly property real handW: Math.max(8, Math.round(dialStage.width * (root.isCompact ? 0.088 : 0.072)))
                readonly property real handL: dialStage.height * (root.isCompact ? 0.25 : 0.275)

                width: handW
                height: handL
                radius: handW * 0.5
                color: "transparent"
                border.width: Math.max(2, Math.round(dialStage.width * 0.015))
                border.color: Colors.primary
                anchors.horizontalCenter: parent.horizontalCenter
                y: (dialStage.height * 0.5) - handL + (handW * 0.5)
            }
        }

        // Thin rounded minute hand
        Item {
            anchors.fill: parent
            rotation: root.minuteAngle

            Rectangle {
                readonly property real handW: Math.max(3, Math.round(dialStage.width * (root.isCompact ? 0.026 : 0.019)))
                readonly property real handL: dialStage.height * (root.isCompact ? 0.34 : 0.365)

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
                readonly property real handW: Math.max(1.5, dialStage.width * 0.0065)
                readonly property real handL: dialStage.height * 0.365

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
            width: Math.max(4, Math.round(dialStage.width * 0.024))
            height: width
            radius: width * 0.5
            color: Colors.surfaceOn
            anchors.centerIn: parent
        }
    }
}
