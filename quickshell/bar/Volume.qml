// bar/Volume.qml

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Pipewire
import ".."
import "../config"
import "../components"
import "../M3"
import "../services"
import "../utils"

Rectangle {
    id: pill

    required property var parentWindow
    property bool inButtonGroup: false
    property bool expanded: false
    property bool peeking: false
    property bool initialized: false
    readonly property bool dndEnabled: NotificationService.dndEnabled
    property bool longPressed: false

    HyprlandFocusGrab {
        active: pill.expanded
        windows: pill.parentWindow ? [pill.parentWindow] : []
        onCleared: pill.expanded = false
    }

    readonly property PwNode sink: Pipewire.defaultAudioSink

    PwObjectTracker {
        objects: pill.sink ? [pill.sink] : []
    }

    readonly property bool isMuted: sink?.audio?.muted ?? false
    readonly property real currentVolume: sink?.audio?.volume ?? 0.0
    readonly property int displayPercent: Math.round(currentVolume * 100)

    function toggleDnd() {
        NotificationService.dndEnabled = !NotificationService.dndEnabled;
        if (NotificationService.dndEnabled) {
            NotificationService.activeToasts = [];
        }
    }

    Process {
        id: dndSyncProc
    }

    // Avoid peeking on initial PipeWire sink bind

    Timer {
        id: initGuard
        interval: 400
        running: true
        onTriggered: pill.initialized = true
    }

    Timer {
        id: peekTimer
        interval: 1600
        onTriggered: pill.peeking = false
    }

    function triggerPeek() {
        if (!pill.initialized || pill.expanded) return;
        pill.peeking = true;
        peekTimer.restart();
    }

    onCurrentVolumeChanged: triggerPeek()
    onIsMutedChanged: triggerPeek()
    onExpandedChanged: {
        if (expanded) {
            peekTimer.stop();
            peeking = false;
        }
    }

    FontLoader {
        id: googleSansFlex
        source: "../fonts/GoogleSansFlex.ttf"
    }

    // Fixed-width volume label.

    Text {
        id: percentMetrics
        visible: false
        text: "100%"
        font.family: googleSansFlex.name
        font.pixelSize: Properties.fontLabelMedium
        font.weight: Font.DemiBold
        font.features: ( {
            "tnum": 1
        })
    }

    property real expandedSliderWidth: Properties.volumeSliderWidth
    readonly property real peekExtraWidth: percentMetrics.implicitWidth + Properties.unionPadding * 1.5
    readonly property real targetExtraWidth: {
        if (expanded) return expandedSliderWidth + Properties.unionPadding;
        if (peeking) return peekExtraWidth;
        return 0;
    }

    property real animatedExtraWidth: targetExtraWidth

    Behavior on animatedExtraWidth {
        NumberAnimation {
            duration: Animations.expressiveFastSpatialDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: (pill.expanded || pill.peeking)
            ? Animations.expressiveFastSpatialCurve
            : Animations.standardFastSpatialCurve
        }
    }

    readonly property real collapsedWidth: Properties.pillHeight
    readonly property real baseWidth: collapsedWidth + animatedExtraWidth
    implicitWidth: baseWidth
    implicitHeight: Properties.pillHeight

    // Use a rounded-square shape when DND is active.

    radius: pill.dndEnabled ? Math.round(Properties.pillHeight * 0.34) : Properties.radius

    Behavior on radius {
        NumberAnimation {
            duration: Animations.expressiveFastSpatialDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.expressiveFastSpatialCurve
        }
    }

    clip: true

    color: pill.dndEnabled
    ? Qt.alpha(Colors.secondaryContainer, Math.min(1.0, Properties.transparency + 0.15))
    : Qt.alpha(Colors.surfaceContainer, Properties.transparency)

    Behavior on color {
        ColorAnimation {
            duration: Animations.expressiveDefaultEffectsDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.expressiveDefaultEffectsCurve
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: pill.radius
        color: iconMouse.containsMouse ? Qt.alpha(Colors.surfaceOn, 0.10) : "transparent"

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
        maskRadius: pill.radius
        rippleColor: pill.dndEnabled
        ? Qt.alpha(Colors.secondaryContainerOn, 0.16)
        : Qt.alpha(Colors.surfaceOn, 0.12)
    }

    // Volume / DND Icon Button

    Item {
        id: iconArea
        width: Properties.pillHeight
        height: Properties.pillHeight
        anchors.verticalCenter: parent.verticalCenter
        x: (pill.width - pill.animatedExtraWidth - width) / 2

        Item {
            anchors.centerIn: parent
            width: Properties.logoIconSize
            height: Properties.logoIconSize

            Image {
                id: volIcon
                anchors.fill: parent
                visible: false
                sourceSize: Qt.size(width * 2, height * 2)
                smooth: true

                source: {
                    if (pill.dndEnabled) return Qt.resolvedUrl("../icons/do_not_disturb_on_24dp.svg");
                    if (pill.isMuted || pill.currentVolume <= 0.001) return Qt.resolvedUrl("../icons/volume_off_24dp.svg");
                    if (pill.currentVolume < 0.35) return Qt.resolvedUrl("../icons/volume_mute_24dp.svg");
                    if (pill.currentVolume < 0.70) return Qt.resolvedUrl("../icons/volume_down_24dp.svg");
                    return Qt.resolvedUrl("../icons/volume_up_24dp.svg");
                }
            }

            MultiEffect {
                anchors.fill: volIcon
                source: volIcon
                autoPaddingEnabled: false
                colorization: 1.0
                colorizationColor: {
                    if (pill.dndEnabled) return Colors.secondaryContainerOn;
                    if (pill.isMuted) return Colors.outline;
                    return Colors.secondary;
                }

                Behavior on colorizationColor {
                    ColorAnimation {
                        duration: Animations.expressiveFastEffectsDuration
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Animations.expressiveFastEffectsCurve
                    }
                }
            }
        }

        MouseArea {
            id: iconMouse
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor
            pressAndHoldInterval: 500

            onPressed: (mouse) => {
                pill.longPressed = false;
                ripple.burst(mouse.x, mouse.y);
                if (pill.inButtonGroup && pill.parent && pill.parent.pills) {
                    pill.parent.activeIndex = pill.parent.pills.indexOf(pill);
                }
            }
            onPressAndHold: (mouse) => {
                if (mouse.button === Qt.LeftButton) {
                    pill.longPressed = true;
                    ripple.burst(mouse.x, mouse.y);
                    pill.toggleDnd();
                }
            }
            onReleased: {
                if (pill.inButtonGroup && pill.parent) pill.parent.activeIndex = -1;
            }
            onCanceled: {
                if (pill.inButtonGroup && pill.parent) pill.parent.activeIndex = -1;
            }
            onClicked: (mouse) => {
                if (pill.longPressed) {
                    pill.longPressed = false;
                    return;
                }
                if (mouse.button === Qt.RightButton) {
                    if (pill.sink?.ready && pill.sink?.audio) {
                        pill.sink.audio.muted = !pill.sink.audio.muted;
                    }
                } else {
                    pill.expanded = !pill.expanded;
                }
            }
            onWheel: (wheel) => {
                if (pill.sink?.ready && pill.sink?.audio) {
                    let step = wheel.angleDelta.y > 0 ? 0.05 : -0.05;
                    pill.sink.audio.muted = false;
                    pill.sink.audio.volume = Math.max(0.0, Math.min(1.0, pill.currentVolume + step));
                }
            }
        }
    }

    // Peek Label (fixed width + tabular digits = zero horizontal jitter)

    Text {
        anchors.left: iconArea.right
        anchors.verticalCenter: parent.verticalCenter
        width: percentMetrics.implicitWidth
        horizontalAlignment: Text.AlignHCenter
        text: pill.isMuted ? "Mute" : (pill.displayPercent + "%")
        font: percentMetrics.font
        color: {
            if (pill.dndEnabled) return Colors.secondaryContainerOn;
            if (pill.isMuted) return Colors.outline;
            return Colors.surfaceOn;
        }
        opacity: (!pill.expanded && pill.peeking) ? 1.0 : 0.0
        visible: opacity > 0.01

        Behavior on opacity {
            NumberAnimation {
                duration: Animations.expressiveFastEffectsDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveFastEffectsCurve
            }
        }
    }
    // Volume slider.

    M3Slider {
        anchors.left: iconArea.right
        anchors.right: parent.right
        anchors.rightMargin: Properties.unionMargin
        anchors.verticalCenter: parent.verticalCenter
        value: pill.currentVolume
        muted: pill.isMuted
        opacity: pill.expanded ? 1.0 : 0.0
        visible: opacity > 0.01

        Behavior on opacity {
            NumberAnimation {
                duration: Animations.expressiveDefaultEffectsDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveDefaultEffectsCurve
            }
        }
        onMoved: (newValue) => {
            if (pill.sink?.ready && pill.sink?.audio) {
                pill.sink.audio.muted = false;
                pill.sink.audio.volume = newValue;
            }
        }
        onWheelAdjusted: (delta) => {
            if (pill.sink?.ready && pill.sink?.audio) {
                pill.sink.audio.muted = false;
                pill.sink.audio.volume = Math.max(0.0, Math.min(1.0, pill.currentVolume + delta));
            }
        }
    }
}
