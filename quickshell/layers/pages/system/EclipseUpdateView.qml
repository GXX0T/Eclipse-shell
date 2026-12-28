// layers/pages/system/EclipseUpdateView.qml

import QtQuick
import Quickshell
import QtQuick.Layouts
import QtQuick.Effects
import "../../.."
import "../../../config"
import "../../../components"
import "../../../M3"
import "../../../services"
Item {
    id: eclUpdRoot
    property var settingsRoot: null
    signal startInstallRequested()
    width: parent ? parent.width : 540

    implicitHeight: mainLayout.implicitHeight
    height: implicitHeight

    Connections {
        target: UpdateService
        function onPasswordRequired(target) {
            if (target === "eclipse" && eclUpdRoot.visible && eclUpdRoot.settingsRoot) {
                eclUpdRoot.settingsRoot.openPasswordInput({
                    title: UpdateService.upgradeErrorText.length > 0 ? "Incorrect password — try again" : "Eclipse update",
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
        if (visible && !UpdateService.eclipseUpdating) {
            UpdateService.checkEclipseUpdates();
        }
    }

    FontLoader {
        id: googleSansFlex
        source: "../../../fonts/GoogleSansFlex.ttf"
    }

    // Centered top Eclipse logo aligned with the back button row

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
            source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("logo.svg"))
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
            visible: UpdateService.eclipseChecking
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 40

            Text {
                Layout.fillWidth: true
                text: "Checking for\nEclipse update..."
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
                running: UpdateService.eclipseChecking
            }

            Item {
                Layout.fillHeight: true
            }
        }

        // Idle / Available / Installing / Updated state

        ColumnLayout {
            visible: !UpdateService.eclipseChecking
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: Properties.sys.grid.xxl

            Text {
                Layout.fillWidth: true
                text: UpdateService.eclipseHeadline
                font.family: googleSansFlex.name
                font.pixelSize: 34
                font.weight: Font.Normal
                lineHeight: 1.15
                color: Colors.surfaceOn
            }

            // Inline progress bar while applying update

            Column {
                visible: UpdateService.eclipseUpdating
                Layout.fillWidth: true
                spacing: Properties.unionMargin

                M3LinearProgress {
                    width: parent.width
                    running: UpdateService.eclipseUpdating
                    indeterminate: false
                    value: UpdateService.eclipseProgress
                    barHeight: 6
                }

                Text {
                    width: parent.width
                    text: UpdateService.eclipseStepText
                    font.family: googleSansFlex.name
                    font.pixelSize: Properties.fontBodySmall
                    color: Colors.surfaceVariantOn
                    elide: Text.ElideRight
                }
            }

            Column {
                Layout.fillWidth: true
                spacing: Properties.sys.grid.xs

                Text {
                    width: parent.width
                    text: "Eclipse version: " + UpdateService.eclipseCurrentVersion
                    font.family: googleSansFlex.name
                    font.pixelSize: Properties.fontBodySmall
                    color: Colors.surfaceVariantOn
                }

                Text {
                    width: parent.width
                    text: "Last Eclipse update: " + UpdateService.eclipseLastUpdateText
                    font.family: googleSansFlex.name
                    font.pixelSize: Properties.fontBodySmall
                    color: Colors.surfaceVariantOn
                }
            }

            Column {
                visible: UpdateService.eclipseLastCheckText.length > 0 && !UpdateService.eclipseUpdating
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
                    text: UpdateService.eclipseLastCheckText
                    font.family: googleSansFlex.name
                    font.pixelSize: Properties.fontBodySmall
                    color: Colors.surfaceVariantOn
                }
            }

            // Nothing OS–style "What's new" release notes & changelog card

            Rectangle {
                visible: UpdateService.eclipseHighlights.length > 0 && !UpdateService.eclipseUpdating
                Layout.fillWidth: true
                Layout.preferredHeight: notesCol.implicitHeight + 28
                radius: 22
                color: Qt.alpha(Colors.secondary, 0.12)

                Column {
                    id: notesCol
                    anchors.centerIn: parent
                    width: parent.width - 32
                    spacing: Properties.sys.grid.sm

                    Text {
                        text: UpdateService.eclipseHasUpdate ? "What's new in this release" : "Installed release notes"
                        font.family: googleSansFlex.name
                        font.pixelSize: Properties.fontLabelSmall
                        font.weight: Font.DemiBold
                        color: Colors.primary
                    }

                    Text {
                        visible: UpdateService.eclipseSummary.length > 0
                        width: notesCol.width
                        text: UpdateService.eclipseSummary
                        font.family: googleSansFlex.name
                        font.pixelSize: Properties.fontBodySmall
                        color: Colors.surfaceOn
                        lineHeight: 1.3
                        wrapMode: Text.WordWrap
                    }

                    Repeater {
                        model: UpdateService.eclipseHighlights

                        Text {
                            required property var modelData
                            width: notesCol.width
                            text: "• " + modelData
                            font.family: googleSansFlex.name
                            font.pixelSize: Properties.fontLabelSmall
                            color: Colors.surfaceVariantOn
                            wrapMode: Text.WordWrap
                        }
                    }
                }
            }

            Item {
                Layout.fillHeight: true
                Layout.minimumHeight: 16
            }

            // Bottom Action Buttons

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

                    Ripple {
                        id: primaryBtnRipple
                        anchors.fill: parent
                        rippleColor: Qt.alpha(Colors.primaryOn, 0.18)
                    }

                    Text {
                        anchors.centerIn: parent
                        text: {
                            if (UpdateService.eclipseUpdating) return "View progress";
                            return UpdateService.eclipseHasUpdate ? "Update Eclipse now" : "Check for update";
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
                            if (UpdateService.eclipseUpdating) {
                                eclUpdRoot.startInstallRequested();
                            } else if (UpdateService.eclipseHasUpdate) {
                                UpdateService.startEclipseUpgrade();
                            } else {
                                UpdateService.checkEclipseUpdates();
                            }
                        }
                    }
                }

                Rectangle {
                    visible: UpdateService.eclipseHasUpdate && !UpdateService.eclipseUpdating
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
                        onClicked: UpdateService.checkEclipseUpdates()
                    }
                }
            }
        }
    }
}
