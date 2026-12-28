import QtQuick
import QtQuick.Shapes
import "../config"

Item {
    id: root

    property bool checked: false
    property bool indeterminate: false
    property bool blocked: false

    signal toggled()

    readonly property bool isInteractive: enabled && !blocked
    readonly property bool active: checked || indeterminate
    readonly property color boxColor: {
        if (!isInteractive) return active ? Qt.alpha(Colors.surfaceOn, 0.38) : "transparent";
        return active ? Colors.primary : "transparent";
    }
    readonly property color borderColor: {
        if (!isInteractive) return active ? "transparent" : Qt.alpha(Colors.surfaceOn, 0.38);
        return active ? Colors.primary : Colors.surfaceVariantOn;
    }
    readonly property color markColor: isInteractive ? Colors.primaryOn : Colors.surface

    implicitWidth: 48
    implicitHeight: 48

    Rectangle {
        id: stateLayer
        anchors.centerIn: parent
        width: 40
        height: 40
        radius: 20
        color: root.active ? Colors.primary : Colors.surfaceOn
        opacity: !root.isInteractive ? 0 : (hitArea.pressed ? 0.12 : (hitArea.containsMouse ? 0.08 : 0))

        Behavior on opacity {
            NumberAnimation {
                duration: Animations.expressiveFastEffectsDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveFastEffectsCurve
            }
        }
    }

    Rectangle {
        id: box
        anchors.centerIn: parent
        width: 18
        height: 18
        radius: 2
        color: root.boxColor
        border.width: root.active ? 0 : 2
        border.color: root.borderColor

        Behavior on color {
            ColorAnimation { duration: Animations.expressiveFastEffectsDuration }
        }

        Behavior on border.color {
            ColorAnimation { duration: Animations.expressiveFastEffectsDuration }
        }

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            visible: root.active

            ShapePath {
                fillColor: "transparent"
                strokeColor: root.markColor
                strokeWidth: 2
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin

                startX: root.indeterminate ? 4.5 : 4
                startY: root.indeterminate ? 9 : 9.2

                PathLine {
                    x: root.indeterminate ? 13.5 : 7.6
                    y: root.indeterminate ? 9 : 12.8
                }
                PathLine {
                    x: root.indeterminate ? 13.5 : 14.2
                    y: root.indeterminate ? 9 : 5.4
                }
            }
        }
    }

    MouseArea {
        id: hitArea
        anchors.fill: parent
        enabled: root.isInteractive
        hoverEnabled: true
        cursorShape: root.isInteractive ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: root.toggled()
    }
}
