// layers/circle_to_search/SelectionCanvas.qml

import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import "../../config"
import "../../services"

Item {
    id: canvasRoot
    anchors.fill: parent

    property bool isDrawing: false
    property bool isResizing: false
    property real pressX: 0
    property real pressY: 0
    property real cursorX: 0
    property real cursorY: 0
    property real minX: 0
    property real minY: 0
    property real maxX: 0
    property real maxY: 0

    // Live interactive resize bounds

    property real liveBoxX: 0
    property real liveBoxY: 0
    property real liveBoxW: 0
    property real liveBoxH: 0

    property var strokePoints: []
    property var trailPoints: []
    property real pointerSpeed: 0.0
    property real smoothedSpeed: 0.0
    property real lastMoveMs: 0

    property real entranceOpacity: CircleSearchService.active ? 1.0 : 0.0

    Behavior on entranceOpacity {
        NumberAnimation {
            duration: 420
            easing.type: Easing.OutCubic
        }
    }

    // Fade the glow trail when the pointer slows or stops.

    Timer {
        id: trailDecayTimer
        interval: 16
        repeat: true
        running: canvasRoot.isDrawing
        onTriggered: {
            const now = Date.now();
            const idleMs = now - canvasRoot.lastMoveMs;
            if (idleMs > 20) {
                canvasRoot.pointerSpeed *= 0.80;
                canvasRoot.smoothedSpeed += (canvasRoot.pointerSpeed - canvasRoot.smoothedSpeed) * 0.25;
            }

            const windowMs = 60 + Math.min(200, canvasRoot.smoothedSpeed * 120);
            const pts = canvasRoot.trailPoints;
            let changed = false;
            while (pts.length > 0 && (now - pts[0].t) > windowMs) {
                pts.shift();
                changed = true;
            }
            if (changed || idleMs > 20) {
                tipTrailCanvas.requestPaint();
            }
        }
    }

    property bool hasSelection: false

    function updateHasSelection() {
        const v = CircleSearchService.stage === "results"
        && (isResizing ? (liveBoxW > 0 && liveBoxH > 0) : (CircleSearchService.selectionW > 0 && CircleSearchService.selectionH > 0));
        if (hasSelection !== v) hasSelection = v;
    }

    onIsResizingChanged: updateHasSelection()
    onLiveBoxWChanged: updateHasSelection()
    onLiveBoxHChanged: updateHasSelection()

    readonly property real boxX: isResizing ? liveBoxX : CircleSearchService.selectionX
    readonly property real boxY: isResizing ? liveBoxY : CircleSearchService.selectionY
    readonly property real boxW: isResizing ? liveBoxW : CircleSearchService.selectionW
    readonly property real boxH: isResizing ? liveBoxH : CircleSearchService.selectionH

    function resetStroke() {
        isDrawing = false;
        isResizing = false;
        strokePoints = [];
        trailPoints = [];
        pointerSpeed = 0.0;
        smoothedSpeed = 0.0;
        penCanvas.requestPaint();
        tipTrailCanvas.requestPaint();
    }

    function commitSelectionBox(rx, ry, rw, rh) {
        const clampedW = Math.max(48, Math.min(width, rw));
        const clampedH = Math.max(48, Math.min(height, rh));
        const clampedX = Math.max(0, Math.min(width - clampedW, rx));
        const clampedY = Math.max(0, Math.min(height - clampedH, ry));

        CircleSearchService.submitRegion(clampedX, clampedY, clampedW, clampedH, width, height);
    }

    Connections {
        target: CircleSearchService
        function onActiveChanged() {
            if (CircleSearchService.active) {
                canvasRoot.resetStroke();
            }
            canvasRoot.updateHasSelection();
        }
        function onStageChanged() {
            canvasRoot.updateHasSelection();
        }
        function onSelectionWChanged() {
            canvasRoot.updateHasSelection();
        }
        function onSelectionHChanged() {
            canvasRoot.updateHasSelection();
        }
    }

    // 1. Frozen Screen Frame (full-screen base)

    Image {
        id: frozenScreenImg
        anchors.fill: parent
        source: CircleSearchService.fullScreenshotUrl
        fillMode: Image.PreserveAspectCrop
        smooth: true
        cache: false
    }

    // 2. 50% Dark Dim Scrim with a smooth rounded cutout matching the selection corners

    Canvas {
        id: dimScrimCanvas
        anchors.fill: parent
        opacity: 0.50 * canvasRoot.entranceOpacity

        property bool selActive: canvasRoot.hasSelection
        property real sx: canvasRoot.boxX
        property real sy: canvasRoot.boxY
        property real sw: canvasRoot.boxW
        property real sh: canvasRoot.boxH

        onSelActiveChanged: requestPaint()
        onSxChanged: requestPaint()
        onSyChanged: requestPaint()
        onSwChanged: requestPaint()
        onShChanged: requestPaint()
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()

        onPaint: {
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            ctx.save();
            ctx.fillStyle = "#000000";
            ctx.fillRect(0, 0, width, height);

            if (selActive && sw > 0 && sh > 0) {
                ctx.globalCompositeOperation = "destination-out";
                ctx.beginPath();
                ctx.roundedRect(sx, sy, sw, sh, 20, 20);
                ctx.fill();
            }
            ctx.restore();
        }
    }

    // 3. Direct-from-Edges Gemini-Style Luminous Glow (Stage 1 & Stage 2)

    Item {
        id: edgeGlowLayer
        anchors.fill: parent
        opacity: (CircleSearchService.stage === "results" ? 0.16 : 1.0) * canvasRoot.entranceOpacity

        Behavior on opacity {
            NumberAnimation {
                duration: 450
                easing.type: Easing.OutCubic
            }
        }

        property real breath: 0.88

        SequentialAnimation on breath {
            running: CircleSearchService.active
            loops: Animation.Infinite

            NumberAnimation {
                from: 0.82;
                to: 1.0;
                duration: 2400;
                easing.type: Easing.InOutSine
            }

            NumberAnimation {
                from: 1.0;
                to: 0.82;
                duration: 2400;
                easing.type: Easing.InOutSine
            }
        }

        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: Math.max(210, parent.height * 0.30)
            opacity: edgeGlowLayer.breath
            gradient: Gradient {
                orientation: Gradient.Vertical

                GradientStop {
                    position: 0.00;
                    color: "transparent"
                }

                GradientStop {
                    position: 0.45;
                    color: Qt.rgba(0.30, 0.54, 0.98, 0.14)
                }

                GradientStop {
                    position: 0.78;
                    color: Qt.rgba(0.54, 0.42, 0.96, 0.32)
                }

                GradientStop {
                    position: 1.00;
                    color: Qt.rgba(0.28, 0.56, 1.00, 0.52)
                }
            }
        }

        Rectangle {
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            width: Math.max(90, parent.width * 0.10)
            opacity: edgeGlowLayer.breath
            gradient: Gradient {
                orientation: Gradient.Horizontal

                GradientStop {
                    position: 0.0;
                    color: Qt.rgba(0.32, 0.58, 1.0, 0.26)
                }

                GradientStop {
                    position: 1.0;
                    color: "transparent"
                }
            }
        }

        Rectangle {
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.right: parent.right
            width: Math.max(90, parent.width * 0.10)
            opacity: edgeGlowLayer.breath
            gradient: Gradient {
                orientation: Gradient.Horizontal

                GradientStop {
                    position: 0.0;
                    color: "transparent"
                }

                GradientStop {
                    position: 1.0;
                    color: Qt.rgba(0.52, 0.45, 0.96, 0.26)
                }
            }
        }

        Rectangle {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: Math.max(110, parent.height * 0.15)
            opacity: edgeGlowLayer.breath
            gradient: Gradient {
                orientation: Gradient.Vertical

                GradientStop {
                    position: 0.0;
                    color: Qt.rgba(0.85, 0.40, 0.46, 0.22)
                }

                GradientStop {
                    position: 0.6;
                    color: Qt.rgba(0.30, 0.54, 0.98, 0.08)
                }

                GradientStop {
                    position: 1.0;
                    color: "transparent"
                }
            }
        }
    }

    // 4A. Crisp, Clean Google-Blue Pen Line

    Canvas {
        id: penCanvas
        anchors.fill: parent
        visible: canvasRoot.isDrawing || canvasRoot.strokePoints.length > 0

        onPaint: {
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            const pts = canvasRoot.strokePoints;
            if (!pts || pts.length < 2) return;

            ctx.save();
            ctx.lineCap = "round";
            ctx.lineJoin = "round";
            ctx.beginPath();
            ctx.moveTo(pts[0].x, pts[0].y);
            for (let i = 1; i < pts.length - 1; ++i) {
                const midX = (pts[i].x + pts[i + 1].x) * 0.5;
                const midY = (pts[i].y + pts[i + 1].y) * 0.5;
                ctx.quadraticCurveTo(pts[i].x, pts[i].y, midX, midY);
            }
            const last = pts[pts.length - 1];
            ctx.lineTo(last.x, last.y);

            ctx.strokeStyle = "#4D8DF6";
            ctx.lineWidth = 7.5;
            ctx.stroke();
            ctx.restore();
        }
    }

    // 4B. Tip + Motion-Scaled Glow Trail Source

    Canvas {
        id: tipTrailCanvas
        anchors.fill: parent
        visible: false

        onPaint: {
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            if (!canvasRoot.isDrawing) return;

            const speedBoost = Math.min(1.0, canvasRoot.smoothedSpeed / 1.6);
            const cx = canvasRoot.cursorX;
            const cy = canvasRoot.cursorY;
            const pts = canvasRoot.trailPoints;

            ctx.save();
            ctx.lineCap = "round";
            ctx.lineJoin = "round";

            if (pts && pts.length >= 2) {
                const tail = pts[0];
                const grad = ctx.createLinearGradient(tail.x, tail.y, cx, cy);
                grad.addColorStop(0.0, "rgba(138, 180, 248, 0.0)");
                grad.addColorStop(0.6, "rgba(168, 199, 250, " + (0.35 + 0.35 * speedBoost).toFixed(3) + ")");
                grad.addColorStop(1.0, "rgba(240, 246, 255, 0.95)");
                ctx.beginPath();
                ctx.moveTo(pts[0].x, pts[0].y);
                for (let i = 1; i < pts.length - 1; ++i) {
                    const midX = (pts[i].x + pts[i + 1].x) * 0.5;
                    const midY = (pts[i].y + pts[i + 1].y) * 0.5;
                    ctx.quadraticCurveTo(pts[i].x, pts[i].y, midX, midY);
                }
                ctx.lineTo(cx, cy);
                ctx.strokeStyle = grad;
                ctx.lineWidth = 10 + (12 * speedBoost);
                ctx.stroke();
            }
            const tipRadius = 15 + (11 * speedBoost);
            const tipGrad = ctx.createRadialGradient(cx, cy, 0, cx, cy, tipRadius);
            tipGrad.addColorStop(0.0, "rgba(255, 255, 255, 1.0)");
            tipGrad.addColorStop(0.45, "rgba(180, 210, 255, 0.75)");
            tipGrad.addColorStop(1.0, "rgba(138, 180, 248, 0.0)");
            ctx.fillStyle = tipGrad;
            ctx.beginPath();
            ctx.arc(cx, cy, tipRadius, 0, Math.PI * 2);
            ctx.fill();
            ctx.restore();
        }
    }

    MultiEffect {
        anchors.fill: tipTrailCanvas
        source: tipTrailCanvas
        visible: canvasRoot.isDrawing
        autoPaddingEnabled: false
        blurEnabled: true
        blur: 0.82
        blurMax: 28
    }
    // 5. Stage 3 In-Place Selection Frame: Seamless Outward Radial Rainbow Aura + White Corner Brackets

    Item {
        id: selectionShowcase
        visible: canvasRoot.hasSelection
        x: canvasRoot.boxX
        y: canvasRoot.boxY
        width: canvasRoot.boxW
        height: canvasRoot.boxH
        readonly property real auraBleed: 140
        // Outward-only multi-node radial aura (eliminates linear gradient banding/lines completely)

        Item {
            id: roundedAuraSource
            x: -selectionShowcase.auraBleed
            y: -selectionShowcase.auraBleed
            width: selectionShowcase.width + selectionShowcase.auraBleed * 2
            height: selectionShowcase.height + selectionShowcase.auraBleed * 2
            visible: false
            property real sweepAngle: 0

            NumberAnimation on sweepAngle {
                from: 0
                to: 360
                duration: 20000
                loops: Animation.Infinite
                running: selectionShowcase.visible
            }

            Canvas {
                id: roundedAuraCanvas
                anchors.fill: parent
                property real angle: roundedAuraSource.sweepAngle
                onAngleChanged: requestPaint()
                onWidthChanged: requestPaint()
                onHeightChanged: requestPaint()
                onPaint: {
                    const ctx = getContext("2d");
                    ctx.clearRect(0, 0, width, height);
                    const pad = selectionShowcase.auraBleed;
                    const rw = width - pad * 2;
                    const rh = height - pad * 2;
                    if (rw <= 0 || rh <= 0) return;
                    const cx = width * 0.5;
                    const cy = height * 0.5;
                    const rx = rw * 0.48;
                    const ry = rh * 0.48;
                    const baseRad = (angle * Math.PI) / 180.0;
                    const cloudRadius = Math.max(rw, rh) * 0.72 + 48;
                    const nodes = [
                        {
                            offset: 0.0, color: "rgba(66, 133, 244, 0.92)"
                        },
                        {
                            offset: Math.PI * 0.5, color: "rgba(234, 67, 53, 0.90)"
                        },
                        {
                            offset: Math.PI, color: "rgba(251, 188, 5, 0.90)"
                        },
                        {
                            offset: Math.PI * 1.5, color: "rgba(52, 168, 83, 0.90)"
                        }
                    ];
                    ctx.save();
                    ctx.beginPath();
                    ctx.roundedRect(pad - 26, pad - 26, rw + 52, rh + 52, 36, 36);
                    ctx.clip();
                    ctx.globalCompositeOperation = "lighter";
                    for (let i = 0; i < nodes.length; ++i) {
                        const a = baseRad + nodes[i].offset;
                        const nx = cx + Math.cos(a) * rx;
                        const ny = cy + Math.sin(a) * ry;
                        const g = ctx.createRadialGradient(nx, ny, 0, nx, ny, cloudRadius);
                        g.addColorStop(0.0, nodes[i].color);
                        g.addColorStop(0.55, nodes[i].color.replace("0.92", "0.42").replace("0.90", "0.40"));
                        g.addColorStop(1.0, "rgba(0, 0, 0, 0.0)");
                        ctx.fillStyle = g;
                        ctx.fillRect(0, 0, width, height);
                    }
                    // Keep the glow outside the selection.

                    ctx.globalCompositeOperation = "destination-out";
                    ctx.fillStyle = "#000000";
                    ctx.beginPath();
                    ctx.roundedRect(pad, pad, rw, rh, 18, 18);
                    ctx.fill();
                    ctx.restore();
                }
            }
        }
        // Seamless outward rainbow bloom

        MultiEffect {
            x: -selectionShowcase.auraBleed
            y: -selectionShowcase.auraBleed
            width: selectionShowcase.width + selectionShowcase.auraBleed * 2
            height: selectionShowcase.height + selectionShowcase.auraBleed * 2
            source: roundedAuraSource
            autoPaddingEnabled: false
            blurEnabled: true
            blur: 1.0
            blurMax: 64
            opacity: 0.92
            maskEnabled: true
            maskInverted: true
            maskSource: ShaderEffectSource {
                sourceItem: Rectangle {
                    width: selectionShowcase.width + selectionShowcase.auraBleed * 2
                    height: selectionShowcase.height + selectionShowcase.auraBleed * 2
                    color: "transparent"

                    Rectangle {
                        x: selectionShowcase.auraBleed
                        y: selectionShowcase.auraBleed
                        width: selectionShowcase.width
                        height: selectionShowcase.height
                        radius: Math.round(18 * Properties.displayScale)
                        color: "#FFFFFF"
                    }
                }
            }
        }
        // 4 Crisp White L-Shaped Corner Brackets

        Shape {
            id: bracketShape
            anchors.fill: parent
            anchors.margins: -2
            preferredRendererType: Shape.CurveRenderer
            layer.enabled: selectionShowcase.visible
            layer.samples: 4
            layer.smooth: true
            readonly property real armLen: Math.min(28, Math.min(width, height) * 0.22)
            readonly property real cornerRad: 18

            ShapePath {
                strokeWidth: 4
                strokeColor: "#FFFFFF"
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap

                PathMove {
                    x: 2;
                    y: 2 + bracketShape.armLen
                }

                PathLine {
                    x: 2;
                    y: 2 + bracketShape.cornerRad
                }

                PathArc {
                    x: 2 + bracketShape.cornerRad;
                    y: 2
                    radiusX: bracketShape.cornerRad;
                    radiusY: bracketShape.cornerRad
                }

                PathLine {
                    x: 2 + bracketShape.armLen;
                    y: 2
                }
            }

            ShapePath {
                strokeWidth: 4
                strokeColor: "#FFFFFF"
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap

                PathMove {
                    x: bracketShape.width - 2 - bracketShape.armLen;
                    y: 2
                }

                PathLine {
                    x: bracketShape.width - 2 - bracketShape.cornerRad;
                    y: 2
                }

                PathArc {
                    x: bracketShape.width - 2;
                    y: 2 + bracketShape.cornerRad
                    radiusX: bracketShape.cornerRad;
                    radiusY: bracketShape.cornerRad
                }

                PathLine {
                    x: bracketShape.width - 2;
                    y: 2 + bracketShape.armLen
                }
            }

            ShapePath {
                strokeWidth: 4
                strokeColor: "#FFFFFF"
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap

                PathMove {
                    x: 2;
                    y: bracketShape.height - 2 - bracketShape.armLen
                }

                PathLine {
                    x: 2;
                    y: bracketShape.height - 2 - bracketShape.cornerRad
                }

                PathArc {
                    x: 2 + bracketShape.cornerRad;
                    y: bracketShape.height - 2
                    radiusX: bracketShape.cornerRad;
                    radiusY: bracketShape.cornerRad
                    direction: PathArc.Counterclockwise
                }

                PathLine {
                    x: 2 + bracketShape.armLen;
                    y: bracketShape.height - 2
                }
            }

            ShapePath {
                strokeWidth: 4
                strokeColor: "#FFFFFF"
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap

                PathMove {
                    x: bracketShape.width - 2 - bracketShape.armLen;
                    y: bracketShape.height - 2
                }

                PathLine {
                    x: bracketShape.width - 2 - bracketShape.cornerRad;
                    y: bracketShape.height - 2
                }

                PathArc {
                    x: bracketShape.width - 2;
                    y: bracketShape.height - 2 - bracketShape.cornerRad
                    radiusX: bracketShape.cornerRad;
                    radiusY: bracketShape.cornerRad
                    direction: PathArc.Counterclockwise
                }

                PathLine {
                    x: bracketShape.width - 2;
                    y: bracketShape.height - 2 - bracketShape.armLen
                }
            }
        }
    }
    // 6. Full-Screen Tap (300x300) & Motion-Assisted Freehand Pen Gesture Handler

    MouseArea {
        id: gestureArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.CrossCursor
        onPressed: (m) => {
            const now = Date.now();
            canvasRoot.pressX = m.x;
            canvasRoot.pressY = m.y;
            canvasRoot.cursorX = m.x;
            canvasRoot.cursorY = m.y;
            canvasRoot.minX = m.x;
            canvasRoot.minY = m.y;
            canvasRoot.maxX = m.x;
            canvasRoot.maxY = m.y;
            canvasRoot.isDrawing = false;
            canvasRoot.pointerSpeed = 0.0;
            canvasRoot.smoothedSpeed = 0.0;
            canvasRoot.lastMoveMs = now;
            canvasRoot.strokePoints = [ {
                x: m.x, y: m.y
            }];
            canvasRoot.trailPoints = [ {
                x: m.x, y: m.y, t: now
            }];
        }
        onPositionChanged: (m) => {
            if (!pressed) return;
            const now = Date.now();
            const dt = Math.max(1, now - canvasRoot.lastMoveMs);
            const moveDx = m.x - canvasRoot.cursorX;
            const moveDy = m.y - canvasRoot.cursorY;
            const dist = Math.sqrt(moveDx * moveDx + moveDy * moveDy);
            const instSpeed = dist / dt;
            canvasRoot.pointerSpeed = instSpeed;
            canvasRoot.smoothedSpeed += (instSpeed - canvasRoot.smoothedSpeed) * 0.35;
            canvasRoot.lastMoveMs = now;
            canvasRoot.cursorX = m.x;
            canvasRoot.cursorY = m.y;
            const dx = m.x - canvasRoot.pressX;
            const dy = m.y - canvasRoot.pressY;
            if (!canvasRoot.isDrawing && (dx * dx + dy * dy) >= 196) {
                canvasRoot.isDrawing = true;
                CircleSearchService.stage = "drawing";
            }
            if (canvasRoot.isDrawing) {
                canvasRoot.minX = Math.min(canvasRoot.minX, m.x);
                canvasRoot.minY = Math.min(canvasRoot.minY, m.y);
                canvasRoot.maxX = Math.max(canvasRoot.maxX, m.x);
                canvasRoot.maxY = Math.max(canvasRoot.maxY, m.y);
                const pts = canvasRoot.strokePoints;
                const last = pts[pts.length - 1];
                const stepDx = m.x - last.x;
                const stepDy = m.y - last.y;
                if ((stepDx * stepDx + stepDy * stepDy) >= 5) {
                    pts.push( {
                        x: m.x, y: m.y
                    });
                    canvasRoot.trailPoints.push( {
                        x: m.x, y: m.y, t: now
                    });
                    penCanvas.requestPaint();
                    tipTrailCanvas.requestPaint();
                }
            }
        }
        onReleased: (m) => {
            const ctrlHeld = !!(m.modifiers & Qt.ControlModifier);
            const wasDrawing = canvasRoot.isDrawing;
            canvasRoot.isDrawing = false;
            if (!wasDrawing) {
                const rx = m.x - 150, ry = m.y - 150, rw = 300, rh = 300;
                canvasRoot.resetStroke();
                if (ctrlHeld) {
                    CircleSearchService.copyRegionToClipboard(rx, ry, rw, rh, width, height);
                } else {
                    canvasRoot.commitSelectionBox(rx, ry, rw, rh);
                }
            } else {
                const pad = 12;
                const rx = canvasRoot.minX - pad;
                const ry = canvasRoot.minY - pad;
                const rw = (canvasRoot.maxX - canvasRoot.minX) + pad * 2;
                const rh = (canvasRoot.maxY - canvasRoot.minY) + pad * 2;
                canvasRoot.resetStroke();
                if (ctrlHeld) {
                    CircleSearchService.copyRegionToClipboard(rx, ry, rw, rh, width, height);
                } else {
                    canvasRoot.commitSelectionBox(rx, ry, rw, rh);
                }
            }
        }
    }
    // 7. Interactive 4-Corner Resize Handles

    Repeater {
        model: [
            {
                corner: "tl", isLeft: true, isTop: true, cursor: Qt.SizeFDiagCursor
            },
            {
                corner: "tr", isLeft: false, isTop: true, cursor: Qt.SizeBDiagCursor
            },
            {
                corner: "bl", isLeft: true, isTop: false, cursor: Qt.SizeBDiagCursor
            },
            {
                corner: "br", isLeft: false, isTop: false, cursor: Qt.SizeFDiagCursor
            }
        ]

        Item {
            required property var modelData
            visible: CircleSearchService.stage === "results"
            x: (modelData.isLeft ? canvasRoot.boxX : (canvasRoot.boxX + canvasRoot.boxW)) - 22
            y: (modelData.isTop ? canvasRoot.boxY : (canvasRoot.boxY + canvasRoot.boxH)) - 22
            width: Math.round(44 * Properties.displayScale)
            height: Math.round(44 * Properties.displayScale)

            MouseArea {
                anchors.fill: parent
                enabled: CircleSearchService.stage === "results"
                cursorShape: modelData.cursor
                property real anchorLeft: 0
                property real anchorTop: 0
                property real anchorRight: 0
                property real anchorBottom: 0
                onPressed: (m) => {
                    m.accepted = true;
                    canvasRoot.isResizing = true;
                    anchorLeft = CircleSearchService.selectionX;
                    anchorTop = CircleSearchService.selectionY;
                    anchorRight = anchorLeft + CircleSearchService.selectionW;
                    anchorBottom = anchorTop + CircleSearchService.selectionH;
                    canvasRoot.liveBoxX = anchorLeft;
                    canvasRoot.liveBoxY = anchorTop;
                    canvasRoot.liveBoxW = CircleSearchService.selectionW;
                    canvasRoot.liveBoxH = CircleSearchService.selectionH;
                }
                onPositionChanged: (m) => {
                    if (!pressed) return;
                    const pt = mapToItem(canvasRoot, m.x, m.y);
                    const minSize = 56;
                    let nx1 = anchorLeft;
                    let ny1 = anchorTop;
                    let nx2 = anchorRight;
                    let ny2 = anchorBottom;
                    if (modelData.isLeft) {
                        nx1 = Math.max(0, Math.min(anchorRight - minSize, pt.x));
                    } else {
                        nx2 = Math.min(canvasRoot.width, Math.max(anchorLeft + minSize, pt.x));
                    }
                    if (modelData.isTop) {
                        ny1 = Math.max(0, Math.min(anchorBottom - minSize, pt.y));
                    } else {
                        ny2 = Math.min(canvasRoot.height, Math.max(anchorTop + minSize, pt.y));
                    }
                    canvasRoot.liveBoxX = nx1;
                    canvasRoot.liveBoxY = ny1;
                    canvasRoot.liveBoxW = nx2 - nx1;
                    canvasRoot.liveBoxH = ny2 - ny1;
                }
                onReleased: {
                    if (!canvasRoot.isResizing) return;
                    const fx = canvasRoot.liveBoxX;
                    const fy = canvasRoot.liveBoxY;
                    const fw = canvasRoot.liveBoxW;
                    const fh = canvasRoot.liveBoxH;
                    canvasRoot.isResizing = false;
                    canvasRoot.commitSelectionBox(fx, fy, fw, fh);
                }
                onCanceled: {
                    canvasRoot.isResizing = false;
                }
            }
        }
    }
}
