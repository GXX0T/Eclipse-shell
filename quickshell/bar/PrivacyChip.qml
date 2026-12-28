// bar/PrivacyChip.qml
import QtQuick
import Quickshell
import QtQuick.Layouts
import QtQuick.Effects
import ".."
import "../config"
import "../components"
import "../services"
Item {
    id: root

    readonly property bool micActive: MicService.inUse
    readonly property bool camActive: CameraService.inUse
    readonly property bool active: micActive || camActive

    property bool expanded: false

    readonly property real pillHeight: Math.max(Math.round(20 * Properties.displayScale), Math.round(Properties.pillHeight * 0.58))
    readonly property real iconDim: Math.max(Math.round(13 * Properties.displayScale), Math.round(pillHeight * 0.62))
    readonly property int activeIconCount: (camActive ? 1 : 0) + (micActive ? 1 : 0)
    readonly property real expandedWidth: Math.round(14 * Properties.displayScale) + (activeIconCount * iconDim) + (activeIconCount > 1 ? Math.round(4 * Properties.displayScale) : 0)
    readonly property real dotSize: Math.round(8 * Properties.displayScale)

    property real currentWidth: expanded ? expandedWidth : dotSize
    property real currentHeight: expanded ? pillHeight : dotSize

    Layout.alignment: Qt.AlignVCenter
    Layout.preferredWidth: active ? currentWidth : 0
    Layout.preferredHeight: currentHeight
    visible: active || pillRect.opacity > 0.01

    Behavior on currentWidth {
        NumberAnimation {
            duration: Animations.expressiveDefaultSpatialDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.expressiveDefaultSpatialCurve
        }
    }

    Behavior on currentHeight {
        NumberAnimation {
            duration: Animations.expressiveDefaultSpatialDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.expressiveDefaultSpatialCurve
        }
    }

    Component.onCompleted: {
        if (active) triggerExpand();
    }

    onMicActiveChanged: {
        if (micActive) triggerExpand();
    }
    onCamActiveChanged: {
        if (camActive) triggerExpand();
    }

    function triggerExpand() {
        expanded = true;
        collapseTimer.restart();
    }

    Timer {
        id: collapseTimer
        interval: 4000
        repeat: false
        onTriggered: {
            if (!chipMouse.containsMouse) {
                root.expanded = false;
            }
        }
    }

    Rectangle {
        id: pillRect
        anchors.centerIn: parent
        width: root.currentWidth
        height: root.currentHeight
        radius: height / 2
        clip: true
        color: "#3DDC84"
        opacity: root.active ? 1.0 : 0.0

        Behavior on opacity {
            NumberAnimation {
                duration: Animations.expressiveFastEffectsDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveFastEffectsCurve
            }
        }

        Ripple {
            id: chipRipple
            anchors.fill: parent
            maskRadius: height / 2
            rippleColor: Qt.rgba(0, 0, 0, 0.16)
        }

        Row {
            anchors.centerIn: parent
            spacing: Math.round(4 * Properties.displayScale)
            opacity: root.expanded ? 1.0 : 0.0
            visible: root.expanded || opacity > 0.01

            Behavior on opacity {
                NumberAnimation {
                    duration: Animations.expressiveFastEffectsDuration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Animations.expressiveFastEffectsCurve
                }
            }

            // Camera icon
            Item {
                visible: root.camActive
                width: root.iconDim
                height: root.iconDim
                anchors.verticalCenter: parent.verticalCenter

                Image {
                    id: camSvg
                    anchors.fill: parent
                    visible: false
                    smooth: true
                    sourceSize: Qt.size(width * 2, height * 2)
                    source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("videocam_fill_24dp.svg"))
                }

                MultiEffect {
                    anchors.fill: camSvg
                    source: camSvg
                    autoPaddingEnabled: false
                    colorization: 1.0
                    colorizationColor: "#00391C"
                }
            }

            // Microphone icon
            Item {
                visible: root.micActive
                width: root.iconDim
                height: root.iconDim
                anchors.verticalCenter: parent.verticalCenter

                Image {
                    id: micSvg
                    anchors.fill: parent
                    visible: false
                    smooth: true
                    sourceSize: Qt.size(width * 2, height * 2)
                    source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("mic_fill_24dp.svg"))
                }

                MultiEffect {
                    anchors.fill: micSvg
                    source: micSvg
                    autoPaddingEnabled: false
                    colorization: 1.0
                    colorizationColor: "#00391C"
                }
            }
        }

        MouseArea {
            id: chipMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onEntered: {
                root.expanded = true;
                collapseTimer.stop();
            }
            onExited: collapseTimer.restart()
            onPressed: (m) => chipRipple.burst(m.x, m.y)
            onClicked: Properties.commandCenterOpen = !Properties.commandCenterOpen
        }
    }
}
