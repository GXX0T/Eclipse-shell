// layers/launcher/LauncherOverlay.qml

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import "./"
import "../.."
import "../../config"
import "../../services"
import "../../utils"

PanelWindow {
    id: root

    readonly property bool isOpen: LauncherService.isOpen
    readonly property bool isTyping: LauncherService.query.trim().length > 0

    // 0 is the dock; 1 is the full drawer.

    property real expandProgress: 0.0
    property bool isDragging: false
    property real dragStartProgress: 0.0
    property bool keepMapped: false
    property bool suppressSpatialAnim: false

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    color: "transparent"
    visible: isOpen || keepMapped

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell:launcher"
    WlrLayershell.exclusiveZone: -1
    WlrLayershell.keyboardFocus: isOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    Timer {
        id: unmapTimer
        interval: Animations.expressiveDefaultSpatialDuration + 50
        repeat: false
        onTriggered: {
            if (!root.isOpen) {
                root.suppressSpatialAnim = true;
                root.keepMapped = false;
                root.expandProgress = 0.0;
                LauncherService.query = "";
                appGrid.scrollToTop();
                root.suppressSpatialAnim = false;
            }
        }
    }

    onIsOpenChanged: {
        if (isOpen) {
            unmapTimer.stop();
            // Capture the desktop before showing the overlay.

            screenSnapshot.captureFrame();
            suppressSpatialAnim = true;
            expandProgress = (LauncherService.mode === "drawer") ? 1.0 : 0.0;
            suppressSpatialAnim = false;
            keepMapped = true;
            focusDelayTimer.restart();
        } else {
            focusDelayTimer.stop();
            unmapTimer.restart();
        }
    }

    Connections {
        target: LauncherService
        function onModeChanged() {
            if (!root.isDragging && root.isOpen) {
                root.expandProgress = (LauncherService.mode === "drawer") ? 1.0 : 0.0;
            }
        }
    }

    Timer {
        id: focusDelayTimer
        interval: 15
        repeat: false
        onTriggered: searchBar.focusInput()
    }

    Behavior on expandProgress {
        enabled: !root.isDragging && !root.suppressSpatialAnim

        NumberAnimation {
            duration: Animations.expressiveDefaultSpatialDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.expressiveDefaultSpatialCurve
        }
    }

    property real openSlide: isOpen ? 1.0 : 0.0

    Behavior on openSlide {
        NumberAnimation {
            duration: Animations.expressiveDefaultSpatialDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.expressiveDefaultSpatialCurve
        }
    }

    // Global key handling inside overlay

    Item {
        anchors.fill: parent
        focus: root.isOpen

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Escape) {
                event.accepted = true;
                if (root.isTyping) {
                    LauncherService.query = "";
                } else if (LauncherService.mode === "drawer") {
                    LauncherService.collapseToDock();
                } else {
                    LauncherService.close();
                }
            } else if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_N) {
                event.accepted = true;
                LauncherService.moveSelection(1);
            } else if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_P) {
                event.accepted = true;
                LauncherService.moveSelection(-1);
            } else if ((event.modifiers & Qt.ShiftModifier) && (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)) {
                event.accepted = true;
                LauncherService.executePrimary(true);
            }
        }
    }

    // Clamped animation values (prevents spring curve overshoot warnings)

    readonly property real clampedExpand: Math.max(0.0, Math.min(1.0, root.expandProgress))
    readonly property real clampedOpen: Math.max(0.0, Math.min(1.0, root.openSlide))

    // Blur and scrim increase as the drawer opens.

    readonly property real progressiveBlurAmount: root.clampedExpand * root.clampedOpen

    ScreencopyView {
        id: screenSnapshot
        anchors.fill: parent
        captureSource: root.screen
        live: false
        visible: false
    }

    MultiEffect {
        id: progressiveBlurEffect
        anchors.fill: parent
        source: screenSnapshot
        visible: root.progressiveBlurAmount > 0.001 && screenSnapshot.hasContent
        blurEnabled: true
        blur: Math.pow(root.progressiveBlurAmount, 1.3)
        blurMax: 64
        autoPaddingEnabled: false
    }

    // Progressive dark scrim + outside click catcher

    Rectangle {
        id: backdropScrim
        anchors.fill: parent
        color: Qt.alpha(Colors.scrim, 0.38 * root.progressiveBlurAmount)

        MouseArea {
            anchors.fill: parent
            enabled: root.isOpen
            onPressed: LauncherService.close()
        }
    }

    // Sheet expands from the dock to the drawer.

    readonly property real panelVisibility: Math.max(root.clampedExpand, isTyping ? 1.0 : 0.0)
    readonly property real sheetWidth: Math.min(680, root.width - 32)

    readonly property real dockBaseHeight: 84
    readonly property real typingExpandedHeight: Math.min(root.height - (Properties.barHeight + Properties.barMargins * 2 + 24), 440)
    readonly property real targetDockHeight: isTyping ? typingExpandedHeight : dockBaseHeight
    readonly property real fullDrawerHeight: root.height - (Properties.barHeight + Properties.barMargins * 2)
    readonly property real currentSheetHeight: targetDockHeight + (fullDrawerHeight - targetDockHeight) * root.clampedExpand

    readonly property real bottomMarginRest: 20 * (1.0 - root.clampedExpand)
    readonly property real closedOffsetY: currentSheetHeight + 40

    Rectangle {
        id: sheetContainer
        width: root.sheetWidth
        height: root.currentSheetHeight
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: root.bottomMarginRest - ((1.0 - root.openSlide) * root.closedOffsetY)

        topLeftRadius: Properties.sys.shape.extraLarge
        topRightRadius: Properties.sys.shape.extraLarge
        bottomLeftRadius: Properties.sys.shape.extraLarge * (1.0 - root.clampedExpand)
        bottomRightRadius: Properties.sys.shape.extraLarge * (1.0 - root.clampedExpand)

        color: Qt.alpha(Colors.surfaceContainerLow, Math.max(0.0, Math.min(1.0, Properties.transparency * root.panelVisibility)))
        border.width: 0

        Behavior on height {
            enabled: !root.isDragging && !root.suppressSpatialAnim

            NumberAnimation {
                duration: Animations.expressiveDefaultSpatialDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveDefaultSpatialCurve
            }
        }

        // Absorb clicks on sheet background so they don't dismiss the launcher

        MouseArea {
            anchors.fill: parent
            onPressed: searchBar.focusInput()
        }

        Item {
            id: headerZone
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: handleZone.height + searchBar.height

            DragHandler {
                id: headerDragHandler
                target: null
                xAxis.enabled: false
                yAxis.enabled: true
                dragThreshold: 8

                onActiveChanged: {
                    if (active) {
                        root.isDragging = true;
                        root.dragStartProgress = root.clampedExpand;
                    } else {
                        root.isDragging = false;
                        if (root.dragStartProgress < 0.5) {
                            if (root.expandProgress >= 0.22) {
                                LauncherService.expandToDrawer();
                                root.expandProgress = 1.0;
                            } else if (translation.y > 48) {
                                LauncherService.close();
                            } else {
                                LauncherService.collapseToDock();
                                root.expandProgress = 0.0;
                            }
                        } else {
                            if (root.expandProgress <= 0.75) {
                                LauncherService.collapseToDock();
                                root.expandProgress = 0.0;
                            } else {
                                LauncherService.expandToDrawer();
                                root.expandProgress = 1.0;
                            }
                        }
                        searchBar.focusInput();
                    }
                }

                onTranslationChanged: {
                    if (!active) return;
                    const travel = Math.max(220, root.height * 0.45);
                    const deltaProgress = -translation.y / travel;
                    root.expandProgress = Math.max(0.0, Math.min(1.0, root.dragStartProgress + deltaProgress));
                }
            }

            // Top drag handle.

            Item {
                id: handleZone
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                height: Math.round(22 * Properties.displayScale)

                Rectangle {
                    anchors.centerIn: parent
                    width: headerDragHandler.active ? 44 : 32
                    height: Math.round(4 * Properties.displayScale)
                    radius: Math.round(2 * Properties.displayScale)
                    color: headerDragHandler.active ? Colors.primary : Qt.alpha(Colors.surfaceVariantOn, 0.65)

                    Behavior on width {
                        NumberAnimation {
                            duration: Animations.snappySpatialDuration
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Animations.snappySpatialCurve
                        }
                    }
                }

                HoverHandler {
                    cursorShape: Qt.SizeVerCursor
                }

                TapHandler {
                    onTapped: {
                        if (LauncherService.mode === "dock") {
                            LauncherService.expandToDrawer();
                        } else {
                            LauncherService.collapseToDock();
                        }
                        searchBar.focusInput();
                    }
                }
            }

            LauncherSearchBar {
                id: searchBar
                unfoldProgress: root.panelVisibility
                anchors.top: handleZone.bottom

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: root.panelVisibility > 0.05 ? (Properties.unionMargin + Properties.unionPadding) : 0
                anchors.rightMargin: root.panelVisibility > 0.05 ? (Properties.unionMargin + Properties.unionPadding) : 0

                Behavior on anchors.leftMargin {
                    NumberAnimation {
                        duration: Animations.expressiveFastEffectsDuration
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Animations.expressiveFastEffectsCurve
                    }
                }

                Behavior on anchors.rightMargin {
                    NumberAnimation {
                        duration: Animations.expressiveFastEffectsDuration
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Animations.expressiveFastEffectsCurve
                    }
                }
                onSubmitRequested: LauncherService.executePrimary(false)
                onEscapeRequested: {
                    if (root.isTyping) LauncherService.query = "";
                    else if (LauncherService.mode === "drawer") LauncherService.collapseToDock();
                    else LauncherService.close();
                }
                onMoveSelection: delta => LauncherService.moveSelection(delta)
                onTabCompleteRequested: LauncherService.tabComplete()
            }
        }

        Item {
            id: bodyContainer
            anchors.top: headerZone.bottom
            anchors.topMargin: Properties.unionMargin + Properties.unionPadding
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.leftMargin: Properties.unionMargin + Properties.unionPadding
            anchors.rightMargin: Properties.unionMargin + Properties.unionPadding
            anchors.bottomMargin: Properties.unionPadding
            clip: true
            visible: root.clampedExpand > 0.02 || root.isTyping

            LauncherAppGrid {
                id: appGrid
                anchors.fill: parent
                visible: !root.isTyping && root.clampedExpand > 0.02
                opacity: Math.max(0.0, Math.min(1.0, (root.clampedExpand - 0.12) / 0.65))
                transform: Translate {
                    y: (1.0 - root.clampedExpand) * 28
                }
            }

            LauncherSearchResults {
                id: searchResults
                anchors.fill: parent
                visible: root.isTyping
                opacity: root.isTyping ? 1.0 : 0.0

                Behavior on opacity {
                    NumberAnimation {
                        duration: Animations.expressiveFastEffectsDuration
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Animations.expressiveFastEffectsCurve
                    }
                }
            }
        }
    }
}
