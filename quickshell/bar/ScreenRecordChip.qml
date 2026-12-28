// bar/ScreenRecordChip.qml
import QtQuick
import Quickshell
import QtQuick.Layouts
import QtQuick.Effects
import ".."
import "../config"
import "../components"
import "../services"
Rectangle {
    id: chip

    Layout.alignment: Qt.AlignVCenter
    visible: ScreenRecordService.isActive

    readonly property int sidePad: Math.round(8 * Properties.displayScale)

    implicitHeight: Math.max(20, Math.round(Properties.pillHeight * 0.58))
    implicitWidth: visible
        ? (ScreenRecordService.isCountdown
            ? implicitHeight
            : (recRow.implicitWidth + (sidePad * 2)))
        : 0
    radius: height / 2
    clip: true

    color: ScreenRecordService.isPicking ? Colors.surfaceContainerHigh : "#C62828"

    scale: chipMouse.pressed ? 0.90 : 1.0

    Behavior on implicitWidth {
        NumberAnimation {
            duration: Animations.expressiveFastSpatialDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.expressiveFastSpatialCurve
        }
    }

    Behavior on scale {
        NumberAnimation {
            duration: Animations.expressiveFastSpatialDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.expressiveFastSpatialCurve
        }
    }

    FontLoader {
        id: googleSansFlex
        source: "../fonts/GoogleSansFlex.ttf"
    }

    TextMetrics {
        id: timerMetrics
        font.family: googleSansFlex.name
        font.pixelSize: Properties.fontLabelSmall
        font.weight: Font.DemiBold
        font.variableAxes: ({ "tnum": 1 })
        text: ScreenRecordService.elapsedSeconds >= 3600 ? "00:00:00" : "00:00"
    }

    Ripple {
        id: chipRipple
        anchors.fill: parent
        maskRadius: height / 2
        rippleColor: Qt.rgba(1, 1, 1, 0.24)
    }

    // Countdown state: optically centered digit ("3", "2", "1")
    Text {
        visible: ScreenRecordService.isCountdown
        anchors.fill: parent
        anchors.bottomMargin: Math.round(1 * Properties.displayScale)
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        text: String(ScreenRecordService.countdownRemaining)
        font.family: googleSansFlex.name
        font.pixelSize: Properties.fontLabelSmall
        font.weight: Font.DemiBold
        color: "#FFFFFF"
    }

    // Recording state: SVG icon from icons/ + fixed-width elapsed timer with equal sidePad on both ends
    Row {
        id: recRow
        visible: !ScreenRecordService.isCountdown
        anchors.centerIn: parent
        spacing: Math.round(5 * Properties.displayScale)

        Item {
            width: Math.max(Math.round(13 * Properties.displayScale), Math.round(chip.implicitHeight * 0.62))
            height: width
            anchors.verticalCenter: parent.verticalCenter

            property real pulseOpacity: 1.0
            SequentialAnimation on pulseOpacity {
                running: ScreenRecordService.isRecording
                loops: Animation.Infinite
                NumberAnimation { to: 0.45; duration: 750; easing.type: Easing.InOutSine }
                NumberAnimation { to: 1.0; duration: 750; easing.type: Easing.InOutSine }
            }

            Image {
                id: recSvg
                anchors.fill: parent
                visible: false
                smooth: true
                sourceSize: Qt.size(width * 2, height * 2)
                source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("screen_record_24dp.svg"))
            }

            MultiEffect {
                anchors.fill: recSvg
                source: recSvg
                visible: recSvg.status === Image.Ready
                opacity: parent.pulseOpacity
                autoPaddingEnabled: false
                colorization: 1.0
                colorizationColor: ScreenRecordService.isPicking ? Colors.surfaceOn : "#FFFFFF"
            }

            Rectangle {
                visible: recSvg.status !== Image.Ready
                anchors.centerIn: parent
                width: Math.round(7 * Properties.displayScale)
                height: Math.round(7 * Properties.displayScale)
                radius: Math.round(3.5 * Properties.displayScale)
                opacity: parent.pulseOpacity
                color: ScreenRecordService.isPicking ? Colors.surfaceOn : "#FFFFFF"
            }
        }

        Text {
            width: ScreenRecordService.isPicking ? implicitWidth : Math.ceil(Math.max(timerMetrics.advanceWidth, timerMetrics.boundingRect.width)) + Math.round(2 * Properties.displayScale)
            horizontalAlignment: Text.AlignHCenter
            anchors.verticalCenter: parent.verticalCenter
            text: ScreenRecordService.isPicking ? "Select window…" : ScreenRecordService.formattedDuration
            font.family: googleSansFlex.name
            font.pixelSize: Properties.fontLabelSmall
            font.weight: Font.DemiBold
            font.variableAxes: ({ "tnum": 1 })
            color: ScreenRecordService.isPicking ? Colors.surfaceOn : "#FFFFFF"
        }
    }

    MouseArea {
        id: chipMouse
        anchors.fill: parent
        hoverEnabled: true
        pressAndHoldInterval: 550
        cursorShape: Qt.PointingHandCursor
        onPressed: (m) => chipRipple.burst(m.x, m.y)
        onClicked: ScreenRecordService.toggleFloatingPill()
        onPressAndHold: {
            if (ScreenRecordService.isRecording || ScreenRecordService.isPicking) {
                ScreenRecordService.stopRecording();
            } else if (ScreenRecordService.isCountdown) {
                ScreenRecordService.cancelCountdown();
            }
        }
    }
}
