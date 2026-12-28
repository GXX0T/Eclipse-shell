// M3/M3LoadingIndicator.qml
import QtQuick
import ".."
import "../config"

Item {
    id: root

    property bool contained: false
    property bool running: true

    property real pullProgress: 0.0
    property real pullAngle: 0.0

    property int containerSize: Properties.m3LoadingIndicatorSize
    property int indicatorSize: contained ? 22 : 28

    property color containerColor: Colors.primaryContainer
    property color indicatorColor: contained ? Colors.primaryContainerOn : Colors.primary

    // Starts at 7-sided-cookie -> 12-sided-cookie -> pentagon -> pill -> sunny -> 4-sided-cookie -> oval
    property var shapeSequence: [
        M3Shapes.cookie7,
        M3Shapes.cookie12,
        M3Shapes.pentagon,
        M3Shapes.pill,
        M3Shapes.sunny,
        M3Shapes.cookie4,
        M3Shapes.oval
    ]

    property real phase: 0.0
    property real baseAngle: 0.0
    property real surgeAngle: 0.0

    readonly property int shapeCount: shapeSequence.length
    readonly property int stepInt: Math.floor(phase + 1e-6)
    readonly property int currentIdx: ((stepInt % shapeCount) + shapeCount) % shapeCount
    readonly property int nextIdx: (currentIdx + 1) % shapeCount
    readonly property real morphFraction: Math.max(0.0, Math.min(1.0, phase - stepInt))
    readonly property real hopArc: Math.pow(Math.sin(Math.min(1.0, Math.max(0.0, morphFraction)) * Math.PI), 0.72)

    implicitWidth: contained ? containerSize : Math.max(containerSize, indicatorSize)
    implicitHeight: contained ? containerSize : Math.max(containerSize, indicatorSize)

    onRunningChanged: {
        phase = 0.0;
        baseAngle = 0.0;
        surgeAngle = 0.0;
    }

    Rectangle {
        id: badgeContainer
        anchors.centerIn: parent
        width: root.containerSize
        height: root.containerSize
        radius: width / 2
        color: root.containerColor
        visible: root.contained
        scale: root.running
            ? (1.0 + 0.035 * root.hopArc)
            : Math.max(0.0, Math.min(1.0, root.pullProgress))
    }

    // Slow, relaxed ambient drift during the longer display stops
    NumberAnimation on baseAngle {
        running: root.running && root.visible
        from: 0
        to: 360
        duration: 8400
        loops: Animation.Infinite
    }

    // Longer pause followed by a spring-like shape transition.
    SequentialAnimation {
        id: morphLoop
        running: root.running && root.visible
        loops: Animation.Infinite

        PauseAnimation { duration: 240 }

        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "phase"
                from: root.stepInt
                to: root.stepInt + 1.0
                duration: 480
                easing.type: Easing.BezierSpline
                easing.bezierCurve: [0.34, 1.48, 0.42, 1.0, 1.0, 1.0]
            }

            NumberAnimation {
                target: root
                property: "surgeAngle"
                from: root.surgeAngle
                to: root.surgeAngle + 72.0
                duration: 480
                easing.type: Easing.BezierSpline
                easing.bezierCurve: [0.25, 1.12, 0.4, 1.0, 1.0, 1.0]
            }

        }

        ScriptAction {
            script: {
                root.phase = Math.round(root.phase);
                root.surgeAngle = root.surgeAngle % 360.0;
            }
        }
    }

    M3ShapeMorph {
        id: morphShape
        anchors.centerIn: parent
        width: root.indicatorSize
        height: root.indicatorSize
        color: root.indicatorColor

        fromShape: root.shapeSequence[root.currentIdx]
        toShape: root.shapeSequence[root.nextIdx]
        progress: root.running ? root.morphFraction : Math.max(0.0, Math.min(1.0, root.pullProgress))

        rotation: root.running ? (root.baseAngle + root.surgeAngle) : root.pullAngle

        scale: root.running
            ? (1.0 + 0.11 * root.hopArc)
            : Math.max(0.0, Math.min(1.0, root.pullProgress))
    }
}
