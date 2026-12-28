import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import "../config"
import "../components"
import "../services"

Item {
    id: root

    function formatBytes(bytes) {
        if (!bytes || bytes <= 0) return "Simulated";
        const mb = bytes / (1024 * 1024);
        return mb >= 1 ? (mb.toFixed(1) + " MB") : (Math.round(bytes / 1024) + " KB");
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Properties.sys.grid.xl
        spacing: Properties.sys.grid.lg

        // Top Navigation + Segmented Step Bar
        ColumnLayout {
            Layout.fillWidth: true
            spacing: Properties.sys.grid.md

            M3SubPageHeader {
                Layout.fillWidth: true
                title: InstallerService.dryRun ? "Step 1 · Dry Run" : "Step 1 of 7"
                blocked: InstallerService.backupRunning
                onBackClicked: InstallerService.goBack()
            }

            M3SegmentedProgress {
                Layout.fillWidth: true
                value: 1 / 7
            }
        }

        // Bold Left-Aligned Headline & Subtitle
        ColumnLayout {
            Layout.fillWidth: true
            spacing: Properties.sys.grid.sm

            Text {
                Layout.fillWidth: true
                text: "Back up your\ncurrent setup"
                color: Colors.surfaceOn
                font.pixelSize: Properties.fontDisplaySmall
                font.weight: Font.DemiBold
                lineHeight: 1.12
                wrapMode: Text.WordWrap
            }

            Text {
                Layout.fillWidth: true
                text: "Required before modifying Hyprland, Quickshell, or dotfiles so you can revert anytime."
                color: Colors.surfaceVariantOn
                font.pixelSize: Properties.fontBodyMedium
                lineHeight: 1.35
                wrapMode: Text.WordWrap
            }
        }

        // Centerpiece Status Card / Expressive Shape
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            ColumnLayout {
                anchors.centerIn: parent
                width: parent.width
                spacing: Properties.sys.grid.lg

                Item {
                    Layout.alignment: Qt.AlignHCenter
                    width: 144
                    height: 144

                    M3Shape {
                        anchors.fill: parent
                        shape: InstallerService.backupCreated ? M3Shapes.cookie7 : M3Shapes.softBurst
                        color: InstallerService.backupCreated ? Colors.secondaryContainer : Colors.primaryContainer
                    }

                    M3CircularProgressIndicator {
                        anchors.centerIn: parent
                        visible: InstallerService.backupRunning
                        running: InstallerService.backupRunning
                        size: 44
                        color: Colors.primary
                    }

                    Image {
                        id: backupStateSvg
                        anchors.centerIn: parent
                        width: 48
                        height: 48
                        visible: false
                        sourceSize: Qt.size(96, 96)
                        source: InstallerService.backupCreated
                            ? Qt.resolvedUrl("../icons/check_24dp.svg")
                            : Qt.resolvedUrl("../icons/shield_fill_24dp.svg")
                    }

                    MultiEffect {
                        anchors.centerIn: parent
                        width: 48
                        height: 48
                        source: backupStateSvg
                        visible: !InstallerService.backupRunning && backupStateSvg.status === Image.Ready
                        autoPaddingEnabled: false
                        colorization: 1.0
                        colorizationColor: InstallerService.backupCreated
                            ? Colors.secondaryContainerOn
                            : Colors.primaryContainerOn
                    }
                }

                // Snapshot Confirmation Pill Card
                Rectangle {
                    visible: InstallerService.backupCreated && InstallerService.latestBackup !== null
                    Layout.fillWidth: true
                    implicitHeight: snapCol.implicitHeight + 24
                    radius: Properties.sys.shape.large
                    color: Colors.surfaceContainer

                    ColumnLayout {
                        id: snapCol
                        anchors.fill: parent
                        anchors.margins: 12
                        spacing: 4

                        Text {
                            Layout.fillWidth: true
                            text: InstallerService.latestBackup ? InstallerService.latestBackup.label : ""
                            color: Colors.surfaceOn
                            font.pixelSize: Properties.fontBodyMedium
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                        }

                        Text {
                            Layout.fillWidth: true
                            text: InstallerService.latestBackup
                                ? (InstallerService.latestBackup.displayTime + "  ·  " + root.formatBytes(InstallerService.latestBackup.sizeBytes))
                                : ""
                            color: Colors.primary
                            font.pixelSize: Properties.fontLabelSmall
                            elide: Text.ElideRight
                        }
                    }
                }

                // Error banner if backup fails
                Text {
                    visible: InstallerService.errorMessage.length > 0
                    Layout.fillWidth: true
                    text: InstallerService.errorMessage
                    color: Colors.error
                    font.pixelSize: Properties.fontBodySmall
                    wrapMode: Text.WordWrap
                    horizontalAlignment: Text.AlignHCenter
                }
            }
        }

        // Bottom Pill Actions: Create Backup + Locked Continue Gate
        ColumnLayout {
            Layout.fillWidth: true
            spacing: Properties.sys.grid.md

            M3PillButton {
                Layout.fillWidth: true
                text: InstallerService.backupRunning
                    ? "Creating snapshot..."
                    : (InstallerService.backupCreated ? "Create another backup" : "Create backup")
                variant: InstallerService.backupCreated ? "tonal" : "filled"
                blocked: InstallerService.backupRunning
                onClicked: InstallerService.createBackup("Pre-install snapshot")
            }

            M3PillButton {
                Layout.fillWidth: true
                text: InstallerService.backupCreated ? "Continue" : "Create backup to continue"
                variant: "filled"
                blocked: !InstallerService.backupCreated || InstallerService.backupRunning
                onClicked: InstallerService.navigateTo("languages")
            }
        }
    }
}
