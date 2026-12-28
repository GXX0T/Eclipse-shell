// M3/ClockDialComponent.qml
import QtQuick
import "../../.."
import "../../../config"
import "../../../M3"

Item {
    id: dial

    property bool minuteMode: false
    property int hour12: 12
    property int minute: 0
    property bool blocked: false

    signal hourPicked(int hour12)
    signal minutePicked(int minute)
    signal interactionFinished()

    implicitWidth: Properties.m3ClockDialImplicitWidth
    implicitHeight: Properties.m3ClockDialImplicitHeight

    readonly property real cx: width / 2
    readonly property real cy: height / 2
    readonly property real numberRadius: Properties.m3ClockDialNumberRadius
    readonly property real targetAngleDeg: minuteMode
        ? (minute * 6)
        : ((hour12 % 12) * 30)
    property real activeAngleDeg: targetAngleDeg

    Behavior on activeAngleDeg {
        RotationAnimation {
            duration: 140
            direction: RotationAnimation.Shortest
            easing.type: Easing.OutCubic
        }
    }

    readonly property real activeAngleRad: (activeAngleDeg - 90) * Math.PI / 180.0
    readonly property real puckX: cx + Math.cos(activeAngleRad) * numberRadius
    readonly property real puckY: cy + Math.sin(activeAngleRad) * numberRadius

    function pad2(n) {
        return n < 10 ? ("0" + n) : ("" + n);
    }

    FontLoader {
        id: googleSansFlex
        source: "../../../fonts/GoogleSansFlex.ttf"
    }

    // Circular Clock Face
    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: Colors.surfaceContainerHighest
    }

    // Center Dot
    Rectangle {
        width: Math.round(8 * Properties.displayScale)
        height: Math.round(8 * Properties.displayScale)
        radius: width / 2
        color: Colors.primary
        x: dial.cx - width / 2
        y: dial.cy - height / 2
        z: 2
    }

    // Clock Hand Line
    Rectangle {
        width: Math.round(2 * Properties.displayScale)
        height: dial.numberRadius
        color: Colors.primary
        x: dial.cx - 1
        y: dial.cy - dial.numberRadius
        transformOrigin: Item.Bottom
        rotation: dial.activeAngleDeg
        z: 1
    }

    // Circular Selector Puck
    Rectangle {
        width: Properties.m3ClockDialButtonSize
        height: Properties.m3ClockDialButtonSize
        radius: Properties.m3ClockDialButtonRadius
        color: Colors.primary
        x: dial.puckX - 22
        y: dial.puckY - 22
        z: 2
    }

    // 12 Dial Numbers (Hours 1..12 or Minutes 00..55)
    Repeater {
        model: 12

        Item {
            required property int index
            readonly property int displayNum: dial.minuteMode
                ? (index * 5)
                : (index === 0 ? 12 : index)
            readonly property string labelText: dial.minuteMode
                ? dial.pad2(displayNum)
                : ("" + displayNum)
            readonly property real angleRad: (index * 30 - 90) * Math.PI / 180.0
            readonly property bool isSelected: dial.minuteMode
                ? (dial.minute === displayNum)
                : (dial.hour12 === displayNum)

            width: Properties.m3ClockDialHoverSize
            height: Properties.m3ClockDialHoverSize
            x: dial.cx + Math.cos(angleRad) * dial.numberRadius - 20
            y: dial.cy + Math.sin(angleRad) * dial.numberRadius - 20
            z: 3

            Text {
                anchors.centerIn: parent
                text: parent.labelText
                font.family: googleSansFlex.name
                font.pixelSize: Properties.fontBodyMedium
                font.weight: parent.isSelected ? Font.Bold : Font.Normal
                color: parent.isSelected ? Colors.primaryOn : Colors.surfaceOn
            }
        }
    }

    // Interactive Click & Drag Scrubber
    MouseArea {
        anchors.fill: parent
        z: 4
        enabled: !dial.blocked
        cursorShape: dial.blocked ? Qt.ArrowCursor : Qt.PointingHandCursor

        function updateFromPos(mx, my) {
            const dx = mx - dial.cx;
            const dy = my - dial.cy;
            let deg = Math.atan2(dy, dx) * 180.0 / Math.PI + 90.0;
            if (deg < 0) deg += 360.0;

            if (dial.minuteMode) {
                dial.minutePicked(Math.round(deg / 6.0) % 60);
            } else {
                let h = Math.round(deg / 30.0) % 12;
                if (h === 0) h = 12;
                dial.hourPicked(h);
            }
        }

        onPressed: (mouse) => updateFromPos(mouse.x, mouse.y)
        onPositionChanged: (mouse) => {
            if (pressed) updateFromPos(mouse.x, mouse.y);
        }
        onReleased: dial.interactionFinished()
    }
}
