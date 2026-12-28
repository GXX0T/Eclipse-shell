// layers/pages/system/SystemUpdateView.qml

import QtQuick
import Quickshell
import QtQuick.Layouts
import QtQuick.Effects
import "../../.."
import "../../../config"
import "../../../components"
import "../../../M3"
import "../../../services"
import "../../dialogs" as Dialogs

Item {
    id: sysUpdRoot
    property var settingsRoot: null
    width: parent ? parent.width : 540

    implicitHeight: mainLayout.implicitHeight
    height: implicitHeight

    signal startInstallRequested()

    Connections {
        target: UpdateService
        function onUpdatingChanged() {
            if (UpdateService.updating && sysUpdRoot.visible) {
                sysUpdRoot.startInstallRequested();
            }
        }
        function onPasswordRequired(target) {
            if (target === "system" && sysUpdRoot.visible && sysUpdRoot.settingsRoot) {
                sysUpdRoot.settingsRoot.openPasswordInput({
                    title: UpdateService.upgradeErrorText.length > 0 ? "Incorrect password — try again" : "System update",
                    password: "",
                    minLength: 0,
                    helperText: "Enter your user password (leave empty if none)",
                    submitLabel: "Update",
                    onAccepted: (pw) => UpdateService.submitUpdatePassword(pw)
                });
            }
        }
    }

    onVisibleChanged: {
        if (visible && !UpdateService.updating && !UpdateService.restartRequired) {
            UpdateService.checkSystemUpdates(false);
        }
    }

    FontLoader {
        id: googleSansFlex
        source: "../../../fonts/GoogleSansFlex.ttf"
    }

    // Centered top icon aligned on the same Y level as the back button row

    Item {
        anchors.horizontalCenter: parent.horizontalCenter
        y: -48
        width: Math.round(32 * Properties.displayScale)
        height: Math.round(32 * Properties.displayScale)

        Image {
            id: topIconSvg
            anchors.fill: parent
            visible: false
            sourceSize: Qt.size(Math.round(64 * Properties.displayScale), Math.round(64 * Properties.displayScale))
            source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("system_update_24dp.svg"))
        }

        MultiEffect {
            anchors.fill: topIconSvg
            source: topIconSvg
            autoPaddingEnabled: false
            colorization: 1.0
            colorizationColor: Colors.primary
        }
    }

    ColumnLayout {
        id: mainLayout
        width: parent.width
        spacing: Properties.sys.grid.xxl

        // Checking state

        ColumnLayout {
            visible: UpdateService.checking
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 40

            Text {
                Layout.fillWidth: true
                text: "Checking for\nupdate..."
                font.family: googleSansFlex.name
                font.pixelSize: 34
                font.weight: Font.Normal
                lineHeight: 1.15
                color: Colors.surfaceOn
            }

            Item {
                Layout.fillHeight: true
            }

            M3GlobalLoading {
                Layout.alignment: Qt.AlignHCenter
                running: UpdateService.checking
            }

            Item {
                Layout.fillHeight: true
            }
        }

        // Idle info state

        ColumnLayout {
            visible: !UpdateService.checking
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: Properties.sys.grid.xxl

            Text {
                Layout.fillWidth: true
                text: UpdateService.systemHeadline
                font.family: googleSansFlex.name
                font.pixelSize: 34
                font.weight: Font.Normal
                lineHeight: 1.15
                color: Colors.surfaceOn
            }

            Column {
                Layout.fillWidth: true
                spacing: Properties.sys.grid.xs

                Text {
                    width: parent.width
                    text: "OS version: " + UpdateService.osVersionText
                    font.family: googleSansFlex.name
                    font.pixelSize: Properties.fontBodySmall
                    color: Colors.surfaceVariantOn
                    wrapMode: Text.WordWrap
                }

                Text {
                    width: parent.width
                    text: "Last system update: " + UpdateService.lastUpdateDateText
                    font.family: googleSansFlex.name
                    font.pixelSize: Properties.fontBodySmall
                    color: Colors.surfaceVariantOn
                    wrapMode: Text.WordWrap
                }
            }

            Column {
                visible: UpdateService.lastCheckTimeText.length > 0
                Layout.fillWidth: true
                spacing: Properties.sys.grid.micro

                Text {
                    width: parent.width
                    text: "Last successful check for update:"
                    font.family: googleSansFlex.name
                    font.pixelSize: Properties.fontBodySmall
                    color: Colors.surfaceVariantOn
                }

                Text {
                    width: parent.width
                    text: UpdateService.lastCheckTimeText
                    font.family: googleSansFlex.name
                    font.pixelSize: Properties.fontBodySmall
                    color: Colors.surfaceVariantOn
                }
            }

            // Pending packages card

            Rectangle {
                visible: UpdateService.hasUpdates
                Layout.fillWidth: true
                Layout.preferredHeight: pkgCol.implicitHeight + 28
                radius: 22
                color: Qt.alpha(Colors.secondary, 0.12)

                Column {
                    id: pkgCol
                    anchors.centerIn: parent
                    width: parent.width - 32
                    spacing: Properties.unionSpacing

                    Text {
                        text: "Packages to upgrade"
                        font.family: googleSansFlex.name
                        font.pixelSize: Properties.fontLabelSmall
                        font.weight: Font.DemiBold
                        color: Colors.primary
                    }

                    Repeater {
                        model: UpdateService.pendingPackages

                        Text {
                            required property var modelData
                            width: pkgCol.width
                            text: "• " + modelData
                            font.family: googleSansFlex.name
                            font.pixelSize: Properties.fontLabelSmall
                            color: Colors.surfaceOn
                            elide: Text.ElideRight
                        }
                    }

                    Text {
                        visible: UpdateService.updateCount > UpdateService.pendingPackages.length
                        text: "+ " + (UpdateService.updateCount - UpdateService.pendingPackages.length) + " more packages"
                        font.family: googleSansFlex.name
                        font.pixelSize: Properties.fontLabelSmall
                        color: Colors.outline
                    }
                }
            }

            // Flexible spacer pushes action buttons to the bottom

            Item {
                Layout.fillHeight: true
                Layout.minimumHeight: 16
            }

            // Bottom pinned action buttons matching side margins

            Column {
                Layout.fillWidth: true
                bottomPadding: Properties.windowPadding
                spacing: 10

                Rectangle {
                    width: parent.width
                    height: 48
                    radius: height / 2
                    clip: true
                    color: primaryBtnMouse.containsMouse
                    ? Qt.tint(Colors.primary, Qt.alpha(Colors.primaryOn, 0.10))
                    : Colors.primary

                    Behavior on color {
                        ColorAnimation {
                            duration: Animations.expressiveFastEffectsDuration
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Animations.expressiveFastEffectsCurve
                        }
                    }

                    Ripple {
                        id: primaryBtnRipple
                        anchors.fill: parent
                        rippleColor: Qt.alpha(Colors.primaryOn, 0.18)
                    }

                    Text {
                        anchors.centerIn: parent
                        text: {
                            if (UpdateService.updating) return "View progress";
                            if (UpdateService.restartRequired) return "Restart now";
                            return UpdateService.hasUpdates ? "Update now" : "Check for update";
                        }
                        font.family: googleSansFlex.name
                        font.pixelSize: Properties.fontLabelLarge
                        font.weight: Font.DemiBold
                        color: Colors.primaryOn
                    }

                    MouseArea {
                        id: primaryBtnMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onPressed: (m) => primaryBtnRipple.burst(m.x, m.y)
                        onClicked: {
                            if (UpdateService.updating) {
                                sysUpdRoot.startInstallRequested();
                            } else if (UpdateService.restartRequired) {
                                UpdateService.restartDevice();
                            } else if (UpdateService.hasUpdates) {
                                UpdateService.startSystemUpgrade();
                            } else {
                                UpdateService.checkSystemUpdates(true);
                            }
                        }
                    }
                }

                Rectangle {
                    visible: UpdateService.hasUpdates && !UpdateService.updating && !UpdateService.restartRequired
                    width: parent.width
                    height: 44
                    radius: height / 2
                    clip: true
                    color: secBtnMouse.containsMouse
                    ? Qt.alpha(Colors.secondary, 0.22)
                    : Qt.alpha(Colors.secondary, 0.14)

                    Ripple {
                        id: secBtnRipple
                        anchors.fill: parent
                        rippleColor: Qt.alpha(Colors.surfaceOn, 0.16)
                    }

                    Text {
                        anchors.centerIn: parent
                        text: "Check again"
                        font.family: googleSansFlex.name
                        font.pixelSize: Properties.fontLabelMedium
                        font.weight: Font.DemiBold
                        color: Colors.surfaceOn
                    }

                    MouseArea {
                        id: secBtnMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onPressed: (m) => secBtnRipple.burst(m.x, m.y)
                        onClicked: UpdateService.checkSystemUpdates(true)
                    }
                }
            }
        }
    }
}
