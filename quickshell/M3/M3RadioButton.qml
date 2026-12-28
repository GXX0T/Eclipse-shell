// M3/M3RadioButton.qml
import QtQuick
import ".."
import "../config"

Item {
    id: radioRoot

    property bool selected: false
    property bool blocked: false
    property color activeColor: Colors.primary
    property color inactiveColor: Colors.outline

    signal clicked()

    implicitWidth: Properties.m3RadioButtonImplicitWidth
    implicitHeight: Properties.m3RadioButtonImplicitHeight

    opacity: blocked ? 0.38 : 1.0

    // Outer ring
    Rectangle {
        anchors.centerIn: parent
        width: Properties.sys.grid.xl
        height: Properties.sys.grid.xl
        radius: width / 2
        color: "transparent"
        border.width: Properties.sys.grid.micro
        border.color: radioRoot.blocked ? Colors.outlineVariant : (radioRoot.selected ? radioRoot.activeColor : radioRoot.inactiveColor)

        Behavior on border.color {
            ColorAnimation {
                duration: Animations.expressiveFastEffectsDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveFastEffectsCurve
            }
        }

        // Inner dot
        Rectangle {
            anchors.centerIn: parent
            width: radioRoot.selected ? Math.round(10 * Properties.displayScale) : 0
            height: radioRoot.selected ? Math.round(10 * Properties.displayScale) : 0
            radius: Math.round(5 * Properties.displayScale)
            color: radioRoot.blocked ? Colors.outline : radioRoot.activeColor
            visible: width > 0

            Behavior on width {
                NumberAnimation {
                    duration: Animations.expressiveFastSpatialDuration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Animations.expressiveFastSpatialCurve
                }
            }

            Behavior on height {
                NumberAnimation {
                    duration: Animations.expressiveFastSpatialDuration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Animations.expressiveFastSpatialCurve
                }
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        enabled: !radioRoot.blocked
        cursorShape: Qt.PointingHandCursor
        onClicked: if (!radioRoot.blocked) radioRoot.clicked()
    }
}
