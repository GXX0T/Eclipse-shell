import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import "../config"
import "../components"
import "../services"

Item {
    id: root

    property int expandedIndex: -1

    function formatCode(raw) {
        if (!raw) return "";
        const expanded = raw.replace(/\t/g, "    ");
        const lines = expanded.split("\n");
        let minIndent = Infinity;
        for (const line of lines) {
            if (line.trim().length === 0) continue;
            const m = line.match(/^ */);
            if (m && m[0].length < minIndent) minIndent = m[0].length;
        }
        if (minIndent > 0 && minIndent < Infinity) {
            return lines.map(l => l.length >= minIndent ? l.slice(minIndent) : l).join("\n");
        }
        return expanded;
    }

    function lineNumbersFor(formatted) {
        const count = formatted ? formatted.split("\n").length : 1;
        const pad = String(count).length;
        const out = [];
        for (let i = 1; i <= count; i++) {
            out.push(String(i).padStart(pad, " "));
        }
        return out.join("\n");
    }

    Component.onCompleted: InstallerService.refreshHyprPreview()

    readonly property var orderedModules: {
        const list = InstallerService.manifest.hyprModules || [];
        const opt = [];
        const req = [];
        for (const m of list) {
            if (m.required) req.push(m);
            else opt.push(m);
        }
        return opt.concat(req);
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Properties.sys.grid.xl
        spacing: Properties.sys.grid.md

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Properties.sys.grid.sm

            M3SubPageHeader {
                Layout.fillWidth: true
                title: InstallerService.dryRun ? "Hyprland Lua · Dry Run" : "Hyprland Lua configuration"
                onBackClicked: InstallerService.goBack()
            }

            M3SegmentedProgress {
                Layout.fillWidth: true
                value: 1.0
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4

            Text {
                Layout.fillWidth: true
                text: "Hyprland Lua modules"
                color: Colors.surfaceOn
                font.pixelSize: Properties.fontHeadlineMedium
                font.weight: Font.DemiBold
            }

            Text {
                Layout.fillWidth: true
                text: "Toggle optional modules and unfold any row to compare your current split config (left) against its replacement (right)."
                color: Colors.surfaceVariantOn
                font.pixelSize: Properties.fontBodySmall
                wrapMode: Text.WordWrap
            }
        }

        // Scrollable Accordion Modules with Side-by-Side Code Drawer
        Flickable {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            contentWidth: width
            contentHeight: modCol.implicitHeight
            boundsBehavior: Flickable.StopAtBounds

            Column {
                id: modCol
                width: parent.width
                spacing: Properties.popupListSpacing

                Repeater {
                    model: root.orderedModules

                    Rectangle {
                        id: modCard
                        required property var modelData
                        required property int index

                        readonly property bool isLocked: Boolean(modelData.required)
                        readonly property bool isChecked: isLocked || InstallerService.selectedHyprModules.indexOf(modelData.id) !== -1
                        readonly property bool isExpanded: root.expandedIndex === index
                        readonly property string fileKey: modelData.id + ".lua"
                        readonly property string currentCode: InstallerService.hyprCurrentMap[fileKey] || "-- Empty"
                        readonly property string replacementCode: InstallerService.hyprReplacementMap[fileKey] || "-- Pending preview..."

                        readonly property real outerR: Properties.popupItemOuterRadius
                        readonly property real innerR: Properties.popupItemInnerRadius

                        width: modCol.width
                        implicitHeight: cardBody.implicitHeight + 24
                        height: implicitHeight
                        clip: true

                        topLeftRadius: (index === 0 || isExpanded) ? outerR : innerR
                        topRightRadius: topLeftRadius
                        bottomLeftRadius: (index === root.orderedModules.length - 1 || isExpanded) ? outerR : innerR
                        bottomRightRadius: bottomLeftRadius

                        color: isExpanded
                            ? Qt.alpha(Colors.primary, 0.16)
                            : (isChecked ? Qt.alpha(Colors.primary, 0.12) : Qt.alpha(Colors.secondary, 0.10))

                        Behavior on height {
                            NumberAnimation {
                                duration: Animations.expressiveFastSpatialDuration
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Animations.expressiveFastSpatialCurve
                            }
                        }

                        ColumnLayout {
                            id: cardBody
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: 12
                            spacing: 10

                            // Header Row: Title + Status + Lock/Checkbox + Fold Chevron
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 10

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 2

                                    Text {
                                        Layout.fillWidth: true
                                        text: modCard.modelData.name + "  (" + modCard.fileKey + ")"
                                        color: Colors.surfaceOn
                                        font.pixelSize: Properties.fontBodySmall
                                        font.weight: Font.DemiBold
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: modCard.isLocked
                                            ? (modCard.modelData.desc + "  ·  Required for Eclipse")
                                            : (modCard.isChecked ? "Will be replaced by Eclipse module" : "Keeps your current split module")
                                        color: modCard.isChecked ? Colors.primary : Colors.outline
                                        font.pixelSize: Properties.fontLabelSmall
                                        elide: Text.ElideRight
                                    }
                                }

                                M3Checkbox {
                                    checked: modCard.isChecked
                                    enabled: !modCard.isLocked
                                    onToggled: if (!modCard.isLocked) InstallerService.toggleListId("selectedHyprModules", modCard.modelData.id)
                                }

                                // Fold/Unfold Arrow Button
                                Rectangle {
                                    Layout.preferredWidth: 36
                                    Layout.preferredHeight: 36
                                    radius: 18
                                    color: foldMouse.containsMouse ? Qt.alpha(Colors.surfaceOn, 0.10) : "transparent"

                                    Item {
                                        anchors.centerIn: parent
                                        width: 20
                                        height: 20
                                        rotation: modCard.isExpanded ? 270 : 90

                                        Behavior on rotation {
                                            NumberAnimation {
                                                duration: Animations.expressiveFastSpatialDuration
                                                easing.type: Easing.BezierSpline
                                                easing.bezierCurve: Animations.expressiveFastSpatialCurve
                                            }
                                        }

                                        Image {
id: arrowSvg
anchors.fill: parent
visible: false
sourceSize: Qt.size(40, 40)
source: Qt.resolvedUrl("../icons/chevron_right_24dp.svg")
}
MultiEffect {
anchors.fill: arrowSvg
source: arrowSvg
visible: arrowSvg.status === Image.Ready
autoPaddingEnabled: false
colorization: 1.0
colorizationColor: modCard.isExpanded ? Colors.primary : Colors.outline
}
}
MouseArea {
id: foldMouse
anchors.fill: parent
hoverEnabled: true
cursorShape: Qt.PointingHandCursor
onClicked: root.expandedIndex = (root.expandedIndex === index) ? -1 : index
}
}
}
// Unfolded Side-by-Side Comparison Drawer (Equal Height + Clear Labels)
RowLayout {
    visible: modCard.isExpanded
    Layout.fillWidth: true
    spacing: Properties.sys.grid.sm

    readonly property real sharedBoxHeight: Math.min(
        240,
        Math.max(88, Math.max(curCodeTxt.implicitHeight, repCodeTxt.implicitHeight) + 42)
    )

    // Left: Current Config
    Rectangle {
        id: leftBox
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        Layout.preferredHeight: parent.sharedBoxHeight
        radius: Properties.sys.shape.medium
        color: Colors.surfaceContainerLowest
        border.width: 1
        border.color: Colors.outlineVariant
        readonly property string formattedCur: root.formatCode(modCard.currentCode)

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 10
            spacing: 6

            Text {
                text: "Current (will be backed up)"
                color: Colors.outline
                font.pixelSize: 11
                font.weight: Font.Bold
            }

            Flickable {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                contentWidth: width
                contentHeight: Math.max(height, curCodeTxt.implicitHeight + 16)
                boundsBehavior: Flickable.StopAtBounds

                RowLayout {
                    width: parent.width
                    height: Math.max(parent.height, curCodeTxt.implicitHeight + 16)
                    spacing: 0

                    Rectangle {
                        Layout.fillHeight: true
                        Layout.preferredWidth: curGutterTxt.implicitWidth + 16
                        color: Colors.surfaceContainer

                        Text {
                            id: curGutterTxt
                            anchors.top: parent.top
                            anchors.right: parent.right
                            anchors.topMargin: 8
                            anchors.rightMargin: 8
                            text: root.lineNumbersFor(leftBox.formattedCur)
                            color: Colors.outline
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 11
                            lineHeight: 1.25
                            horizontalAlignment: Text.AlignRight
                        }
                    }

                    Rectangle {
                        Layout.fillHeight: true
                        Layout.preferredWidth: 1
                        color: Colors.outlineVariant
                    }

                    Flickable {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        contentWidth: curCodeTxt.implicitWidth + 16
                        contentHeight: height
                        boundsBehavior: Flickable.StopAtBounds

                        Text {
                            id: curCodeTxt
                            x: 10
                            y: 8
                            text: leftBox.formattedCur
                            color: Colors.surfaceVariantOn
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 11
                            lineHeight: 1.25
                        }
                    }
                }
            }
        }
    }

    // Right: Replacement / Kept Config
    Rectangle {
        id: rightBox
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        Layout.preferredHeight: parent.sharedBoxHeight
        radius: Properties.sys.shape.medium
        color: Colors.surfaceContainerLowest
        border.width: 1
        border.color: modCard.isChecked ? Colors.primary : Colors.outlineVariant
        readonly property string formattedRep: root.formatCode(modCard.replacementCode)

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 10
            spacing: 6

            Text {
                text: modCard.isChecked ? "New (Eclipse replacement)" : "Kept (your split module)"
                color: modCard.isChecked ? Colors.primary : Colors.secondary
                font.pixelSize: 11
                font.weight: Font.Bold
            }

            Flickable {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                contentWidth: width
                contentHeight: Math.max(height, repCodeTxt.implicitHeight + 16)
                boundsBehavior: Flickable.StopAtBounds

                RowLayout {
                    width: parent.width
                    height: Math.max(parent.height, repCodeTxt.implicitHeight + 16)
                    spacing: 0

                    Rectangle {
                        Layout.fillHeight: true
                        Layout.preferredWidth: repGutterTxt.implicitWidth + 16
                        color: Colors.surfaceContainer

                        Text {
                            id: repGutterTxt
                            anchors.top: parent.top
                            anchors.right: parent.right
                            anchors.topMargin: 8
                            anchors.rightMargin: 8
                            text: root.lineNumbersFor(rightBox.formattedRep)
                            color: Colors.outline
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 11
                            lineHeight: 1.25
                            horizontalAlignment: Text.AlignRight
                        }
                    }

                    Rectangle {
                        Layout.fillHeight: true
                        Layout.preferredWidth: 1
                        color: Colors.outlineVariant
                    }

                    Flickable {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        contentWidth: repCodeTxt.implicitWidth + 16
                        contentHeight: height
                        boundsBehavior: Flickable.StopAtBounds

                        Text {
                            id: repCodeTxt
                            x: 10
                            y: 8
                            text: rightBox.formattedRep
                            color: Colors.surfaceOn
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 11
                            lineHeight: 1.25
                        }
                    }
                }
            }
        }
    }
}
}
}
}
}
}
M3PillButton {
Layout.fillWidth: true
text: "Continue to final review"
variant: "filled"
onClicked: InstallerService.navigateTo("review")
}
}
}
