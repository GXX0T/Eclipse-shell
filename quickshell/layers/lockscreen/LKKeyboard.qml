// layers/lockscreen/LKKeyboard.qml
import QtQuick
import Quickshell
import QtQuick.Effects
import "../.."
import "../../config"
import "../keyboard"

Item {
    id: lkKeyboardRoot

    required property bool inputRevealed
    property bool dismissed: false

    readonly property bool active: Config.system.onScreenKeyboardEnabled && Config.system.oskOnLockScreen
    readonly property bool shown: active && inputRevealed && !dismissed
    readonly property real keyboardHeight: (shown && lockVkbLoader.item) ? lockVkbLoader.item.height : 0

    signal keyTyped(string ch)
    signal backspacePressed()
    signal enterPressed()
    signal restoreFocusRequested()

    function resetOnLock() {
        dismissed = false;
        if (lockVkbLoader.item) {
            lockVkbLoader.item.immediateDismiss = false;
        }
    }

    Loader {
        id: lockVkbLoader
        active: lkKeyboardRoot.active
        asynchronous: true
        sourceComponent: lockVkbComponent
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Math.round(16 * Properties.displayScale)
        width: Math.min(Math.round(680 * Properties.displayScale), parent.width - Math.round(32 * Properties.displayScale))
        visible: opacity > 0.005
        opacity: lkKeyboardRoot.shown ? 1.0 : 0.0
        scale: lkKeyboardRoot.shown ? 1.0 : 0.96

        transform: Translate {
            y: lkKeyboardRoot.shown ? 0 : Math.round(44 * Properties.displayScale)

            Behavior on y {
                NumberAnimation {
                    duration: Animations.expressiveDefaultSpatialDuration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Animations.expressiveDefaultSpatialCurve
                }
            }
        }

        Behavior on opacity {
            NumberAnimation {
                duration: Animations.expressiveFastEffectsDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveFastEffectsCurve
            }
        }

        Behavior on scale {
            NumberAnimation {
                duration: Animations.expressiveDefaultSpatialDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveDefaultSpatialCurve
            }
        }

        onStatusChanged: {
            if (status === Loader.Ready && item) {
                item.immediateDismiss = false;
            }
        }
    }

    Component {
        id: lockVkbComponent

        VirtualKeyboard {
            lightweight: true
            externalTarget: false
            enterIconName: "arrow_forward_24dp.svg"
            onKeyTyped: (ch) => lkKeyboardRoot.keyTyped(ch)
            onBackspacePressed: lkKeyboardRoot.backspacePressed()
            onEnterPressed: lkKeyboardRoot.enterPressed()
            onDismissRequested: {
                lkKeyboardRoot.dismissed = true;
                lkKeyboardRoot.restoreFocusRequested();
            }
        }
    }

    // Bottom-right restore FAB when lock screen OSK is minimized
    Rectangle {
        visible: lkKeyboardRoot.active && lkKeyboardRoot.inputRevealed && lkKeyboardRoot.dismissed
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: Math.round(20 * Properties.displayScale)
        width: Math.round(48 * Properties.displayScale)
        height: Math.round(48 * Properties.displayScale)
        radius: Math.round(24 * Properties.displayScale)
        color: Colors.surfaceContainerHigh

        Item {
            anchors.centerIn: parent
            width: Math.round(22 * Properties.displayScale)
            height: Math.round(22 * Properties.displayScale)

            Image {
                id: lockKbRestoreSvg
                anchors.fill: parent
                visible: false
                sourceSize: Qt.size(Math.round(44 * Properties.displayScale), Math.round(44 * Properties.displayScale))
                source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("keyboard_24dp.svg"))
            }

            MultiEffect {
                anchors.fill: lockKbRestoreSvg
                source: lockKbRestoreSvg
                autoPaddingEnabled: false
                colorization: 1.0
                colorizationColor: Colors.primary
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                lkKeyboardRoot.dismissed = false;
                lkKeyboardRoot.restoreFocusRequested();
            }
        }
    }
}
