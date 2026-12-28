// layers/command_center/QuickTileEditOverlay.qml

import QtQuick
import Quickshell
import "./components"
import "../.."
import "../../config"
import "../../M3"
Item {
    id: editOverlay

    required property var registry
    required property var pageRows
    required property real rowHeight
    required property real tileGap
    required property int totalColumns

    property bool active: false
    property string selectedTileId: ""
    property string draggedTileId: ""
    property int hoverTargetIndex: -1
    property int pendingEdgeDir: 0
    property bool outsideDropZone: false

    property real ghostX: 0
    property real ghostY: 0
    property real ghostW: 0
    property real ghostH: 0
    property real liveResizeWidth: -1
    property real displayResizeWidth: liveResizeWidth

    Behavior on displayResizeWidth {
        enabled: editOverlay.liveResizeWidth > 0

        NumberAnimation {
            duration: Animations.snappySpatialDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.snappySpatialCurve
        }
    }

    signal dropCommitted(int fromIndex, int toIndex)
    signal resizeCommitted(string tileId, bool makeWide)
    signal pageStepRequested(int delta)
    signal removeRequested(string tileId)

    visible: active

    Timer {
        id: edgePageTimer
        interval: 460
        repeat: true
        running: editOverlay.draggedTileId !== "" && editOverlay.pendingEdgeDir !== 0 && !editOverlay.outsideDropZone
        onTriggered: editOverlay.pageStepRequested(editOverlay.pendingEdgeDir)
    }

    function hitTest(vpX, vpY) {
        const rowStride = rowHeight + tileGap;
        const rowIdx = Math.floor(vpY / rowStride);
        if (rowIdx < 0 || rowIdx >= pageRows.length) return null;
        const rowTop = rowIdx * rowStride;
        if (vpY > rowTop + rowHeight) return null;

        const rowItems = pageRows[rowIdx];
        const unitW = (width - (tileGap * (totalColumns - 1))) / totalColumns;
        let accumX = 0;
        for (let i = 0; i < rowItems.length; ++i) {
            const itemW = (unitW * rowItems[i].span) + (tileGap * (rowItems[i].span - 1));
            if (vpX >= accumX && vpX <= accumX + itemW) {
                return {
                    id: rowItems[i].id,
                    x: accumX,
                    y: rowTop,
                    w: itemW,
                    h: rowHeight,
                    globalIndex: rowItems[i].globalIndex
                };
            }
            accumX += itemW + tileGap;
        }
        return null;
    }

    function computeDropIndex(vpX, vpY) {
        if (pageRows.length === 0) return 0;
        const rowStride = rowHeight + tileGap;
        const rowIdx = Math.max(0, Math.min(pageRows.length - 1, Math.floor(vpY / rowStride)));
        const rowItems = pageRows[rowIdx];
        if (!rowItems || rowItems.length === 0) return 0;

        const unitW = (width - (tileGap * (totalColumns - 1))) / totalColumns;
        let accumX = 0;
        for (let i = 0; i < rowItems.length; ++i) {
            const itemW = (unitW * rowItems[i].span) + (tileGap * (rowItems[i].span - 1));
            if (vpX <= accumX + itemW * 0.55) {
                return rowItems[i].globalIndex;
            }
            accumX += itemW + tileGap;
        }
        return rowItems[rowItems.length - 1].globalIndex;
    }

    readonly property var selectedBox: {
        if (!active || selectedTileId === "" || draggedTileId !== "") return null;
        const unitW = (width - (tileGap * (totalColumns - 1))) / totalColumns;
        const rowStride = rowHeight + tileGap;
        for (let r = 0; r < pageRows.length; ++r) {
            let accumX = 0;
            const rowItems = pageRows[r];
            for (let c = 0; c < rowItems.length; ++c) {
                const itemW = (unitW * rowItems[c].span) + (tileGap * (rowItems[c].span - 1));
                if (rowItems[c].id === selectedTileId) {
                    return {
                        id: selectedTileId,
                        x: accumX,
                        y: r * rowStride,
                        w: liveResizeWidth > 0 ? displayResizeWidth : itemW,
                        h: rowHeight,
                        isWide: rowItems[c].span > 1
                    };
                }
                accumX += itemW + tileGap;
            }
        }
        return null;
    }

    MouseArea {
        id: dragArea
        anchors.fill: parent
        cursorShape: draggedTileId !== "" ? Qt.ClosedHandCursor : Qt.OpenHandCursor

        property real startSceneX: 0
        property real startSceneY: 0
        property real grabOffsetX: 0
        property real grabOffsetY: 0
        property var pressedHit: null

        onPressed: (m) => {
            const scenePt = mapToItem(null, m.x, m.y);
            startSceneX = scenePt.x;
            startSceneY = scenePt.y;
            const hit = editOverlay.hitTest(m.x, m.y);
            pressedHit = hit;
            if (hit) {
                editOverlay.selectedTileId = hit.id;
                grabOffsetX = m.x - hit.x;
                grabOffsetY = m.y - hit.y;
            }
        }

        onPositionChanged: (m) => {
            if (!pressed || !pressedHit) return;
            const scenePt = mapToItem(null, m.x, m.y);
            const dx = scenePt.x - startSceneX;
            const dy = scenePt.y - startSceneY;

            if (editOverlay.draggedTileId === "" && (Math.abs(dx) > 6 || Math.abs(dy) > 6)) {
                editOverlay.ghostW = pressedHit.w;
                editOverlay.ghostH = pressedHit.h;
                editOverlay.draggedTileId = pressedHit.id;
            }
            if (editOverlay.draggedTileId !== "") {
                editOverlay.ghostX = m.x - grabOffsetX;
                editOverlay.ghostY = m.y - grabOffsetY;
                const cx = editOverlay.ghostX + (editOverlay.ghostW * 0.5);
                const cy = editOverlay.ghostY + (editOverlay.ghostH * 0.5);
                const edgeZone = Math.round(52 * Properties.displayScale);
                const maxEdgeReach = Math.round(220 * Properties.displayScale);
                const isVerticallyOut = (cy < -28 || cy > editOverlay.height + 28);
                const isFarHorizontallyOut = (cx < -maxEdgeReach || cx > editOverlay.width + maxEdgeReach);
                const isOut = isVerticallyOut || isFarHorizontallyOut;
                editOverlay.outsideDropZone = isOut;

                if (isOut) {
                    editOverlay.hoverTargetIndex = -1;
                    editOverlay.pendingEdgeDir = 0;
                } else {
                    const clampedCx = Math.max(4, Math.min(editOverlay.width - 4, cx));
                    editOverlay.hoverTargetIndex = editOverlay.computeDropIndex(clampedCx, cy);
                    if (m.x <= edgeZone || cx <= edgeZone) editOverlay.pendingEdgeDir = -1;
                    else if (m.x >= editOverlay.width - edgeZone || cx >= editOverlay.width - edgeZone) editOverlay.pendingEdgeDir = 1;
                    else editOverlay.pendingEdgeDir = 0;
                }
            }
        }

        onReleased: {
            if (editOverlay.draggedTileId !== "" && pressedHit) {
                if (editOverlay.outsideDropZone) {
                    editOverlay.removeRequested(pressedHit.id);
                } else if (editOverlay.hoverTargetIndex >= 0) {
                    editOverlay.dropCommitted(pressedHit.globalIndex, editOverlay.hoverTargetIndex);
                }
            }
            editOverlay.draggedTileId = "";
            editOverlay.hoverTargetIndex = -1;
            editOverlay.pendingEdgeDir = 0;
            editOverlay.outsideDropZone = false;
            pressedHit = null;
        }

        onCanceled: {
            editOverlay.draggedTileId = "";
            editOverlay.hoverTargetIndex = -1;
            editOverlay.pendingEdgeDir = 0;
            editOverlay.outsideDropZone = false;
            pressedHit = null;
        }
    }

    Rectangle {
        id: selectionRing
        visible: editOverlay.selectedBox !== null
        x: editOverlay.selectedBox ? editOverlay.selectedBox.x : 0
        y: editOverlay.selectedBox ? editOverlay.selectedBox.y : 0
        width: editOverlay.selectedBox ? editOverlay.selectedBox.w : 0
        height: editOverlay.selectedBox ? editOverlay.selectedBox.h : 0
        radius: (editOverlay.selectedBox && editOverlay.selectedBox.isWide)
        ? Properties.sys.shape.largeIncreased
        : (Math.min(width, height) / 2)
        color: "transparent"
        border.width: Math.round(2.5 * Properties.displayScale)
        border.color: Colors.primary

        Rectangle {
            id: sideResizePill
            visible: editOverlay.selectedBox !== null && editOverlay.registry.canResize(editOverlay.selectedTileId)
            width: Properties.sys.grid.md
            height: Properties.sys.grid.unit24 + Properties.sys.grid.xs
            radius: width / 2
            color: Colors.primary
            anchors.verticalCenter: parent.verticalCenter
            x: parent.width - (width / 2)
            z: 10

            MouseArea {
                anchors.fill: parent
                anchors.margins: -6
                cursorShape: Qt.SizeHorCursor
                property real startSceneX: 0
                property real startW: 0

                onPressed: (m) => {
                    startSceneX = mapToItem(null, m.x, m.y).x;
                    startW = selectionRing.width;
                    editOverlay.liveResizeWidth = startW;
                }
                onPositionChanged: (m) => {
                    if (!pressed) return;
                    const curX = mapToItem(null, m.x, m.y).x;
                    const unitW = (editOverlay.width - (editOverlay.tileGap * (editOverlay.totalColumns - 1))) / editOverlay.totalColumns;
                    const minW = unitW;
                    const maxW = (unitW * 2) + editOverlay.tileGap;
                    editOverlay.liveResizeWidth = Math.max(minW, Math.min(maxW, startW + (curX - startSceneX)));
                }
                onReleased: {
                    const unitW = (editOverlay.width - (editOverlay.tileGap * (editOverlay.totalColumns - 1))) / editOverlay.totalColumns;
                    const midW = unitW * 1.45;
                    const wantWide = editOverlay.liveResizeWidth >= midW;
                    editOverlay.liveResizeWidth = -1;
                    editOverlay.resizeCommitted(editOverlay.selectedTileId, wantWide);
                }
                onCanceled: editOverlay.liveResizeWidth = -1
            }
        }
    }

    Item {
        id: floatingGhost
        readonly property bool isShowing: editOverlay.draggedTileId !== ""
        readonly property var meta: isShowing ? editOverlay.registry.tileMeta(editOverlay.draggedTileId, function() {}
        ) : null
        readonly property bool isWideGhost: isShowing && editOverlay.registry.usesQuickTileComponent(editOverlay.draggedTileId)

        visible: isShowing
        x: editOverlay.ghostX
        y: editOverlay.ghostY
        width: editOverlay.ghostW
        height: editOverlay.ghostH
        z: 100
        scale: isShowing ? 1.06 : 1.0
        opacity: editOverlay.outsideDropZone ? 0.78 : 1.0

        Behavior on scale {
            NumberAnimation {
                duration: Animations.expressiveFastSpatialDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveFastSpatialCurve
            }
        }

        Loader {
            anchors.fill: parent
            active: floatingGhost.isShowing
            sourceComponent: floatingGhost.isWideGhost ? ghostWideComp : ghostIconComp

            Component {
                id: ghostWideComp

                QuickTileComponent {
                    title: floatingGhost.meta ? floatingGhost.meta.title : ""
                    subtitle: floatingGhost.meta ? floatingGhost.meta.subtitle : ""
                    iconSource: floatingGhost.meta ? Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + (floatingGhost.meta.icon)) : ""
                    checked: floatingGhost.meta ? floatingGhost.meta.checked : false
                    filledWhenActive: floatingGhost.meta ? floatingGhost.meta.solid : false
                }
            }

            Component {
                id: ghostIconComp

                QuickIconTileComponent {
                    iconSource: floatingGhost.meta ? Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + (floatingGhost.meta.icon)) : ""
                    checked: floatingGhost.meta ? floatingGhost.meta.checked : false
                }
            }
        }

        Rectangle {
            anchors.fill: parent
            radius: floatingGhost.isWideGhost ? Properties.sys.shape.largeIncreased : (Math.min(width, height) / 2)
            color: editOverlay.outsideDropZone ? Qt.alpha(Colors.error, 0.18) : "transparent"
            border.width: Math.round(2.5 * Properties.displayScale)
            border.color: editOverlay.outsideDropZone ? Colors.error : Colors.primary
        }
    }
}
