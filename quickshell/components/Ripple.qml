// components/Ripple.qml
import QtQuick
import QtQuick.Effects
import ".."
import "../config"

Item {
    id: root
    anchors.fill: parent

    property real maskRadius: parent && parent.radius !== undefined ? parent.radius : 0
    property real topLeftRadius: parent && parent.topLeftRadius !== undefined ? parent.topLeftRadius : maskRadius
    property real topRightRadius: parent && parent.topRightRadius !== undefined ? parent.topRightRadius : maskRadius
    property real bottomLeftRadius: parent && parent.bottomLeftRadius !== undefined ? parent.bottomLeftRadius : maskRadius
    property real bottomRightRadius: parent && parent.bottomRightRadius !== undefined ? parent.bottomRightRadius : maskRadius

    property color rippleColor: Qt.alpha(Colors.primary, 0.30)
    property int expandDuration: Animations.expressiveDefaultEffectsDuration
    property int fadeDuration: Animations.expressiveSlowEffectsDuration

    readonly property bool hasActiveRipples: rippleContainer.children.length > 1

    onVisibleChanged: {
        if (!visible) {
            for (let i = rippleContainer.children.length - 1; i >= 1; --i) {
                rippleContainer.children[i].destroy();
            }
        }
    }

    function burst(clickX, clickY) {
        if (width <= 0 || height <= 0) return;
        const dx = Math.max(clickX, width - clickX);
        const dy = Math.max(clickY, height - clickY);
        const maxRadius = Math.hypot(dx, dy);

        rippleComponent.createObject(rippleContainer, {
            centerX: clickX,
            centerY: clickY,
            targetRadius: maxRadius
        });
    }

    // Keep opacity: 0 instead of visible: false so Qt SceneGraph always updates the layer texture
    Item {
        id: rippleContainer
        anchors.fill: parent
        opacity: 0
        layer.enabled: true

        Item {
            anchors.fill: parent
        }
    }

    Rectangle {
        id: maskShape
        anchors.fill: parent
        topLeftRadius: root.topLeftRadius
        topRightRadius: root.topRightRadius
        bottomLeftRadius: root.bottomLeftRadius
        bottomRightRadius: root.bottomRightRadius
        color: "white"
        opacity: 0
        layer.enabled: true
    }

    MultiEffect {
        anchors.fill: parent
        opacity: root.hasActiveRipples ? 1.0 : 0.0
        source: rippleContainer
        maskEnabled: true
        maskSource: maskShape
        autoPaddingEnabled: false
    }

    Component {
        id: rippleComponent

        Rectangle {
            id: circle
            property real centerX: 0
            property real centerY: 0
            property real targetRadius: Math.round(50 * Properties.displayScale)

            x: centerX - targetRadius
            y: centerY - targetRadius
            width: targetRadius * 2
            height: targetRadius * 2
            radius: targetRadius
            color: root.rippleColor
            transformOrigin: Item.Center
            scale: 0
            opacity: 1.0

            ParallelAnimation {
                running: true
                NumberAnimation {
                    target: circle
                    property: "scale"
                    from: 0.0
                    to: 1.0
                    duration: root.expandDuration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Animations.expressiveDefaultEffectsCurve
                }
                SequentialAnimation {
                    PauseAnimation { duration: root.expandDuration * 0.45 }
                    NumberAnimation {
                        target: circle
                        property: "opacity"
                        from: 1.0
                        to: 0.0
                        duration: root.fadeDuration
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Animations.expressiveSlowEffectsCurve
                    }
                }
                onFinished: circle.destroy()
            }
        }
    }
}
