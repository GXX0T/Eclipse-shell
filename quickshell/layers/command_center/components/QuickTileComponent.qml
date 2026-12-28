// M3/QuickTileComponent.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import "../../.."
import "../../../config"
import "../../../components"
import "../../../M3"

Rectangle {
    id: tileRoot

    property string title: ""
    property string subtitle: ""
    property url iconSource: ""
    property string iconFallback: ""
    property bool checked: false
    property bool splitToggle: true
    property bool filledWhenActive: false
    property bool blocked: false

    readonly property bool pressed: (bodyMouse.pressed || iconMouse.pressed) && !blocked

    signal clicked()
    signal toggled()
    signal pressAndHold()

    readonly property bool isSolidFill: checked && filledWhenActive && !blocked
    readonly property color fgColor: blocked
        ? Colors.outline
        : (isSolidFill ? Colors.primaryOn : Colors.surfaceOn)
    readonly property color subFgColor: blocked
        ? Colors.outline
        : (isSolidFill ? Qt.alpha(Colors.primaryOn, 0.85) : (checked ? Colors.primary : Colors.surfaceVariantOn))
    readonly property real blockedOpacity: tileRoot.blocked ? 0.38 : 1.0
    readonly property color blockedBgColor: tileRoot.blocked
        ? Qt.alpha(Colors.surfaceContainer, Properties.transparency)
        : (isSolidFill ? Colors.primary : Qt.alpha(Colors.surfaceContainerHigh, Properties.transparency))

    readonly property real activeRadius: Properties.sys.shape.largeIncreased
    readonly property real inactiveRadius: implicitHeight / 2

    implicitHeight: Properties.sys.grid.unit64 + Properties.sys.grid.micro
    implicitWidth: Math.round(implicitHeight * 1.5)

    // Shape changes from a pill to a rounded square when active.
    radius: (checked && !blocked) ? activeRadius : inactiveRadius
    clip: true
    opacity: tileRoot.blockedOpacity
    color: tileRoot.blockedBgColor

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

    FontLoader {
        id: googleSansFlex
        source: "../../../fonts/GoogleSansFlex.ttf"
    }

    Rectangle {
        anchors.fill: parent
        radius: tileRoot.radius
        color: (!tileRoot.blocked && (bodyMouse.containsMouse || iconMouse.containsMouse))
            ? Qt.alpha(tileRoot.fgColor, 0.08)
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
        id: tileRipple
        anchors.fill: parent
        maskRadius: tileRoot.radius
        rippleColor: Qt.alpha(tileRoot.isSolidFill ? Colors.primaryOn : (tileRoot.checked ? Colors.primary : Colors.surfaceOn), 0.16)
        enabled: !tileRoot.blocked
    }

    MouseArea {
        id: bodyMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        pressAndHoldInterval: 500
        enabled: !tileRoot.blocked

        onPressed: (mouse) => tileRipple.burst(mouse.x, mouse.y)
        onPressAndHold: tileRoot.pressAndHold()
        onClicked: {
            if (tileRoot.splitToggle) tileRoot.clicked();
            else tileRoot.toggled();
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Properties.unionPadding
        anchors.rightMargin: Properties.unionPadding + Properties.sys.grid.micro
        spacing: Properties.unionPadding

        Rectangle {
            id: iconCircle
            readonly property bool isActiveSquircle: tileRoot.checked && !tileRoot.isSolidFill && !tileRoot.blocked
            readonly property real badgeFullWidth: Math.max(
                Properties.sys.grid.unit24,
                tileRoot.implicitHeight - (Properties.unionPadding * 2)
            )
            readonly property real badgeDynamicHeight: Math.max(
                Properties.sys.grid.unit20,
                tileRoot.height - (Properties.unionPadding * 2)
            )

            Layout.preferredWidth: badgeFullWidth
            Layout.preferredHeight: badgeDynamicHeight
            // Inner radius for the active and inactive states.
            radius: isActiveSquircle
                ? Properties.sys.shape.innerRadius(tileRoot.activeRadius, Properties.unionPadding)
                : (badgeFullWidth / 2)
            clip: true
            color: tileRoot.blocked
                ? Qt.alpha(Colors.surfaceContainerHighest, Properties.transparency)
                : (tileRoot.isSolidFill
                    ? "transparent"
                    : (tileRoot.checked ? Colors.primary : Qt.alpha(Colors.surfaceContainerHighest, Properties.transparency)))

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

            Ripple {
                id: iconRipple
                anchors.fill: parent
                maskRadius: iconCircle.radius
                rippleColor: Qt.alpha(tileRoot.checked ? Colors.primaryOn : Colors.surfaceOn, 0.22)
                enabled: !tileRoot.blocked
            }

            Item {
                anchors.centerIn: parent
                width: Properties.sys.grid.unit24
                height: Properties.sys.grid.unit24

                Image {
                    id: tileIconImg
                    anchors.fill: parent
                    visible: false
                    smooth: true
                    source: tileRoot.iconSource
                    sourceSize: Qt.size(width * 2, height * 2)
                }

                MultiEffect {
                    anchors.fill: tileIconImg
                    source: tileIconImg
                    visible: tileIconImg.status === Image.Ready
                    autoPaddingEnabled: false
                    colorization: 1.0
                    colorizationColor: tileRoot.blocked
                        ? Colors.outline
                        : (tileRoot.checked ? Colors.primaryOn : Colors.surfaceOn)
                }

                Text {
                    anchors.fill: parent
                    visible: tileIconImg.status !== Image.Ready
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: tileRoot.iconFallback
                    color: tileRoot.blocked
                        ? Colors.outline
                        : (tileRoot.checked ? Colors.primaryOn : Colors.surfaceOn)
                    font.pixelSize: Properties.sys.typescale.titleMedium
                }
            }

            MouseArea {
                id: iconMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                pressAndHoldInterval: 500
                enabled: !tileRoot.blocked

                onPressed: (mouse) => iconRipple.burst(mouse.x, mouse.y)
                onPressAndHold: tileRoot.pressAndHold()
                onClicked: tileRoot.toggled()
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: Properties.sys.grid.micro

            Text {
                Layout.fillWidth: true
                text: tileRoot.title
                font.family: googleSansFlex.name
                font.pixelSize: Properties.sys.typescale.titleSmall
                font.weight: Properties.sys.typescale.weightEmphasized
                color: tileRoot.fgColor
                elide: Text.ElideRight
            }

            Text {
                Layout.fillWidth: true
                visible: text !== ""
                text: tileRoot.subtitle
                font.family: googleSansFlex.name
                font.pixelSize: Properties.sys.typescale.bodySmall
                font.weight: Properties.sys.typescale.weightRegular
                color: tileRoot.subFgColor
                elide: Text.ElideRight
            }
        }
    }
}
