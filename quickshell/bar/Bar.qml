// bar/Bar.qml

import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.SystemTray
import ".."
import "../config"
import "../components"
import "../M3"
import "../services"
import "../utils"
import "../widgets"
import "../layers/command_center"

Scope {
    id: root

    property ShellScreen screen

    PanelWindow {
        id: barWindow
        screen: root.screen

        readonly property bool isOpen: Properties.commandCenterOpen
        readonly property bool isExpanded: Properties.commandCenterExpanded
        readonly property bool isDragging: Properties.commandCenterDragging

        // Progress through the closed, controls, and expanded stages.

        property real animatedStage: 0.0
        property bool edgePulling: false
        property bool isRightEdgePull: false
        property bool animatingForward: true

        readonly property bool directNotifMode: isRightEdgePull || Properties.commandCenterDirectNotifications
        readonly property real targetStage: !isOpen ? 0.0 : ((isExpanded && !directNotifMode) ? 2.0 : 1.0)

        NumberAnimation {
            id: stageAnim
            target: barWindow
            property: "animatedStage"
            easing.type: Easing.BezierSpline
            onFinished: {
                if (!barWindow.isOpen && barWindow.animatedStage <= 0.001) {
                    Properties.commandCenterDirectNotifications = false;
                }
            }
        }

        function syncStageAnimation() {
            if (Properties.commandCenterDragging) return;
            const dest = barWindow.targetStage;
            if (Math.abs(barWindow.animatedStage - dest) < 0.001) {
                stageAnim.stop();
                barWindow.animatedStage = dest;
                return;
            }
            // Avoid restarting if already animating to same target

            if (stageAnim.running && Math.abs(stageAnim.to - dest) < 0.001) return;

            const goingForward = dest > barWindow.animatedStage;
            barWindow.animatingForward = goingForward;
            stageAnim.stop();
            stageAnim.duration = goingForward
            ? Animations.expressiveDefaultSpatialDuration
            : Animations.expressiveSlowEffectsDuration;
            stageAnim.easing.bezierCurve = goingForward
            ? Animations.expressiveDefaultSpatialCurve
            : Animations.expressiveSlowEffectsCurve;
            stageAnim.from = barWindow.animatedStage;
            stageAnim.to = dest;
            stageAnim.restart();
        }

        Connections {
            target: Properties
            function onCommandCenterDraggingChanged() {
                if (Properties.commandCenterDragging) {
                    stageAnim.stop();
                    barWindow.animatedStage = Properties.commandCenterDragProgress;
                } else {
                    barWindow.syncStageAnimation();
                }
            }
            function onCommandCenterDragProgressChanged() {
                if (Properties.commandCenterDragging) {
                    barWindow.animatedStage = Properties.commandCenterDragProgress;
                }
            }
            function onCommandCenterOpenChanged() {
                if (!Properties.commandCenterOpen) {
                    Properties.commandCenterExpanded = false;
                }
                barWindow.syncStageAnimation();
            }
            function onCommandCenterDirectNotificationsChanged() {
                barWindow.syncStageAnimation();
            }
            function onCommandCenterExpandedChanged() {
                barWindow.syncStageAnimation();
            }
        }

        Connections {
            target: Hyprland
            function onFocusedWorkspaceChanged() {
                if (Properties.commandCenterOpen || Properties.commandCenterDragging) {
                    Properties.commandCenterDragging = false;
                    Properties.commandCenterDragProgress = 0.0;
                    Properties.commandCenterExpanded = false;
                    Properties.commandCenterOpen = false;
                }
            }
            function onRawEvent(event) {
                if (
                    event.name === "workspace" ||
                    event.name === "workspacev2" ||
                    event.name === "activespecial" ||
                    event.name === "focusedmon"
                ) {
                    if (Properties.commandCenterOpen || Properties.commandCenterDragging) {
                        Properties.commandCenterDragging = false;
                        Properties.commandCenterDragProgress = 0.0;
                        Properties.commandCenterExpanded = false;
                        Properties.commandCenterOpen = false;
                    }
                }
            }
        }

        // Clamp Stage 1 overshoot while expanding, but not while collapsing.

        readonly property real stageProgress: (!isExpanded && !isDragging && barWindow.animatingForward)
            ? Math.max(0.0, Math.min(1.0, animatedStage))
            : Math.max(0.0, Math.min(2.0, animatedStage))
        readonly property real shadeProgress: Math.min(1.0, stageProgress)
        readonly property real expandProgress: directNotifMode
            ? 1.0
            : (edgePulling ? 0.0 : Math.max(0.0, stageProgress - 1.0))
        readonly property bool shadeActive: shadeProgress > 0.001

        readonly property color surfaceFillColor: Properties.brightnessAdjusting
        ? "transparent"
        : Qt.alpha(Colors.surface, Properties.transparency)

        // Exact pixel travel distances for 1:1 cursor tracking per step

        readonly property real stage1TravelPx: Math.max(180, commandCenter.stage1Height - Properties.barHeight)
        readonly property real stage2TravelPx: Math.max(180, Math.abs(commandCenter.stage2Height - commandCenter.stage1Height) + 120)

        anchors {
            top: true
            left: true
            right: true
        }

        implicitHeight: screen ? screen.height : 1080
        exclusiveZone: Properties.barHeight
        color: "transparent"

        WlrLayershell.namespace: "quickshell:bar"
        WlrLayershell.layer: shadeActive ? WlrLayer.Overlay : WlrLayer.Top
        WlrLayershell.exclusionMode: ExclusionMode.Auto
        WlrLayershell.keyboardFocus: isOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

        Item {
            anchors.fill: parent
            focus: barWindow.isOpen
            Keys.onEscapePressed: Properties.commandCenterOpen = false
        }

        Item {
            id: dynamicMaskItem
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: barWindow.shadeActive ? parent.height : topBarStrip.height
        }

        mask: Region {
            item: dynamicMaskItem
        }

        // Click outside the centered notch closes Command Center (any mouse button)

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            enabled: barWindow.isOpen
            onPressed: Properties.commandCenterOpen = false
        }

        // Full-width top bar strip.

        Rectangle {
            id: topBarStrip
            anchors {
                top: parent.top
                left: parent.left
                right: parent.right
            }
            height: Properties.barHeight
            color: barWindow.surfaceFillColor
            clip: true

            Behavior on color {
                enabled: !Properties.brightnessAdjusting

                ColorAnimation {
                    duration: Animations.expressiveFastEffectsDuration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Animations.expressiveFastEffectsCurve
                }
            }

            Item {
                id: barContent
                anchors {
                    top: parent.top
                    left: parent.left
                    right: parent.right
                    leftMargin: Properties.barMargins
                    rightMargin: Properties.barMargins
                }
                height: Properties.barHeight

                Item {
                    id: barWidgetsRow
                    anchors.fill: parent
                    opacity: Math.max(0.0, 1.0 - barWindow.shadeProgress * 1.35)
                    visible: opacity > 0.005 || barWindow.isDragging
                    enabled: !barWindow.shadeActive || barWindow.isDragging

                    RowLayout {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: Properties.barSpacing

                        OsLogo {}
                        Workspaces {}
                        ScreenRecordChip {}
                    }

                    Item {
                        anchors.centerIn: parent
                        width: Math.max(clockPill.implicitWidth, screenRecordPill.implicitWidth)
                        height: Properties.pillHeight

                        ClockPill {
                            id: clockPill
                            anchors.centerIn: parent
                            opacity: ScreenRecordService.floatingPillVisible ? 0.0 : 1.0
                            scale: ScreenRecordService.floatingPillVisible ? 0.88 : 1.0
                            visible: opacity > 0.01
                            enabled: !ScreenRecordService.floatingPillVisible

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

                        ScreenRecordPill {
                            id: screenRecordPill
                            anchors.centerIn: parent
                            parentWindow: barWindow
                            opacity: ScreenRecordService.floatingPillVisible ? 1.0 : 0.0
                            scale: ScreenRecordService.floatingPillVisible ? 1.0 : 0.88
                            visible: opacity > 0.01
                            enabled: ScreenRecordService.floatingPillVisible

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
                    }

                    RowLayout {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: Properties.barSpacing

                        NotificationsChip {}
                        PrivacyChip {}

                        ButtonGroup {
                            Loader {
                                active: {
                                    try {
                                        const parsed = JSON.parse(Config.system.preferredLanguagesJson || "[]");
                                        return Array.isArray(parsed) && parsed.length > 1;
                                    } catch (e) {
                                        return false;
                                    }
                                }
                                visible: active
                                sourceComponent: Component {
                                    Language {}
                                }
                            }

                            Volume {
                                parentWindow: barWindow
                            }

                            Bluetooth {
                                parentWindow: barWindow
                            }

                            Wifi {
                                parentWindow: barWindow
                            }
                        }

                        Tray {
                            id: trayComponent
                            parentWindow: barWindow
                        }
                    }
                }

                ShaderEffectSource {
                    id: barWidgetsBlurSrc
                    anchors.fill: barWidgetsRow
                    sourceItem: barWidgetsRow
                    hideSource: barWindow.shadeActive && !Properties.brightnessAdjusting
                    live: barWindow.shadeActive
                    visible: false
                }

                MultiEffect {
                    anchors.fill: barWidgetsRow
                    source: barWidgetsBlurSrc
                    opacity: barWidgetsRow.opacity
                    visible: barWindow.shadeActive && !Properties.brightnessAdjusting && opacity > 0.005
                    blurEnabled: true
                    blur: Math.min(1.0, barWindow.shadeProgress * 1.2)
                    blurMax: 32
                }
            }
            // Centered Command Center Header (Clock, Date, Bluetooth, Wi-Fi, Battery) inside topBarStrip

            CommandCenterHeader {
                id: topStripHeader
                anchors.verticalCenter: parent.verticalCenter
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.max(240, commandCenter.notchWidth - ((Properties.unionMargin + Properties.unionPadding) * 2))
                expanded: false
                expandProgress: 0.0
                opacity: Math.max(0.0, (barWindow.shadeProgress - 0.15) / 0.55) * (Properties.brightnessAdjusting ? 0.0 : 1.0)
                visible: opacity > 0.01
            }
        }
        // 2. Centered Lively Notch Body

        Rectangle {
            id: notchPanel
            anchors.top: topBarStrip.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            readonly property real targetBodyHeight: Math.max(0, Math.min(barWindow.height - Properties.barHeight - Properties.cornerRadius, commandCenter.contentHeight - Properties.barHeight))
            width: commandCenter.notchWidth
            height: targetBodyHeight * barWindow.shadeProgress
            topLeftRadius: 0
            topRightRadius: 0
            bottomLeftRadius: Math.round(32 * Math.min(1.0, barWindow.shadeProgress * 2.0))
            bottomRightRadius: Math.round(32 * Math.min(1.0, barWindow.shadeProgress * 2.0))
            color: barWindow.surfaceFillColor
            visible: barWindow.shadeActive
            clip: true

            CommandCenter {
                id: commandCenter
                y: -Properties.barHeight
                anchors.horizontalCenter: parent.horizontalCenter
                width: notchPanel.width
                shadeProgress: barWindow.shadeProgress
                expandProgress: barWindow.expandProgress
                maxScreenWidth: barWindow.width
                maxScreenHeight: barWindow.height
            }
            // Handle one stage change per drag.

            DragHandler {
                id: notchDragHandler
                target: null
                xAxis.enabled: false
                yAxis.enabled: true
                enabled: barWindow.shadeActive && !barWindow.edgePulling && !Properties.brightnessAdjusting && !commandCenter.blockShadeGestures
                property real baseStage: 1.0
                onActiveChanged: {
                    if (active) {
                        baseStage = barWindow.stageProgress;
                        Properties.commandCenterDragging = true;
                        Properties.commandCenterDragProgress = baseStage;
                    } else {
                        const finalStage = Properties.commandCenterDragProgress;
                        if (barWindow.directNotifMode) {
                            if (finalStage < 0.65) {
                                Properties.commandCenterExpanded = false;
                                Properties.commandCenterOpen = false;
                            } else {
                                Properties.commandCenterOpen = true;
                                Properties.commandCenterExpanded = true;
                            }
                        } else if (baseStage >= 1.5) {
                            Properties.commandCenterOpen = true;
                            Properties.commandCenterExpanded = (finalStage >= 1.65);
                        } else {
                            if (finalStage >= 1.35) {
                                Properties.commandCenterOpen = true;
                                Properties.commandCenterExpanded = true;
                            } else if (finalStage < 0.65) {
                                Properties.commandCenterExpanded = false;
                                Properties.commandCenterOpen = false;
                            } else {
                                Properties.commandCenterOpen = true;
                                Properties.commandCenterExpanded = false;
                            }
                        }
                        Properties.commandCenterDragging = false;
                        Properties.commandCenterDragProgress = 0.0;
                    }
                }
                onTranslationChanged: {
                    if (!active) return;
                    const dy = translation.y;
                    if (barWindow.directNotifMode) {
                        const travel = Math.max(180, commandCenter.stage2Height - Properties.barHeight);
                        Properties.commandCenterDragProgress = Math.max(0.0, Math.min(1.0, baseStage + (dy / travel)));
                    } else if (baseStage >= 1.5) {
                        const next = baseStage + (dy / barWindow.stage2TravelPx);
                        Properties.commandCenterDragProgress = Math.max(1.0, Math.min(2.0, next));
                    } else {
                        if (dy >= 0) {
                            Properties.commandCenterDragProgress = Math.max(1.0, Math.min(2.0, baseStage + (dy / barWindow.stage2TravelPx)));
                        } else {
                            Properties.commandCenterDragProgress = Math.max(0.0, Math.min(1.0, baseStage + (dy / barWindow.stage1TravelPx)));
                        }
                    }
                }
            }
        }
        // Concave Notch Ears scaling smoothly by radius as notch emerges from topBarStrip

        ConcaveCorner {
            anchors.top: topBarStrip.bottom
            anchors.right: notchPanel.left
            radius: Math.round(Properties.cornerRadius * Math.min(1.0, barWindow.shadeProgress * 2.0))
            color: barWindow.surfaceFillColor
            opacity: Properties.brightnessAdjusting ? 0.0 : 1.0
            visible: barWindow.shadeActive && radius > 1
            corner: "topRight"
        }

        ConcaveCorner {
            anchors.top: topBarStrip.bottom
            anchors.left: notchPanel.right
            radius: Math.round(Properties.cornerRadius * Math.min(1.0, barWindow.shadeProgress * 2.0))
            color: barWindow.surfaceFillColor
            opacity: Properties.brightnessAdjusting ? 0.0 : 1.0
            visible: barWindow.shadeActive && radius > 1
            corner: "topLeft"
        }
        // Outer Screen Edge Concave Corners under topBarStrip

        ConcaveCorner {
            anchors.top: topBarStrip.bottom
            anchors.left: topBarStrip.left
            radius: Properties.cornerRadius
            color: barWindow.surfaceFillColor
            opacity: Properties.brightnessAdjusting ? 0.0 : 1.0
            corner: "topLeft"
        }

        ConcaveCorner {
            anchors.top: topBarStrip.bottom
            anchors.right: topBarStrip.right
            radius: Properties.cornerRadius
            color: barWindow.surfaceFillColor
            opacity: Properties.brightnessAdjusting ? 0.0 : 1.0
            corner: "topRight"
        }
        // Top-edge gesture, capped at Stage 1.

        MouseArea {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: Math.round(10 * Properties.displayScale)
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            property real startY: 0
            onPressed: (mouse) => {
                const isRight = mouse.button === Qt.RightButton;
                barWindow.isRightEdgePull = isRight;
                Properties.commandCenterDirectNotifications = isRight;
                barWindow.edgePulling = !isRight;
                startY = mouse.y;
                Properties.commandCenterDragProgress = 0.01;
                Properties.commandCenterDragging = true;
            }
            onPositionChanged: (mouse) => {
                if (!pressed) return;
                const dy = Math.max(0, mouse.y - startY);
                const travel = barWindow.isRightEdgePull
                    ? Math.max(180, commandCenter.stage2Height - Properties.barHeight)
                    : barWindow.stage1TravelPx;
                Properties.commandCenterDragProgress = Math.max(0.0, Math.min(1.0, dy / travel));
            }
            onReleased: {
                const finalStage = Properties.commandCenterDragProgress;
                const shouldOpen = (finalStage > 0.15);
                const wasRight = barWindow.isRightEdgePull;
                barWindow.isRightEdgePull = false;
                barWindow.edgePulling = false;
                if (shouldOpen && wasRight) {
                    Properties.commandCenterDirectNotifications = true;
                    Properties.commandCenterExpanded = true;
                    Properties.commandCenterOpen = true;
                } else {
                    Properties.commandCenterExpanded = false;
                    Properties.commandCenterOpen = shouldOpen;
                    if (!shouldOpen)
                        Properties.commandCenterDirectNotifications = false;
                }
                Properties.commandCenterDragging = false;
                Properties.commandCenterDragProgress = 0.0;
            }
            onCanceled: {
                barWindow.isRightEdgePull = false;
                barWindow.edgePulling = false;
                Properties.commandCenterDragging = false;
                Properties.commandCenterDragProgress = 0.0;
                Properties.commandCenterDirectNotifications = false;
            }
        }
    }

    PanelWindow {
        id: bottomCornersWindow
        screen: barWindow.screen
        anchors {
            bottom: true
            left: true
            right: true
        }
        implicitHeight: Properties.cornerRadius
        exclusiveZone: 0
        color: "transparent"
        mask: Region {}
        WlrLayershell.namespace: "quickshell:bar"
        WlrLayershell.layer: WlrLayer.Top

        ConcaveCorner {
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            radius: Properties.cornerRadius
            color: barWindow.surfaceFillColor
            corner: "bottomLeft"
        }

        ConcaveCorner {
            anchors.bottom: parent.bottom
            anchors.right: parent.right
            radius: Properties.cornerRadius
            color: barWindow.surfaceFillColor
            corner: "bottomRight"
        }
    }
}
