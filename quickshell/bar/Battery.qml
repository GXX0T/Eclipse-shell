// bar/Battery.qml
import QtQuick
import ".."
import "../config"
import "../components"
import "../M3"
import "../services"

Item {
    id: root

    readonly property bool active: BatteryService.hasBattery

    visible: active
    implicitWidth: active ? pillBg.implicitWidth : 0
    implicitHeight: Properties.pillHeight

    Rectangle {
        id: pillBg
        anchors.verticalCenter: parent.verticalCenter
        implicitWidth: batIcon.implicitWidth + Math.round(16 * Properties.displayScale)
        implicitHeight: Properties.pillHeight
        radius: height / 2
        clip: true
        color: mouseArea.containsMouse
            ? Qt.alpha(Colors.surfaceContainerHigh, Math.min(1.0, Properties.transparency + 0.14))
            : Qt.alpha(Colors.surfaceContainerHigh, Properties.transparency)

        Behavior on color {
            ColorAnimation {
                duration: Animations.expressiveFastEffectsDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveFastEffectsCurve
            }
        }

        Ripple {
            id: ripple
            anchors.fill: parent
            maskRadius: pillBg.radius
            rippleColor: Qt.alpha(Colors.surfaceOn, 0.14)
        }

        M3BatteryIcon {
            id: batIcon
            anchors.centerIn: parent
            showPercentage: BatteryService.batteryPercentageInBar
            bodyWidth: Math.round(26 * Properties.displayScale)
            bodyHeight: Math.round(13 * Properties.displayScale)
        }

        MouseArea {
            id: mouseArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onPressed: (m) => ripple.burst(m.x, m.y)
            onClicked: Properties.openSettingsRoute("battery", "main")
        }
    }
}
