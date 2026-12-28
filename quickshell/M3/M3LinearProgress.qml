// M3/M3LinearProgress.qml
import QtQuick
import ".."
import "../config"

Item {
    id: barRoot

    property bool running: true
    property bool indeterminate: true
    property real value: 0.0
    property color activeColor: Colors.primary
    property color trackColor: Qt.alpha(Colors.primary, 0.20)
    property real barHeight: 4

    implicitWidth: Properties.m3LinearProgressImplicitWidth
    implicitHeight: barHeight
    clip: true

    readonly property real clampedValue: Math.max(0.0, Math.min(1.0, value))

    // Background track
    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: barRoot.trackColor
        opacity: (barRoot.indeterminate && !barRoot.running) ? 0.0 : 1.0

        Behavior on opacity {
            NumberAnimation {
                duration: Animations.expressiveFastEffectsDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveFastEffectsCurve
            }
        }
    }

    // Determinate fill
    Rectangle {
        visible: !barRoot.indeterminate
        height: parent.height
        width: parent.width * barRoot.clampedValue
        radius: height / 2
        color: barRoot.activeColor

        Behavior on width {
            NumberAnimation {
                duration: Animations.expressiveDefaultSpatialDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveDefaultSpatialCurve
            }
        }
    }

    // Indeterminate primary & secondary expressive sweeps
    property real sweepProgress: 0.0

    NumberAnimation {
        id: sweepAnim
        target: barRoot
        property: "sweepProgress"
        from: 0.0
        to: 1.0
        duration: Math.max(1350, Animations.expressiveSlowSpatialDuration * 2.2)
        loops: Animation.Infinite
        running: barRoot.visible && barRoot.indeterminate && barRoot.running
        easing.type: Easing.Linear
    }

    // Primary expressive bar
    Rectangle {
        visible: barRoot.indeterminate && barRoot.running
        height: parent.height
        radius: height / 2
        color: barRoot.activeColor

        readonly property real head: Math.min(1.0, Math.pow(barRoot.sweepProgress, 0.72) * 1.35)
        readonly property real tail: Math.max(0.0, Math.pow(Math.max(0.0, barRoot.sweepProgress - 0.18) / 0.82, 1.45))

        x: tail * barRoot.width
        width: Math.max(0, (head - tail) * barRoot.width)
    }

    // Secondary trailing expressive bar
    Rectangle {
        visible: barRoot.indeterminate && barRoot.running
        height: parent.height
        radius: height / 2
        color: barRoot.activeColor

        readonly property real localP: Math.max(0.0, (barRoot.sweepProgress - 0.48) / 0.52)
        readonly property real head: Math.min(1.0, Math.pow(localP, 0.85) * 1.15)
        readonly property real tail: Math.max(0.0, Math.pow(Math.max(0.0, localP - 0.25) / 0.75, 1.35))

        x: tail * barRoot.width
        width: localP > 0 ? Math.max(0, (head - tail) * barRoot.width) : 0
    }
}
