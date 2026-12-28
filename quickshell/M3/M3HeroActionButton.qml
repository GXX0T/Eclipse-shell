// M3/M3HeroActionButton.qml
import QtQuick
import QtQuick.Effects
import ".."
import "../config"
import "../components"

Column {
    id: actionRoot

    property string label: ""
    property url iconSource: ""
    property string iconFallback: ""
    property bool blocked: false
    property color containerColor: (enabled && !blocked) ? Colors.primary : Colors.surfaceContainerHighest
    property color contentColor: (enabled && !blocked) ? Colors.primaryOn : Colors.outline

    signal clicked()

    spacing: Properties.sys.grid.sm

    Rectangle {
        id: pillBox
        anchors.horizontalCenter: parent.horizontalCenter
        width: Properties.m3HeroButtonWidth
        height: Properties.m3HeroButtonHeight
        radius: Properties.m3HeroButtonRadius
        clip: true
        color: actionRoot.containerColor
        opacity: actionRoot.blocked ? 0.5 : 1.0
        scale: btnMouse.pressed && actionRoot.enabled && !actionRoot.blocked ? 0.94 : 1.0

        Behavior on scale {
            NumberAnimation {
                duration: Animations.expressiveFastSpatialDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveFastSpatialCurve
            }
        }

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
            rippleColor: Qt.alpha(actionRoot.contentColor, 0.22)
        }

        Item {
            anchors.centerIn: parent
            width: Properties.sys.grid.xxl
            height: Properties.sys.grid.xxl

            Image {
                id: iconImg
                anchors.fill: parent
                visible: false
                sourceSize: Qt.size(width * 2, height * 2)
                source: actionRoot.iconSource
            }

            MultiEffect {
                anchors.fill: iconImg
                source: iconImg
                visible: iconImg.status === Image.Ready
                autoPaddingEnabled: false
                colorization: 1.0
                colorizationColor: actionRoot.contentColor
            }

            Text {
                anchors.fill: parent
                visible: iconImg.status !== Image.Ready
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: actionRoot.iconFallback
                color: actionRoot.contentColor
                font.pixelSize: Properties.fontTitleLarge
            }
        }

        MouseArea {
            id: btnMouse
            anchors.fill: parent
            enabled: actionRoot.enabled && !actionRoot.blocked
            cursorShape: (actionRoot.enabled && !actionRoot.blocked) ? Qt.PointingHandCursor : Qt.ArrowCursor
            onPressed: (mouse) => ripple.burst(mouse.x, mouse.y)
            onClicked: {
                if (actionRoot.enabled && !actionRoot.blocked) actionRoot.clicked();
            }
        }
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        text: actionRoot.label
        color: actionRoot.blocked ? Colors.outline : Colors.surfaceOn
        font.pixelSize: Properties.fontBodySmall
        font.weight: Font.Medium
    }
}
