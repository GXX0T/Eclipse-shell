// layers/pages/sound/Page.qml

import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import "./"
import "../../.."
import "../../../config"
import "../../../M3"
import "../../../services"
Column {
    id: pageRoot
    property var settingsRoot: null
    width: parent ? parent.width : 540
    spacing: Properties.sys.grid.xl

    // Sub-page route state ("main" | "output_device" | "notification_sound" | "media_player")

    property string subPage: "main"

    function applyRoute(targetSubPage, payload) {
        const next = (targetSubPage === "output_device" || targetSubPage === "notification_sound" || targetSubPage === "media_player")
        ? targetSubPage
        : "main";
        subPage = next;
        subNav.resetImmediate(next);
    }

    onVisibleChanged: {
        if (!visible) {
            subPage = "main";
            subNav.resetImmediate("main");
        }
    }

    M3SubPageContainer {
        id: subNav
        width: parent.width
        currentPage: pageRoot.subPage
        headerTitle: {
            if (pageRoot.subPage === "output_device") return "Play media on";
            if (pageRoot.subPage === "notification_sound") return "Notification sound";
            if (pageRoot.subPage === "media_player") return "Media";
            return "";
        }
        onBackRequested: pageRoot.subPage = "main"

        // Main Sound Overview

        Column {
            visible: pageRoot.subPage === "main"
            width: parent.width
            spacing: Properties.sys.grid.xl

            // 1. Output Switcher + Volume Sliders Segmented Group

            Column {
                width: parent.width
                spacing: Properties.popupListSpacing

                // Row 0: Play media on

                M3SegmentedItem {
                    width: parent.width
                    rowIndex: 0
                    count: 3
                    title: "Play media on"
                    subtitle: AudioService.deviceLabel(AudioService.sink)
                    hideIcon: true
                    showChevron: true
                    onClicked: pageRoot.subPage = "output_device"
                }

                // Row 1: Media volume

                Rectangle {
                    width: parent.width
                    height: 82
                    radius: Properties.popupItemInnerRadius
                    color: Qt.alpha(Colors.secondary, 0.10)

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 18
                        anchors.rightMargin: 18
                        anchors.topMargin: 12
                        anchors.bottomMargin: 12
                        spacing: Properties.unionSpacing

                        Text {
                            text: "Media volume"
                            color: Colors.surfaceOn
                            font.pixelSize: Properties.fontBodyMedium
                            font.weight: Font.Medium
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Properties.sys.grid.lg

                            M3Slider {
                                Layout.fillWidth: true
                                value: AudioService.mediaVolume
                                muted: AudioService.mediaMuted
                                showValue: false
                                onMoved: (newValue) => AudioService.setMediaVolume(newValue)
                                onWheelAdjusted: (delta) => AudioService.setMediaVolume(AudioService.mediaVolume + delta)
                            }

                            Item {
                                Layout.preferredWidth: 22
                                Layout.preferredHeight: 22

                                Image {
                                    id: mediaVolImg
                                    anchors.fill: parent
                                    visible: false
                                    sourceSize: Qt.size(width * 2, height * 2)
                                    source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + (AudioService.mediaMuted ? "volume_off_24dp.svg" : "music_note_24dp.svg"))
                                }

                                MultiEffect {
                                    anchors.fill: mediaVolImg
                                    source: mediaVolImg
                                    visible: mediaVolImg.status === Image.Ready
                                    autoPaddingEnabled: false
                                    colorization: 1.0
                                    colorizationColor: AudioService.mediaMuted ? Colors.outline : Colors.surfaceVariantOn
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: AudioService.toggleMediaMute()
                                }
                            }
                        }
                    }
                }

                // Row 2: Notification volume

                Rectangle {
                    width: parent.width
                    height: 82
                    topLeftRadius: Properties.popupItemInnerRadius
                    topRightRadius: Properties.popupItemInnerRadius
                    bottomLeftRadius: Properties.popupItemOuterRadius
                    bottomRightRadius: Properties.popupItemOuterRadius
                    color: Qt.alpha(Colors.secondary, 0.10)

                    Timer {
                        id: chimePreviewDebounce
                        interval: 220
                        onTriggered: AudioService.playNotificationChime()
                    }

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 18
                        anchors.rightMargin: 18
                        anchors.topMargin: 12
                        anchors.bottomMargin: 12
                        spacing: Properties.unionSpacing

                        Text {
                            text: "Notification volume"
                            color: Colors.surfaceOn
                            font.pixelSize: Properties.fontBodyMedium
                            font.weight: Font.Medium
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Properties.sys.grid.lg

                            M3Slider {
                                Layout.fillWidth: true
                                value: AudioService.notificationVolume
                                muted: AudioService.notificationMuted
                                showValue: false
                                onMoved: (newValue) => {
                                    AudioService.setNotificationVolume(newValue);
                                    chimePreviewDebounce.restart();
                                }
                                onWheelAdjusted: (delta) => {
                                    AudioService.setNotificationVolume(AudioService.notificationVolume + delta);
                                    chimePreviewDebounce.restart();
                                }
                            }

                            Item {
                                Layout.preferredWidth: 22
                                Layout.preferredHeight: 22

                                Image {
                                    id: notifVolImg
                                    anchors.fill: parent
                                    visible: false
                                    sourceSize: Qt.size(width * 2, height * 2)
                                    source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + (AudioService.notificationMuted ? "notifications_off_24dp.svg" : "notifications_24dp.svg"))
                                }

                                MultiEffect {
                                    anchors.fill: notifVolImg
                                    source: notifVolImg
                                    visible: notifVolImg.status === Image.Ready
                                    autoPaddingEnabled: false
                                    colorization: 1.0
                                    colorizationColor: AudioService.notificationMuted ? Colors.outline : Colors.surfaceVariantOn
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: AudioService.toggleNotificationMute()
                                }
                            }
                        }
                    }
                }
            }

            // 2. Group: Sound

            Column {
                width: parent.width
                spacing: Properties.unionPadding

                Text {
                    text: "Sound"
                    color: Colors.primary
                    font.pixelSize: Properties.fontLabelSmall
                    font.weight: Font.DemiBold
                    leftPadding: Properties.sys.grid.xs
                }

                M3SegmentedItem {
                    width: parent.width
                    rowIndex: 0
                    count: 1
                    title: "Notification"
                    subtitle: NotificationService.formatSoundLabel(NotificationService.notificationSound)
                    hideIcon: true
                    showChevron: true
                    onClicked: pageRoot.subPage = "notification_sound"
                }
            }

            // 3. Group: Audio

            Column {
                width: parent.width
                spacing: Properties.unionPadding

                Text {
                    text: "Audio"
                    color: Colors.primary
                    font.pixelSize: Properties.fontLabelSmall
                    font.weight: Font.DemiBold
                    leftPadding: Properties.sys.grid.xs
                }

                M3SegmentedItem {
                    width: parent.width
                    rowIndex: 0
                    count: 1
                    title: "Media"
                    subtitle: AudioService.showMediaOnLockScreen ? "Show player" : "Hide player"
                    hideIcon: true
                    showChevron: true
                    onClicked: pageRoot.subPage = "media_player"
                }
            }
            // 4. Group: System sounds

            Column {
                width: parent.width
                spacing: Properties.unionPadding

                Text {
                    text: "System sounds"
                    color: Colors.primary
                    font.pixelSize: Properties.fontLabelSmall
                    font.weight: Font.DemiBold
                    leftPadding: Properties.sys.grid.xs
                }

                M3SegmentedItem {
                    width: parent.width
                    rowIndex: 0
                    count: 1
                    title: "Screen locking sounds"
                    hideIcon: true
                    showSwitch: true
                    checked: AudioService.screenLockingSounds
                    onToggled: AudioService.screenLockingSounds = !AudioService.screenLockingSounds
                    onClicked: AudioService.screenLockingSounds = !AudioService.screenLockingSounds
                }
            }
        }
        // Sub-page 1: Play media on (Output device switcher)

        OutputDeviceView {
            visible: pageRoot.subPage === "output_device"
            width: parent.width
        }
        // Sub-page 2: Notification sound (blank placeholder ready for next step)

        NotificationSoundView {
            visible: pageRoot.subPage === "notification_sound"
            width: parent.width
        }
        // Sub-page 3: Media (blank placeholder ready for next step)

        MediaAudioView {
            visible: pageRoot.subPage === "media_player"
            width: parent.width
        }
    }
}
