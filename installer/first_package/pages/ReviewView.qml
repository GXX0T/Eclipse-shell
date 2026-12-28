import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import "../config"
import "../components"
import "../services"

Item {
    id: root

    property int expandedIndex: -1

    function namesForIds(list, selectedIds) {
        const out = [];
        for (const item of (list || [])) {
            if (item.required || selectedIds.indexOf(item.id) !== -1) {
                out.push("• " + item.name + (item.pkg ? (" (" + item.pkg + ")") : ""));
            }
        }
        return out.length > 0 ? out.join("\n") : "None selected";
    }

    readonly property var summaryRows: [
        {
            title: "Setup mode",
            subtitle: InstallerService.setupMode === "full"
                ? "Full Eclipse setup"
                : "Manual customized setup",
            details: InstallerService.setupMode === "full"
                ? "• Deploys complete Eclipse Shell & dotfiles\n• Preserves your existing monitor layout & hardware env"
                : "• Installs only your chosen optional items\n• Splits existing Hyprland config & keeps custom rules at bottom"
        },
        {
            title: "Backup snapshot",
            subtitle: InstallerService.latestBackup
                ? InstallerService.latestBackup.label
                : "Verified",
            details: InstallerService.latestBackup
                ? ("• Time: " + InstallerService.latestBackup.displayTime + "\n• Path: " + (InstallerService.latestBackup.archivePath || "Simulated"))
                : "• Snapshot verified"
        },
        {
            title: "Languages & layouts",
            subtitle: InstallerService.selectedLocales.length + " configured",
            details: InstallerService.selectedLocales.map(l => "• " + l).join("\n")
        },
        {
            title: "System packages",
            subtitle: InstallerService.selectedPackages.length + " packages queued",
            details: root.namesForIds(InstallerService.manifest.packages, InstallerService.selectedPackages)
        },
        {
            title: "Applications",
            subtitle: InstallerService.selectedApps.length + " applications queued",
            details: root.namesForIds(InstallerService.manifest.apps, InstallerService.selectedApps)
        },
        {
            title: "Dotfiles & wallpapers",
            subtitle: InstallerService.setupMode === "full"
                ? "All dotfile sets + wallpapers"
                : (InstallerService.selectedDotfiles.length + " dotfile sets + wallpapers"),
            details: root.namesForIds(InstallerService.manifest.dotfiles, InstallerService.selectedDotfiles) + "\n• Default wallpapers → ~/Pictures/wallpapers"
        },
        {
            title: "Hyprland Lua config",
            subtitle: InstallerService.selectedHyprModules.length + " of " + (InstallerService.manifest.hyprModules || []).length + " files active",
            details: root.namesForIds(InstallerService.manifest.hyprModules, InstallerService.selectedHyprModules)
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
                title: InstallerService.dryRun ? "Final review · Dry Run" : "Final review"
                onBackClicked: InstallerService.goBack()
            }

            M3SegmentedProgress {
                Layout.fillWidth: true
                value: 1.0
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Properties.sys.grid.sm

            Text {
                Layout.fillWidth: true
                text: "Ready to\ninstall"
                color: Colors.surfaceOn
                font.pixelSize: Properties.fontDisplaySmall
                font.weight: Font.DemiBold
                lineHeight: 1.12
                wrapMode: Text.WordWrap
            }

            Text {
                Layout.fillWidth: true
                text: "Tap any section below to inspect the exact changes before starting."
                color: Colors.surfaceVariantOn
                font.pixelSize: Properties.fontBodyMedium
                lineHeight: 1.35
                wrapMode: Text.WordWrap
            }
        }

        Flickable {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            contentWidth: width
            contentHeight: reviewCol.implicitHeight
            boundsBehavior: Flickable.StopAtBounds

            Column {
                id: reviewCol
                width: parent.width
                spacing: Properties.popupListSpacing

                Repeater {
                    model: root.summaryRows

                    Rectangle {
                        id: card
                        required property var modelData
                        required property int index

                        readonly property bool isExpanded: root.expandedIndex === index
                        readonly property real outerR: Properties.popupItemOuterRadius
                        readonly property real innerR: Properties.popupItemInnerRadius

                        width: reviewCol.width
                        implicitHeight: cardInner.implicitHeight + 28
                        height: implicitHeight
                        clip: true

                        topLeftRadius: (index === 0 || isExpanded) ? outerR : innerR
                        topRightRadius: topLeftRadius
                        bottomLeftRadius: (index === root.summaryRows.length - 1 || isExpanded) ? outerR : innerR
                        bottomRightRadius: bottomLeftRadius

                        color: isExpanded
                            ? Qt.alpha(Colors.primary, 0.16)
                            : (cardMouse.containsMouse ? Qt.alpha(Colors.secondary, 0.20) : Qt.alpha(Colors.secondary, 0.10))

                        Behavior on height {
                            NumberAnimation {
                                duration: Animations.expressiveFastSpatialDuration
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Animations.expressiveFastSpatialCurve
                            }
                        }

                        Ripple {
                            id: cardRipple
                            anchors.fill: parent
                            rippleColor: Qt.alpha(Colors.surfaceOn, 0.16)
                        }

                        ColumnLayout {
                            id: cardInner
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: 14
                            spacing: 10

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 12

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 2

                                    Text {
                                        Layout.fillWidth: true
                                        text: card.modelData.title
                                        color: Colors.surfaceOn
                                        font.pixelSize: Properties.fontBodySmall
                                        font.weight: Font.DemiBold
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: card.modelData.subtitle
                                        color: card.isExpanded ? Colors.primary : Colors.outline
                                        font.pixelSize: Properties.fontLabelSmall
                                        elide: Text.ElideRight
                                    }
                                }

                                // Folding chevron arrow (90° down -> 270° up)
                                Item {
                                    Layout.preferredWidth: 20
                                    Layout.preferredHeight: 20
                                    rotation: card.isExpanded ? 270 : 90

                                    Behavior on rotation {
                                        NumberAnimation {
                                            duration: Animations.expressiveFastSpatialDuration
                                            easing.type: Easing.BezierSpline
                                            easing.bezierCurve: Animations.expressiveFastSpatialCurve
                                        }
                                    }

                                    Image {
                                        id: chevSvg
                                        anchors.fill: parent
                                        visible: false
                                        sourceSize: Qt.size(40, 40)
                                        source: Qt.resolvedUrl("../icons/chevron_right_24dp.svg")
                                    }

                                    MultiEffect {
                                        anchors.fill: chevSvg
                                        source: chevSvg
                                        visible: chevSvg.status === Image.Ready
                                        autoPaddingEnabled: false
                                        colorization: 1.0
                                        colorizationColor: card.isExpanded ? Colors.primary : Colors.outline
                                    }
                                }
                            }

                            // Unfolded Detail Drawer
                            Rectangle {
visible: card.isExpanded
Layout.fillWidth: true
implicitHeight: detailLbl.implicitHeight + 16
radius: Properties.sys.shape.medium
color: Colors.surfaceContainerLowest
Text {
id: detailLbl
anchors.fill: parent
anchors.margins: 8
text: card.modelData.details
color: Colors.surfaceVariantOn
font.pixelSize: Properties.fontLabelSmall
lineHeight: 1.35
wrapMode: Text.WordWrap
}
}
}
MouseArea {
id: cardMouse
anchors.fill: parent
hoverEnabled: true
cursorShape: Qt.PointingHandCursor
onPressed: (m) => cardRipple.burst(m.x, m.y)
onClicked: root.expandedIndex = (root.expandedIndex === index) ? -1 : index
}
}
}
}
}
M3PillButton {
Layout.fillWidth: true
text: InstallerService.dryRun ? "Run dry-run simulation" : "Install Eclipse Shell"
variant: "filled"
                onClicked: {
                    InstallerService.navigateTo("apply");
                    InstallerService.checkSudoAndInstall();
                }
}
}
}
