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
                title: InstallerService.dryRun ? "Step 2 · Dry Run" : "Step 2 of 7"
                onBackClicked: InstallerService.goBack()
            }

            M3SegmentedProgress {
                Layout.fillWidth: true
                value: 2 / 7
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Properties.sys.grid.sm

            Text {
                Layout.fillWidth: true
                text: "Languages &\nkeyboard layouts"
                color: Colors.surfaceOn
                font.pixelSize: Properties.fontDisplaySmall
                font.weight: Font.DemiBold
                lineHeight: 1.12
                wrapMode: Text.WordWrap
            }

            Text {
                Layout.fillWidth: true
                text: "English (US) is kept as the primary fallback. Add any extra languages you want available in Eclipse Shell."
                color: Colors.surfaceVariantOn
                font.pixelSize: Properties.fontBodyMedium
                lineHeight: 1.35
                wrapMode: Text.WordWrap
            }
        }

        GroupedCheckList {
            Layout.fillWidth: true
            Layout.fillHeight: true
            items: InstallerService.manifest.languages || []
            selectedIds: InstallerService.selectedLocales
            optionalHeader: "Optional languages"
            forcedHeader: "Required defaults"
            onItemToggled: itemId => InstallerService.toggleLocale(itemId)
        }

        M3PillButton {
            Layout.fillWidth: true
            text: "Continue (" + InstallerService.selectedLocales.length + " selected)"
            variant: "filled"
            onClicked: InstallerService.navigateTo("mode")
        }
    }
}
