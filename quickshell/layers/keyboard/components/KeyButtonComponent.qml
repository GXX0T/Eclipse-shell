// M3/KeyButtonComponent.qml
import QtQuick
import QtQuick.Effects
import "../../.."
import "../../../config"
import "../../../components"
import "../../../M3"
import "../../../utils"

Rectangle {
    id: keyRoot

    property string label: ""
    property string hintLabel: ""
    property var variants: []
    property url iconSource: ""
    property real iconSize: Properties.sys.grid.xl
    property real fontSize: 0

    // "normal" | "action" | "pillAction" | "primaryCircle" | "space"
    property string variant: "normal"
    property bool active: false
    property bool autoRepeat: false
    property bool lightweight: false
    property bool blocked: false

    signal clicked()
    signal longPressed()
    signal popupStarted(var keyItem, var items)
    signal popupMoved(real sceneX)
    signal popupCommitted()

    readonly property bool isPill: variant === "pillAction" || variant === "primaryCircle"
    readonly property color fillColor: {
        if (variant === "primaryCircle") {
            return keyMouse.pressed ? Qt.darker(Colors.primary, 1.12) : Colors.primary;
        }
        if (active) {
            return keyMouse.pressed ? Qt.darker(Colors.primary, 1.12) : Colors.primary;
        }
        if (variant === "action" || variant === "pillAction") {
            return keyMouse.pressed
                ? Qt.tint(Colors.secondaryContainer, Qt.alpha(Colors.surfaceOn, 0.14))
                : Colors.secondaryContainer;
        }
        return keyMouse.pressed
            ? Qt.tint(Colors.surfaceContainerHighest, Qt.alpha(Colors.surfaceOn, 0.14))
            : Colors.surfaceContainerHigh;
    }

    readonly property color contentColor: {
        if (variant === "primaryCircle" || active) return Colors.primaryOn;
        if (variant === "action" || variant === "pillAction") return Colors.secondaryContainerOn;
        return Colors.surfaceOn;
    }

    implicitHeight: 46
    height: implicitHeight
    radius: isPill ? (height / 2) : (keyMouse.pressed ? 14 : 10)
    antialiasing: true
    color: fillColor
    opacity: keyRoot.blocked ? 0.38 : 1.0

    scale: keyMouse.pressed ? 0.94 : 1.0
    Behavior on scale {
        enabled: !keyRoot.lightweight
        NumberAnimation {
            duration: 90
            easing.type: Easing.OutQuad
        }
    }

    Behavior on radius {
        enabled: !keyRoot.lightweight
        NumberAnimation {
            duration: 100
            easing.type: Easing.OutCubic
        }
    }

    Behavior on color {
        enabled: !keyRoot.lightweight
        ColorAnimation {
            duration: 90
        }
    }

    // Keep the ripple inside the rounded button.
    Rectangle {
        anchors.fill: parent
        radius: keyRoot.radius
        color: "transparent"
        clip: true
        visible: !keyRoot.lightweight

        Ripple {
            id: keyRipple
            anchors.fill: parent
            rippleColor: Qt.alpha(keyRoot.contentColor, 0.18)
        }
    }

    // Optional top-right secondary symbol hint
    Text {
        visible: keyRoot.hintLabel.length > 0 && keyRoot.iconSource.toString() === ""
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.topMargin: 3
        anchors.rightMargin: 5
        text: keyRoot.hintLabel
        font.pixelSize: 10
        font.weight: Font.Medium
        color: Qt.alpha(keyRoot.contentColor, 0.62)
    }

    // Main center label
    Text {
        visible: keyRoot.label.length > 0 && keyRoot.iconSource.toString() === ""
        anchors.centerIn: parent
        anchors.verticalCenterOffset: keyRoot.hintLabel.length > 0 ? Properties.sys.grid.micro : 0
        text: keyRoot.label
        font.pixelSize: keyRoot.fontSize > 0
            ? keyRoot.fontSize
            : (keyRoot.variant === "space" ? 13 : (keyRoot.label.length > 1 ? 14 : 20))
        font.weight: keyRoot.variant === "space" ? Font.Medium : Font.Normal
        color: keyRoot.variant === "space" ? Qt.alpha(keyRoot.contentColor, 0.65) : keyRoot.contentColor
    }

    // Optional center SVG icon
    Item {
        visible: keyRoot.iconSource.toString() !== ""
        anchors.centerIn: parent
        width: keyRoot.iconSize
        height: keyRoot.iconSize

        Image {
            id: keySvg
            anchors.fill: parent
            visible: false
            smooth: true
            sourceSize: Qt.size(keyRoot.iconSize * 3, keyRoot.iconSize * 3)
            source: keyRoot.iconSource
        }

        MultiEffect {
            anchors.fill: keySvg
            source: keySvg
            autoPaddingEnabled: false
            colorization: 1.0
            colorizationColor: keyRoot.contentColor
            enabled: !keyRoot.lightweight
        }
    }

    Timer {
        id: repeatDelayTimer
        interval: 420
        repeat: false
        onTriggered: repeatTickTimer.start()
    }

    Timer {
        id: repeatTickTimer
        interval: 65
        repeat: true
        onTriggered: keyRoot.clicked()
    }

    MouseArea {
        id: keyMouse
        anchors.fill: parent
        enabled: !keyRoot.blocked
        cursorShape: Qt.PointingHandCursor
        pressAndHoldInterval: 340
        property bool popupOpen: false

        onPressed: (m) => {
            popupOpen = false;
            keyRipple.burst(m.x, m.y);
            if (keyRoot.autoRepeat) {
                repeatDelayTimer.restart();
            }
        }
        onPositionChanged: (m) => {
            if (popupOpen) {
                const pt = keyMouse.mapToItem(null, m.x, m.y);
                keyRoot.popupMoved(pt.x);
            }
        }
        onReleased: {
            repeatDelayTimer.stop();
            repeatTickTimer.stop();
            if (popupOpen) {
                popupOpen = false;
                keyRoot.popupCommitted();
            } else {
                keyRoot.clicked();
            }
        }
        onCanceled: {
            repeatDelayTimer.stop();
            repeatTickTimer.stop();
            if (popupOpen) {
                popupOpen = false;
                keyRoot.popupCommitted();
            }
        }
        onPressAndHold: {
            if (keyRoot.autoRepeat) return;
            if (keyRoot.variants && keyRoot.variants.length > 0) {
                popupOpen = true;
                keyRoot.popupStarted(keyRoot, keyRoot.variants);
                const pt = keyMouse.mapToItem(null, keyMouse.mouseX, keyMouse.mouseY);
                keyRoot.popupMoved(pt.x);
            } else {
                keyRoot.longPressed();
            }
        }
    }
}
