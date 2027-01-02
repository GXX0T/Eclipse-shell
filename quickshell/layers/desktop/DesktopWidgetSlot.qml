// layers/desktop/DesktopWidgetSlot.qml
import QtQuick
import "./components"
import "../.."
import "../../config"
import "../../services"

Item {
    id: root

    required property var widgetData
    required property real cellW
    required property real cellH
    required property real gridX
    required property real gridY
    required property real gridW
    required property real gridH

    readonly property var liveWidgetData: {
        const list = WidgetService.placedWidgets;
        for (let i = 0; i < list.length; ++i) {
            if (list[i].instanceId === widgetData.instanceId) return list[i];
        }
        return widgetData;
    }

    readonly property var widgetDef: {
        void(WidgetService.availableWidgets);
        return WidgetService.getWidgetDef(liveWidgetData.widgetId);
    }

    readonly property bool isBeingMoved: WidgetService.isDragging
        && WidgetService.movingInstanceId === widgetData.instanceId

    readonly property bool isSelectedForResize: WidgetService.resizingInstanceId === widgetData.instanceId
        && !WidgetService.isDragging

    readonly property bool isThisHandleTarget: WidgetService.isResizingHandle
        && WidgetService.resizingInstanceId === widgetData.instanceId

    readonly property var displaySlot: {
        void(WidgetService.dragSolvedWidgets);
        void(WidgetService.resizePreviewRect);
        return WidgetService.resolvedSlotFor(widgetData);
    }

    readonly property point nudge: {
        void(WidgetService.convinceProgress);
        void(WidgetService.pendingNudgeMap);
        return WidgetService.nudgeOffsetFor(widgetData.instanceId);
    }

    readonly property bool isBeingConvinced: Math.abs(nudge.x) > 0.01 || Math.abs(nudge.y) > 0.01

    readonly property int currentCols: displaySlot.cols !== undefined ? displaySlot.cols : widgetData.cols
    readonly property int currentRows: displaySlot.rows !== undefined ? displaySlot.rows : widgetData.rows

    x: isBeingMoved
        ? (WidgetService.dragScreenX - gridX - width * 0.5)
        : (displaySlot.col * cellW + 6 + nudge.x)
    y: isBeingMoved
        ? (WidgetService.dragScreenY - gridY - height * 0.5)
        : (displaySlot.row * cellH + 6 + nudge.y)
    width: currentCols * cellW - 12
    height: currentRows * cellH - 12
    opacity: isBeingMoved ? (WidgetService.overRemoveZone ? 0.55 : 0.92) : 1.0
    scale: isBeingMoved ? (WidgetService.overRemoveZone ? 0.86 : 1.04) : 1.0
    z: (isBeingMoved || isSelectedForResize) ? 20 : 1

    Behavior on x {
        enabled: !root.isBeingMoved && !root.isBeingConvinced
        NumberAnimation {
            duration: root.isThisHandleTarget
                ? Animations.standardFastSpatialDuration
                : Animations.standardDefaultSpatialDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root.isThisHandleTarget
                ? Animations.standardFastSpatialCurve
                : Animations.standardDefaultSpatialCurve
        }
    }

    Behavior on y {
        enabled: !root.isBeingMoved && !root.isBeingConvinced
        NumberAnimation {
            duration: root.isThisHandleTarget
                ? Animations.standardFastSpatialDuration
                : Animations.standardDefaultSpatialDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root.isThisHandleTarget
                ? Animations.standardFastSpatialCurve
                : Animations.standardDefaultSpatialCurve
        }
    }

    Behavior on width {
        NumberAnimation {
            duration: Animations.standardFastSpatialDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.standardFastSpatialCurve
        }
    }

    Behavior on height {
        NumberAnimation {
            duration: Animations.standardFastSpatialDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.standardFastSpatialCurve
        }
    }

    Behavior on scale {
        NumberAnimation {
            duration: Animations.standardFastSpatialDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.standardFastSpatialCurve
        }
    }

    Behavior on opacity {
        NumberAnimation {
            duration: Animations.standardFastEffectsDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.standardFastEffectsCurve
        }
    }

    // Load the selected widget.
    Loader {
        id: widgetLoader
        anchors.fill: parent
        z: 1
        asynchronous: false
        source: root.widgetDef ? root.widgetDef.fileUrl : ""
        onLoaded: {
            if (!item) return;
            if ("gameService" in item) item.gameService = GameService;
            if ("previewMode" in item) item.previewMode = false;
            if ("cols" in item) item.cols = Qt.binding(() => root.currentCols);
            if ("rows" in item) item.rows = Qt.binding(() => root.currentRows);
            if ("instanceId" in item) item.instanceId = root.widgetData.instanceId;
            if ("widgetService" in item) item.widgetService = WidgetService;
            if ("widgetConfig" in item) {
                item.widgetConfig = Qt.binding(() => (root.liveWidgetData && root.liveWidgetData.config) ? root.liveWidgetData.config : ({}));
            }
        }
    }

    // Hold to select; drag after selection to move the widget.
    Timer {
        id: holdActionTimer
        interval: 450
        repeat: false
        onTriggered: {
            widgetMouse.holdActivated = true;
            widgetMouse.holdAnchorX = widgetMouse.lastX;
            widgetMouse.holdAnchorY = widgetMouse.lastY;
            WidgetService.selectForResize(root.widgetData.instanceId);
        }
    }

    MouseArea {
        id: widgetMouse
        anchors.fill: parent
        z: 0
        acceptedButtons: Qt.LeftButton
        hoverEnabled: true
        cursorShape: WidgetService.isDragging ? Qt.ClosedHandCursor : Qt.OpenHandCursor

        property real pressX: 0
        property real pressY: 0
        property real lastX: 0
        property real lastY: 0
        property real holdAnchorX: 0
        property real holdAnchorY: 0
        property bool holdActivated: false

        onPressed: mouse => {
            pressX = mouse.x;
            pressY = mouse.y;
            lastX = mouse.x;
            lastY = mouse.y;
            holdAnchorX = mouse.x;
            holdAnchorY = mouse.y;
            holdActivated = root.isSelectedForResize;
            if (!root.isSelectedForResize) {
                holdActionTimer.restart();
            }
        }

        onPositionChanged: mouse => {
            lastX = mouse.x;
            lastY = mouse.y;

            if (holdActionTimer.running) {
                const dx = mouse.x - pressX;
                const dy = mouse.y - pressY;
                if ((dx * dx + dy * dy) > 100) {
                    holdActionTimer.stop();
                }
                return;
            }

            if (holdActivated && !WidgetService.isDragging) {
                const dragDx = mouse.x - holdAnchorX;
                const dragDy = mouse.y - holdAnchorY;
                if ((dragDx * dragDx + dragDy * dragDy) > 144) {
                    const scenePt = root.mapToItem(null, mouse.x, mouse.y);
                    WidgetService.startMoveWidgetDrag(root.widgetData.instanceId, scenePt.x, scenePt.y);
                }
            }

            if (WidgetService.isDragging) {
                const scenePt = root.mapToItem(null, mouse.x, mouse.y);
                WidgetService.updateDragPosition(
                    scenePt.x, scenePt.y,
                    root.gridX, root.gridY, root.gridW, root.gridH
                );
            }
        }

        onReleased: {
            holdActionTimer.stop();
            holdActivated = false;
            if (WidgetService.isDragging) {
                WidgetService.finishDrag();
            }
        }

        onCanceled: {
            holdActionTimer.stop();
            holdActivated = false;
        }
    }

    // Resize border and handles.
    WidgetResizeFrameComponent {
        anchors.fill: parent
        z: 5
        visible: root.isSelectedForResize
        widgetData: root.widgetData
        cellW: root.cellW
        cellH: root.cellH
        gridX: root.gridX
        gridY: root.gridY
    }

    // Action menu, positioned beside the selected widget.
    WidgetActionMenuComponent {
        id: actionMenu
        z: 6
        visible: root.isSelectedForResize && !WidgetService.isResizingHandle
        instanceId: root.widgetData.instanceId
        widgetDef: root.widgetDef

        readonly property bool placeBelow: (root.y < (height + 28))
        readonly property real dotCenterX: root.width * 0.5
        readonly property real desiredX: dotCenterX - 34

        pointUp: placeBelow
        x: Math.max(-root.x + 12, Math.min(root.gridW - root.x - width - 12, desiredX))
        y: placeBelow ? (root.height + 18) : (-height - 18)
        pointerOffsetX: dotCenterX - x
    }
}
