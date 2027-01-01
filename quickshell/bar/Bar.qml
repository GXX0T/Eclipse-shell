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
        readonly property bool rawFullscreen: WindowService.isScreenFullscreen(barWindow.screen)
        property bool isFullscreen: false
        readonly property bool isSpecialOpen: WindowService.isScreenSpecialOpen(barWindow.screen)

        Component.onCompleted: isFullscreen = rawFullscreen

        onRawFullscreenChanged: {
            if (rawFullscreen) {
                unfullscreenHoldTimer.stop();
                isFullscreen = true;
            } else {
                unfullscreenHoldTimer.restart();
            }
        }

        Timer {
            id: unfullscreenHoldTimer
            interval: 180
            repeat: false
            onTriggered: {
                if (!barWindow.rawFullscreen) {
                    barWindow.isFullscreen = false;
                }
            }
        }
        property real fullscreenPeekProgress: 0.0
        property bool fullscreenPeekDragging: false
        readonly property bool fullscreenPeekActive: isFullscreen && !shadeActive && (fullscreenPeekProgress > 0.005 || fullscreenPeekDragging)

        // Progress through the closed, controls, and expanded stages.

        property real animatedStage: 0.0
        property real closingExpandProgress: 0.0
        property bool inStage2Transition: false
        property bool edgePulling: false
        property bool isRightEdgePull: false
        property bool animatingForward: true

        NumberAnimation {
            id: peekAnim
            target: barWindow
            property: "fullscreenPeekProgress"
        }

        function setFullscreenPeek(show) {
            if (show) {
                peekAutoHideTimer.restart();
            } else {
                peekAutoHideTimer.stop();
            }
            peekAnim.stop();
            peekAnim.duration = show
                ? Animations.standardFastSpatialDuration
                : Animations.standardDefaultEffectsDuration;
            peekAnim.easing.type = Easing.BezierSpline;
            peekAnim.easing.bezierCurve = show
                ? Animations.standardFastSpatialCurve
                : Animations.standardDefaultEffectsCurve;
            peekAnim.from = Math.max(0.0, Math.min(1.0, barWindow.fullscreenPeekProgress));
            peekAnim.to = show ? 1.0 : 0.0;
            peekAnim.restart();
        }

        Timer {
            id: peekAutoHideTimer
            interval: 3500
            repeat: false
            onTriggered: {
                if (!barWindow.fullscreenPeekDragging && !barWindow.isOpen) {
                    barWindow.setFullscreenPeek(false);
                }
            }
        }

        onIsFullscreenChanged: {
            if (!isFullscreen) {
                peekAutoHideTimer.stop();
                peekAnim.stop();
                fullscreenPeekDragging = false;
                fullscreenPeekProgress = 0.0;
            }
        }

        readonly property bool directNotifMode: isRightEdgePull || Properties.commandCenterDirectNotifications
        readonly property real targetStage: !isOpen ? 0.0 : ((isExpanded && !directNotifMode) ? 2.0 : 1.0)

        onTargetStageChanged: {
            if (targetStage > 1.0) inStage2Transition = true;
        }
        onAnimatedStageChanged: {
            if (animatedStage > 1.05) inStage2Transition = true;
            else if (targetStage <= 1.0 && animatedStage <= 1.001) inStage2Transition = false;
        }

        NumberAnimation {
            id: stageAnim
            target: barWindow
            property: "animatedStage"
            easing.type: Easing.BezierSpline
            onFinished: {
                if (!barWindow.isOpen && barWindow.animatedStage <= 0.001) {
                    barWindow.closingExpandProgress = 0.0;
                    Properties.commandCenterDirectNotifications = false;
                    if (barWindow.isFullscreen && barWindow.fullscreenPeekProgress > 0.001) {
                        barWindow.setFullscreenPeek(false);
                    }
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
            const isStage2Morph = barWindow.inStage2Transition && dest >= 1.0 && barWindow.animatedStage >= 0.95;
            barWindow.animatingForward = goingForward;
            stageAnim.stop();

            if (isStage2Morph) {
                stageAnim.duration = Animations.expressiveDefaultSpatialDuration;
                stageAnim.easing.type = Easing.BezierSpline;
                stageAnim.easing.bezierCurve = Animations.expressiveDefaultSpatialCurve;
            } else if (goingForward) {
                stageAnim.duration = Animations.standardFastSpatialDuration;
                stageAnim.easing.type = Easing.BezierSpline;
                stageAnim.easing.bezierCurve = Animations.standardFastSpatialCurve;
            } else {
                stageAnim.duration = Animations.standardSlowEffectsDuration;
                stageAnim.easing.type = Easing.BezierSpline;
                stageAnim.easing.bezierCurve = Animations.standardSlowEffectsCurve;
            }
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
                    barWindow.closingExpandProgress = barWindow.expandProgress;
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
            function resetBarGestures() {
                if (Properties.commandCenterOpen || Properties.commandCenterDragging) {
                    Properties.commandCenterDragging = false;
                    Properties.commandCenterDragProgress = 0.0;
                    Properties.commandCenterExpanded = false;
                    Properties.commandCenterOpen = false;
                }
                peekAutoHideTimer.stop();
                peekAnim.stop();
                barWindow.fullscreenPeekDragging = false;
                barWindow.fullscreenPeekProgress = 0.0;
            }
            function onFocusedWorkspaceChanged() {
                resetBarGestures();
            }
            function onRawEvent(event) {
                if (
                    event.name === "workspace" ||
                    event.name === "workspacev2" ||
                    event.name === "activespecial" ||
                    event.name === "focusedmon"
                ) {
                    resetBarGestures();
                }
            }
        }

        // Clamp Stage 1 overshoot while expanding, but not while collapsing.

        readonly property real stageProgress: (inStage2Transition || isDragging)
            ? Math.max(0.0, Math.min(2.0, animatedStage))
            : Math.max(0.0, Math.min(1.0, animatedStage))
        readonly property real shadeProgress: Math.min(1.0, stageProgress)
        readonly property real rawExpand: Math.max(0.0, Math.min(1.0, stageProgress - 1.0))
        readonly property real smoothExpand: rawExpand * rawExpand * (3.0 - 2.0 * rawExpand)
        readonly property real expandProgress: directNotifMode
            ? 1.0
            : (edgePulling
                ? 0.0
                : ((!isOpen && !isDragging)
                    ? closingExpandProgress
                    : smoothExpand))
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
        exclusiveZone: isFullscreen ? 0 : Properties.barHeight
        color: "transparent"

        WlrLayershell.namespace: "quickshell:bar"
        WlrLayershell.layer: WlrLayer.Overlay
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
            height: {
                if (barWindow.shadeActive) return parent.height;
                if (barWindow.isFullscreen) {
                    return Math.max(
                        Math.round(10 * Properties.displayScale),
                        Math.round(fullscreenPeekStrip.stripHeight * barWindow.fullscreenPeekProgress)
                    );
                }
                return topBarStrip.height;
            }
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

        // Full-width top bar strip (morphs seamlessly from FullscreenPeekStrip when shadeActive in fullscreen)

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
            visible: !barWindow.isFullscreen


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
                    opacity: barWindow.isFullscreen ? 0.0 : Math.max(0.0, 1.0 - barWindow.shadeProgress * 1.35)
                    visible: !barWindow.isFullscreen && (opacity > 0.005 || barWindow.isDragging)
                    enabled: !barWindow.isFullscreen && (!barWindow.shadeActive || barWindow.isDragging)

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
                    visible: !barWindow.isFullscreen && barWindow.shadeActive && !Properties.brightnessAdjusting && opacity > 0.005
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

        FullscreenPeekStrip {
            id: fullscreenPeekStrip
            anchors.left: parent.left
            anchors.right: parent.right
            y: 0
            readonly property real effectivePeek: Math.max(0.0, Math.min(1.0, barWindow.fullscreenPeekProgress))
            transform: Translate {
                y: -fullscreenPeekStrip.stripHeight * (1.0 - fullscreenPeekStrip.effectivePeek)
            }
            peekProgress: effectivePeek
            contentOpacity: Math.max(0.0, 1.0 - barWindow.shadeProgress * 2.5)
            activeAppLabel: WellbeingService.currentApp || ""
            visible: barWindow.isFullscreen && (barWindow.fullscreenPeekProgress > 0.005 || barWindow.shadeActive)

            onPullDownStarted: (startY, isRightButton) => {
                peekAutoHideTimer.stop();
                barWindow.fullscreenPeekProgress = 1.0;
                barWindow.isRightEdgePull = isRightButton;
                Properties.commandCenterDirectNotifications = isRightButton;
                barWindow.edgePulling = !isRightButton;
                Properties.commandCenterDragProgress = 0.01;
                Properties.commandCenterDragging = true;
            }
            onPullDownMoved: (dy) => {
                const travel = barWindow.isRightEdgePull
                    ? Math.max(180, commandCenter.stage2Height - Properties.barHeight)
                    : barWindow.stage1TravelPx;
                Properties.commandCenterDragProgress = Math.max(0.0, Math.min(1.0, dy / travel));
            }
            onPullDownReleased: {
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
                }
                Properties.commandCenterDragging = false;
                Properties.commandCenterDragProgress = 0.0;
                if (!shouldOpen && barWindow.isFullscreen && barWindow.fullscreenPeekProgress > 0.001) {
                    barWindow.setFullscreenPeek(false);
                }
            }
            onPullDownCanceled: {
                barWindow.isRightEdgePull = false;
                barWindow.edgePulling = false;
                Properties.commandCenterDragging = false;
                Properties.commandCenterDragProgress = 0.0;
                if (barWindow.isFullscreen && barWindow.fullscreenPeekProgress > 0.001) {
                    barWindow.setFullscreenPeek(false);
                }
            }
        }

        CommandCenterHeader {
            anchors.verticalCenter: fullscreenPeekStrip.verticalCenter
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.max(240, commandCenter.notchWidth - ((Properties.unionMargin + Properties.unionPadding) * 2))
            expanded: false
            expandProgress: 0.0
            opacity: Math.max(0.0, (barWindow.shadeProgress - 0.15) / 0.55) * (Properties.brightnessAdjusting ? 0.0 : 1.0)
            visible: barWindow.isFullscreen && opacity > 0.01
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
            visible: !barWindow.isFullscreen && !barWindow.isSpecialOpen
            corner: "topLeft"
        }

        ConcaveCorner {
            anchors.top: topBarStrip.bottom
            anchors.right: topBarStrip.right
            radius: Properties.cornerRadius
            color: barWindow.surfaceFillColor
            opacity: Properties.brightnessAdjusting ? 0.0 : 1.0
            visible: !barWindow.isFullscreen && !barWindow.isSpecialOpen
            corner: "topRight"
        }
        // Top-edge gesture (only active when peek strip isn't already covering the top edge)

        MouseArea {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: Math.round((barWindow.isFullscreen ? 14 : 10) * Properties.displayScale)
            enabled: !barWindow.fullscreenPeekActive
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            property real startY: 0
            property bool pullingPeekOnly: false
            onPressed: (mouse) => {
                const isRight = mouse.button === Qt.RightButton;
                startY = mouse.y;
                if (barWindow.isFullscreen && barWindow.fullscreenPeekProgress < 0.5 && !barWindow.isOpen) {
                    pullingPeekOnly = true;
                    peekAutoHideTimer.stop();
                    peekAnim.stop();
                    barWindow.fullscreenPeekDragging = true;
                    return;
                }
                pullingPeekOnly = false;
                barWindow.fullscreenPeekDragging = false;
                if (barWindow.isFullscreen && barWindow.fullscreenPeekProgress > 0.005) {
                    barWindow.fullscreenPeekProgress = 1.0;
                } else {
                    barWindow.fullscreenPeekProgress = 0.0;
                }
                peekAutoHideTimer.stop();
                barWindow.isRightEdgePull = isRight;
                Properties.commandCenterDirectNotifications = isRight;
                barWindow.edgePulling = !isRight;
                Properties.commandCenterDragProgress = 0.01;
                Properties.commandCenterDragging = true;
            }
            onPositionChanged: (mouse) => {
                if (!pressed) return;
                const dy = Math.max(0, mouse.y - startY);
                if (pullingPeekOnly) {
                    barWindow.fullscreenPeekProgress = Math.max(0.0, Math.min(1.0, dy / fullscreenPeekStrip.stripHeight));
                    return;
                }
                const travel = barWindow.isRightEdgePull
                    ? Math.max(180, commandCenter.stage2Height - Properties.barHeight)
                    : barWindow.stage1TravelPx;
                Properties.commandCenterDragProgress = Math.max(0.0, Math.min(1.0, dy / travel));
            }
            onReleased: {
                if (pullingPeekOnly) {
                    pullingPeekOnly = false;
                    barWindow.fullscreenPeekDragging = false;
                    barWindow.setFullscreenPeek(barWindow.fullscreenPeekProgress > 0.25);
                    return;
                }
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
                }
                Properties.commandCenterDragging = false;
                Properties.commandCenterDragProgress = 0.0;
            }
            onCanceled: {
                if (pullingPeekOnly) {
                    pullingPeekOnly = false;
                    barWindow.fullscreenPeekDragging = false;
                    barWindow.setFullscreenPeek(false);
                    return;
                }
                barWindow.isRightEdgePull = false;
                barWindow.edgePulling = false;
                Properties.commandCenterDragging = false;
                Properties.commandCenterDragProgress = 0.0;
            }
        }
    }

    PanelWindow {
        id: bottomCornersWindow
        screen: barWindow.screen
        visible: !barWindow.isFullscreen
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
