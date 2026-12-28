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
                title: InstallerService.dryRun ? "Step 5 · Dry Run" : "Step 5 of 7"
                onBackClicked: InstallerService.goBack()
            }

            M3SegmentedProgress {
                Layout.fillWidth: true
                value: 5 / 7
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Properties.sys.grid.sm

            Text {
                Layout.fillWidth: true
                text: "Recommended\napplications"
                color: Colors.surfaceOn
                font.pixelSize: Properties.fontDisplaySmall
                font.weight: Font.DemiBold
                lineHeight: 1.12
                wrapMode: Text.WordWrap
            }

            Text {
                Layout.fillWidth: true
                text: "Pick which desktop apps you want installed alongside Eclipse Shell."
                color: Colors.surfaceVariantOn
                font.pixelSize: Properties.fontBodyMedium
                lineHeight: 1.35
                wrapMode: Text.WordWrap
            }
        }

        GroupedCheckList {
            Layout.fillWidth: true
            Layout.fillHeight: true
            items: InstallerService.manifest.apps || []
            selectedIds: InstallerService.selectedApps
            checkInstalled: true
            isInstalledFn: InstallerService.isItemInstalled
            optionalHeader: "Available to install"
            installedHeader: "Already installed"
            forcedHeader: "Required for Eclipse"
            isUpdatableFn: InstallerService.hasItemUpdate
            onItemToggled: itemId => InstallerService.toggleListId("selectedApps", itemId)
        }

        M3PillButton {
            Layout.fillWidth: true
            text: InstallerService.setupMode === "full"
                ? "Continue to Hyprland Lua"
                : ("Continue (" + InstallerService.selectedApps.length + " apps)")
            variant: "filled"
            onClicked: {
                if (InstallerService.setupMode === "full") {
                    InstallerService.navigateTo("hyprland");
                } else {
                    InstallerService.navigateTo("dotfiles");
                }
            }
        }
    }
}
