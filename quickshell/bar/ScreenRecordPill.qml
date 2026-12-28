// bar/ScreenRecordPill.qml

import QtQuick
import Quickshell
import QtQuick.Layouts
import QtQuick.Effects
import ".."
import "../config"
import "../components"
import "../M3"
import "../services"
Rectangle {
    id: pill

    property var parentWindow: null

    visible: ScreenRecordService.floatingPillVisible
    implicitWidth: pillRow.implicitWidth + Math.round(8 * Properties.displayScale)
    implicitHeight: Properties.pillHeight
    radius: height / 2
    antialiasing: true
    color: Qt.alpha(Colors.surfaceContainer, Properties.transparency)

    readonly property int btnSize: Math.max(Math.round(24 * Properties.displayScale), Properties.pillHeight - Math.round(8 * Properties.displayScale))

    Behavior on implicitWidth {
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
        id: startCountdownMetrics
        font.family: googleSansFlex.name
        font.pixelSize: Properties.fontLabelMedium
        font.weight: Font.DemiBold
        text: "Start (8)"
    }

        RowLayout {
        id: pillRow
        anchors.centerIn: parent
        spacing: Math.round(6 * Properties.displayScale)

        // 1. Circular Close / Hide ("×") Button

        Rectangle {
            Layout.preferredWidth: pill.btnSize
            Layout.preferredHeight: pill.btnSize
            radius: width / 2
            clip: true
            color: closeMouse.containsMouse
            ? Qt.tint(Colors.surfaceContainerHigh, Qt.alpha(Colors.surfaceOn, 0.08))
            : Colors.surfaceContainerHigh

            Ripple {
                id: closeRipple
                anchors.fill: parent
                maskRadius: width / 2
                rippleColor: Qt.alpha(Colors.surfaceOn, 0.16)
            }

            Item {
                anchors.centerIn: parent
                width: Math.round(15 * Properties.displayScale)
                height: Math.round(15 * Properties.displayScale)

                Image {
                    id: closeSvg
                    anchors.fill: parent
                    visible: false
                    smooth: true
                    sourceSize: Qt.size(Math.round(30 * Properties.displayScale), Math.round(30 * Properties.displayScale))
                    source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("close_24dp.svg"))
                }

                MultiEffect {
                    anchors.fill: closeSvg
                    source: closeSvg
                    autoPaddingEnabled: false
                    colorization: 1.0
                    colorizationColor: Colors.surfaceOn
                }
            }

            MouseArea {
                id: closeMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onPressed: (m) => closeRipple.burst(m.x, m.y)
                onClicked: {
                    if (ScreenRecordService.isCountdown) {
                        ScreenRecordService.cancelCountdown();
                    } else {
                        ScreenRecordService.dismissFloatingPill();
                    }
                }
            }
        }

        // 2. Circular Capture Options Gear Button

        Rectangle {
            Layout.preferredWidth: pill.btnSize
            Layout.preferredHeight: pill.btnSize
            radius: width / 2
            clip: true
            color: recMenuPopup.open
            ? Colors.primaryContainer
            : (gearMouse.containsMouse
                ? Qt.tint(Colors.surfaceContainerHigh, Qt.alpha(Colors.surfaceOn, 0.08))
                : Colors.surfaceContainerHigh)

            Ripple {
                id: gearRipple
                anchors.fill: parent
                maskRadius: width / 2
                rippleColor: Qt.alpha(Colors.surfaceOn, 0.16)
            }

            Item {
                anchors.centerIn: parent
                width: Math.round(16 * Properties.displayScale)
                height: Math.round(16 * Properties.displayScale)

                Image {
                    id: gearSvg
                    anchors.fill: parent
                    visible: false
                    smooth: true
                    sourceSize: Qt.size(Math.round(32 * Properties.displayScale), Math.round(32 * Properties.displayScale))
                    source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("settings_24dp.svg"))
                }

                MultiEffect {
                    anchors.fill: gearSvg
                    source: gearSvg
                    autoPaddingEnabled: false
                    colorization: 1.0
                    colorizationColor: recMenuPopup.open ? Colors.primaryContainerOn : Colors.surfaceOn
                }
            }

            MouseArea {
                id: gearMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onPressed: (m) => gearRipple.burst(m.x, m.y)
                onClicked: recMenuPopup.toggle()
            }
        }

        // 3. Primary Action Pill ("Start" or "Stop")

        Rectangle {
            Layout.preferredWidth: actionRow.implicitWidth + Math.round(20 * Properties.displayScale)
            Layout.preferredHeight: pill.btnSize
            radius: height / 2
            clip: true
            color: Colors.primary

            scale: actionMouse.pressed ? 0.96 : 1.0

            Behavior on scale {
                NumberAnimation {
                    duration: Animations.expressiveFastSpatialDuration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Animations.expressiveFastSpatialCurve
                }
            }

            Ripple {
                id: actionRipple
                anchors.fill: parent
                maskRadius: height / 2
                rippleColor: Qt.alpha(Colors.primaryOn, 0.24)
            }

            Row {
                id: actionRow
                anchors.centerIn: parent
                spacing: Math.round(6 * Properties.displayScale)

                Item {
                    width: Math.round(15 * Properties.displayScale)
                    height: Math.round(15 * Properties.displayScale)
                    anchors.verticalCenter: parent.verticalCenter

                    // Stop square when recording

                        Rectangle {
                            visible: ScreenRecordService.isRecording || ScreenRecordService.isPicking
                            anchors.centerIn: parent
                            width: Math.round(9 * Properties.displayScale)
                            height: Math.round(9 * Properties.displayScale)
                            radius: Math.round(2 * Properties.displayScale)
                            color: Colors.primaryOn
                        }

                    // SVG icon from icons/ when ready

                        Image {
                            id: actionRecSvg
                            anchors.fill: parent
                            visible: false
                            smooth: true
                            sourceSize: Qt.size(Math.round(30 * Properties.displayScale), Math.round(30 * Properties.displayScale))
                            source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("screen_record_24dp.svg"))
                        }

                    MultiEffect {
                        anchors.fill: actionRecSvg
                        source: actionRecSvg
                        visible: !ScreenRecordService.isRecording && !ScreenRecordService.isPicking && actionRecSvg.status === Image.Ready
                        autoPaddingEnabled: false
                        colorization: 1.0
                        colorizationColor: Colors.primaryOn
                    }

                    Rectangle {
                        visible: !ScreenRecordService.isRecording && !ScreenRecordService.isPicking && actionRecSvg.status !== Image.Ready
                        anchors.centerIn: parent
                        width: Math.round(6 * Properties.displayScale)
                        height: Math.round(6 * Properties.displayScale)
                        radius: Math.round(3 * Properties.displayScale)
                        color: Colors.primaryOn
                    }
                }

                Text {
                    width: ScreenRecordService.isCountdown ? Math.ceil(startCountdownMetrics.advanceWidth) : implicitWidth
                    horizontalAlignment: Text.AlignHCenter
                    anchors.verticalCenter: parent.verticalCenter
                    text: {
                        if (ScreenRecordService.isPicking) return "Cancel";
                        if (ScreenRecordService.isRecording) return "Stop";
                        if (ScreenRecordService.isCountdown) return "Start (" + ScreenRecordService.countdownRemaining + ")";
                        return "Start";
                    }
                    font.family: googleSansFlex.name
                    font.pixelSize: Properties.fontLabelMedium
                    font.weight: Font.DemiBold
                    color: Colors.primaryOn
                }
            }

            MouseArea {
                id: actionMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onPressed: (m) => actionRipple.burst(m.x, m.y)
                onClicked: {
                    if (recMenuPopup.open) recMenuPopup.open = false;
                    if (ScreenRecordService.isRecording || ScreenRecordService.isPicking) {
                        ScreenRecordService.stopRecording();
                    } else if (ScreenRecordService.isCountdown) {
                        ScreenRecordService.beginActualRecording();
                    } else {
                        ScreenRecordService.startRecordingFlow();
                    }
                }
            }
        }
    }

    // Native Screen Recording Quick Settings BarPopup

    BarPopup {
        id: recMenuPopup
        parentWindow: pill.parentWindow
        anchorItem: pill
        popupWidth: Math.round(276 * Properties.displayScale)

        Column {
            width: parent.width
            spacing: Properties.popupSpacing

            Text {
                text: "Screen record"
                font.family: googleSansFlex.name
                font.pixelSize: Properties.fontTitleMedium
                font.weight: Font.DemiBold
                color: Colors.surfaceOn
            }

            Text {
                visible: ScreenRecordService.statusNote !== ""
                width: parent.width
                text: ScreenRecordService.statusNote
                font.family: googleSansFlex.name
                font.pixelSize: Properties.fontBodySmall
                color: Colors.error
                wrapMode: Text.WordWrap
            }

            Column {
                width: parent.width
                spacing: Properties.popupListSpacing

                M3SegmentedItem {
                    width: parent.width
                    rowIndex: 0
                    count: 3
                    hideIcon: true
                    title: "Capture target"
                    subtitle: ScreenRecordService.captureMode === "window" ? "Selected window" : "Entire main screen"
                    enabled: !ScreenRecordService.isActive
                    onClicked: {
                        ScreenRecordService.captureMode = (ScreenRecordService.captureMode === "screen") ? "window" : "screen";
                    }
                }

                M3SegmentedItem {
                    width: parent.width
                    rowIndex: 1
                    count: 3
                    hideIcon: true
                    title: "Record audio"
                    subtitle: ScreenRecordService.recordAudio ? "System output" : "Muted"
                    showSwitch: true
                    checked: ScreenRecordService.recordAudio
                    enabled: !ScreenRecordService.isActive
                    onToggled: ScreenRecordService.recordAudio = !ScreenRecordService.recordAudio
                    onClicked: ScreenRecordService.recordAudio = !ScreenRecordService.recordAudio
                }

                M3SegmentedItem {
                    width: parent.width
                    rowIndex: 2
                    count: 3
                    hideIcon: true
                    title: "Countdown timer"
                    subtitle: (Config.system.screenRecordCountdown ?? 3) > 0 ? "3 seconds" : "Off"
                    showSwitch: true
                    checked: (Config.system.screenRecordCountdown ?? 3) > 0
                    enabled: !ScreenRecordService.isActive
                    onToggled: {
                        const cur = Config.system.screenRecordCountdown ?? 3;
                        Config.system.screenRecordCountdown = (cur > 0) ? 0 : 3;
                        Config.save();
                    }
                    onClicked: {
                        const cur = Config.system.screenRecordCountdown ?? 3;
                        Config.system.screenRecordCountdown = (cur > 0) ? 0 : 3;
                        Config.save();
                    }
                }
            }
        }
    }
}
