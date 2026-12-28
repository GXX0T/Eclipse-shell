import QtQuick
import QtQuick.Layouts
import "../config"
import "../components"
import "../services"

Item {
    id: root

    readonly property var modeOptions: [
        {
            id: "full",
            title: "Full setup (Recommended)",
            subtitle: "Installs all Eclipse packages, apps, dotfiles, and Hyprland Lua modules while keeping your monitor layout.",
            icon: Qt.resolvedUrl("../icons/logo.svg")
        },
        {
            id: "manual",
            title: "Manual customization",
            subtitle: "Choose optional packages, apps, dotfiles, and individual Hyprland Lua modules one by one.",
            icon: Qt.resolvedUrl("../icons/tune_24dp.svg")
        }
    ]

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Properties.sys.grid.xl
        spacing: Properties.sys.grid.lg

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Properties.sys.grid.md

            M3SubPageHeader {
                Layout.fillWidth: true
                title: InstallerService.dryRun ? "Step 3 · Dry Run" : "Step 3 of 7"
                onBackClicked: InstallerService.goBack()
            }

            M3SegmentedProgress {
                Layout.fillWidth: true
                value: 3 / 7
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Properties.sys.grid.sm

            Text {
                Layout.fillWidth: true
                text: "Choose your\nsetup mode"
                color: Colors.surfaceOn
                font.pixelSize: Properties.fontDisplaySmall
                font.weight: Font.DemiBold
                lineHeight: 1.12
                wrapMode: Text.WordWrap
            }

            Text {
                Layout.fillWidth: true
                text: "Full setup configures everything automatically. Manual lets you pick every component."
                color: Colors.surfaceVariantOn
                font.pixelSize: Properties.fontBodyMedium
                lineHeight: 1.35
                wrapMode: Text.WordWrap
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            M3SegmentedList {
                id: modeList
                anchors.top: parent.top
                width: parent.width
                model: root.modeOptions

                delegate: M3SegmentedItem {
                    required property var modelData
                    required property int index

                    rowIndex: index
                    count: modeList.count
                    height: 88
                    iconSource: modelData.icon
                    showRadio: true
                    radioSelected: InstallerService.setupMode === modelData.id
                    active: InstallerService.setupMode === modelData.id
                    title: modelData.title
                    subtitle: modelData.subtitle
                    onClicked: InstallerService.setSetupMode(modelData.id)
                }
            }
        }

        M3PillButton {
            Layout.fillWidth: true
            text: InstallerService.setupMode === "full" ? "Continue to apps" : "Customize packages"
            variant: "filled"
            onClicked: {
                if (InstallerService.setupMode === "full") {
                    InstallerService.navigateTo("apps");
                } else {
                    InstallerService.navigateTo("packages");
                }
            }
        }
    }
}
