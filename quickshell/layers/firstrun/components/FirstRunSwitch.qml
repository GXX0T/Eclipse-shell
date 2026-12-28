import QtQuick
import Quickshell
import QtQuick.Effects
import "../../../config"
Rectangle {
    id: root

    property bool checked: false
    property bool blocked: false
    property string mode: "icon"
    property url checkedIconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("check_24dp.svg"))
    property url uncheckedIconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("close_24dp.svg"))

    signal toggled()

    readonly property bool isIconMode: mode === "icon"

    implicitWidth: Properties.switchWidth
    implicitHeight: Properties.switchHeight
    radius: height / 2
    opacity: (root.enabled && !root.blocked) ? 1.0 : 0.38

    color: root.checked ? "#4B83F2" : "#1B2030"
    border.width: root.checked ? 0 : Properties.sys.grid.micro
    border.color: "#8E918F"

    Behavior on opacity {
        NumberAnimation {
            duration: Animations.expressiveFastEffectsDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.expressiveFastEffectsCurve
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
        width: root.height * 1.35
        height: width
        radius: width / 2
        anchors.centerIn: thumbSlot
        color: root.checked
               ? Qt.alpha("#4B83F2", mouseArea.pressed ? 0.16 : (mouseArea.containsMouse ? 0.08 : 0.0))
               : Qt.alpha("#E3E8F8", mouseArea.pressed ? 0.14 : (mouseArea.containsMouse ? 0.08 : 0.0))

        Behavior on color {
            ColorAnimation {
                duration: Animations.expressiveFastEffectsDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveFastEffectsCurve
            }
        }
    }

    Item {
        id: thumbSlot
        width: root.height
        height: root.height
        anchors.verticalCenter: parent.verticalCenter
        x: root.checked ? (root.width - root.height) : 0

        Behavior on x {
            NumberAnimation {
                duration: 180
                easing.type: Easing.BezierSpline
                easing.bezierCurve: [0.34, 1.32, 0.24, 1.00, 1.0, 1.0]
            }
        }

        Rectangle {
            id: thumb
            anchors.centerIn: parent

            readonly property real targetSize: {
                if (mouseArea.pressed) return root.height * 0.84;
                if (root.isIconMode) return Properties.switchHandleOn;
                return root.checked ? Properties.switchHandleOn : Properties.switchHandleOff;
            }

            width: targetSize
            height: targetSize
            radius: width / 2
            color: root.checked ? "#091838" : "#A6B0CC"

            Behavior on width {
                NumberAnimation {
                    duration: Animations.expressiveFastSpatialDuration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Animations.expressiveFastSpatialCurve
                }
            }

            Behavior on height {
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

            Item {
                anchors.centerIn: parent
                visible: root.isIconMode
                width: Math.round(thumb.width * 0.66)
                height: width

                Image {
                    id: thumbIconImg
                    anchors.fill: parent
                    visible: false
                    smooth: true
                    sourceSize: Qt.size(width * 2, height * 2)
                    source: root.checked ? root.checkedIconSource : root.uncheckedIconSource
                }

                MultiEffect {
                    anchors.fill: thumbIconImg
                    source: thumbIconImg
                    visible: thumbIconImg.status === Image.Ready
                    autoPaddingEnabled: false
                    colorization: 1.0
                    colorizationColor: root.checked ? "#8AB4F8" : "#1B2030"
                }
            }
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        enabled: root.enabled && !root.blocked
        hoverEnabled: true
        cursorShape: (root.enabled && !root.blocked) ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: root.toggled()
    }
}
