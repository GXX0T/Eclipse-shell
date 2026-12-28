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

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Properties.sys.grid.md

            M3SubPageHeader {
                Layout.fillWidth: true
                title: InstallerService.dryRun ? "Step 6 · Dry Run" : "Step 6 of 7"
                onBackClicked: InstallerService.goBack()
            }

            M3SegmentedProgress {
                Layout.fillWidth: true
                value: 6 / 7
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Properties.sys.grid.sm

            Text {
                Layout.fillWidth: true
                text: "Dotfiles &\nCLI theming"
                color: Colors.surfaceOn
                font.pixelSize: Properties.fontDisplaySmall
                font.weight: Font.DemiBold
                lineHeight: 1.12
                wrapMode: Text.WordWrap
            }

            Text {
                Layout.fillWidth: true
                text: "Select which terminal, shell, and Matugen template configurations to deploy."
                color: Colors.surfaceVariantOn
                font.pixelSize: Properties.fontBodyMedium
                lineHeight: 1.35
                wrapMode: Text.WordWrap
            }
        }

        GroupedCheckList {
            Layout.fillWidth: true
            Layout.fillHeight: true
            items: InstallerService.manifest.dotfiles || []
            selectedIds: InstallerService.selectedDotfiles
            optionalHeader: "Optional dotfiles"
            onItemToggled: itemId => InstallerService.toggleListId("selectedDotfiles", itemId)
        }

        M3PillButton {
            Layout.fillWidth: true
            text: "Continue to Hyprland Lua"
            variant: "filled"
            onClicked: InstallerService.navigateTo("hyprland")
        }
    }
}
