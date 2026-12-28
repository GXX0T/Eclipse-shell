// M3/M3SegmentedProgress.qml
import QtQuick
import ".."
import "../config"

Item {
    id: progressRoot

    property real value: 0.0
    property real barHeight: 6
    property real barRadius: barHeight / 2
    property real innerRadius: barRadius
    property real gapWidth: Properties.sys.grid.xs
    property color activeColor: Colors.primary
    property color trackColor: Qt.alpha(Colors.primary, 0.24)
    property bool showStopDot: true
    property real stopDotSize: Math.min(4, Math.max(3, barHeight * 0.45))

    readonly property real clampedValue: Math.max(0.0, Math.min(1.0, value))

    property real animatedValue: clampedValue
    Behavior on animatedValue {
        NumberAnimation {
            duration: Animations.expressiveDefaultSpatialDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.expressiveDefaultSpatialCurve
        }
    }

    implicitWidth: parent ? parent.width : 240
    implicitHeight: barHeight

    readonly property real activeWidth: {
        if (animatedValue <= 0.001) return 0;
        if (animatedValue >= 0.999) return width;
        const minPill = Math.max(barHeight, 8);
        const usable = Math.max(0, width - gapWidth);
        return Math.min(usable, Math.max(minPill, usable * animatedValue));
    }

    readonly property real trackX: activeWidth > 0 ? (activeWidth + gapWidth) : 0
    readonly property real trackWidth: Math.max(0, width - trackX)

    readonly property real clampedOuterR: Math.min(barRadius, barHeight / 2)
    readonly property real clampedInnerR: Math.min(innerRadius, barHeight / 2)

    // Active filled segment on the left
    Rectangle {
        visible: progressRoot.activeWidth > 0
        x: 0
        y: 0
        width: progressRoot.activeWidth
        height: progressRoot.barHeight
        topLeftRadius: Math.min(progressRoot.clampedOuterR, width / 2)
        bottomLeftRadius: Math.min(progressRoot.clampedOuterR, width / 2)
        topRightRadius: progressRoot.trackWidth > 0 ? Math.min(progressRoot.clampedInnerR, width / 2) : Math.min(progressRoot.clampedOuterR, width / 2)
        bottomRightRadius: progressRoot.trackWidth > 0 ? Math.min(progressRoot.clampedInnerR, width / 2) : Math.min(progressRoot.clampedOuterR, width / 2)
        color: progressRoot.activeColor
    }

    // Remaining track segment on the right
    Rectangle {
        visible: progressRoot.trackWidth > 0
        x: progressRoot.trackX
        y: 0
        width: progressRoot.trackWidth
        height: progressRoot.barHeight
        topLeftRadius: progressRoot.activeWidth > 0 ? Math.min(progressRoot.clampedInnerR, width / 2) : Math.min(progressRoot.clampedOuterR, width / 2)
        bottomLeftRadius: progressRoot.activeWidth > 0 ? Math.min(progressRoot.clampedInnerR, width / 2) : Math.min(progressRoot.clampedOuterR, width / 2)
        topRightRadius: Math.min(progressRoot.clampedOuterR, width / 2)
        bottomRightRadius: Math.min(progressRoot.clampedOuterR, width / 2)
        color: progressRoot.trackColor

        // M3 Expressive stop indicator dot at the right tip
        Rectangle {
            visible: progressRoot.showStopDot && parent.width >= (progressRoot.stopDotSize + 6)
            width: progressRoot.stopDotSize
            height: progressRoot.stopDotSize
            radius: width / 2
            color: progressRoot.activeColor
            anchors.right: parent.right
            anchors.rightMargin: Math.max(3, (parent.height - height) / 2)
            anchors.verticalCenter: parent.verticalCenter
        }
    }
}
