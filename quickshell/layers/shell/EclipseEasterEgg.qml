// layers/shell/EclipseEasterEgg.qml

import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import "../.."
import "../../config"
import "../../M3"
PanelWindow {
    id: eggWin
    visible: EclipseManifest.easterEggOpen
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "quickshell:eclipse-easter-egg"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    color: "transparent"

    property string mode: "riddle"

    readonly property var secretSequence: [0, 5, 11]
    property int riddleStep: 0
    property var tracedNodes: []

    property bool drawingWire: false
    property real wireCursorX: 0
    property real wireCursorY: 0


    property bool corePressed: false
    property real fovCharge: 0.0

    property real flashbangOpacity: 0.0
    property real warpJitterX: 0.0
    property real warpJitterY: 0.0
    property real badgeScale: 0.0
    property real emblemBounce: 1.0
    property real pulseRingScale: 1.0
    property real pulseRingOpacity: 0.0
    property real errorShake: 0.0

    // Mini-game

    property int score: 0
    property int bestScore: 0
    property bool gameOver: false
    property real shipX: 0
    property real shipY: 0
    property real shipVx: 0
    property real shipVy: 0
    property real shipAngle: 0
    property real targetX: 0
    property real targetY: 0
    property bool thrusterActive: false
    property real flareX: 0
    property real flareY: 0

    readonly property real cx: stage.width * 0.5
    readonly property real cy: stage.height * 0.5
    readonly property real coreRadius: 84
    readonly property real clockRadius: Math.max(190, Math.min(stage.width, stage.height) * 0.27)

    // star field

    readonly property var spaceStars: [
        {
            rx: 0.05, ry: 0.10, sz: 4, vx: 0.004, vy: -0.002
        },
        {
            rx: 0.12, ry: 0.22, sz: 3, vx: 0.003, vy: 0.001
        },
        {
            rx: 0.08, ry: 0.38, sz: 4, vx: 0.005, vy: -0.001
        },
        {
            rx: 0.15, ry: 0.54, sz: 5, vx: 0.004, vy: -0.002
        },
        {
            rx: 0.07, ry: 0.72, sz: 3, vx: -0.004, vy: 0.002
        },
        {
            rx: 0.18, ry: 0.88, sz: 4, vx: 0.005, vy: -0.001
        },
        {
            rx: 0.24, ry: 0.14, sz: 3, vx: 0.003, vy: 0.001
        },
        {
            rx: 0.28, ry: 0.31, sz: 4, vx: -0.005, vy: -0.002
        },
        {
            rx: 0.22, ry: 0.65, sz: 5, vx: -0.003, vy: -0.001
        },
        {
            rx: 0.31, ry: 0.81, sz: 3, vx: 0.006, vy: -0.002
        },
        {
            rx: 0.36, ry: 0.09, sz: 4, vx: -0.004, vy: 0.002
        },
        {
            rx: 0.41, ry: 0.24, sz: 3, vx: -0.005, vy: -0.001
        },
        {
            rx: 0.38, ry: 0.44, sz: 4, vx: -0.004, vy: -0.002
        },
        {
            rx: 0.43, ry: 0.69, sz: 3, vx: 0.004, vy: -0.002
        },
        {
            rx: 0.39, ry: 0.92, sz: 5, vx: 0.003, vy: 0.001
        },
        {
            rx: 0.49, ry: 0.13, sz: 4, vx: 0.005, vy: -0.001
        },
        {
            rx: 0.52, ry: 0.33, sz: 3, vx: 0.004, vy: -0.002
        },
        {
            rx: 0.48, ry: 0.68, sz: 4, vx: -0.004, vy: 0.002
        },
        {
            rx: 0.54, ry: 0.87, sz: 3, vx: 0.005, vy: -0.001
        },
        {
            rx: 0.59, ry: 0.17, sz: 5, vx: 0.003, vy: 0.001
        },
        {
            rx: 0.62, ry: 0.41, sz: 3, vx: -0.005, vy: -0.002
        },
        {
            rx: 0.58, ry: 0.76, sz: 4, vx: -0.003, vy: -0.001
        },
        {
            rx: 0.65, ry: 0.91, sz: 3, vx: 0.006, vy: -0.002
        },
        {
            rx: 0.69, ry: 0.11, sz: 4, vx: -0.004, vy: 0.002
        },
        {
            rx: 0.73, ry: 0.29, sz: 5, vx: -0.005, vy: -0.001
        },
        {
            rx: 0.71, ry: 0.58, sz: 3, vx: -0.004, vy: -0.002
        },
        {
            rx: 0.76, ry: 0.82, sz: 4, vx: 0.004, vy: -0.002
        },
        {
            rx: 0.81, ry: 0.19, sz: 3, vx: 0.003, vy: 0.001
        },
        {
            rx: 0.85, ry: 0.37, sz: 4, vx: 0.005, vy: -0.001
        },
        {
            rx: 0.82, ry: 0.64, sz: 5, vx: 0.004, vy: -0.002
        },
        {
            rx: 0.88, ry: 0.86, sz: 3, vx: -0.004, vy: 0.002
        },
        {
            rx: 0.92, ry: 0.14, sz: 4, vx: 0.005, vy: -0.001
        },
        {
            rx: 0.95, ry: 0.48, sz: 3, vx: 0.003, vy: 0.001
        },
        {
            rx: 0.91, ry: 0.73, sz: 4, vx: -0.005, vy: -0.002
        },
        {
            rx: 0.16, ry: 0.46, sz: 3, vx: -0.003, vy: -0.001
        },
        {
            rx: 0.27, ry: 0.52, sz: 4, vx: 0.006, vy: -0.002
        },
        {
            rx: 0.34, ry: 0.61, sz: 3, vx: -0.004, vy: 0.002
        },
        {
            rx: 0.64, ry: 0.51, sz: 4, vx: -0.005, vy: -0.001
        },
        {
            rx: 0.78, ry: 0.45, sz: 3, vx: -0.004, vy: -0.002
        },
        {
            rx: 0.46, ry: 0.81, sz: 4, vx: 0.004, vy: -0.002
        },
        {
            rx: 0.55, ry: 0.22, sz: 3, vx: 0.003, vy: 0.001
        },
        {
            rx: 0.94, ry: 0.92, sz: 4, vx: 0.005, vy: -0.001
        }
    ]

    ListModel {
        id: asteroidsModel
    }

    ListModel {
        id: trailModel
    }

    function nodeX(index) {
        const rad = ((index * 30 - 90) * Math.PI) / 180.0;
        return cx + Math.cos(rad) * clockRadius;
    }

    function nodeY(index) {
        const rad = ((index * 30 - 90) * Math.PI) / 180.0;
        return cy + Math.sin(rad) * clockRadius;
    }

    function wrapNorm(v) {
        const m = v % 1.0;
        return m < 0 ? m + 1.0 : m;
    }

    function nearestStarAt(px, py, hitRadius) {
        for (let i = 0; i < 12; i++) {
            if (Math.hypot(px - nodeX(i), py - nodeY(i)) <= hitRadius) {
                return i;
            }
        }
        return -1;
    }

    function failRiddle() {
        if (riddleStep > 0 || drawingWire) {
            shakeAnim.restart();
        }
        riddleStep = 0;
        tracedNodes = [];
        drawingWire = false;
    }

    function advanceNode(index) {
        if (riddleStep < secretSequence.length && secretSequence[riddleStep] === index) {
            const nextList = tracedNodes.slice();
            nextList.push(index);
            tracedNodes = nextList;
            riddleStep += 1;
            tapBounceAnim.restart();
            pulseRingScale = 0.8;
            stepPulseAnim.restart();

            if (riddleStep >= secretSequence.length) {
                drawingWire = false;
            }
            return true;
        }
        return false;
    }

    function beginWireFromPoint(px, py) {
        if (mode !== "riddle" || riddleStep >= secretSequence.length) return;
        const hit = nearestStarAt(px, py, 34);
        if (hit === -1) return;

        wireCursorX = px;
        wireCursorY = py;

        if (riddleStep > 0 && hit === tracedNodes[tracedNodes.length - 1]) {
            drawingWire = true;
        } else if (advanceNode(hit)) {
            drawingWire = true;
        } else {
            failRiddle();
        }
    }

    function updateWirePoint(px, py) {
        if (!drawingWire || mode !== "riddle") return;
        wireCursorX = px;
        wireCursorY = py;

        const hit = nearestStarAt(px, py, 28);
        if (hit !== -1 && tracedNodes.indexOf(hit) === -1) {
            if (!advanceNode(hit)) {
                failRiddle();
            }
        }
    }

    function endWireDrag() {
        drawingWire = false;
    }

    function triggerFlashbang() {
        flashbangAnim.restart();
    }

    function unlockTotality() {
        drawingWire = false;
        corePressed = false;
        fovCharge = 0.0;
        warpJitterX = 0.0;
        warpJitterY = 0.0;
        mode = "totality";
        badgePopAnim.restart();
        totalityAnim.restart();
        triggerFlashbang();
    }

    function startMiniGame(withFlashbang) {
        corePressed = false;
        fovCharge = 0.0;
        warpJitterX = 0.0;
        warpJitterY = 0.0;
        mode = "minigame";
        score = 0;
        gameOver = false;
        shipX = cx;
        shipY = cy - clockRadius * 0.85;
        shipVx = 3.6;
        shipVy = 0.0;
        targetX = shipX;
        targetY = shipY;
        trailModel.clear();
        asteroidsModel.clear();
        spawnFlare();

        if (withFlashbang) {
            triggerFlashbang();
        }

        for (let i = 0; i < 4; i++) {
            const angle = (i * Math.PI * 0.5) + 0.4;
            const dist = clockRadius * (0.65 + (i % 2) * 0.45);
            asteroidsModel.append( {
                orbitR: dist,
                angle: angle,
                speed: (i % 2 === 0 ? 1 : -1) * (0.012 + i * 0.002),
                radius: 13 + (i % 3) * 4
            });
        }
    }

    function spawnFlare() {
        const angle = Math.random() * Math.PI * 2;
        const dist = coreRadius + 55 + Math.random() * (clockRadius * 0.75);
        flareX = cx + Math.cos(angle) * dist;
        flareY = cy + Math.sin(angle) * dist;
    }

    function resetAll() {
        badgePopAnim.stop();
        tapBounceAnim.stop();
        totalityAnim.stop();
        stepPulseAnim.stop();
        shakeAnim.stop();
        fovChargeAnim.stop();
        flashbangAnim.stop();

        mode = "riddle";
        riddleStep = 0;
        tracedNodes = [];
        drawingWire = false;
        corePressed = false;
        fovCharge = 0.0;
        flashbangOpacity = 0.0;
        warpJitterX = 0.0;
        warpJitterY = 0.0;
        badgeScale = 0.0;
        emblemBounce = 1.0;
        pulseRingOpacity = 0.0;
        errorShake = 0.0;
        gameOver = false;
        asteroidsModel.clear();
        trailModel.clear();
    }

    onVisibleChanged: {
        resetAll();
        if (visible) {
            escSink.forceActiveFocus();
        }
    }

    FontLoader {
        id: googleSansFlex
        source: "../../fonts/GoogleSansFlex.ttf"
    }

    Timer {
        interval: 24
        running: eggWin.corePressed && eggWin.fovCharge > 0.45
        repeat: true
        onTriggered: {
            const intensity = (eggWin.fovCharge - 0.45) * 14.0;
            eggWin.warpJitterX = (Math.random() - 0.5) * intensity;
            eggWin.warpJitterY = (Math.random() - 0.5) * intensity;
        }
        onRunningChanged: {
            if (!running) {
                eggWin.warpJitterX = 0.0;
                eggWin.warpJitterY = 0.0;
            }
        }
    }

    NumberAnimation {
        id: fovChargeAnim
        target: eggWin
        property: "fovCharge"
        to: eggWin.corePressed ? 1.0 : 0.0
        duration: eggWin.corePressed ? 3000 : 320
        easing.type: eggWin.corePressed ? Easing.InExpo : Easing.OutCubic
        onFinished: {
            if (eggWin.corePressed && eggWin.fovCharge >= 0.99) {
                if (eggWin.mode === "riddle" && eggWin.riddleStep === 3) {
                    eggWin.unlockTotality();
                } else if (eggWin.mode === "totality") {
                    eggWin.startMiniGame(true);
                }
            }
        }
    }

    SequentialAnimation {
        id: flashbangAnim

        NumberAnimation {
            target: eggWin
            property: "flashbangOpacity"
            from: 0.0
            to: 1.0
            duration: 90
            easing.type: Easing.OutQuad
        }

        PauseAnimation {
            duration: 140
        }

        NumberAnimation {
            target: eggWin
            property: "flashbangOpacity"
            to: 0.0
            duration: 950
            easing.type: Easing.OutCubic
        }
    }
    // 60 FPS Mini-Game Physics Loop

    Timer {
        interval: 16
        running: eggWin.visible && eggWin.mode === "minigame" && !eggWin.gameOver
        repeat: true
        onTriggered: {
            const dxCore = eggWin.cx - eggWin.shipX;
            const dyCore = eggWin.cy - eggWin.shipY;
            const distCore = Math.max(40, Math.hypot(dxCore, dyCore));
            const gravity = 280.0 / (distCore * distCore);
            eggWin.shipVx += (dxCore / distCore) * gravity;
            eggWin.shipVy += (dyCore / distCore) * gravity;
            if (eggWin.thrusterActive) {
                const dxT = eggWin.targetX - eggWin.shipX;
                const dyT = eggWin.targetY - eggWin.shipY;
                const distT = Math.max(1, Math.hypot(dxT, dyT));
                eggWin.shipVx += (dxT / distT) * 0.24;
                eggWin.shipVy += (dyT / distT) * 0.24;
            }
            eggWin.shipVx *= 0.992;
            eggWin.shipVy *= 0.992;
            eggWin.shipX += eggWin.shipVx;
            eggWin.shipY += eggWin.shipVy;
            eggWin.shipAngle = (Math.atan2(eggWin.shipVy, eggWin.shipVx) * 180.0) / Math.PI;
            if (eggWin.shipX < 0) eggWin.shipX = stage.width;
            if (eggWin.shipX > stage.width) eggWin.shipX = 0;
            if (eggWin.shipY < 0) eggWin.shipY = stage.height;
            if (eggWin.shipY > stage.height) eggWin.shipY = 0;
            trailModel.append( {
                tx: eggWin.shipX, ty: eggWin.shipY
            });
            if (trailModel.count > 16) trailModel.remove(0);
            if (Math.hypot(eggWin.shipX - eggWin.flareX, eggWin.shipY - eggWin.flareY) < 28) {
                eggWin.score += 1;
                if (eggWin.score > eggWin.bestScore) eggWin.bestScore = eggWin.score;
                tapBounceAnim.restart();
                eggWin.spawnFlare();
                if (eggWin.score % 3 === 0 && asteroidsModel.count < 9) {
                    asteroidsModel.append( {
                        orbitR: eggWin.coreRadius + 65 + Math.random() * (eggWin.clockRadius * 0.7),
                        angle: Math.random() * Math.PI * 2,
                        speed: (Math.random() > 0.5 ? 1 : -1) * (0.014 + Math.random() * 0.01),
                        radius: 14
                    });
                }
            }
            if (distCore < eggWin.coreRadius * 0.78) {
                eggWin.gameOver = true;
            }
            for (let i = 0; i < asteroidsModel.count; i++) {
                const ast = asteroidsModel.get(i);
                const nextA = ast.angle + ast.speed;
                asteroidsModel.setProperty(i, "angle", nextA);
                const ax = eggWin.cx + Math.cos(nextA) * ast.orbitR;
                const ay = eggWin.cy + Math.sin(nextA) * ast.orbitR;
                if (Math.hypot(eggWin.shipX - ax, eggWin.shipY - ay) < ast.radius + 9) {
                    eggWin.gameOver = true;
                }
            }
        }
    }

    Item {
        id: stage
        anchors.fill: parent

        FocusScope {
            id: escSink
            anchors.fill: parent
            focus: true
            Keys.onEscapePressed: EclipseManifest.closeEasterEgg()
        }

        Rectangle {
            anchors.fill: parent
            color: "#050508"
        }

        Item {
            id: fovCamera
            anchors.fill: parent
            transformOrigin: Item.Center
            scale: 1.0 - (eggWin.fovCharge * 0.24)

            Item {
                id: starLayer
                anchors.fill: parent
                opacity: eggWin.mode === "riddle" ? (0.35 + eggWin.riddleStep * 0.2 + eggWin.fovCharge * 0.3) : 0.95
                property real driftTime: 0.0

                NumberAnimation on driftTime {
                    from: 0.0
                    to: 100.0
                    duration: 100000
                    loops: Animation.Infinite
                    running: eggWin.visible
                }

                Repeater {
                    model: eggWin.spaceStars

                    Rectangle {
                        required property var modelData
                        readonly property real baseX: eggWin.wrapNorm(modelData.rx + starLayer.driftTime * modelData.vx) * stage.width
                        readonly property real baseY: eggWin.wrapNorm(modelData.ry + starLayer.driftTime * modelData.vy) * stage.height
                        readonly property real dx: baseX - eggWin.cx
                        readonly property real dy: baseY - eggWin.cy
                        readonly property real warpStretch: Math.pow(eggWin.fovCharge, 1.5)
                        readonly property real radialPush: 1.0 + (warpStretch * 0.95)
                        x: eggWin.cx + (dx * radialPush) - width * 0.5
                        y: eggWin.cy + (dy * radialPush) - height * 0.5
                        width: modelData.sz + (warpStretch * 230)
                        height: modelData.sz + (warpStretch * 6.5)
                        radius: height * 0.5
                        rotation: (Math.atan2(dy, dx) * 180.0) / Math.PI
                        color: eggWin.fovCharge > 0.6 ? Qt.tint("#FFFFFF", Qt.alpha(Colors.primary, 0.35)) : "#FFFFFF"
                        opacity: 0.72 + (eggWin.fovCharge * 0.28)
                    }
                }
            }

            Shape {
                anchors.fill: parent
                visible: eggWin.mode === "riddle" && eggWin.tracedNodes.length > 0
                layer.enabled: visible
                layer.samples: 4
                preferredRendererType: Shape.CurveRenderer

                ShapePath {
                    strokeWidth: 2.5
                    strokeColor: Qt.alpha(Colors.primary, 0.85)
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap
                    joinStyle: ShapePath.RoundJoin

                    PathPolyline {
                        path: {
                            let pts = [];
                            for (let i = 0; i < eggWin.tracedNodes.length; i++) {
                                const idx = eggWin.tracedNodes[i];
                                pts.push(Qt.point(eggWin.nodeX(idx), eggWin.nodeY(idx)));
                            }
                            return pts;
                        }
                    }
                }

                ShapePath {
                    strokeWidth: 2.0
                    strokeColor: eggWin.drawingWire ? Colors.primary : "transparent"
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap

                    PathMove {
                        x: eggWin.tracedNodes.length > 0
                        ? eggWin.nodeX(eggWin.tracedNodes[eggWin.tracedNodes.length - 1])
                        : eggWin.cx
                        y: eggWin.tracedNodes.length > 0
                        ? eggWin.nodeY(eggWin.tracedNodes[eggWin.tracedNodes.length - 1])
                        : eggWin.cy
                    }

                    PathLine {
                        x: eggWin.wireCursorX
                        y: eggWin.wireCursorY
                    }
                }
            }

            MouseArea {
                anchors.fill: parent
                enabled: eggWin.mode === "riddle"
                hoverEnabled: true
                onPressed: (m) => eggWin.beginWireFromPoint(m.x, m.y)
                onPositionChanged: (m) => {
                    if (pressed && eggWin.drawingWire) {
                        eggWin.updateWirePoint(m.x, m.y);
                    }
                }
                onReleased: eggWin.endWireDrag()
            }

            Repeater {
                model: 12

                Item {
                    required property int index
                    readonly property bool isLit: eggWin.tracedNodes.indexOf(index) !== -1
                    readonly property bool isHintedHour: (index === 0 || index === 5)
                    visible: eggWin.mode === "riddle"
                    opacity: 1.0 - eggWin.fovCharge
                    x: eggWin.nodeX(index) - width * 0.5 + eggWin.errorShake
                    y: eggWin.nodeY(index) - height * 0.5
                    width: 44
                    height: 44

                    Rectangle {
                        anchors.centerIn: parent
                        width: isLit ? 34 : 0
                        height: width
                        radius: width * 0.5
                        color: "transparent"
                        border.width: 1.5
                        border.color: Qt.alpha(Colors.primary, 0.5)

                        Behavior on width {
                            NumberAnimation {
                                duration: 200
                            }
                        }
                    }

                    Rectangle {
                        anchors.centerIn: parent
                        width: isLit ? 20 : (isHintedHour ? 15 : 10)
                        height: width
                        radius: width * 0.5
                        color: isLit ? Colors.primary : Qt.alpha(Colors.primary, isHintedHour ? 0.35 : 0.16)
                        border.width: isLit ? 2 : 0
                        border.color: "#FFFFFF"

                        Behavior on width {
                            NumberAnimation {
                                duration: 200
                            }
                        }

                        Behavior on color {
                            ColorAnimation {
                                duration: 200
                            }
                        }
                    }
                }
            }

            Rectangle {
                x: eggWin.cx - width * 0.5
                y: eggWin.cy - height * 0.5
                width: (eggWin.coreRadius * 2.2) * eggWin.pulseRingScale
                height: width
                radius: width * 0.5
                color: "transparent"
                border.width: 2.5
                border.color: Colors.primary
                opacity: eggWin.pulseRingOpacity
                visible: opacity > 0.005
            }

            Item {
                id: coreContainer
                x: eggWin.cx - width * 0.5 + eggWin.errorShake + eggWin.warpJitterX
                y: eggWin.cy - height * 0.5 + eggWin.warpJitterY
                width: 240
                height: 240
                scale: eggWin.emblemBounce * (1.0 - eggWin.fovCharge * 0.30)

                Rectangle {
                    anchors.centerIn: parent
                    width: (eggWin.mode === "riddle" ? (170 + eggWin.riddleStep * 20) : 236) + (eggWin.fovCharge * 180)
                    height: width
                    radius: width * 0.5
                    color: eggWin.fovCharge > 0.7 ? "#FFFFFF" : (eggWin.mode === "riddle" ? Colors.tertiary : Colors.primary)
                    opacity: (eggWin.mode === "riddle" ? (0.12 + eggWin.riddleStep * 0.06) : 0.28) + (eggWin.fovCharge * 0.55)
                }

                M3ShapeMorph {
                    anchors.centerIn: parent
                    width: eggWin.mode === "riddle" ? (168 + eggWin.riddleStep * 14) : 210
                    height: width
                    fromShape: M3Shapes.sunny
                    toShape: M3Shapes.cookie12
                    progress: eggWin.mode === "riddle" ? (eggWin.riddleStep * 0.25) : 1.0
                    color: eggWin.mode === "riddle" ? Colors.tertiary : Colors.primary

                    RotationAnimation on rotation {
                        from: 0
                        to: 360
                        duration: 26000
                        loops: Animation.Infinite
                        running: eggWin.visible
                    }
                }
                Rectangle {
                    anchors.centerIn: parent
                    width: eggWin.coreRadius * 2
                    height: width
                    radius: width * 0.5
                    color: "#050508"
                    border.width: eggWin.fovCharge > 0.01 ? (2.0 + eggWin.fovCharge * 4.0) : 0
                    border.color: eggWin.fovCharge > 0.7 ? "#FFFFFF" : Qt.alpha(Colors.primary, eggWin.fovCharge)

                    Row {
                        anchors.centerIn: parent
                        spacing: 12
                        visible: eggWin.mode === "riddle"

                        Repeater {
                            model: 3

                            Rectangle {
                                required property int index
                                width: 10
                                height: 10
                                rotation: 45
                                radius: 2
                                color: eggWin.riddleStep > index ? Colors.primary : Qt.alpha(Colors.outline, 0.35)
                                scale: eggWin.riddleStep > index ? (1.2 + eggWin.fovCharge * 0.5) : 1.0

                                Behavior on color {
                                    ColorAnimation {
                                        duration: 200
                                    }
                                }
                            }
                        }
                    }

                    Column {
                        anchors.centerIn: parent
                        spacing: Properties.sys.grid.xs
                        scale: eggWin.badgeScale
                        visible: eggWin.mode === "totality"

                        Item {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: Math.round(36 * Properties.displayScale)
                            height: width

                            Image {
                                id: crestLogoSvg
                                anchors.fill: parent
                                visible: false
                                smooth: true
                                mipmap: true
                                sourceSize: Qt.size(Math.round(96 * Properties.displayScale), Math.round(96 * Properties.displayScale))
                                source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("logo.svg"))
                            }

                            MultiEffect {
                                anchors.fill: crestLogoSvg
                                source: crestLogoSvg
                                autoPaddingEnabled: false
                                colorization: 1.0
                                colorizationColor: Colors.primary
                            }
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: EclipseManifest.releaseNumber
                            font.family: googleSansFlex.name
                            font.pixelSize: 42
                            font.weight: Font.Bold
                            color: Colors.surfaceOn
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "ECLIPSE"
                            font.family: googleSansFlex.name
                            font.pixelSize: Properties.fontLabelSmall
                            font.weight: Font.Bold
                            font.letterSpacing: 2.2
                            color: Colors.primary
                        }
                    }
                    // Mini-game Center Score

                    Text {
                        anchors.centerIn: parent
                        visible: eggWin.mode === "minigame"
                        text: eggWin.gameOver ? "×" : eggWin.score
                        font.family: googleSansFlex.name
                        font.pixelSize: 38
                        font.weight: Font.Bold
                        color: eggWin.gameOver ? Colors.error : Colors.primary
                    }
                }
                // Hold interaction

                MouseArea {
                    anchors.fill: parent
                    enabled: eggWin.mode !== "minigame"
                    cursorShape: Qt.PointingHandCursor
                    onPressed: {
                        tapBounceAnim.restart();
                        if ((eggWin.mode === "riddle" && eggWin.riddleStep === 3) || eggWin.mode === "totality") {
                            eggWin.corePressed = true;
                            fovChargeAnim.restart();
                        }
                    }
                    onReleased: {
                        if (eggWin.corePressed) {
                            eggWin.corePressed = false;
                            fovChargeAnim.restart();
                        }
                    }
                    onCanceled: {
                        eggWin.corePressed = false;
                        fovChargeAnim.restart();
                    }
                    onClicked: {
                        if (eggWin.mode === "totality" && eggWin.fovCharge < 0.25) {
                            totalityAnim.restart();
                        }
                    }
                }
            }
        }
        // MINI-GAME

        MouseArea {
            anchors.fill: parent
            enabled: eggWin.mode === "minigame"
            hoverEnabled: true
            onPressed: (m) => {
                if (eggWin.gameOver) {
                    eggWin.startMiniGame(false);
                } else {
                    eggWin.thrusterActive = true;
                    eggWin.targetX = m.x;
                    eggWin.targetY = m.y;
                }
            }
            onPositionChanged: (m) => {
                eggWin.targetX = m.x;
                eggWin.targetY = m.y;
            }
            onReleased: {
                eggWin.thrusterActive = false;
            }
        }

        Rectangle {
            visible: eggWin.mode === "minigame" && !eggWin.gameOver
            x: eggWin.flareX - width * 0.5
            y: eggWin.flareY - height * 0.5
            width: 18
            height: 18
            rotation: 45
            radius: 4
            color: "#FFD43B"
            border.width: 2
            border.color: "#FFFFFF"
        }

        Repeater {
            model: asteroidsModel

            Rectangle {
                required property var model
                visible: eggWin.mode === "minigame"
                x: eggWin.cx + Math.cos(model.angle) * model.orbitR - width * 0.5
                y: eggWin.cy + Math.sin(model.angle) * model.orbitR - height * 0.5
                width: model.radius * 2
                height: width
                radius: width * 0.5
                color: Colors.surfaceContainerHighest
                border.width: 2
                border.color: Colors.error
            }
        }

        Repeater {
            model: trailModel

            Rectangle {
                required property var model
                required property int index
                visible: eggWin.mode === "minigame" && !eggWin.gameOver
                x: model.tx - width * 0.5
                y: model.ty - height * 0.5
                width: 6
                height: 6
                radius: 3
                color: Colors.primary
                opacity: (index + 1) / 20.0
            }
        }

        Rectangle {
            visible: eggWin.mode === "minigame" && !eggWin.gameOver
            x: eggWin.shipX - width * 0.5
            y: eggWin.shipY - height * 0.5
            width: 18
            height: 12
            radius: 6
            rotation: eggWin.shipAngle
            color: Colors.primary
            border.width: 2
            border.color: "#FFFFFF"
        }

        Text {
            anchors.top: parent.top
            anchors.topMargin: 36
            anchors.horizontalCenter: parent.horizontalCenter
            visible: eggWin.mode === "minigame"
            text: eggWin.gameOver
            ? ("BEST " + eggWin.bestScore + "  •  TAP TO ORBIT")
            : ("BEST " + eggWin.bestScore)
            font.family: googleSansFlex.name
            font.pixelSize: Properties.fontLabelMedium
            font.weight: Font.Bold
            font.letterSpacing: 1.8
            color: Qt.alpha(Colors.surfaceOn, 0.75)
        }

        Rectangle {
            anchors.fill: parent
            color: "#FFFFFF"
            opacity: eggWin.flashbangOpacity
            visible: opacity > 0.005
            z: 99
        }
    }
    // Animations

    NumberAnimation {
        id: badgePopAnim
        target: eggWin
        property: "badgeScale"
        from: 0.0
        to: 1.0
        duration: Animations.expressiveDefaultSpatialDuration
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Animations.expressiveDefaultSpatialCurve
    }

    SequentialAnimation {
        id: shakeAnim

        NumberAnimation {
            target: eggWin;
            property: "errorShake";
            to: -12;
            duration: 55
        }

        NumberAnimation {
            target: eggWin;
            property: "errorShake";
            to: 12;
            duration: 55
        }

        NumberAnimation {
            target: eggWin;
            property: "errorShake";
            to: -8;
            duration: 55
        }

        NumberAnimation {
            target: eggWin;
            property: "errorShake";
            to: 0;
            duration: 55
        }
    }

    SequentialAnimation {
        id: tapBounceAnim

        NumberAnimation {
            target: eggWin;
            property: "emblemBounce";
            to: 1.08;
            duration: 120
        }

        NumberAnimation {
            target: eggWin
            property: "emblemBounce"
            to: 1.0
            duration: Animations.expressiveDefaultSpatialDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.expressiveDefaultSpatialCurve
        }
    }

    ParallelAnimation {
        id: stepPulseAnim

        NumberAnimation {
            target: eggWin;
            property: "pulseRingScale";
            from: 0.8;
            to: 1.4;
            duration: 500;
            easing.type: Easing.OutCubic
        }

        SequentialAnimation {
            NumberAnimation {
                target: eggWin;
                property: "pulseRingOpacity";
                to: 0.45;
                duration: 100
            }

            NumberAnimation {
                target: eggWin;
                property: "pulseRingOpacity";
                to: 0.0;
                duration: 400
            }
        }
    }

    ParallelAnimation {
        id: totalityAnim

        NumberAnimation {
            target: eggWin;
            property: "pulseRingScale";
            from: 0.95;
            to: 1.85;
            duration: 850;
            easing.type: Easing.OutCubic
        }

        SequentialAnimation {
            NumberAnimation {
                target: eggWin;
                property: "pulseRingOpacity";
                to: 0.80;
                duration: 120
            }

            NumberAnimation {
                target: eggWin;
                property: "pulseRingOpacity";
                to: 0.0;
                duration: 730
            }
        }
    }
}
