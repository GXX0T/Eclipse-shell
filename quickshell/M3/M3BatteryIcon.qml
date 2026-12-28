// M3/M3BatteryIcon.qml
import QtQuick
import Quickshell
import QtQuick.Effects
import Quickshell.Widgets
import ".."
import "../config"
import "../services"
Item {
    id: root

    property bool showPercentage: false
    property real bodyWidth: 21
    property real bodyHeight: 11

    readonly property int pct: Math.max(0, Math.min(100, BatteryService.percentage))
    readonly property bool isCharging: BatteryService.charging
    readonly property bool isSaver: BatteryService.batterySaverEnabled
    readonly property bool isLow: !isCharging && pct <= 20

    readonly property color fillColor: {
        if (isCharging) return "#6DD58C";
        if (isLow) return Colors.error;
        if (isSaver) return Colors.tertiary;
        return Colors.surfaceOn;
    }

    readonly property color darkTextColor: {
        if (isCharging) return "#072110";
        if (isLow) return Colors.errorOn;
        if (isSaver) return Colors.tertiaryOn;
        return Colors.surface;
    }

    readonly property real fillWidth: Math.max(0, Math.min(capsuleBody.width, capsuleBody.width * (pct / 100.0)))

    implicitWidth: bodyWidth + 3.5
    implicitHeight: bodyHeight
    width: implicitWidth
    height: implicitHeight

    FontLoader {
        id: googleSansFlex
        source: "../fonts/GoogleSansFlex.ttf"
    }

    // Main rounded battery body
    ClippingRectangle {
        id: capsuleBody
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        width: root.bodyWidth
        height: root.bodyHeight
        radius: root.bodyHeight * 0.32
        color: Qt.alpha(root.fillColor, 0.36)

        // Flush left-to-right charge level fill
        Rectangle {
            id: fillBar
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: root.fillWidth
            color: root.fillColor

            Behavior on width {
                NumberAnimation {
                    duration: Animations.expressiveDefaultSpatialDuration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Animations.expressiveDefaultSpatialCurve
                }
            }

            Behavior on color {
                ColorAnimation {
                    duration: Animations.expressiveFastEffectsDuration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Animations.expressiveFastEffectsCurve
                }
            }
        }

        // Single solid dark percentage text with breathing room between digits
        Text {
            visible: root.showPercentage
            anchors.centerIn: parent
            text: String(root.pct)
            font.family: googleSansFlex.name
            font.pixelSize: Math.max(8, Math.round(root.bodyHeight * 0.80))
            font.weight: Font.Bold
            font.letterSpacing: 0.6
            color: root.darkTextColor
        }

        // Charging bolt icon when charging and percentage is hidden
        Item {
            visible: root.isCharging && !root.showPercentage
            anchors.centerIn: parent
            width: Math.round(root.bodyHeight * 0.78)
            height: Math.round(root.bodyHeight * 0.78)

            Image {
                id: boltSvg
                anchors.fill: parent
                visible: false
                sourceSize: Qt.size(24, 24)
                source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("bolt_fill_24dp.svg"))
            }

            MultiEffect {
                anchors.fill: boltSvg
                source: boltSvg
                autoPaddingEnabled: false
                colorization: 1.0
                colorizationColor: root.darkTextColor
            }
        }
    }

    // D-shaped positive terminal nub on the right (flat left face, rounded right face)
    Rectangle {
        anchors.left: capsuleBody.right
        anchors.leftMargin: Math.round(1.5 * Properties.displayScale)
        anchors.verticalCenter: parent.verticalCenter
        width: Math.round(2 * Properties.displayScale)
        height: root.bodyHeight * 0.50
        topLeftRadius: 0.4
        bottomLeftRadius: 0.4
        topRightRadius: 1.5
        bottomRightRadius: 1.5
        color: Qt.alpha(root.fillColor, 0.55)
    }
}
