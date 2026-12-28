// bar/ClockPill.qml
import QtQuick
import Quickshell
import ".."
import "../config"
import "../services"
import "../components"
import "../M3"
import "../utils"

Rectangle {
    id: pill

    implicitWidth: clockRow.implicitWidth + Properties.clockPadding
    implicitHeight: Properties.pillHeight
    radius: Properties.radius
    clip: true

    color: Qt.alpha(Colors.surfaceContainer, Properties.transparency)

    Behavior on color {
        ColorAnimation {
            duration: Animations.expressiveDefaultEffectsDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.expressiveDefaultEffectsCurve
        }
    }

    // Subtle M3 tactile press scale
    scale: mouseArea.pressed ? 0.96 : 1.0
    Behavior on scale {
        NumberAnimation {
            duration: Animations.expressiveFastSpatialDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.expressiveFastSpatialCurve
        }
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    FontLoader { id: googleSansFlex; source: "../fonts/GoogleSansFlex.ttf" }

    Row {
        id: clockRow
        anchors.centerIn: parent
        spacing: Properties.clockSpacing

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: TimeService.formatClockTime(clock.date)
            color: Colors.primary
            font.family: googleSansFlex.name
            font.pixelSize: Properties.fontTitleMedium
            font.variableAxes: ({
                "wdth": 150,
                "wght": 1000,
            })

            Behavior on color {
                ColorAnimation {
                    duration: Animations.expressiveDefaultEffectsDuration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Animations.expressiveDefaultEffectsCurve
                }
            }
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "•"
            color: Colors.secondary
            font.family: googleSansFlex.name
            font.pixelSize: Properties.fontLabelMedium
            font.weight: Font.Bold

            Behavior on color {
                ColorAnimation {
                    duration: Animations.expressiveDefaultEffectsDuration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Animations.expressiveDefaultEffectsCurve
                }
            }
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: TimeService.formatClockDate(clock.date)
            color: Colors.secondary
            font.family: googleSansFlex.name
            font.pixelSize: Properties.fontLabelMedium
            font.weight: Font.Normal

            Behavior on color {
                ColorAnimation {
                    duration: Animations.expressiveDefaultEffectsDuration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Animations.expressiveDefaultEffectsCurve
                }
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: pill.radius
        color: mouseArea.containsMouse ? Qt.alpha(Colors.surfaceOn, 0.10) : "transparent"

        Behavior on color {
            ColorAnimation {
                duration: Animations.expressiveFastEffectsDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveFastEffectsCurve
            }
        }
    }

    Ripple {
        id: ripple
        rippleColor: Qt.alpha(Colors.surfaceOn, 0.12)
    }

        MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        pressAndHoldInterval: 450
        cursorShape: Qt.PointingHandCursor

        property real pressY: 0
        property bool isPulling: false

        onPressed: (mouse) => {
            pressY = mouse.y;
            isPulling = false;
            ripple.burst(mouse.x, mouse.y);
        }

        onPositionChanged: (mouse) => {
            if (!pressed) return;
            const dy = mouse.y - pressY;
            if (!isPulling && dy > Math.round(10 * Properties.displayScale)) {
                isPulling = true;
                Properties.commandCenterDragging = true;
            }
            if (isPulling) {
                Properties.commandCenterDragProgress = Math.max(0.0, Math.min(1.0, dy / Math.round(340.0 * Properties.displayScale)));
            }
        }

        onReleased: (mouse) => {
            if (isPulling) {
                const dy = mouse.y - pressY;
                isPulling = false;
                Properties.commandCenterDragging = false;
                if (dy > Math.round(45 * Properties.displayScale)) {
                    Properties.commandCenterExpanded = dy > Math.round(200 * Properties.displayScale);
                    Properties.commandCenterOpen = true;
                } else {
                    Properties.commandCenterOpen = false;
                }
                Properties.commandCenterDragProgress = 0.0;
            }
        }

        onCanceled: {
            if (isPulling) {
                isPulling = false;
                Properties.commandCenterDragging = false;
                Properties.commandCenterOpen = false;
                Properties.commandCenterDragProgress = 0.0;
            }
        }

        onClicked: {
            if (isPulling) return;
            Properties.commandCenterExpanded = false;
            Properties.commandCenterOpen = !Properties.commandCenterOpen;
        }

        onPressAndHold: {
            if (isPulling) return;
            if (!Config.system?.circleToSearchEnabled) return;
            const win = pill.QsWindow ? pill.QsWindow.window : null;
            const scrName = (win && win.screen && win.screen.name) ? win.screen.name : "";
            CircleSearchService.open(scrName);
        }
    }

}
