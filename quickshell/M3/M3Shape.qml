// M3/M3Shape.qml
import QtQuick
import "../config"

M3ShapeMorph {
    property string shape: M3Shapes.circle
    fromShape: shape
    toShape: shape
    progress: 0.0
}
