// M3/M3LinearProgressIndicator.qml
// Indeterminate linear progress indicator.
import QtQuick
import ".."
import "../config"

Item {
    id: root

    property bool running: true
    property color color: Colors.primary
    property color trackColor: Qt.alpha(Colors.primary, 0.24)
    property real thickness: Properties.sys.shape.extraSmall
    property int cycleDuration: Properties.m3LinearProgressCycleDuration

    // Bar lengths as a fraction of the total width
    readonly property real primaryLength: 0.40
    readonly property real secondaryLength: 0.25

    // Timeline windows (0..1 of one cycle) in which each bar travels
    readonly property real primaryStart: 0.0
    readonly property real primaryEnd: 0.75
    readonly property real secondaryStart: 0.30
    readonly property real secondaryEnd: 1.0

    property real progress: 0.0

    implicitWidth: Properties.m3LinearProgressIndicatorImplicitWidth
    implicitHeight: thickness
    clip: true

    function ease(p) {
        return p < 0.5 ? 2 * p * p : 1 - Math.pow(-2 * p + 2, 2) / 2;
    }

    function span(t, start, end) {
        return Math.max(0, Math.min(1, (t - start) / (end - start)));
    }

    NumberAnimation on progress {
        from: 0.0
        to: 1.0
        duration: root.cycleDuration
        loops: Animation.Infinite
        running: root.running && root.visible
    }

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: root.trackColor
    }

    Rectangle {
        visible: root.running
        readonly property real p: root.ease(root.span(root.progress, root.primaryStart, root.primaryEnd))
        height: parent.height
        width: parent.width * root.primaryLength
        radius: height / 2
        color: root.color
        x: -width + (parent.width + width) * p
    }

    Rectangle {
        visible: root.running
        readonly property real p: root.ease(root.span(root.progress, root.secondaryStart, root.secondaryEnd))
        height: parent.height
        width: parent.width * root.secondaryLength
        radius: height / 2
        color: root.color
        x: -width + (parent.width + width) * p
    }
}
