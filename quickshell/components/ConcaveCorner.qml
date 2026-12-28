import QtQuick
import QtQuick.Shapes
import ".."
import "../config"

Item {
    id: root

    property real radius: Properties.sys.shape.largeIncreased
    property color color: "black"
    property string corner: "topLeft" // "topLeft", "topRight", "bottomLeft", "bottomRight"

    width: radius
    height: radius

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer // Smooth anti-aliased edges without FBO issues

        ShapePath {
            strokeWidth: 0
            strokeColor: "transparent"
            fillColor: root.color

            // Start at the sharp outer corner
            startX: (root.corner === "topLeft" || root.corner === "bottomLeft") ? 0 : root.width
            startY: (root.corner === "topLeft" || root.corner === "topRight") ? 0 : root.height

            // Line along the horizontal edge
            PathLine {
                x: (root.corner === "topLeft" || root.corner === "bottomLeft") ? root.width : 0
                y: (root.corner === "topLeft" || root.corner === "topRight") ? 0 : root.height
            }

            // Concave arc curving inward toward the sharp corner
            PathArc {
                x: (root.corner === "topLeft" || root.corner === "bottomLeft") ? 0 : root.width
                y: (root.corner === "topLeft" || root.corner === "topRight") ? root.height : 0
                radiusX: root.radius
                radiusY: root.radius
                direction: (root.corner === "topLeft" || root.corner === "bottomRight")
                           ? PathArc.Counterclockwise
                           : PathArc.Clockwise
            }
        }
    }
}
