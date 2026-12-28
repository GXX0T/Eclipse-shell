// M3/M3HeroSwitch.qml
import QtQuick
import ".."
import "../config"
import "../components"
import "../utils"

Rectangle {
    id: heroRoot

    property string text: ""
    property bool checked: false
    property bool blocked: false
    property real pillHeight: Properties.sys.grid.unit64
    property real pillRadius: pillHeight / 2

    signal toggled()

    implicitWidth: parent ? parent.width : 540
    implicitHeight: pillHeight
    width: parent ? parent.width : implicitWidth
    height: pillHeight
    radius: pillRadius
    clip: true
    opacity: blocked ? 0.38 : 1.0

    Behavior on opacity {
        NumberAnimation {
            duration: Animations.expressiveFastEffectsDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.expressiveFastEffectsCurve
        }
    }

    color: checked
        ? (heroMouse.containsMouse ? Qt.darker(Colors.primaryContainer, 1.04) : Colors.primaryContainer)
        : (heroMouse.containsMouse ? Qt.alpha(Colors.secondary, 0.20) : Qt.alpha(Colors.secondary, 0.12))

    Behavior on color {
        ColorAnimation {
            duration: Animations.expressiveFastEffectsDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.expressiveFastEffectsCurve
        }
    }

    Ripple {
        id: heroRipple
        anchors.fill: parent
        rippleColor: heroRoot.checked
            ? Qt.alpha(Colors.primaryContainerOn, 0.16)
            : Qt.alpha(Colors.surfaceOn, 0.16)
    }

    MouseArea {
        id: heroMouse
        anchors.fill: parent
        enabled: !heroRoot.blocked
        hoverEnabled: true
        cursorShape: heroRoot.blocked ? Qt.ArrowCursor : Qt.PointingHandCursor
        onPressed: (mouse) => { if (!heroRoot.blocked) heroRipple.burst(mouse.x, mouse.y) }
        onClicked: { if (!heroRoot.blocked) heroRoot.toggled() }
    }

    Text {
        anchors.left: parent.left
        anchors.leftMargin: Properties.sys.grid.xxl
        anchors.right: heroSwitch.left
        anchors.rightMargin: Properties.sys.grid.lg
        anchors.verticalCenter: parent.verticalCenter
        text: heroRoot.text
        color: heroRoot.checked ? Colors.primaryContainerOn : Colors.surfaceOn
        font.pixelSize: Properties.fontBodyMedium
        font.weight: Font.Medium
        elide: Text.ElideRight
    }

    M3Switch {
        id: heroSwitch
        anchors.right: parent.right
        anchors.rightMargin: Properties.sys.grid.xl
        anchors.verticalCenter: parent.verticalCenter
        checked: heroRoot.checked
        enabled: !heroRoot.blocked
        onToggled: { if (!heroRoot.blocked) heroRoot.toggled() }
    }
}
