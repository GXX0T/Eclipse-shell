// layers/dialogs/ImageCropDialog.qml

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../.."
import "../../config"
import "../../components"
import "../../M3"
import "../../utils"

Item {
    id: popupRoot
    anchors.fill: parent
    visible: false
    z: 50

    property string title: "Adjust image"
    property string sourcePath: ""
    property string outputPath: ""
    property string secondaryOutputPath: ""
    property var outputSize: Qt.size(512, 512)

    property real userScale: 1.0
    property real userRotation: 0.0
    property real offsetX: 0.0
    property real offsetY: 0.0

    readonly property real cropDiameter: 210

    signal applied()
    signal cancelled()

    function openWithFile(filePath) {
        sourcePath = filePath;
        userScale = 1.0;
        userRotation = 0.0;
        offsetX = 0.0;
        offsetY = 0.0;
        visible = true;
        overlayCanvas.requestPaint();
    }

    function resetTransform() {
        userScale = 1.0;
        userRotation = 0.0;
        offsetX = 0.0;
        offsetY = 0.0;
    }

    Process {
        id: syncSecondaryProc
        command: [
            "sh", "-c",
            "mv -f \"$1.png\" \"$1\" && { [ -z \"$2\" ] || cp -f \"$1\" \"$2\"; }",
            "sh", popupRoot.outputPath, popupRoot.secondaryOutputPath
        ]
        onExited: (code) => {
            if (code === 0) {
                popupRoot.visible = false;
                popupRoot.applied();
            }
        }
    }

    // Scrim backdrop

    Rectangle {
        anchors.fill: parent
        color: Qt.alpha("#000000", 0.62)

        MouseArea {
            anchors.fill: parent
        }
    }

    // M3 Dialog Card

    Rectangle {
        id: dialogCard
        width: Math.min(parent.width - 32, 420)
        implicitHeight: cardCol.implicitHeight + 40
        anchors.centerIn: parent
        radius: Properties.sys.shape.extraLarge
        color: Colors.surfaceContainerHigh

        Column {
            id: cardCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 20
            spacing: Properties.sys.grid.lg

            // Header

            RowLayout {
                width: parent.width

                Text {
                    Layout.fillWidth: true
                    text: popupRoot.title
                    color: Colors.surfaceOn
                    font.pixelSize: 18
                    font.weight: Font.DemiBold
                }

                M3PillButton {
                    text: "Reset"
                    variant: "tonal"
                    implicitHeight: 30
                    onClicked: popupRoot.resetTransform()
                }
            }

            // Image crop area and overlay.

            Rectangle {
                id: cropStage
                width: parent.width
                height: Math.round(260 * Properties.displayScale)
                color: Colors.surfaceContainerLowest
                clip: true

                readonly property real baseScale: {
                    const iw = stageImg.implicitWidth;
                    const ih = stageImg.implicitHeight;
                    if (iw <= 0 || ih <= 0) return 1.0;
                    return Math.max(popupRoot.cropDiameter / iw, popupRoot.cropDiameter / ih);
                }

                readonly property real totalScale: baseScale * popupRoot.userScale

                // Image being cropped.

                Image {
                    id: stageImg
                    width: implicitWidth
                    height: implicitHeight
                    x: (cropStage.width - width) * 0.5 + popupRoot.offsetX
                    y: (cropStage.height - height) * 0.5 + popupRoot.offsetY
                    scale: cropStage.totalScale
                    rotation: popupRoot.userRotation
                    transformOrigin: Item.Center
                    smooth: true
                    mipmap: true
                    cache: false
                    sourceSize: Qt.size(1024, 1024)
                    source: popupRoot.sourcePath.length > 0 ? ("file://" + popupRoot.sourcePath) : ""
                }

                // Overlay is repainted only when its size changes.
                Canvas {
                    id: overlayCanvas
                    anchors.fill: parent
                    onWidthChanged: requestPaint()
                    onHeightChanged: requestPaint()

                    onPaint: {
                        const ctx = getContext("2d");
                        const w = width;
                        const h = height;
                        const r = 20;
                        const cx = w * 0.5;
                        const cy = h * 0.5;
                        const cr = popupRoot.cropDiameter * 0.5;

                        ctx.save();
                        ctx.clearRect(0, 0, w, h);

                        // 1. Fill dimmed scrim across the whole stage
                        ctx.fillStyle = "rgba(0, 0, 0, 0.58)";
                        ctx.fillRect(0, 0, w, h);

                        // 2. Punch crisp anti-aliased circular cutout in the center
                        ctx.globalCompositeOperation = "destination-out";
                        ctx.beginPath();
                        ctx.arc(cx, cy, cr, 0, Math.PI * 2, false);
                        ctx.closePath();
                        ctx.fill();

                        // 3. Draw outer rounded-corner frame matching dialogCard
                        ctx.globalCompositeOperation = "source-over";
                        ctx.beginPath();
                        ctx.rect(0, 0, w, h);
                        ctx.moveTo(r, 0);
                        ctx.arcTo(w, 0, w, h, r);
                        ctx.arcTo(w, h, 0, h, r);
                        ctx.arcTo(0, h, 0, 0, r);
                        ctx.arcTo(0, 0, w, 0, r);
                        ctx.closePath();
                        ctx.clip();

                        // Fill outside the rounded rect by drawing 4 smooth corner masks
                        ctx.restore();
                        ctx.save();
                        ctx.fillStyle = Colors.surfaceContainerHigh.toString();

                        // Top-left corner
                        ctx.beginPath();
                        ctx.moveTo(0, 0);
                        ctx.lineTo(r, 0);
                        ctx.arc(r, r, r, -Math.PI * 0.5, Math.PI, true);
                        ctx.closePath();
                        ctx.fill();

                        // Top-right corner
                        ctx.beginPath();
                        ctx.moveTo(w, 0);
                        ctx.lineTo(w, r);
                        ctx.arc(w - r, r, r, 0, -Math.PI * 0.5, true);
                        ctx.closePath();
                        ctx.fill();

                        // Bottom-right corner
                        ctx.beginPath();
                        ctx.moveTo(w, h);
                        ctx.lineTo(w - r, h);
                        ctx.arc(w - r, h - r, r, Math.PI * 0.5, 0, true);
                        ctx.closePath();
                        ctx.fill();

                        // Bottom-left corner
                        ctx.beginPath();
                        ctx.moveTo(0, h);
                        ctx.lineTo(0, h - r);
                        ctx.arc(r, h - r, r, Math.PI, Math.PI * 0.5, true);
                        ctx.closePath();
                        ctx.fill();

                        ctx.restore();
                    }
                }


                // Offscreen 1:1 Square Capture Target (only used when Apply is clicked)

                Item {
                    id: cleanCaptureBox
                    width: popupRoot.cropDiameter
                    height: popupRoot.cropDiameter
                    anchors.centerIn: parent
                    visible: false

                    Rectangle {
                        anchors.fill: parent
                        color: Colors.surfaceContainerLowest
                    }

                    Image {
                        width: stageImg.implicitWidth
                        height: stageImg.implicitHeight
                        x: (cleanCaptureBox.width - width) * 0.5 + popupRoot.offsetX
                        y: (cleanCaptureBox.height - height) * 0.5 + popupRoot.offsetY
                        scale: cropStage.totalScale
                        rotation: popupRoot.userRotation
                        transformOrigin: Item.Center
                        smooth: true
                        mipmap: true
                        cache: false
                        source: stageImg.source
                    }
                }

                // Left or Right Mouse Drag + Wheel Zoom + Ctrl+Wheel Rotate

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor

                    property real lastX: 0
                    property real lastY: 0

                    onPressed: (mouse) => {
                        lastX = mouse.x;
                        lastY = mouse.y;
                    }

                    onPositionChanged: (mouse) => {
                        if (!pressed) return;
                        popupRoot.offsetX += (mouse.x - lastX);
                        popupRoot.offsetY += (mouse.y - lastY);
                        lastX = mouse.x;
                        lastY = mouse.y;
                    }

                    onWheel: (wheel) => {
                        const delta = wheel.angleDelta.y / 120.0;
                        if (wheel.modifiers & Qt.ControlModifier) {
                            let nextRot = popupRoot.userRotation + (delta * 5.0);
                            if (nextRot > 180) nextRot -= 360;
                            if (nextRot < -180) nextRot += 360;
                            popupRoot.userRotation = Math.round(nextRot);
                        } else {
                            const nextScale = popupRoot.userScale + (delta * 0.12);
                            popupRoot.userScale = Math.max(0.5, Math.min(4.0, nextScale));
                        }
                        wheel.accepted = true;
                    }
                }
            }

            // Scale Control Row (M3 Expressive Split Track Slider)

            Column {
                width: parent.width
                spacing: Properties.unionSpacing

                RowLayout {
                    width: parent.width

                    Text {
                        text: "Zoom"
                        color: Colors.surfaceVariantOn
                        font.pixelSize: Properties.fontLabelSmall
                        font.weight: Font.Medium
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    Text {
                        text: Math.round(popupRoot.userScale * 100) + "%"
                        color: Colors.primary
                        font.pixelSize: Properties.fontLabelSmall
                        font.weight: Font.DemiBold
                    }
                }

                Item {
                    id: zoomSlider
                    width: parent.width
                    height: Math.round(30 * Properties.displayScale)
                    readonly property real ratio: Math.max(0, Math.min(1, (popupRoot.userScale - 0.5) / 3.5))
                    readonly property real handleW: 4
                    readonly property real gap: 5
                    readonly property real handleX: ratio * (width - handleW)
                    // Active Left Track

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        x: 0
                        width: Math.max(0, zoomSlider.handleX - zoomSlider.gap)
                        height: Math.round(14 * Properties.displayScale)
                        topLeftRadius: 7
                        bottomLeftRadius: 7
                        topRightRadius: 2
                        bottomRightRadius: 2
                        color: Colors.primary
                    }
                    // Inactive Right Track

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        x: zoomSlider.handleX + zoomSlider.handleW + zoomSlider.gap
                        width: Math.max(0, zoomSlider.width - x)
                        height: Math.round(14 * Properties.displayScale)
                        topLeftRadius: 2
                        bottomLeftRadius: 2
                        topRightRadius: 7
                        bottomRightRadius: 7
                        color: Colors.secondaryContainer
                    }
                    // Vertical Pill Handle

                    Rectangle {
                        width: zoomSlider.handleW
                        height: Math.round(28 * Properties.displayScale)
                        radius: width / 2
                        color: Colors.primary
                        anchors.verticalCenter: parent.verticalCenter
                        x: zoomSlider.handleX
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        function updateFromX(mx) {
                            const r = Math.max(0, Math.min(1, mx / width));
                            popupRoot.userScale = 0.5 + r * 3.5;
                        }
                        onPressed: (mouse) => updateFromX(mouse.x)
                        onPositionChanged: (mouse) => {
                            if (pressed) updateFromX(mouse.x);
                        }
                    }
                }
            }
            // Rotation Control Row (M3 Expressive Split Track Slider)

            Column {
                width: parent.width
                spacing: Properties.unionSpacing

                RowLayout {
                    width: parent.width

                    Text {
                        text: "Rotation"
                        color: Colors.surfaceVariantOn
                        font.pixelSize: Properties.fontLabelSmall
                        font.weight: Font.Medium
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    Text {
                        text: Math.round(popupRoot.userRotation) + "°"
                        color: Colors.primary
                        font.pixelSize: Properties.fontLabelSmall
                        font.weight: Font.DemiBold
                    }
                }

                Item {
                    id: rotSlider
                    width: parent.width
                    height: Math.round(30 * Properties.displayScale)
                    readonly property real ratio: Math.max(0, Math.min(1, (popupRoot.userRotation + 180) / 360.0))
                    readonly property real handleW: 4
                    readonly property real gap: 5
                    readonly property real handleX: ratio * (width - handleW)
                    // Active Left Track

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        x: 0
                        width: Math.max(0, rotSlider.handleX - rotSlider.gap)
                        height: Math.round(14 * Properties.displayScale)
                        topLeftRadius: 7
                        bottomLeftRadius: 7
                        topRightRadius: 2
                        bottomRightRadius: 2
                        color: Colors.primary
                    }
                    // Inactive Right Track

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        x: rotSlider.handleX + rotSlider.handleW + rotSlider.gap
                        width: Math.max(0, rotSlider.width - x)
                        height: Math.round(14 * Properties.displayScale)
                        topLeftRadius: 2
                        bottomLeftRadius: 2
                        topRightRadius: 7
                        bottomRightRadius: 7
                        color: Colors.secondaryContainer
                    }
                    // Vertical Pill Handle

                    Rectangle {
                        width: rotSlider.handleW
                        height: Math.round(28 * Properties.displayScale)
                        radius: width / 2
                        color: Colors.primary
                        anchors.verticalCenter: parent.verticalCenter
                        x: rotSlider.handleX
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        function updateFromX(mx) {
                            const r = Math.max(0, Math.min(1, mx / width));
                            popupRoot.userRotation = Math.round(-180 + r * 360);
                        }
                        onPressed: (mouse) => updateFromX(mouse.x)
                        onPositionChanged: (mouse) => {
                            if (pressed) updateFromX(mouse.x);
                        }
                    }
                }
            }
            // Bottom Action Buttons: Cancel (Outlined) & Apply (Filled)

            RowLayout {
                width: parent.width
                spacing: Math.round(10 * Properties.displayScale)

                Item {
                    Layout.fillWidth: true
                }

                M3PillButton {
                    text: "Cancel"
                    variant: "outlined"
                    onClicked: {
                        popupRoot.visible = false;
                        popupRoot.cancelled();
                    }
                }

                M3PillButton {
                    text: "Apply"
                    variant: "filled"
                    onClicked: {
                        cleanCaptureBox.visible = true;
                        cleanCaptureBox.grabToImage(function(result) {
                            cleanCaptureBox.visible = false;
                            if (result.saveToFile(popupRoot.outputPath + ".png")) {
                                syncSecondaryProc.running = true;
                            } else {
                                popupRoot.visible = false;
                            }
                            }, popupRoot.outputSize);
                    }
                }
            }
        }
    }
}
