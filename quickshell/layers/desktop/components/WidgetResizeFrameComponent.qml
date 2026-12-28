// layers/desktop/components/WidgetResizeFrameComponent.qml
import QtQuick
import "../../.."
import "../../../config"
import "../../../services"

Item {
    id: root

    required property var widgetData
    required property real cellW
    required property real cellH
    required property real gridX
    required property real gridY

    readonly property var widgetDef: WidgetService.getWidgetDef(widgetData.widgetId)
    readonly property int minCols: widgetDef ? (widgetDef.minCols || 2) : 2
    readonly property int minRows: widgetDef ? (widgetDef.minRows || 2) : 2
    readonly property int maxCols: widgetDef ? (widgetDef.maxCols || WidgetService.gridCols) : WidgetService.gridCols
    readonly property int maxRows: widgetDef ? (widgetDef.maxRows || WidgetService.gridRows) : WidgetService.gridRows

    readonly property var activeRect: WidgetService.isResizingHandle
        ? WidgetService.resizePreviewRect
        : { col: widgetData.col, row: widgetData.row, cols: widgetData.cols, rows: widgetData.rows }

    // Show edge handles only where resizing is possible.
    readonly property bool canTopMove: activeRect.row > 0 || activeRect.rows > minRows
    readonly property bool canBottomMove: (activeRect.row + activeRect.rows) < WidgetService.gridRows || activeRect.rows > minRows
    readonly property bool canLeftMove: activeRect.col > 0 || activeRect.cols > minCols
    readonly property bool canRightMove: (activeRect.col + activeRect.cols) < WidgetService.gridCols || activeRect.cols > minCols

    // Shared edge and corner handle component.
    component ResizeHandle: Item {
        id: handleRoot
        required property string edge
        required property bool allowed
        property bool showDot: true

        readonly property bool movesLeft: edge === "left" || edge === "topLeft" || edge === "bottomLeft"
        readonly property bool movesRight: edge === "right" || edge === "topRight" || edge === "bottomRight"
        readonly property bool movesTop: edge === "top" || edge === "topLeft" || edge === "topRight"
        readonly property bool movesBottom: edge === "bottom" || edge === "bottomLeft" || edge === "bottomRight"

        opacity: allowed ? 1.0 : 0.0
        scale: allowed ? 1.0 : 0.4
        visible: opacity > 0.01
        width: Math.round(36 * Properties.displayScale)
        height: Math.round(36 * Properties.displayScale)

        Behavior on opacity {
            NumberAnimation {
                duration: Animations.standardFastEffectsDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.standardFastEffectsCurve
            }
        }

        Behavior on scale {
            NumberAnimation {
                duration: Animations.standardFastSpatialDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.standardFastSpatialCurve
            }
        }

        property int startCol: 0
        property int startRow: 0
        property int startCols: 2
        property int startRows: 2
        property real startBoxX: 0
        property real startBoxY: 0
        property real startBoxW: 0
        property real startBoxH: 0
        property real pressSceneX: 0
        property real pressSceneY: 0

        // Show a dot on edge handles, not corner hit zones.
        Rectangle {
            visible: handleRoot.showDot
            anchors.centerIn: parent
            width: handleMouse.pressed ? Math.round(20 * Properties.displayScale) : Math.round(16 * Properties.displayScale)
            height: width
            radius: width / 2
            color: Colors.primaryFixed
            border.width: Math.round(2.5 * Properties.displayScale)
            border.color: Colors.primary

            Behavior on width {
                NumberAnimation {
                    duration: Animations.snappySpatialDuration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Animations.snappySpatialCurve
                }
            }
        }

        MouseArea {
            id: handleMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: {
                if (handleRoot.edge === "topLeft" || handleRoot.edge === "bottomRight") return Qt.SizeFDiagCursor;
                if (handleRoot.edge === "topRight" || handleRoot.edge === "bottomLeft") return Qt.SizeBDiagCursor;
                if (handleRoot.edge === "left" || handleRoot.edge === "right") return Qt.SizeHorCursor;
                return Qt.SizeVerCursor;
            }

            onPressed: mouse => {
                const pt = handleRoot.mapToItem(null, mouse.x, mouse.y);
                handleRoot.pressSceneX = pt.x;
                handleRoot.pressSceneY = pt.y;
                handleRoot.startCol = root.widgetData.col;
                handleRoot.startRow = root.widgetData.row;
                handleRoot.startCols = root.widgetData.cols;
                handleRoot.startRows = root.widgetData.rows;
                handleRoot.startBoxX = handleRoot.startCol * root.cellW + Math.round(6 * Properties.displayScale);
                handleRoot.startBoxY = handleRoot.startRow * root.cellH + Math.round(6 * Properties.displayScale);
                handleRoot.startBoxW = handleRoot.startCols * root.cellW - Math.round(12 * Properties.displayScale);
                handleRoot.startBoxH = handleRoot.startRows * root.cellH - Math.round(12 * Properties.displayScale);

                WidgetService.resizeRawRect = {
                    x: handleRoot.startBoxX,
                    y: handleRoot.startBoxY,
                    width: handleRoot.startBoxW,
                    height: handleRoot.startBoxH
                };
                WidgetService.beginHandleResize(root.widgetData.instanceId);
            }

            onPositionChanged: mouse => {
                if (!WidgetService.isResizingHandle) return;
                const pt = handleRoot.mapToItem(null, mouse.x, mouse.y);
                const rawDx = pt.x - handleRoot.pressSceneX;
                const rawDy = pt.y - handleRoot.pressSceneY;

                // Continuous frame bounds, clamped to the grid and size limits.
                const minPxW = root.minCols * root.cellW - Math.round(12 * Properties.displayScale);
                const maxPxW = root.maxCols * root.cellW - Math.round(12 * Properties.displayScale);
                const minPxH = root.minRows * root.cellH - Math.round(12 * Properties.displayScale);
                const maxPxH = root.maxRows * root.cellH - Math.round(12 * Properties.displayScale);
                const gridMaxW = WidgetService.gridCols * root.cellW - Math.round(6 * Properties.displayScale);
                const gridMaxH = WidgetService.gridRows * root.cellH - Math.round(6 * Properties.displayScale);

                let liveX = handleRoot.startBoxX;
                let liveY = handleRoot.startBoxY;
                let liveW = handleRoot.startBoxW;
                let liveH = handleRoot.startBoxH;

                if (handleRoot.movesRight) {
                    const maxAllowedW = Math.min(maxPxW, gridMaxW - liveX);
                    liveW = Math.max(minPxW, Math.min(maxAllowedW, handleRoot.startBoxW + rawDx));
                } else if (handleRoot.movesLeft) {
                    const rightEdgePx = handleRoot.startBoxX + handleRoot.startBoxW;
                    const minAllowedX = Math.max(Math.round(6 * Properties.displayScale), rightEdgePx - maxPxW);
                    const maxAllowedX = rightEdgePx - minPxW;
                    liveX = Math.max(minAllowedX, Math.min(maxAllowedX, handleRoot.startBoxX + rawDx));
                    liveW = rightEdgePx - liveX;
                }

                if (handleRoot.movesBottom) {
                    const maxAllowedH = Math.min(maxPxH, gridMaxH - liveY);
                    liveH = Math.max(minPxH, Math.min(maxAllowedH, handleRoot.startBoxH + rawDy));
                } else if (handleRoot.movesTop) {
                    const bottomEdgePx = handleRoot.startBoxY + handleRoot.startBoxH;
                    const minAllowedY = Math.max(Math.round(6 * Properties.displayScale), bottomEdgePx - maxPxH);
                    const maxAllowedY = bottomEdgePx - minPxH;
                    liveY = Math.max(minAllowedY, Math.min(maxAllowedY, handleRoot.startBoxY + rawDy));
                    liveH = bottomEdgePx - liveY;
                }

                WidgetService.resizeRawRect = {
                    x: liveX,
                    y: liveY,
                    width: liveW,
                    height: liveH
                };

                // Grid-snapped bounds for the widget and push solver.
                const dxCells = Math.round(rawDx / Math.max(1, root.cellW));
                const dyCells = Math.round(rawDy / Math.max(1, root.cellH));

                let nextCol = handleRoot.startCol;
                let nextRow = handleRoot.startRow;
                let nextCols = handleRoot.startCols;
                let nextRows = handleRoot.startRows;

                if (handleRoot.movesRight) {
                    nextCols = Math.max(root.minCols, Math.min(root.maxCols, Math.min(WidgetService.gridCols - nextCol, handleRoot.startCols + dxCells)));
                } else if (handleRoot.movesLeft) {
                    const rightEdge = handleRoot.startCol + handleRoot.startCols;
                    const clampedCol = Math.max(0, Math.min(rightEdge - root.minCols, handleRoot.startCol + dxCells));
                    const clampedCols = Math.min(root.maxCols, rightEdge - clampedCol);
                    nextCol = rightEdge - clampedCols;
                    nextCols = clampedCols;
                }

                if (handleRoot.movesBottom) {
                    nextRows = Math.max(root.minRows, Math.min(root.maxRows, Math.min(WidgetService.gridRows - nextRow, handleRoot.startRows + dyCells)));
                } else if (handleRoot.movesTop) {
                    const bottomEdge = handleRoot.startRow + handleRoot.startRows;
                    const clampedRow = Math.max(0, Math.min(bottomEdge - root.minRows, handleRoot.startRow + dyCells));
                    const clampedRows = Math.min(root.maxRows, bottomEdge - clampedRow);
                    nextRow = bottomEdge - clampedRows;
                    nextRows = clampedRows;
                }

WidgetService.updateHandleResize(root.widgetData.instanceId, nextCol, nextRow, nextCols, nextRows);
}
onReleased: WidgetService.commitHandleResize()
onCanceled: WidgetService.commitHandleResize()
}
}
// Resize frame follows the pointer and snaps to the grid on release.
Rectangle {
id: frameBox
readonly property bool liveTracking: WidgetService.isResizingHandle
&& WidgetService.resizingInstanceId === root.widgetData.instanceId
x: liveTracking ? (WidgetService.resizeRawRect.x - root.parent.x - Math.round(3 * Properties.displayScale)) : -Math.round(3 * Properties.displayScale)
y: liveTracking ? (WidgetService.resizeRawRect.y - root.parent.y - Math.round(3 * Properties.displayScale)) : -Math.round(3 * Properties.displayScale)
width: liveTracking ? (WidgetService.resizeRawRect.width + Math.round(6 * Properties.displayScale)) : (root.width + Math.round(6 * Properties.displayScale))
height: liveTracking ? (WidgetService.resizeRawRect.height + Math.round(6 * Properties.displayScale)) : (root.height + Math.round(6 * Properties.displayScale))
radius: Math.round(26 * Properties.displayScale)
color: "transparent"
border.width: Math.round(2.5 * Properties.displayScale)
border.color: (liveTracking && !WidgetService.resizePreviewValid)
? Colors.error
: Colors.primary
Behavior on x {
enabled: !frameBox.liveTracking
NumberAnimation {
duration: Animations.standardFastSpatialDuration
easing.type: Easing.BezierSpline
easing.bezierCurve: Animations.standardFastSpatialCurve
}
}
Behavior on y {
enabled: !frameBox.liveTracking
NumberAnimation {
duration: Animations.standardFastSpatialDuration
easing.type: Easing.BezierSpline
easing.bezierCurve: Animations.standardFastSpatialCurve
}
}
Behavior on width {
enabled: !frameBox.liveTracking
NumberAnimation {
duration: Animations.standardFastSpatialDuration
easing.type: Easing.BezierSpline
easing.bezierCurve: Animations.standardFastSpatialCurve
}
}
Behavior on height {
enabled: !frameBox.liveTracking
NumberAnimation {
duration: Animations.standardFastSpatialDuration
easing.type: Easing.BezierSpline
easing.bezierCurve: Animations.standardFastSpatialCurve
}
}
// --- Visible Edge Midpoint Dots ---
ResizeHandle {
edge: "top"
showDot: true
allowed: root.canTopMove
anchors.horizontalCenter: parent.horizontalCenter
anchors.verticalCenter: parent.top
}
ResizeHandle {
edge: "bottom"
showDot: true
allowed: root.canBottomMove
anchors.horizontalCenter: parent.horizontalCenter
anchors.verticalCenter: parent.bottom
}
ResizeHandle {
edge: "left"
showDot: true
allowed: root.canLeftMove
anchors.verticalCenter: parent.verticalCenter
anchors.horizontalCenter: parent.left
}
ResizeHandle {
edge: "right"
showDot: true
allowed: root.canRightMove
anchors.verticalCenter: parent.verticalCenter
anchors.horizontalCenter: parent.right
}
// --- Invisible Corner Hit Targets (Diagonal 2-Axis Resize) ---
ResizeHandle {
edge: "topLeft"
showDot: false
allowed: root.canTopMove || root.canLeftMove
anchors.horizontalCenter: parent.left
anchors.verticalCenter: parent.top
}
ResizeHandle {
edge: "topRight"
showDot: false
allowed: root.canTopMove || root.canRightMove
anchors.horizontalCenter: parent.right
anchors.verticalCenter: parent.top
}
ResizeHandle {
edge: "bottomLeft"
showDot: false
allowed: root.canBottomMove || root.canLeftMove
anchors.horizontalCenter: parent.left
anchors.verticalCenter: parent.bottom
}
ResizeHandle {
edge: "bottomRight"
showDot: false
allowed: root.canBottomMove || root.canRightMove
anchors.horizontalCenter: parent.right
anchors.verticalCenter: parent.bottom
}
}
}
