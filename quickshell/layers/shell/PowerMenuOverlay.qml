// layers/shell/PowerMenuOverlay.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import "../.."
import "../../config"
import "../../components"
import "../../services"
PanelWindow {
    id: root

    readonly property bool isOpen: Properties.powerMenuOpen

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "quickshell:power-menu"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: isOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    color: "transparent"

    visible: isOpen || closeTimer.running

    Timer {
        id: closeTimer
        interval: Animations.expressiveFastEffectsDuration
    }

    onIsOpenChanged: {
        if (isOpen) {
            closeTimer.stop();
            keyScope.forceActiveFocus();
        } else {
            closeTimer.restart();
        }
    }

    FontLoader {
        id: googleSansFlex
        source: "../../fonts/GoogleSansFlex.ttf"
    }

    FocusScope {
        id: keyScope
        anchors.fill: parent
        focus: true

        Keys.onEscapePressed: Properties.powerMenuOpen = false

        // Dim the background.
        Rectangle {
            anchors.fill: parent
            color: Colors.scrim ?? "#000000"
            opacity: root.isOpen ? 0.52 : 0.0

            Behavior on opacity {
                NumberAnimation {
                    duration: Animations.expressiveFastEffectsDuration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Animations.expressiveFastEffectsCurve
                }
            }

            MouseArea {
                anchors.fill: parent
                onClicked: Properties.powerMenuOpen = false
            }
        }

        // Centered power menu.
        Rectangle {
            id: menuCard
            anchors.centerIn: parent
            width: gridLayout.implicitWidth + 56
            height: gridLayout.implicitHeight + 52
            radius: 32
            color: Qt.alpha(Colors.surfaceContainerHigh, 0.92)
            border.width: 1
            border.color: Qt.alpha(Colors.outlineVariant, 0.25)
            opacity: root.isOpen ? 1.0 : 0.0
            scale: root.isOpen ? 1.0 : 0.88

            Behavior on opacity {
                NumberAnimation {
                    duration: Animations.expressiveFastEffectsDuration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Animations.expressiveFastEffectsCurve
                }
            }

            Behavior on scale {
                NumberAnimation {
                    duration: Animations.expressiveDefaultSpatialDuration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Animations.expressiveDefaultSpatialCurve
                }
            }

            MouseArea {
                anchors.fill: parent
                onClicked: {}
            }

            GridLayout {
                id: gridLayout
                anchors.centerIn: parent
                columns: 2
                columnSpacing: 28
                rowSpacing: 24

                // Sign out.
                PowerActionTile {
                    label: "Sign out"
                    iconName: "logout_24dp.svg"
                    isHero: true
                    onTriggered: {
                        Properties.powerMenuOpen = false;
                        Quickshell.execDetached([
                            "sh", "-c",
                            "hyprctl dispatch exit >/dev/null 2>&1 || loginctl terminate-user \"$USER\""
                        ]);
                    }
                }

                // 2. Lock
                PowerActionTile {
                    label: "Lock"
                    iconName: "lock_fill_24dp.svg"
                    onTriggered: {
                        Properties.powerMenuOpen = false;
                        LockService.lock();
                    }
                }

                // 3. Power off
                PowerActionTile {
                    label: "Power off"
                    iconName: "power_settings_new_24dp.svg"
                    onTriggered: {
                        Properties.powerMenuOpen = false;
                        Quickshell.execDetached(["systemctl", "poweroff"]);
                    }
                }

                // 4. Restart
                PowerActionTile {
                    label: "Restart"
                    iconName: "restart_alt_24dp.svg"
                    onTriggered: {
                        Properties.powerMenuOpen = false;
                        Quickshell.execDetached(["systemctl", "reboot"]);
                    }
                }
            }
        }
    }

    component PowerActionTile: Column {
        id: tileRoot
        property string label: ""
        property string iconName: ""
        property bool isHero: false
        signal triggered()

        spacing: 10
        Layout.alignment: Qt.AlignHCenter

        readonly property color circleFill: isHero
            ? Colors.error
            : Colors.surfaceContainerHighest
        readonly property color glyphTint: isHero
            ? Colors.errorOn
            : Colors.surfaceOn

        Rectangle {
            id: circleBtn
            anchors.horizontalCenter: parent.horizontalCenter
            width: 88
            height: 88
            radius: 44
            clip: true
            color: tileMouse.containsMouse
                ? Qt.tint(tileRoot.circleFill, Qt.alpha(tileRoot.glyphTint, 0.10))
                : tileRoot.circleFill
            scale: tileMouse.pressed ? 0.93 : 1.0

            Behavior on color {
                ColorAnimation {
                    duration: Animations.expressiveFastEffectsDuration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Animations.expressiveFastEffectsCurve
                }
            }

            Behavior on scale {
                NumberAnimation {
                    duration: Animations.expressiveFastSpatialDuration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Animations.expressiveFastSpatialCurve
                }
            }

            Ripple {
                id: tileRipple
                anchors.fill: parent
                maskRadius: 44
                rippleColor: Qt.alpha(tileRoot.glyphTint, 0.22)
            }

            Item {
                anchors.centerIn: parent
                width: 28
                height: 28

                Image {
                    id: iconSvg
                    anchors.fill: parent
                    visible: false
                    sourceSize: Qt.size(56, 56)
                    source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + (tileRoot.iconName))
                }

                MultiEffect {
                    anchors.fill: iconSvg
                    source: iconSvg
                    visible: iconSvg.status === Image.Ready
                    autoPaddingEnabled: false
                    colorization: 1.0
                    colorizationColor: tileRoot.glyphTint
                }
            }

            MouseArea {
                id: tileMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onPressed: (m) => tileRipple.burst(m.x, m.y)
                onClicked: tileRoot.triggered()
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: tileRoot.label
            font.family: googleSansFlex.name
            font.pixelSize: Properties.fontTitleSmall
            font.weight: Font.Medium
            color: Colors.surfaceOn
        }
    }
}
