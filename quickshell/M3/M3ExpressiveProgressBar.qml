import QtQuick
import ".."
import "../config"

Item {
    id: root

    property real value: 0.0
    property bool playing: false
    property bool interactive: true
    property bool blocked: false
    property color activeColor: "#FFFFFF"

    opacity: blocked ? 0.38 : 1.0
    property color trackColor: Qt.rgba(1, 1, 1, 0.28)
    property color thumbColor: "#FFFFFF"

    readonly property real clampedValue: Math.max(0.0, Math.min(1.0, value))
    property real displayValue: clampedValue

    readonly property bool isDragging: dragArea.pressed
    readonly property bool shouldWave: playing && displayValue >= 0.06 && displayValue <= 0.94

    property real phase: 0.0
    property real waveFactor: shouldWave ? 1.0 : 0.0
    property real thumbScale: isDragging ? 1.22 : (dragArea.containsMouse ? 1.08 : 1.0)

    signal seekRequested(real ratio)

    implicitWidth: Properties.m3ProgressBarImplicitWidth
    implicitHeight: Properties.m3ProgressBarImplicitHeight

    onClampedValueChanged: {
        if (!isDragging) {
            displayValue = clampedValue;
        }
    }

    Behavior on displayValue {
        enabled: !root.isDragging
        NumberAnimation {
            duration: Animations.expressiveFastSpatialDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.expressiveFastSpatialCurve
        }
    }

    Behavior on waveFactor {
        NumberAnimation {
            duration: Animations.expressiveFastSpatialDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.expressiveFastSpatialCurve
        }
    }

    Behavior on thumbScale {
        NumberAnimation {
            duration: Animations.expressiveFastSpatialDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.expressiveFastSpatialCurve
        }
    }

    NumberAnimation {
        id: phaseAnim
        target: root
        property: "phase"
        from: 0.0
        to: Math.PI * 2.0
        duration: 1300
        loops: Animation.Infinite
        running: root.visible && root.waveFactor > 0.01
    }

    onDisplayValueChanged: waveCanvas.requestPaint()
    onPhaseChanged: waveCanvas.requestPaint()
    onWaveFactorChanged: waveCanvas.requestPaint()
    onThumbScaleChanged: waveCanvas.requestPaint()
    onActiveColorChanged: waveCanvas.requestPaint()
    onTrackColorChanged: waveCanvas.requestPaint()
    onThumbColorChanged: waveCanvas.requestPaint()
    onWidthChanged: waveCanvas.requestPaint()

    Canvas {
        id: waveCanvas
        anchors.fill: parent
        antialiasing: true

        onPaint: {
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);

            const cy = height * 0.5;
            const thumbW = 3.0 * root.thumbScale;
            const thumbH = 14.0 * Math.min(1.15, root.thumbScale);
            const strokeW = 2.0;
            const thumbGap = 3.5;
            const pad = thumbW * 0.5 + 2.0;

            const thumbX = pad + root.displayValue * Math.max(0, width - pad * 2);

            // Inactive right track
            const rightStart = thumbX + thumbW * 0.5 + thumbGap;
            const rightEnd = width - pad;
            if (rightEnd > rightStart) {
                ctx.beginPath();
                ctx.strokeStyle = root.trackColor;
                ctx.lineWidth = strokeW;
                ctx.lineCap = "round";
                ctx.moveTo(rightStart, cy);
                ctx.lineTo(rightEnd, cy);
                ctx.stroke();
            }

            // Active wavy left track
            const leftStart = pad;
            const leftEnd = thumbX - thumbW * 0.5 - thumbGap;
            if (leftEnd > leftStart) {
                ctx.beginPath();
                ctx.strokeStyle = root.activeColor;
                ctx.lineWidth = strokeW;
                ctx.lineCap = "round";
                ctx.lineJoin = "round";

                const maxAmp = 2.4 * root.waveFactor;
                const wavelength = 22.0;
                const step = 1.5;

                for (let x = leftStart; x <= leftEnd; x += step) {
                    const startCap = Math.min(1.0, (x - leftStart) / 8.0);
                    const endCap = Math.min(1.0, (leftEnd - x) / 10.0);
                    const amp = maxAmp * startCap * endCap;

                    const y = cy + Math.sin((x / wavelength) * Math.PI * 2.0 - root.phase) * amp;
                    if (x === leftStart) ctx.moveTo(x, y);
                    else ctx.lineTo(x, y);
                }
                ctx.lineTo(leftEnd, cy);
                ctx.stroke();
            }

            // Vertical pill thumb handle
            ctx.fillStyle = root.thumbColor;
            ctx.beginPath();
            ctx.roundedRect(
                thumbX - thumbW * 0.5,
                cy - thumbH * 0.5,
                thumbW,
                thumbH,
                thumbW * 0.5,
                thumbW * 0.5
            );
            ctx.fill();
        }
    }

    MouseArea {
        id: dragArea
        anchors.fill: parent
        hoverEnabled: true
        enabled: root.interactive && !root.blocked
        cursorShape: (root.interactive && !root.blocked) ? Qt.PointingHandCursor : Qt.ArrowCursor

        function updateSeek(mx) {
            if (root.blocked) return;
            const ratio = Math.max(0.0, Math.min(1.0, mx / Math.max(1, width)));
            root.displayValue = ratio;
            root.seekRequested(ratio);
        }

        onPressed: (mouse) => updateSeek(mouse.x)
        onPositionChanged: (mouse) => {
            if (pressed) updateSeek(mouse.x);
        }
    }
}
