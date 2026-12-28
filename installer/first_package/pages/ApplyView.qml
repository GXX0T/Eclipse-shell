import QtQuick
import QtQuick.Layouts
import "../config"
import "../components"
import "../services"

Item {
    id: root

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Properties.sys.grid.xl
        spacing: Properties.sys.grid.lg

        // Header (back button enabled only if an error occurred)
        M3SubPageHeader {
            Layout.fillWidth: true
            title: InstallerService.dryRun ? "Dry Run Simulation" : "Installing Eclipse Shell"
            hideBackButton: InstallerService.errorMessage.length === 0
            onBackClicked: InstallerService.goBack()
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Properties.sys.grid.sm

            Text {
                Layout.fillWidth: true
                text: {
                    if (InstallerService.errorMessage.length > 0) return "Installation\ninterrupted";
                    if (InstallerService.installDone) return InstallerService.dryRun ? "Simulation\ncomplete" : "All set!\nReboot required";
                    return "Setting up\nyour workspace";
                }
                color: Colors.surfaceOn
                font.pixelSize: Properties.fontDisplaySmall
                font.weight: Font.DemiBold
                lineHeight: 1.12
                wrapMode: Text.WordWrap
            }

            Text {
                Layout.fillWidth: true
                text: InstallerService.errorMessage.length > 0
                    ? InstallerService.errorMessage
                    : InstallerService.installStatusText
                color: InstallerService.errorMessage.length > 0 ? Colors.error : Colors.surfaceVariantOn
                font.pixelSize: Properties.fontBodyMedium
                lineHeight: 1.35
                wrapMode: Text.WordWrap
            }
        }

        // Expressive Progress & Animated Shape Centerpiece
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            ColumnLayout {
                anchors.centerIn: parent
                width: parent.width
                spacing: Properties.sys.grid.xl

                Item {
                    Layout.alignment: Qt.AlignHCenter
                    width: 164
                    height: 164

                    M3GlobalLoading {
                        anchors.centerIn: parent
                        visible: InstallerService.installRunning
                        running: InstallerService.installRunning
                        scaleFactor: 0.92
                    }

                    M3Shape {
                        anchors.fill: parent
                        visible: !InstallerService.installRunning
                        shape: InstallerService.errorMessage.length > 0 ? M3Shapes.burst : M3Shapes.cookie7
                        color: InstallerService.errorMessage.length > 0 ? Qt.alpha(Colors.error, 0.24) : Colors.secondaryContainer
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: !InstallerService.installRunning
                        text: InstallerService.errorMessage.length > 0 ? "!" : "\u2713"
                        color: InstallerService.errorMessage.length > 0 ? Colors.error : Colors.secondaryContainerOn
                        font.pixelSize: 44
                        font.weight: Font.Bold
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    visible: InstallerService.installRunning
                    spacing: Properties.sys.grid.sm

                    M3SegmentedProgress {
                        Layout.fillWidth: true
                        barHeight: 8
                        value: InstallerService.installProgress
                        activeColor: InstallerService.errorMessage.length > 0 ? Colors.error : Colors.primary
                    }

                    Text {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignRight
                        text: Math.round(InstallerService.installProgress * 100) + "%"
                        color: Colors.surfaceVariantOn
                        font.pixelSize: Properties.fontLabelSmall
                        font.weight: Font.DemiBold
                    }
                }
            }
        }

        // Bottom Reboot Action
        ColumnLayout {
            Layout.fillWidth: true
            spacing: Properties.sys.grid.md

            ColumnLayout {
                Layout.fillWidth: true
                visible: InstallerService.needsSudoPassword
                spacing: Properties.sys.grid.md

                M3TextField {
                    id: sudoField
                    Layout.fillWidth: true
                    label: "Sudo password"
                    passwordMode: true
                    onAccepted: InstallerService.submitSudoPassword(text)
                }

                M3PillButton {
                    Layout.fillWidth: true
                    text: "Authenticate & install"
                    variant: "filled"
                    blocked: sudoField.text.length === 0
                    onClicked: InstallerService.submitSudoPassword(sudoField.text)
                }
            }

            M3PillButton {
                Layout.fillWidth: true
                visible: InstallerService.installDone
                text: "Reboot"
                variant: "filled"
                onClicked: InstallerService.rebootSystem()
            }

            M3PillButton {
                Layout.fillWidth: true
                visible: InstallerService.errorMessage.length > 0
                text: "Retry installation"
                variant: "filled"
                onClicked: InstallerService.startInstall()
            }
        }
    }
}
