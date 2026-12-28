import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import ".."
import "../config"
import "../components"
import "../utils"


Rectangle {
    id: btnRoot

    property string text: ""
    property url iconSource: ""
    property string iconFallback: ""
    property string variant: "filled" // "filled" | "tonal" | "outlined"
    property bool blocked: false

    signal clicked()

    readonly property bool isDisabled: !enabled || blocked

    implicitHeight: Properties.pillHeight
    implicitWidth: Math.max(84, contentRow.implicitWidth + Properties.pillHeight)
    radius: height / 2

    readonly property color bgColor: {
        if (btnRoot.isDisabled) return Qt.alpha(Colors.surfaceOn, 0.12);
        if (btnRoot.variant === "filled") return Colors.primary;
        if (btnRoot.variant === "tonal") return Colors.secondaryContainer;
        return "transparent";
    }

    readonly property color fgColor: {
        if (btnRoot.isDisabled) return Colors.outline;
        if (btnRoot.variant === "filled") return Colors.primaryOn;
        if (btnRoot.variant === "tonal") return Colors.secondaryContainerOn;
        return Colors.primary;
    }

    color: bgColor
    border.width: btnRoot.variant === "outlined" ? 1 : 0
    border.color: btnRoot.isDisabled ? Colors.outlineVariant : Colors.outline

    scale: btnMouse.pressed && !btnRoot.isDisabled ? 0.97 : 1.0

    Behavior on scale {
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
        radius: parent.radius
        color: btnMouse.containsMouse && !btnRoot.isDisabled ? Qt.alpha(btnRoot.fgColor, 0.08) : "transparent"
    }

    Ripple {
        id: btnRipple
        anchors.fill: parent
        rippleColor: Qt.alpha(btnRoot.fgColor, 0.24)
    }

    RowLayout {
        id: contentRow
        anchors.centerIn: parent
        spacing: Properties.sys.grid.sm

        Item {
            visible: btnRoot.iconSource.toString().length > 0 || btnRoot.iconFallback.length > 0
            Layout.preferredWidth: Properties.sys.grid.lg
            Layout.preferredHeight: Properties.sys.grid.lg

            Image {
                id: btnIconImg
                anchors.fill: parent
                visible: false
                sourceSize: Qt.size(Math.round(32 * Properties.displayScale), Math.round(32 * Properties.displayScale))
                source: btnRoot.iconSource
            }

            MultiEffect {
                anchors.fill: btnIconImg
                source: btnIconImg
                visible: btnIconImg.status === Image.Ready
                autoPaddingEnabled: false
                colorization: 1.0
                colorizationColor: btnRoot.fgColor
            }

            Text {
                anchors.fill: parent
                visible: btnIconImg.status !== Image.Ready
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: btnRoot.iconFallback
                color: btnRoot.fgColor
                font.pixelSize: Properties.fontLabelLarge
            }
        }

        Text {
            visible: btnRoot.text.length > 0
            text: btnRoot.text
            color: btnRoot.fgColor
            font.pixelSize: Properties.fontLabelSmall
            font.weight: Font.DemiBold
        }
    }

    MouseArea {
        id: btnMouse
        anchors.fill: parent
        enabled: !btnRoot.isDisabled
        hoverEnabled: true
        cursorShape: btnRoot.isDisabled ? Qt.ArrowCursor : Qt.PointingHandCursor
        onPressed: (mouse) => btnRipple.burst(mouse.x, mouse.y)
        onClicked: {
            if (!btnRoot.isDisabled) btnRoot.clicked()
        }
    }
}
