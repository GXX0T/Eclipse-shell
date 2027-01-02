// M3/M3CircularProgressIndicator.qml
import QtQuick
import QtQuick.Shapes
import ".."
import "../config"

Item {
    id: root

    property bool running: true
    property int size: Properties.m3CircularProgressSize
    property real strokeWidth: Properties.m3CircularProgressStrokeWidth
    property color color: Colors.primary

    property real baseRotation: 0
    property real arcSweep: Properties.m3CircularProgressArcSweep
    property real arcOffset: 0

    implicitWidth: size
    implicitHeight: size
    width: size
    height: size

    NumberAnimation on baseRotation {
        running: root.running && root.visible
        from: 0
        to: 360
        duration: 1500
        loops: Animation.Infinite
    }

    SequentialAnimation {
        running: root.running && root.visible
        loops: Animation.Infinite

        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "arcSweep"
                from: 24
                to: 270
                duration: 650
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveDefaultSpatialCurve
            }
            NumberAnimation {
                target: root
                property: "arcOffset"
                from: 0
                to: 75
                duration: 650
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveDefaultSpatialCurve
            }
        }

        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "arcSweep"
                from: 270
                to: 24
                duration: 650
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveDefaultSpatialCurve
            }
            NumberAnimation {
                target: root
                property: "arcOffset"
                from: 75
                to: 360
                duration: 650
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveDefaultSpatialCurve
            }
        }
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        rotation: root.baseRotation + root.arcOffset

        ShapePath {
            strokeWidth: root.strokeWidth
            strokeColor: root.color
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap

            PathAngleArc {
                centerX: root.width * 0.5
                centerY: root.height * 0.5
                radiusX: (root.width - root.strokeWidth) * 0.5
                radiusY: (root.height - root.strokeWidth) * 0.5
                startAngle: -90
                sweepAngle: root.arcSweep
            }
        }
    }
}
