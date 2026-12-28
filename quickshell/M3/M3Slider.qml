// M3/M3Slider.qml

import QtQuick
import QtQuick.Effects
import ".."
import "../config"

Item {
    id: slider

    property real minValue: 0.0
    property real maxValue: 1.0
    property real minActiveWidth: -1

    property real value: 0.5
    property bool muted: false
    property bool blocked: false
    property bool showValue: variant === "default"

    opacity: blocked ? 0.38 : 1.0
    property string variant: "default" // "default" | "icon" | "brightness"

    property url iconSource: ""
    property string iconFallback: ""
    property color activeColor: muted ? Colors.outline : Colors.primary
    property color activeContentColor: muted ? Colors.surfaceOn : Colors.primaryOn
    property color inactiveColor: Qt.alpha(Colors.surfaceOn, 0.14)

    property bool dragging: false

    // Step size in actual value units (or `steps` count across [minValue, maxValue])

    property real stepSize: 0.0
    property int steps: 0
    property bool showStops: effectiveNormStep > 0.0

    signal moved(real newValue)
    signal wheelAdjusted(real delta)

    readonly property bool isIconVariant: variant === "icon"
    readonly property bool isBrightnessVariant: variant === "brightness"
    readonly property bool isThickVariant: isIconVariant || isBrightnessVariant
    readonly property real rangeSpan: Math.max(0.000001, maxValue - minValue)

    implicitWidth: isThickVariant ? 260 : Properties.volumeSliderWidth
    implicitHeight: isThickVariant ? 52 : Properties.pillHeight

    readonly property real trackHeight: isThickVariant ? Math.max(24, height - 10) : Properties.sliderTrackHeight
    readonly property real outerRadius: isThickVariant ? 12 : Properties.sliderOuterRadius
    readonly property real innerRadius: isThickVariant ? 4 : Properties.sliderInnerRadius
    readonly property real baseHandleWidth: Properties.sliderHandleWidth
    property real handleWidth: slider.dragging ? Math.max(2, baseHandleWidth * 0.5) : baseHandleWidth

    Behavior on handleWidth {
        NumberAnimation {
            duration: 120
            easing.type: Easing.OutCubic
        }
    }
    readonly property real handleHeight: isThickVariant ? height : Properties.sliderHandleHeight
    readonly property real handleGap: isThickVariant ? 5 : Properties.sliderHandleGap

    readonly property real effectiveNormStep: {
        if (stepSize > 0.0) return Math.min(1.0, stepSize / rangeSpan);
        if (steps > 1) return 1.0 / (steps - 1);
        return 0.0;
    }

    readonly property int stopCount: effectiveNormStep > 0.0
    ? Math.round(1.0 / effectiveNormStep) + 1
    : 0

    function normalizeValue(rawVal) {
        const clamped = Math.max(minValue, Math.min(maxValue, rawVal));
        const norm = (clamped - minValue) / rangeSpan;
        if (effectiveNormStep <= 0.0) return norm;
        const snapped = Math.round(norm / effectiveNormStep) * effectiveNormStep;
        return Math.max(0.0, Math.min(1.0, Number(snapped.toFixed(6))));
    }

    function denormalizeRatio(rawRatio) {
        const clamped = Math.max(0.0, Math.min(1.0, rawRatio));
        const snappedRatio = effectiveNormStep > 0.0
        ? Math.max(0.0, Math.min(1.0, Math.round(clamped / effectiveNormStep) * effectiveNormStep))
        : clamped;
        const out = minValue + snappedRatio * rangeSpan;
        return Math.max(minValue, Math.min(maxValue, Number(out.toFixed(6))));
    }

    readonly property real targetValue: muted ? 0.0 : normalizeValue(value)

    property real visualValue: targetValue

    Behavior on visualValue {
        NumberAnimation {
            duration: slider.dragging ? 35 : 140
            easing.type: Easing.OutCubic
        }
    }

    FontLoader {
        id: googleSansFlex
        source: "../fonts/GoogleSansFlex.ttf"
    }

    Text {
        id: valueLabel
        visible: slider.showValue
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        text: Math.round(slider.visualValue * 100) + "%"
        color: Colors.surfaceOn
        font.family: googleSansFlex.name
        font.pixelSize: Properties.fontLabelMedium
        font.weight: Font.Medium
        horizontalAlignment: Text.AlignRight
        width: visible ? Properties.pillHeight : 0
    }

    Item {
        id: trackArea
        anchors.left: parent.left
        anchors.right: valueLabel.visible ? valueLabel.left : parent.right
        anchors.rightMargin: valueLabel.visible ? Properties.unionSpacing : 0
        anchors.verticalCenter: parent.verticalCenter
        height: slider.handleHeight

        readonly property real iconSize: Math.round(22 * Properties.displayScale)
        readonly property real iconSidePad: Math.round((slider.trackHeight - iconSize) / 2)
        readonly property real iconMinSpace: iconSize + iconSidePad * 2

        // Minimum left pill cap for "brightness" variant at minValue

        readonly property real minCapWidth: slider.minActiveWidth >= 0
            ? slider.minActiveWidth
            : (slider.isBrightnessVariant ? Math.round(14 * Properties.displayScale) : 0)

        readonly property real minHandleX: slider.isBrightnessVariant
        ? (minCapWidth + slider.handleGap + (slider.baseHandleWidth / 2))
        : (slider.baseHandleWidth / 2)

        readonly property real rawHandleCenterX: minHandleX + slider.visualValue * Math.max(0, width - minHandleX - (slider.baseHandleWidth / 2))
        readonly property real rawLeftEnd: Math.max(0, rawHandleCenterX - (slider.handleWidth / 2) - slider.handleGap)

        readonly property bool leftIconInActive: !slider.isIconVariant || (rawLeftEnd >= iconMinSpace)

        readonly property real handleCenterX: (slider.isIconVariant && !leftIconInActive)
        ? (slider.baseHandleWidth / 2)
        : rawHandleCenterX
        readonly property real leftTrackEnd: (slider.isIconVariant && !leftIconInActive)
        ? 0
        : Math.max(0, handleCenterX - (slider.handleWidth / 2) - slider.handleGap)
        readonly property real rightTrackStart: Math.min(width, handleCenterX + (slider.handleWidth / 2) + slider.handleGap)
        readonly property real rightTrackWidth: Math.max(0, width - rightTrackStart)

        readonly property bool brightIconSnappedToActive: slider.isBrightnessVariant && (rightTrackWidth < (iconSize + 12))
        readonly property real brightDefaultX: width - iconSize - iconSidePad
        readonly property real brightX: brightIconSnappedToActive
        ? Math.max(iconSidePad, leftTrackEnd - iconSize - 8)
        : Math.max(brightDefaultX, rightTrackStart + 6)

        // 1. Active Left Track

        Rectangle {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            height: slider.trackHeight
            width: trackArea.leftTrackEnd
            color: slider.activeColor
            topLeftRadius: slider.outerRadius
            bottomLeftRadius: slider.outerRadius
            topRightRadius: slider.innerRadius
            bottomRightRadius: slider.innerRadius
            visible: width > 1
            clip: true
        }

        // 2. Vertical Pill Handle (narrows to half width when dragging)

        Rectangle {
            width: slider.handleWidth
            height: slider.handleHeight
            radius: width / 2
            color: slider.activeColor
            anchors.verticalCenter: parent.verticalCenter
            x: trackArea.handleCenterX - (width / 2)
        }

        // 3. Inactive Right Track

        Rectangle {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            height: slider.trackHeight
            width: trackArea.rightTrackWidth
            color: slider.inactiveColor
            topLeftRadius: slider.innerRadius
            bottomLeftRadius: slider.innerRadius
            topRightRadius: slider.outerRadius
            bottomRightRadius: slider.outerRadius
            visible: width > 1
            clip: true

            Rectangle {
                visible: slider.isIconVariant && parent.width >= 12
                width: Math.round(4 * Properties.displayScale)
                height: Math.round(4 * Properties.displayScale)
                radius: Math.round(2 * Properties.displayScale)
                color: slider.activeColor
                anchors.right: parent.right
                anchors.rightMargin: Math.max(6, Math.round((parent.height - height) / 2))
                anchors.verticalCenter: parent.verticalCenter
            }
        }

        // 4A. Standard Inset Icon ("icon" variant)

        Item {
            visible: slider.isIconVariant && (slider.iconSource !== "" || slider.iconFallback !== "")
            width: trackArea.iconSize
            height: trackArea.iconSize
            anchors.verticalCenter: parent.verticalCenter
            x: trackArea.leftIconInActive
            ? trackArea.iconSidePad
            : Math.min(trackArea.width - width - 6, trackArea.rightTrackStart + trackArea.iconSidePad)

            Behavior on x {
                NumberAnimation {
                    duration: Animations.expressiveFastSpatialDuration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Animations.expressiveFastSpatialCurve
                }
            }

            Image {
                id: trackIconImg
                anchors.fill: parent
                visible: false
                smooth: true
                source: slider.iconSource
                sourceSize: Qt.size(width * 2, height * 2)
            }

            MultiEffect {
                anchors.fill: trackIconImg
                source: trackIconImg
                visible: trackIconImg.status === Image.Ready
                autoPaddingEnabled: false
                colorization: 1.0
                colorizationColor: trackArea.leftIconInActive ? slider.activeContentColor : slider.activeColor
            }

            Text {
                anchors.fill: parent
                visible: trackIconImg.status !== Image.Ready
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: slider.iconFallback
                color: trackArea.leftIconInActive ? slider.activeContentColor : slider.activeColor
                font.pixelSize: Properties.fontTitleMedium
            }
        }
        // 4B. Brightness Icon ("brightness" variant)

        Item {
            visible: slider.isBrightnessVariant && (slider.iconSource !== "" || slider.iconFallback !== "")
            width: trackArea.iconSize
            height: trackArea.iconSize
            anchors.verticalCenter: parent.verticalCenter
            x: trackArea.brightX
            readonly property color iconColor: trackArea.brightIconSnappedToActive
            ? slider.activeContentColor
            : Colors.surfaceOn

            Image {
                id: brightnessIconImg
                anchors.fill: parent
                visible: false
                smooth: true
                source: slider.iconSource
                sourceSize: Qt.size(width * 2, height * 2)
            }

            MultiEffect {
                anchors.fill: brightnessIconImg
                source: brightnessIconImg
                visible: brightnessIconImg.status === Image.Ready
                autoPaddingEnabled: false
                colorization: 1.0
                colorizationColor: parent.iconColor
            }

            Text {
                anchors.fill: parent
                visible: brightnessIconImg.status !== Image.Ready
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: slider.iconFallback
                color: parent.iconColor
                font.pixelSize: Properties.fontTitleMedium
            }
        }
        // 5. Discrete Step Stop Dots (for "default" segmented slider)

        Repeater {
            model: (!slider.isThickVariant && slider.showStops) ? slider.stopCount : 0

            Rectangle {
                required property int index
                readonly property real stopRatio: slider.stopCount > 1
                ? (index / (slider.stopCount - 1))
                : 0.0
                readonly property real dotCenterX: (slider.baseHandleWidth / 2) + stopRatio * (trackArea.width - slider.baseHandleWidth)
                readonly property bool onActiveSide: dotCenterX <= trackArea.leftTrackEnd - 3
                readonly property bool onInactiveSide: dotCenterX >= trackArea.rightTrackStart + 3
                visible: onActiveSide || onInactiveSide
                width: Properties.sys.grid.xs
                height: Properties.sys.grid.xs
                radius: Properties.sys.grid.micro
                anchors.verticalCenter: parent.verticalCenter
                x: dotCenterX - Properties.sys.grid.micro
                color: onActiveSide ? Colors.surfaceContainerLowest : slider.activeColor
                opacity: onActiveSide ? 0.85 : 0.65
            }
        }

        MouseArea {
            id: dragArea
            anchors.fill: parent
            hoverEnabled: true
            enabled: !slider.blocked
            cursorShape: slider.blocked ? Qt.ArrowCursor : Qt.PointingHandCursor
            function emitFromX(mouseX) {
                if (slider.blocked) return;
                if (slider.isBrightnessVariant) {
                    const span = Math.max(1, trackArea.width - trackArea.minHandleX - (slider.baseHandleWidth / 2));
                    const ratio = (mouseX - trackArea.minHandleX) / span;
                    slider.moved(slider.denormalizeRatio(ratio));
                    return;
                }
                let usable = trackArea.width - slider.baseHandleWidth;
                if (usable <= 0) return;
                let ratio = (mouseX - (slider.baseHandleWidth / 2)) / usable;
                slider.moved(slider.denormalizeRatio(ratio));
            }
            onPressed: (mouse) => {
                slider.dragging = true;
                emitFromX(mouse.x)
            }
            onReleased: () => {
                slider.dragging = false
            }
            onCanceled: () => {
                slider.dragging = false
            }
            onPositionChanged: (mouse) => {
                if (slider.dragging) emitFromX(mouse.x);
            }
            onWheel: (wheel) => {
                if (slider.blocked) return;
                const dir = wheel.angleDelta.y > 0 ? 1 : -1;
                const step = slider.stepSize > 0.0
                ? slider.stepSize
                : (slider.steps > 1 ? (slider.rangeSpan / (slider.steps - 1)) : (slider.rangeSpan * 0.05));
                slider.wheelAdjusted(dir * step);
            }
        }
    }
}
