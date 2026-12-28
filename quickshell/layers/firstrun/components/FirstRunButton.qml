import QtQuick
import "../../../config"
import "../../../components"

Rectangle {
    id: btnRoot
    property string text: ""
    property string variant: "filled"
    property bool enabled: true
    signal clicked()

    implicitHeight: 52
    height: implicitHeight
    radius: height / 2
    clip: true
    readonly property color bgColor: {
        if (!enabled) return "#1B2030";
        if (variant === "filled") return "#4B83F2";
        if (variant === "tonal") return "#1D2B4D";
        return "transparent";
    }
    readonly property color fgColor: {
        if (!enabled) return "#5C6680";
        if (variant === "filled") return "#091838";
        if (variant === "tonal") return "#8AB4F8";
        return "#8AB4F8";
    }
    color: btnMouse.containsMouse && enabled ? Qt.tint(bgColor, Qt.alpha(fgColor, 0.08)) : bgColor
    border.width: variant === "outlined" ? 1 : 0
    border.color: enabled ? "#8E918F" : "#444746"
    scale: btnMouse.pressed && enabled ? 0.97 : 1.0

    Behavior on scale {
        NumberAnimation {
            duration: Animations.expressiveFastSpatialDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.expressiveFastSpatialCurve
        }
    }
    Behavior on color { ColorAnimation { duration: Animations.expressiveFastEffectsDuration } }

    Ripple {
        id: btnRipple
        anchors.fill: parent
        rippleColor: Qt.alpha(btnRoot.fgColor, 0.18)
    }
    Text {
        anchors.centerIn: parent
        text: btnRoot.text
        color: btnRoot.fgColor
        font.pixelSize: 14
        font.weight: Font.DemiBold
    }
    MouseArea {
        id: btnMouse
        anchors.fill: parent
        enabled: btnRoot.enabled
        hoverEnabled: true
        cursorShape: btnRoot.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onPressed: mouse => btnRipple.burst(mouse.x, mouse.y)
        onClicked: btnRoot.clicked()
    }
}
