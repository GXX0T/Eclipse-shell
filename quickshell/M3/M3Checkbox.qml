// M3/M3Checkbox.qml
import QtQuick
import QtQuick.Shapes
import ".."
import "../config"

Item {
    id: checkboxRoot

    property bool checked: false
    property bool indeterminate: false
    property bool blocked: false
    property color activeColor: Colors.primary
    property color inactiveColor: Colors.surfaceVariantOn

    signal toggled()

    readonly property bool isInteractive: enabled && !blocked
    readonly property bool active: checked || indeterminate

    readonly property color boxColor: {
        if (!isInteractive) return active ? Qt.alpha(Colors.surfaceOn, 0.38) : "transparent";
        return active ? activeColor : "transparent";
    }
    readonly property color borderColor: {
        if (!isInteractive) return active ? "transparent" : Colors.outlineVariant;
        return active ? activeColor : inactiveColor;
    }
    readonly property color markColor: isInteractive ? Colors.primaryOn : Colors.surface

    implicitWidth: Math.round(40 * Properties.displayScale)
    implicitHeight: Math.round(40 * Properties.displayScale)

    // Hover / Press State Layer
    Rectangle {
        anchors.centerIn: parent
        width: Math.round(36 * Properties.displayScale)
        height: Math.round(36 * Properties.displayScale)
        radius: width / 2
        color: checkboxRoot.active ? checkboxRoot.activeColor : Colors.surfaceOn
        opacity: !checkboxRoot.isInteractive ? 0 : (hitArea.pressed ? 0.12 : (hitArea.containsMouse ? 0.08 : 0))

        Behavior on opacity {
            NumberAnimation {
                duration: Animations.expressiveFastEffectsDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveFastEffectsCurve
            }
        }
    }

    // 18x18 Material 3 Checkbox Container
    Rectangle {
        id: box
        anchors.centerIn: parent
        width: Math.round(18 * Properties.displayScale)
        height: Math.round(18 * Properties.displayScale)
        radius: Properties.sys.grid.micro
        color: checkboxRoot.boxColor
        border.width: checkboxRoot.active ? 0 : Properties.sys.grid.micro
        border.color: checkboxRoot.borderColor

        Behavior on color {
            ColorAnimation {
                duration: Animations.expressiveFastEffectsDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveFastEffectsCurve
            }
        }

        Behavior on border.color {
            ColorAnimation {
                duration: Animations.expressiveFastEffectsDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveFastEffectsCurve
            }
        }

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            visible: checkboxRoot.active

            ShapePath {
                fillColor: "transparent"
                strokeColor: checkboxRoot.markColor
                strokeWidth: Math.max(2, 2 * Properties.displayScale)
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin

                startX: box.width * (checkboxRoot.indeterminate ? 0.25 : 0.22)
                startY: box.height * (checkboxRoot.indeterminate ? 0.50 : 0.51)

                PathLine {
                    x: box.width * (checkboxRoot.indeterminate ? 0.75 : 0.42)
                    y: box.height * (checkboxRoot.indeterminate ? 0.50 : 0.71)
                }
                PathLine {
                    x: box.width * (checkboxRoot.indeterminate ? 0.75 : 0.79)
                    y: box.height * (checkboxRoot.indeterminate ? 0.50 : 0.30)
                }
            }
        }
    }

    MouseArea {
        id: hitArea
        anchors.fill: parent
        enabled: checkboxRoot.isInteractive
        hoverEnabled: true
        cursorShape: checkboxRoot.isInteractive ? Qt.PointingHandCursor : Qt.ForbiddenCursor
        onClicked: if (checkboxRoot.isInteractive) checkboxRoot.toggled()
    }
}
