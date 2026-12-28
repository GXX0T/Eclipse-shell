// @widget id: pixel_clock
// @widget title: Analog Clock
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
// @widget description: Material 3 Expressive scalloped analog clock with live date
// widgets/PixelClockWidget.qml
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

    // Declarative size variant ("compact" when any side < 2 cells; "standard" for 2x2 and larger)
    readonly property string variant: (cols < 2 || rows < 2) ? "compact" : "standard"
    readonly property bool isCompact: variant === "compact"

    implicitWidth: Math.round(196 * Properties.displayScale)
    implicitHeight: Math.round(196 * Properties.displayScale)

    readonly property real dialSize: Math.min(width, height)

    Timer {
        id: secondTimer
        interval: 1000
        running: !root.previewMode && root.visible && !(root.gameService && root.gameService.active)
        repeat: true
        triggeredOnStart: true
        onTriggered: root.currentTime = new Date()
    }

    readonly property int displayHour: previewMode ? 10 : currentTime.getHours()
    readonly property int displayMinute: previewMode ? 9 : currentTime.getMinutes()
    readonly property int displaySecond: previewMode ? 25 : currentTime.getSeconds()

    readonly property real minuteAngle: (displayMinute + displaySecond / 60.0) * 6.0
    readonly property real hourAngle: ((displayHour % 12) + displayMinute / 60.0) * 30.0
    readonly property real secondAngle: displaySecond * 6.0

    readonly property string dateLabel: Qt.formatDate(currentTime, "ddd d")

    FontLoader {
        id: googleSansFlex
        source: "../fonts/GoogleSansFlex.ttf"
    }

    // Centered square dial stage
    Item {
        id: dialStage
        anchors.centerIn: parent
        width: root.dialSize
        height: root.dialSize

        // 1. 12-Sided Scalloped Material 3 Cookie Body
        M3Shape {
            id: cookieBody
            anchors.fill: parent
            shape: M3Shapes.cookie12
            color: Colors.surfaceContainerHigh
        }

        // 2. Curved Date Label orbiting 180° opposite the second dot (proportional glyph spacing)
        Item {
            id: orbitingDateLayer
            anchors.fill: parent
            opacity: root.isCompact ? 0.0 : 1.0
            scale: root.isCompact ? 0.75 : 1.0
            visible: opacity > 0.01

            Behavior on opacity {
                NumberAnimation {
                    duration: Animations.standardFastEffectsDuration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Animations.standardFastEffectsCurve
                }
            }

            Behavior on scale {
                NumberAnimation {
                    duration: Animations.standardFastSpatialDuration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Animations.standardFastSpatialCurve
                }
            }

            readonly property real textRadius: dialStage.width * 0.345
            readonly property real fontPx: Math.max(Math.round(11 * Properties.displayScale), Math.round(dialStage.width * 0.088))
            readonly property real rawCenterDeg: ((root.secondAngle + 90.0) % 360.0 + 360.0) % 360.0
            readonly property bool isBottomHalf: rawCenterDeg > 15.0 && rawCenterDeg < 165.0

            // Compute proportional angular center for each glyph so wide letters like 'M' never overlap 'o'
            readonly property var charAngles: {
                const str = root.dateLabel;
                const r = Math.max(1, textRadius);
                const px = fontPx;
                const advDegs = [];
                let totalDeg = 0.0;

                for (let i = 0; i < str.length; ++i) {
                    const ch = str.charAt(i);
                    let wFactor = 0.56;
                    if (ch === "M" || ch === "W") wFactor = 0.86;
                    else if (ch >= "A" && ch <= "Z") wFactor = 0.68;
                    else if (ch === " ") wFactor = 0.34;
                    else if (ch === "1" || ch === "i" || ch === "l") wFactor = 0.44;

                    const glyphPx = px * wFactor + Math.round(1.6 * Properties.displayScale);
                    const deg = (glyphPx / r) * (180.0 / Math.PI);
                    advDegs.push(deg);
                    totalDeg += deg;
                }

                const out = [];
                let cursor = -totalDeg * 0.5;
                for (let i = 0; i < advDegs.length; ++i) {
                    out.push(cursor + advDegs[i] * 0.5);
                    cursor += advDegs[i];
                }
                return out;
            }

            Repeater {
                model: root.dateLabel.length

                Item {
                    required property int index

                    readonly property string ch: root.dateLabel.charAt(index)
                    readonly property real offsetDeg: orbitingDateLayer.charAngles[index] ?? 0
                    readonly property real angleDeg: orbitingDateLayer.isBottomHalf
                        ? (orbitingDateLayer.rawCenterDeg - offsetDeg)
                        : (orbitingDateLayer.rawCenterDeg + offsetDeg)
                    readonly property real angleRad: angleDeg * Math.PI / 180.0

                    x: (dialStage.width * 0.5) + Math.cos(angleRad) * orbitingDateLayer.textRadius - (width * 0.5)
                    y: (dialStage.height * 0.5) + Math.sin(angleRad) * orbitingDateLayer.textRadius - (height * 0.5)
                    width: charMetrics.implicitWidth
                    height: charMetrics.implicitHeight
                    rotation: orbitingDateLayer.isBottomHalf ? (angleDeg - 90.0) : (angleDeg + 90.0)

                    Text {
                        id: charMetrics
                        text: parent.ch
                        font.family: googleSansFlex.name
                        font.pixelSize: orbitingDateLayer.fontPx
                        font.weight: Font.Bold
                        color: Colors.surfaceOn
                    }

                }
            }
        }


        // 3. Orbiting Second Dot
        Item {
            anchors.fill: parent
            rotation: root.secondAngle

            Rectangle {
                width: Math.max(7, Math.round(dialStage.width * (root.isCompact ? 0.096 : 0.072)))
                height: width
                radius: width / 2
                color: Colors.surfaceOn
                anchors.horizontalCenter: parent.horizontalCenter
                y: dialStage.height * (root.isCompact ? 0.145 : 0.125)
            }
        }

        // 4. Hour Hand (shorter, pill-rounded)
        Item {
            anchors.fill: parent
            rotation: root.hourAngle

            Rectangle {
                readonly property real handWidth: Math.max(8, Math.round(dialStage.width * (root.isCompact ? 0.098 : 0.078)))
                readonly property real handLength: dialStage.height * (root.isCompact ? 0.25 : 0.265)

                width: handWidth
                height: handLength
                radius: handWidth / 2
                color: Colors.primary
                anchors.horizontalCenter: parent.horizontalCenter
                y: (dialStage.height * 0.5) - handLength + (handWidth * 0.5)
            }
        }

        // 5. Minute Hand (longer, pill-rounded)
        Item {
            anchors.fill: parent
            rotation: root.minuteAngle

            Rectangle {
                readonly property real handWidth: Math.max(8, Math.round(dialStage.width * (root.isCompact ? 0.098 : 0.078)))
                readonly property real handLength: dialStage.height * (root.isCompact ? 0.34 : 0.355)

                width: handWidth
                height: handLength
                radius: handWidth / 2
                color: Colors.primaryContainerOn
                anchors.horizontalCenter: parent.horizontalCenter
                y: (dialStage.height * 0.5) - handLength + (handWidth * 0.5)
            }
        }
    }
}
