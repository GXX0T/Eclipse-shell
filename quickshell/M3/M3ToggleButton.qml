import QtQuick
import QtQuick.Effects
import ".."
import "../config"
import "../components"

Rectangle {
    id: root

    property bool checked: false
    property bool checkable: true
    property bool blocked: false
    property url iconSource: ""
    property url checkedIconSource: ""
    property int iconSize: Properties.popupIconSize + Properties.unionSpacing

    property color containerColor: Colors.primary
    property color contentColor: Colors.primaryOn

    property real uncheckedRadius: Math.round(height * 0.34)
    property real checkedRadius: height / 2

    signal clicked()
    signal toggled(bool checked)

    implicitWidth: Math.round(Properties.pillHeight * 2.0)
    implicitHeight: Math.round(Properties.pillHeight * 1.5)

    clip: true
    scale: mouseArea.pressed ? 0.90 : 1.0
    radius: checked ? checkedRadius : uncheckedRadius
    color: root.blocked ? Qt.darker(containerColor, 150) : containerColor
    opacity: root.blocked ? 0.38 : 1.0

    Behavior on scale {
        NumberAnimation {
            duration: Animations.expressiveFastSpatialDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.expressiveFastSpatialCurve
        }
    }

    Behavior on radius {
        NumberAnimation {
            duration: Animations.expressiveFastSpatialDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.expressiveFastSpatialCurve
        }
    }

    Ripple {
        id: ripple
        rippleColor: Qt.alpha(root.contentColor, 0.22)
    }

    Item {
        anchors.centerIn: parent
        width: root.iconSize
        height: root.iconSize
        scale: mouseArea.pressed ? 0.86 : 1.0

        Behavior on scale {
            NumberAnimation {
                duration: Animations.expressiveFastSpatialDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveFastSpatialCurve
            }
        }

        Image {
            id: iconImg
            anchors.fill: parent
            visible: false
            smooth: true
            source: (root.checked && root.checkedIconSource !== "") ? root.checkedIconSource : root.iconSource
            sourceSize: Qt.size(width * 2, height * 2)
        }

        MultiEffect {
            anchors.fill: iconImg
            source: iconImg
            autoPaddingEnabled: false
            visible: iconImg.status === Image.Ready
            colorization: 1.0
            colorizationColor: root.contentColor
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        enabled: !root.blocked

        onPressed: (mouse) => ripple.burst(mouse.x, mouse.y)
        onClicked: {
            if (root.blocked) {
                return;
            }
            if (root.checkable) {
                const nextState = !root.checked;
                root.checked = nextState;
                root.toggled(nextState);
            }
            root.clicked();
        }
    }
}
