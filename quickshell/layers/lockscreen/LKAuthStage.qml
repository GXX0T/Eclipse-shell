// layers/lockscreen/LKAuthStage.qml
import QtQuick
import "./components"
import "../.."
import "../../config"
import "../../M3"
import "../../services"

Item {
    id: authContainer

    required property real revealValue
    required property real shakeOffset
    required property bool shaking

    readonly property alias glyphStage: glyphStage

    height: Math.round(110 * Properties.displayScale)
    opacity: Math.max(0.0, Math.min(1.0, (revealValue - 0.15) / 0.85))
    scale: 0.86 + (Math.max(0.0, revealValue) * 0.14)
    visible: opacity > 0.001

    transform: Translate {
        x: authContainer.shakeOffset
    }

    FontLoader {
        id: googleSansFlex
        source: "../../fonts/GoogleSansFlex.ttf"
    }

    Text {
        anchors.centerIn: parent
        opacity: glyphStage.count === 0 ? 0.85 : 0.0
        scale: glyphStage.count === 0 ? 1.0 : 0.88
        visible: opacity > 0.001
        text: LockService.authenticating ? "Unlocking..." : "Enter password"
        font.family: googleSansFlex.name
        font.pixelSize: Math.round(18 * Properties.displayScale)
        font.weight: Font.Medium
        color: Colors.surfaceOn

        Behavior on opacity {
            NumberAnimation {
                duration: Animations.expressiveFastEffectsDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveFastEffectsCurve
            }
        }

        Behavior on scale {
            NumberAnimation {
                duration: Animations.expressiveFastSpatialDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveFastSpatialCurve
            }
        }
    }

    PasswordGlyphsComponent {
        id: glyphStage
        anchors.fill: parent
        hasError: LockService.errorMessage !== "" || authContainer.shaking
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: glyphStage.bottom
        anchors.topMargin: Math.round(16 * Properties.displayScale)
        visible: LockService.errorMessage !== "" || authContainer.shaking
        text: LockService.errorMessage !== "" ? LockService.errorMessage : "Incorrect password"
        font.family: googleSansFlex.name
        font.pixelSize: Math.round(13 * Properties.displayScale)
        font.weight: Font.Medium
        color: Colors.error
    }
}