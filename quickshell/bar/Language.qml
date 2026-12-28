// Language.qml
import QtQuick
import Quickshell
import ".."
import "../config"
import "../components"
import "../M3"
import "../services"
import "../utils"


Rectangle {
    id: pill

    property bool inButtonGroup: false
    readonly property real baseWidth: lang.implicitWidth + Properties.langPadding

    // Fallback when used standalone outside a ButtonGroup
    implicitWidth: (!inButtonGroup && mouseArea.pressed) ? (lang.implicitWidth * 1.5) + Properties.langPadding : baseWidth
    implicitHeight: Properties.pillHeight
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

    // Smooth Expressive Spatial animation for standalone use
    Behavior on implicitWidth {
        enabled: !pill.inButtonGroup
        NumberAnimation {
            duration: Animations.expressiveFastSpatialDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.expressiveFastSpatialCurve
        }
    }

    FontLoader { id: googleSansFlex; source: "../fonts/GoogleSansFlex.ttf" }

    Rectangle {
        anchors.fill: parent
        radius: pill.radius
        color: mouseArea.containsMouse ? Qt.alpha(Colors.surfaceOn, 0.10) : "transparent"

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
        rippleColor: Qt.alpha(Colors.surfaceOn, 0.12)
    }

    Text {
        id: lang
        anchors.centerIn: parent
        text: Keyboard.shortName
        color: Colors.secondary
        font.family: googleSansFlex.name
        font.pixelSize: Properties.fontLabelMedium
        font.weight: Font.Normal

        Behavior on color {
            ColorAnimation {
                duration: Animations.expressiveDefaultEffectsDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveDefaultEffectsCurve
            }
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true

        onPressed: (mouse) => {
            ripple.burst(mouse.x, mouse.y);
            if (pill.inButtonGroup && pill.parent && pill.parent.pills) {
                pill.parent.activeIndex = pill.parent.pills.indexOf(pill);
            }
        }
        onReleased: {
            if (pill.inButtonGroup && pill.parent) pill.parent.activeIndex = -1;
        }
        onCanceled: {
            if (pill.inButtonGroup && pill.parent) pill.parent.activeIndex = -1;
        }
        onClicked: Keyboard.switchNext()

        cursorShape: Qt.PointingHandCursor
    }
}
