import QtQuick
import QtQuick.Layouts
import "../config"
import "../components"
import "../services"

Item {
    id: root

    property string selectedId: InstallerService.availableBackups.length > 0
        ? InstallerService.availableBackups[0].id
        : ""
    property bool busy: false
    property string feedbackText: ""
    property bool feedbackError: false

    function formatBytes(bytes) {
        if (!bytes || bytes <= 0) return "0 KB";
        const mb = bytes / (1024 * 1024);
        return mb >= 1 ? (mb.toFixed(1) + " MB") : (Math.round(bytes / 1024) + " KB");
    }

    Connections {
        target: InstallerService
        function onAvailableBackupsChanged() {
            if (root.selectedId.length === 0 && InstallerService.availableBackups.length > 0) {
                root.selectedId = InstallerService.availableBackups[0].id;
            }
        }
        function onBackupRestored(success, message) {
            root.busy = false;
            root.feedbackError = !success;
            root.feedbackText = message;
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Properties.sys.grid.xl
        spacing: Properties.sys.grid.lg

        M3SubPageHeader {
            Layout.fillWidth: true
            title: "Recover configuration"
            blocked: root.busy
            onBackClicked: InstallerService.goBack()
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Properties.sys.grid.sm

            Text {
                Layout.fillWidth: true
                text: "Restore a\nsnapshot"
                color: Colors.surfaceOn
                font.pixelSize: Properties.fontDisplaySmall
                font.weight: Font.DemiBold
                lineHeight: 1.12
                wrapMode: Text.WordWrap
            }

            Text {
                Layout.fillWidth: true
                text: "Select a saved archive to restore your previous Hyprland, Quickshell, and dotfile configurations."
                color: Colors.surfaceVariantOn
                font.pixelSize: Properties.fontBodyMedium
                lineHeight: 1.35
                wrapMode: Text.WordWrap
            }
        }

        // Backup List or Empty State
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            M3SegmentedList {
                id: backupList
                anchors.fill: parent
                visible: InstallerService.availableBackups.length > 0
                model: InstallerService.availableBackups

                delegate: M3SegmentedItem {
                    required property var modelData
                    required property int index

                    rowIndex: index
                    count: backupList.count
                    hideIcon: true
                    showRadio: true
                    radioSelected: root.selectedId === modelData.id
                    active: root.selectedId === modelData.id
                    title: modelData.label || modelData.id
                    subtitle: (modelData.displayTime || "") + "  ·  " + root.formatBytes(modelData.sizeBytes)
                    onClicked: {
                        root.selectedId = modelData.id;
                        root.feedbackText = "";
                    }
                }
            }

            ColumnLayout {
                anchors.centerIn: parent
                visible: InstallerService.availableBackups.length === 0
                spacing: Properties.sys.grid.md

                M3Shape {
                    Layout.alignment: Qt.AlignHCenter
                    width: 96
                    height: 96
                    shape: M3Shapes.circle
                    color: Colors.surfaceContainerHigh
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "No backups found yet"
                    color: Colors.surfaceVariantOn
                    font.pixelSize: Properties.fontBodyMedium
                }
            }
        }

        // Status Feedback Banner
        Rectangle {
            visible: root.feedbackText.length > 0
            Layout.fillWidth: true
            implicitHeight: fbLabel.implicitHeight + 20
            radius: Properties.sys.shape.medium
            color: root.feedbackError ? Qt.alpha(Colors.error, 0.18) : Colors.secondaryContainer

            Text {
                id: fbLabel
                anchors.fill: parent
                anchors.margins: 10
                text: root.feedbackText
                color: root.feedbackError ? Colors.error : Colors.secondaryContainerOn
                font.pixelSize: Properties.fontBodySmall
                wrapMode: Text.WordWrap
            }
        }

        M3PillButton {
            Layout.fillWidth: true
            text: root.busy ? "Restoring snapshot..." : "Restore selected backup"
            variant: "filled"
            blocked: root.busy || root.selectedId.length === 0
            onClicked: {
                root.busy = true;
                root.feedbackText = "";
                InstallerService.restoreBackup(root.selectedId);
            }
        }
    }
}
