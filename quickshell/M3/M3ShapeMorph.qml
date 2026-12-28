// M3/M3ShapeMorph.qml
import QtQuick
import QtQuick.Shapes
import QtQuick
import ".."
import "../config"


Shape {
    id: root

    property string fromShape: M3Shapes.cookie7
    property string toShape: M3Shapes.cookie12
    property real progress: 0.0
    property color color: Colors.primary

    implicitWidth: Math.round(38 * Properties.displayScale)
    implicitHeight: Math.round(38 * Properties.displayScale)
    preferredRendererType: Shape.CurveRenderer

    readonly property var b1: M3Shapes.beziersFor(root.fromShape)
    readonly property var b2: M3Shapes.beziersFor(root.toShape)
    readonly property real t: Math.max(0.0, Math.min(1.0, root.progress))
    readonly property real cx: width * 0.5
    readonly property real cy: height * 0.5
    readonly property real rad: Math.min(cx, cy)

    function lerpX(idx) {
        if (!b1 || !b2 || idx >= b1.length) return cx;
        return cx + (b1[idx] + (b2[idx] - b1[idx]) * t) * rad;
    }

    function lerpY(idx) {
        if (!b1 || !b2 || idx >= b1.length) return cy;
        return cy + (b1[idx] + (b2[idx] - b1[idx]) * t) * rad;
    }

    ShapePath {
        id: morphPath
        strokeWidth: -1
        strokeColor: "transparent"
        fillColor: root.color

        startX: root.lerpX(0)
        startY: root.lerpY(1)
    }

    Component {
        id: cubicComp
        PathCubic {
            required property int segIndex
            readonly property int base: segIndex * 8
            control1X: root.lerpX(base + 2)
            control1Y: root.lerpY(base + 3)
            control2X: root.lerpX(base + 4)
            control2Y: root.lerpY(base + 5)
            x: root.lerpX(base + 6)
            y: root.lerpY(base + 7)
        }
    }

    Component.onCompleted: {
        const elems = [];
        for (let i = 0; i < M3Shapes.segmentCount; ++i) {
            elems.push(cubicComp.createObject(morphPath, { segIndex: i }));
        }
        morphPath.pathElements = elems;
    }
}
