// bar/OsLogo.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import ".."
import "../config"
import "../components"
import "../M3"
import "../services"
import "../utils"

Rectangle {
    id: root

    signal clicked()

    implicitWidth: Properties.pillHeight
    implicitHeight: Properties.pillHeight
    Layout.preferredWidth: Properties.pillHeight
    Layout.preferredHeight: Properties.pillHeight
    radius: Properties.radius
    clip: true
    color: Qt.alpha(Colors.surfaceContainer, Properties.transparency)

    Behavior on color {
        ColorAnimation {
            duration: Animations.expressiveDefaultEffectsDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.expressiveDefaultEffectsCurve
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: mouseArea.containsMouse ? Qt.alpha(Colors.primary, 0.12) : "transparent"

        Behavior on color {
            ColorAnimation {
                duration: Animations.expressiveFastEffectsDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveFastEffectsCurve
            }
        }
    }

    Ripple {
        id: ripple
        rippleColor: Qt.alpha(Colors.primary, 0.18)
    }

    Item {
        anchors.centerIn: parent
        width: Properties.logoIconSize
        height: Properties.logoIconSize
        scale: mouseArea.pressed ? 0.88 : (mouseArea.containsMouse ? 1.08 : 1.0)

        Behavior on scale {
            NumberAnimation {
                duration: Animations.expressiveFastSpatialDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveFastSpatialCurve
            }
        }

        Image {
            id: logoImg
            anchors.fill: parent
            visible: false
            sourceSize: Qt.size(width * 2, height * 2)
            smooth: true
            source: Qt.resolvedUrl("../icons/logo.svg")
        }

        MultiEffect {
            anchors.fill: logoImg
            source: logoImg
            autoPaddingEnabled: false
            colorization: 1.0
            colorizationColor: Colors.primary
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor

        onPressed: (mouse) => ripple.burst(mouse.x, mouse.y)
        onClicked: {
            root.clicked();
            Properties.settingsOpen = !Properties.settingsOpen;
        }
    }
}
