// M3/M3Carousel.qml

import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import ".."
import "../config"
import "../components"
import "../utils"

Item {
    id: carouselRoot

    property var model: []
    property Component delegate: defaultCardDelegate
    property real itemHeight: Properties.m3CarouselItemHeight
    property real spacing: Properties.carouselGap
    property real cardRadius: Properties.carouselItemRadius

    opacity: blocked ? 0.38 : 1.0

    property real largeRatio: Properties.m3CarouselLargeRatio
    property real mediumRatio: Properties.m3CarouselMediumRatio
    property real smallWidth: Properties.m3CarouselSmallWidth
    property int initialIndex: 0
    property int currentIndex: 0
    property bool _initializedPosition: false

    property string actionText: ""
    property bool blocked: false
    signal actionClicked()
    signal itemClicked(int index, var item)

    readonly property int count: {
        if (!model) return 0;
        if (typeof model.length === "number") return model.length;
        if (typeof model.count === "number") return model.count;
        return 0;
    }

    readonly property real largeWidth: Math.max(120, Math.min(340, width * largeRatio))
    readonly property real mediumWidth: Math.max(68, Math.min(168, width * mediumRatio))
    readonly property real slotStep: (largeWidth + mediumWidth) * 0.5 + spacing

    readonly property int loopCycles: Properties.m3CarouselLoopCycles
    readonly property int baseCycleOffset: count > 0 ? (count * (loopCycles / 2)) : 0

    implicitWidth: parent ? parent.width : Properties.m3CarouselImplicitWidth
    implicitHeight: itemHeight + (actionText.length > 0 ? 34 : 0)

    function wrapIndex(idx) {
        if (count <= 0) return 0;
        return ((idx % count) + count) % count;
    }

    function itemAt(realIdx) {
        if (!model || count <= 0) return null;
        if (typeof model.get === "function") return model.get(realIdx);
        return model[realIdx];
    }

    function _animateToVirtual(virtualIdx, customDuration) {
        if (count <= 0 || slotStep <= 1) return;
        const maxX = Math.max(0, trackFlick.contentWidth - trackFlick.width);
        const targetX = Math.max(0, Math.min(maxX, virtualIdx * slotStep));
        currentIndex = wrapIndex(virtualIdx);
        snapScrollAnim.stop();
        snapScrollAnim.duration = customDuration ?? Animations.expressiveDefaultSpatialDuration;
        snapScrollAnim.to = targetX;
        snapScrollAnim.start();
    }

    function syncPositionToCurrentIndex() {
        if (count <= 0 || width <= 0 || slotStep <= 1) return;
        snapScrollAnim.stop();
        const xPos = (baseCycleOffset + wrapIndex(currentIndex)) * slotStep;
        trackFlick.contentX = xPos;
        wheelController.targetX = xPos;
        _initializedPosition = true;
    }

    function scrollToIndex(realIdx, animated) {
        if (count <= 0) return;
        const targetReal = wrapIndex(realIdx);
        currentIndex = targetReal;

        if (width <= 0 || slotStep <= 1 || !animated || !_initializedPosition) {
            syncPositionToCurrentIndex();
            return;
        }

        const curVirtual = Math.round(trackFlick.contentX / slotStep);
        const curReal = wrapIndex(curVirtual);

        let delta = targetReal - curReal;
        if (delta > count / 2) delta -= count;
        if (delta < -count / 2) delta += count;

        const targetVirtual = curVirtual + delta;
        wheelController.targetX = targetVirtual * slotStep;
        _animateToVirtual(targetVirtual, Animations.expressiveDefaultSpatialDuration);
    }

    onWidthChanged: {
        if (!trackFlick.dragging && !trackFlick.flicking && !snapScrollAnim.running) {
            syncPositionToCurrentIndex();
        }
    }

    onCountChanged: {
        if (count > 0 && !_initializedPosition) {
            currentIndex = wrapIndex(initialIndex);
            syncPositionToCurrentIndex();
        }
    }

    onInitialIndexChanged: {
        if (count > 0 && !_initializedPosition) {
            currentIndex = wrapIndex(initialIndex);
            syncPositionToCurrentIndex();
        }
    }

    Component.onCompleted: {
        if (count > 0) {
            currentIndex = wrapIndex(initialIndex);
            syncPositionToCurrentIndex();
        }
    }

    NumberAnimation {
        id: snapScrollAnim
        target: trackFlick
        property: "contentX"
        duration: Animations.expressiveDefaultSpatialDuration
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Animations.expressiveDefaultSpatialCurve
        onFinished: {
            wheelController.targetX = trackFlick.contentX;
        }
    }

    QtObject {
        id: wheelController
        property real targetX: 0
        property bool active: false
    }

    NumberAnimation {
        id: wheelGlideAnim
        target: trackFlick
        property: "contentX"
        duration: 240
        easing.type: Easing.OutCubic
    }

    Timer {
        id: wheelSnapTimer
        interval: 150
        onTriggered: {
            wheelController.active = false;
            if (carouselRoot.count <= 0 || carouselRoot.slotStep <= 1) return;
            const nearestVirtual = Math.round(wheelController.targetX / carouselRoot.slotStep);
            carouselRoot._animateToVirtual(nearestVirtual, Animations.expressiveFastSpatialDuration);
        }
    }

    Flickable {
        id: trackFlick
        width: parent.width
        height: carouselRoot.itemHeight
        contentWidth: Math.max(width, carouselRoot.count * carouselRoot.loopCycles * carouselRoot.slotStep)
        contentHeight: height
        flickableDirection: Flickable.HorizontalFlick
        boundsBehavior: Flickable.StopAtBounds
        interactive: !carouselRoot.blocked
        pressDelay: 0
        flickDeceleration: Properties.m3CarouselFlickDeceleration
        maximumFlickVelocity: Properties.m3CarouselMaxFlickVelocity
        clip: true

        onDragStarted: {
            snapScrollAnim.stop();
            wheelGlideAnim.stop();
            wheelSnapTimer.stop();
            wheelController.active = false;
        }

        onMovementEnded: {
            if (carouselRoot.count <= 0 || carouselRoot.slotStep <= 1) return;
            const nearestVirtual = Math.round(contentX / carouselRoot.slotStep);
            wheelController.targetX = nearestVirtual * carouselRoot.slotStep;
            carouselRoot._animateToVirtual(nearestVirtual, Animations.expressiveFastSpatialDuration);
        }

        Item {
            id: visualStage
            x: trackFlick.contentX
            width: trackFlick.width
            height: trackFlick.height
            visible: carouselRoot.count > 0

            readonly property real continuousIndex: trackFlick.contentX / Math.max(1, carouselRoot.slotStep)
            readonly property int centerVirtualIndex: Math.floor(continuousIndex)
            readonly property real frac: continuousIndex - centerVirtualIndex
            readonly property int windowRadius: Math.max(4, Math.min(14, Math.ceil((width * 0.5) / Math.max(1, carouselRoot.smallWidth + carouselRoot.spacing)) + 3))

            readonly property real edgeFadeStart: {
                const halfW = width * 0.5;
                const coreW = carouselRoot.largeWidth * 0.5 + carouselRoot.mediumWidth + carouselRoot.spacing * 2;
                const remaining = Math.max(0, halfW - coreW);
                const extraSmallSlots = remaining / Math.max(1, carouselRoot.smallWidth + carouselRoot.spacing);
                return Math.max(1.5, 1.85 + extraSmallSlots);
            }

            function widthForDistance(dist) {
                if (carouselRoot.count === 1) return carouselRoot.width;
                if (dist <= 1.0) {
                    return carouselRoot.largeWidth + (carouselRoot.mediumWidth - carouselRoot.largeWidth) * dist;
                }
                if (dist <= 2.05) {
                    const t = (dist - 1.0) / 1.05;
                    return carouselRoot.mediumWidth + (carouselRoot.smallWidth - carouselRoot.mediumWidth) * t;
                }
                if (dist >= edgeFadeStart) {
                    const over = Math.min(1.0, (dist - edgeFadeStart) / 0.75);
                    const ease = 1.0 - (over * over * (3.0 - 2.0 * over));
                    return carouselRoot.smallWidth * ease;
                }
                return carouselRoot.smallWidth;
            }

            Row {
                id: cardsRow
                height: visualStage.height
                spacing: carouselRoot.spacing

                x: {
                    let offsetBefore = 0;
                    for (let rel = -visualStage.windowRadius; rel < 0; ++rel) {
                        const dist = Math.abs(rel - visualStage.frac);
                        const w = visualStage.widthForDistance(dist);
                        if (w > 0.5) {
                            offsetBefore += w + carouselRoot.spacing;
                        }
                    }
                    const activeW = visualStage.widthForDistance(visualStage.frac);
                    const nextW = visualStage.widthForDistance(1.0 - visualStage.frac);
                    const interpCenter = offsetBefore + activeW * 0.5 + visualStage.frac * ((activeW + nextW) * 0.5 + carouselRoot.spacing);
                    return (visualStage.width * 0.5) - interpCenter;
                }

                Repeater {
                    id: cardRepeater
                    model: visualStage.windowRadius * 2 + 1

                    Item {
                        id: slotWrapper
                        required property int index

                        readonly property int relOffset: index - visualStage.windowRadius
                        readonly property int virtualIdx: visualStage.centerVirtualIndex + relOffset
                        readonly property int realIdx: carouselRoot.wrapIndex(virtualIdx)
                        readonly property var itemData: carouselRoot.itemAt(realIdx)
                        readonly property real distFromCenter: Math.abs(virtualIdx - visualStage.continuousIndex)
                        readonly property real computedWidth: visualStage.widthForDistance(distFromCenter)
                        readonly property real expansion: Math.max(0.0, Math.min(1.0,
                            (computedWidth - carouselRoot.smallWidth) / Math.max(1, carouselRoot.largeWidth - carouselRoot.smallWidth)
                        ))
                        width: computedWidth
                        height: visualStage.height
                        visible: width > 0.5
                        opacity: Math.min(1.0, width / Math.max(1.0, carouselRoot.smallWidth * 0.75))

                        ClippingRectangle {
                            id: cardClip
                            anchors.fill: parent
                            radius: Math.min(carouselRoot.cardRadius, width * 0.5)
                            color: Colors.surfaceContainerHigh

                            Loader {
                                id: cardLoader
                                anchors.fill: parent
                                sourceComponent: carouselRoot.delegate
                                property var slotModelData: slotWrapper.itemData
                                property int slotIndex: slotWrapper.realIdx
                                property real slotWidth: slotWrapper.width
                                property real slotHeight: slotWrapper.height
                                property real slotExpansion: slotWrapper.expansion
                            }

                            Ripple {
                                id: cardRipple
                                anchors.fill: parent
                                rippleColor: Qt.alpha(Colors.surfaceOn, 0.16)
                            }

                            MouseArea {
                                id: cardMouse
                                anchors.fill: parent
                                enabled: !carouselRoot.blocked
                                cursorShape: Qt.PointingHandCursor
                                preventStealing: false
                                property int pressedVirtualIdx: -1
                                property real pressX: 0
                                property real pressY: 0
                                property bool moved: false
                                onPressed: (mouse) => {
                                    pressedVirtualIdx = slotWrapper.virtualIdx;
                                    pressX = mouse.x;
                                    pressY = mouse.y;
                                    moved = false;
                                    cardRipple.burst(mouse.x, mouse.y);
                                }
                                onPositionChanged: (mouse) => {
                                    if (!pressed) return;
                                    if (Math.abs(mouse.x - pressX) > 6 || Math.abs(mouse.y - pressY) > 6) {
                                        moved = true;
                                    }
                                }
                                onClicked: {
                                    if (carouselRoot.blocked || moved || trackFlick.dragging || trackFlick.flicking) return;
                                    const targetVirtual = (pressedVirtualIdx >= 0) ? pressedVirtualIdx : slotWrapper.virtualIdx;
                                    const targetReal = carouselRoot.wrapIndex(targetVirtual);
                                    const targetItem = carouselRoot.itemAt(targetReal);
                                    wheelSnapTimer.stop();
                                    wheelGlideAnim.stop();
                                    wheelController.active = false;
                                    wheelController.targetX = targetVirtual * carouselRoot.slotStep;
                                    carouselRoot._animateToVirtual(targetVirtual, Animations.expressiveDefaultSpatialDuration);
                                    carouselRoot.itemClicked(targetReal, targetItem);
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    WheelHandler {
        id: wheelHandler
        target: null
        enabled: !carouselRoot.blocked && carouselRoot.count > 0
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: (event) => {
            if (carouselRoot.count <= 0 || carouselRoot.slotStep <= 1) return;
            const rawDelta = Math.abs(event.angleDelta.x) > Math.abs(event.angleDelta.y)
            ? event.angleDelta.x
            : event.angleDelta.y;
            if (rawDelta === 0) return;
            snapScrollAnim.stop();
            if (!wheelController.active) {
                wheelController.targetX = trackFlick.contentX;
                wheelController.active = true;
            }
            const stepPx = (rawDelta / 120.0) * carouselRoot.slotStep;
            const maxX = Math.max(0, trackFlick.contentWidth - trackFlick.width);
            wheelController.targetX = Math.max(0, Math.min(maxX, wheelController.targetX - stepPx));
            wheelGlideAnim.stop();
            wheelGlideAnim.to = wheelController.targetX;
            wheelGlideAnim.start();
            wheelSnapTimer.restart();
            event.accepted = true;
        }
    }

    Item {
        visible: carouselRoot.actionText.length > 0
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        width: actionLbl.implicitWidth + Properties.sys.grid.lg
        height: Math.round(28 * Properties.displayScale)

        Text {
            id: actionLbl
            anchors.centerIn: parent
            text: carouselRoot.actionText
            font.pixelSize: Properties.fontLabelMedium
            font.weight: Font.DemiBold
            color: Colors.primary
        }

        MouseArea {
            anchors.fill: parent
            enabled: !carouselRoot.blocked
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                if (carouselRoot.blocked) return;
                carouselRoot.actionClicked()
            }
        }
    }

    Component {
        id: defaultCardDelegate

        Item {
            readonly property var modelData: parent ? parent.slotModelData : null
            readonly property int index: parent ? parent.slotIndex : 0
            readonly property real itemWidth: parent ? parent.slotWidth : Properties.m3CarouselSourceWidth * 0.5625
            readonly property real itemHeight: parent ? parent.slotHeight : Properties.m3CarouselItemHeight
            readonly property real expansion: parent ? parent.slotExpansion : 1.0

            Image {
                anchors.fill: parent
                source: (typeof modelData === "object" && modelData !== null)
                ? (modelData.image || modelData.source || "")
                : String(modelData || "")
                sourceSize.width: Properties.m3CarouselSourceWidth
                sourceSize.height: Properties.m3CarouselSourceHeight
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: true
            }
        }
    }
}
