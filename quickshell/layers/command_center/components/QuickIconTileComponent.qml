// M3/QuickIconTileComponent.qml
import QtQuick
import QtQuick.Effects
import "../../.."
import "../../../config"
import "../../../components"
import "../../../M3"

Rectangle {
    id: iconTileRoot

    property url iconSource: ""
    property string iconFallback: ""
    property bool checked: false
    property bool blocked: false
    property real activeRadius: Properties.sys.shape.largeIncreased

    readonly property bool pressed: tileMouse.pressed && !blocked
    readonly property real blockedOpacity: iconTileRoot.blocked ? 0.38 : 1.0
    readonly property color blockedBgColor: iconTileRoot.blocked
        ? Qt.alpha(Colors.surfaceContainer, Properties.transparency)
        : (checked ? Colors.primary : Qt.alpha(Colors.surfaceContainerHigh, Properties.transparency))
    readonly property color fgColor: iconTileRoot.blocked
        ? Colors.outline
        : (iconTileRoot.checked ? Colors.primaryOn : Colors.surfaceOn)

    signal clicked()
    signal pressAndHold()

    implicitWidth: Properties.sys.grid.unit64 + Properties.sys.grid.micro
    implicitHeight: Properties.sys.grid.unit64 + Properties.sys.grid.micro

    // Change from a circle to a rounded square when active.
    radius: (checked && !blocked) ? activeRadius : (Math.min(implicitWidth, implicitHeight) / 2)
    clip: true

    color: iconTileRoot.blockedBgColor
    opacity: iconTileRoot.blockedOpacity

    Behavior on radius {
        NumberAnimation {
            duration: Animations.expressiveFastSpatialDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.expressiveFastSpatialCurve
        }
    }

    Behavior on color {
        ColorAnimation {
            duration: Animations.expressiveFastEffectsDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.expressiveFastEffectsCurve
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: iconTileRoot.radius
        color: tileMouse.containsMouse && !iconTileRoot.blocked
            ? Qt.alpha(iconTileRoot.fgColor, 0.08)
            : "transparent"

        Behavior on color {
            ColorAnimation {
                duration: Animations.expressiveFastEffectsDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveFastEffectsCurve
            }
        }
    }

    Ripple {
        id: ripple
        anchors.fill: parent
        maskRadius: iconTileRoot.radius
        rippleColor: Qt.alpha(iconTileRoot.fgColor, 0.22)
    }

    Item {
        anchors.centerIn: parent
        width: Properties.sys.grid.unit24
        height: Properties.sys.grid.unit24

        Image {
            id: iconImg
            anchors.fill: parent
            visible: false
            smooth: true
            source: iconTileRoot.iconSource
            sourceSize: Qt.size(width * 2, height * 2)
        }

        MultiEffect {
            anchors.fill: iconImg
            source: iconImg
            visible: iconImg.status === Image.Ready
            autoPaddingEnabled: false
            colorization: 1.0
            colorizationColor: iconTileRoot.fgColor
        }

        Text {
            anchors.fill: parent
            visible: iconImg.status !== Image.Ready
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            text: iconTileRoot.iconFallback
            color: iconTileRoot.fgColor
            font.pixelSize: Properties.sys.typescale.titleLarge
        }
    }

    MouseArea {
        id: tileMouse
        anchors.fill: parent
        hoverEnabled: true
        enabled: !iconTileRoot.blocked
        cursorShape: Qt.PointingHandCursor
        pressAndHoldInterval: 500

        onPressed: (mouse) => { if (!iconTileRoot.blocked) ripple.burst(mouse.x, mouse.y) }
        onPressAndHold: { if (!iconTileRoot.blocked) iconTileRoot.pressAndHold() }
        onClicked: { if (!iconTileRoot.blocked) iconTileRoot.clicked() }
    }
}
