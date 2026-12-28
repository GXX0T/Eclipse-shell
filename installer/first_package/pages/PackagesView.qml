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
                title: InstallerService.dryRun ? "Step 4 · Dry Run" : "Step 4 of 7"
                onBackClicked: InstallerService.goBack()
            }

            M3SegmentedProgress {
                Layout.fillWidth: true
                value: 4 / 7
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Properties.sys.grid.sm

            Text {
                Layout.fillWidth: true
                text: "System\npackages"
                color: Colors.surfaceOn
                font.pixelSize: Properties.fontDisplaySmall
                font.weight: Font.DemiBold
                lineHeight: 1.12
                wrapMode: Text.WordWrap
            }

            Text {
                Layout.fillWidth: true
                text: "Core packages are required for Eclipse Shell to run. Toggle optional utilities below."
                color: Colors.surfaceVariantOn
                font.pixelSize: Properties.fontBodyMedium
                lineHeight: 1.35
                wrapMode: Text.WordWrap
            }
        }

        GroupedCheckList {
            Layout.fillWidth: true
            Layout.fillHeight: true
            items: InstallerService.manifest.packages || []
            selectedIds: InstallerService.selectedPackages
            checkInstalled: true
            isInstalledFn: InstallerService.isItemInstalled
            optionalHeader: "Available to install"
            installedHeader: "Already installed"
            forcedHeader: "Required for Eclipse"
            isUpdatableFn: InstallerService.hasItemUpdate
            onItemToggled: itemId => InstallerService.toggleListId("selectedPackages", itemId)
        }

        M3PillButton {
            Layout.fillWidth: true
            text: "Continue (" + InstallerService.selectedPackages.length + " packages)"
            variant: "filled"
            onClicked: InstallerService.navigateTo("apps")
        }
    }
}
