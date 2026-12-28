// layers/pages/display/NightLightView.qml
import QtQuick
import QtQuick.Layouts
import "../../.."
import "../../../config"
import "../../../components"
import "../../../M3"
import "../../../services"
import "../../../utils"

Column {
    id: nlRoot
    property var settingsRoot: null
    width: parent ? parent.width : 540
    spacing: Properties.sys.grid.xl

    // Description paragraph
    Text {
        width: parent.width
        text: "Night Light tints your screen amber. This makes it easier to look at your screen or read in dim light, and may help you fall asleep more easily."
        color: Colors.surfaceVariantOn
        font.pixelSize: Properties.fontBodyMedium
        wrapMode: Text.WordWrap
        leftPadding: Properties.sys.grid.xs
        rightPadding: Properties.sys.grid.xs
    }

    // Hero Toggle Pill ("Use Night Light")
    Rectangle {
        width: parent.width
        height: Math.round(58 * Properties.displayScale)
        radius: height / 2
        clip: true
        color: DisplayService.nightLightEnabled
            ? (heroMouse.containsMouse ? Qt.darker(Colors.primaryContainer, 1.04) : Colors.primaryContainer)
            : (heroMouse.containsMouse ? Qt.alpha(Colors.secondary, 0.20) : Qt.alpha(Colors.secondary, 0.12))

        Behavior on color {
            ColorAnimation {
                duration: Animations.expressiveFastEffectsDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveFastEffectsCurve
            }
        }

        Ripple {
            id: heroRipple
            anchors.fill: parent
            rippleColor: DisplayService.nightLightEnabled
                ? Qt.alpha(Colors.primaryContainerOn, 0.16)
                : Qt.alpha(Colors.surfaceOn, 0.16)
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 22
            anchors.rightMargin: 16
            spacing: Properties.unionMargin

            Text {
                Layout.fillWidth: true
                text: "Use Night Light"
                color: DisplayService.nightLightEnabled ? Colors.primaryContainerOn : Colors.surfaceOn
                font.pixelSize: Properties.fontBodyMedium
                font.weight: Font.Medium
                elide: Text.ElideRight
            }

            M3Switch {
                checked: DisplayService.nightLightEnabled
                onToggled: DisplayService.nightLightEnabled = !DisplayService.nightLightEnabled
            }
        }

        MouseArea {
            id: heroMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onPressed: (mouse) => heroRipple.burst(mouse.x, mouse.y)
            onClicked: DisplayService.nightLightEnabled = !DisplayService.nightLightEnabled
        }
    }

    // Segmented Card Group: Start time, End time, Intensity
    Column {
        width: parent.width
        spacing: Properties.popupListSpacing

        // Row 0: Start time
        M3SegmentedItem {
            width: parent.width
            rowIndex: 0
            count: 3
            title: "Start time"
            subtitle: DisplayService.formatTime12(DisplayService.nightLightStartHour, DisplayService.nightLightStartMinute)
            hideIcon: true
            onClicked: {
                if (nlRoot.settingsRoot && nlRoot.settingsRoot.openTimePicker) {
                    nlRoot.settingsRoot.openTimePicker({
                        title: "Select start time",
                        hour24: DisplayService.nightLightStartHour,
                        minute: DisplayService.nightLightStartMinute,
                        onAccepted: (h24, m) => {
                            DisplayService.nightLightStartHour = h24;
                            DisplayService.nightLightStartMinute = m;
                        }
                    });
                }
            }
        }

        // Row 1: End time
        M3SegmentedItem {
            width: parent.width
            rowIndex: 1
            count: 3
            title: "End time"
            subtitle: DisplayService.formatTime12(DisplayService.nightLightEndHour, DisplayService.nightLightEndMinute)
            hideIcon: true
            onClicked: {
                if (nlRoot.settingsRoot && nlRoot.settingsRoot.openTimePicker) {
                    nlRoot.settingsRoot.openTimePicker({
                        title: "Select end time",
                        hour24: DisplayService.nightLightEndHour,
                        minute: DisplayService.nightLightEndMinute,
                        onAccepted: (h24, m) => {
                            DisplayService.nightLightEndHour = h24;
                            DisplayService.nightLightEndMinute = m;
                        }
                    });
                }
            }
        }

        // Row 2: Intensity slider
        Rectangle {
            width: parent.width
            height: Math.round(82 * Properties.displayScale)
            topLeftRadius: Properties.popupItemInnerRadius
            topRightRadius: Properties.popupItemInnerRadius
            bottomLeftRadius: Properties.popupItemOuterRadius
            bottomRightRadius: Properties.popupItemOuterRadius
            color: Qt.alpha(Colors.secondary, 0.10)

            Timer {
                id: applyTempDebounce
                interval: 80
                onTriggered: if (DisplayService.nightLightEnabled) DisplayService.applyNightLight()
            }


            ColumnLayout {
                anchors.fill: parent
                anchors.leftMargin: 18
                anchors.rightMargin: 18
                anchors.topMargin: 12
                anchors.bottomMargin: 12
                spacing: Properties.unionSpacing

                Text {
                    text: "Intensity"
                    color: Colors.surfaceOn
                    font.pixelSize: Properties.fontBodyMedium
                    font.weight: Font.Medium
                }

                M3Slider {
                    Layout.fillWidth: true
                    value: DisplayService.nightLightIntensity
                    showValue: false
                    onMoved: (newValue) => {
                        DisplayService.setNightLightIntensity(newValue);
                        applyTempDebounce.restart();
                    }
                    onWheelAdjusted: (delta) => {
                        DisplayService.setNightLightIntensity(DisplayService.nightLightIntensity + delta);
                        applyTempDebounce.restart();
                    }
                }
            }
        }
    }
}
