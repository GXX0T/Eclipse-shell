// @widget id: wellbeing_widget
// @widget title: Screen Time
// @widget category: Wellbeing
// @widget icon: schedule_fill_24dp.svg
// @widget defaultCols: 2
// @widget defaultRows: 2
// @widget minCols: 2
// @widget minRows: 2
// @widget maxCols: 6
// @widget maxRows: 4
// @widget settingsPage: wellbeing
// @widget settingsSubPage: main
// @widget description: Daily active screen time and top apps breakdown
// widgets/WellbeingWidget.qml
import QtQuick
import Quickshell
import QtQuick.Effects
import ".."
import "../config"
import "../services"
import "../M3"

Item {
    id: root

    property bool previewMode: false
    property int cols: 2
    property int rows: 2

    implicitWidth: Math.round(196 * Properties.displayScale)
    implicitHeight: Math.round(196 * Properties.displayScale)

    readonly property int activeSeconds: previewMode ? 9240 : WellbeingService.totalSeconds
    readonly property string formattedTime: formatBadgeDuration(Math.round(activeSeconds / 60))

    function formatBadgeDuration(mins) {
        const m = Math.max(0, Math.round(mins || 0));
        if (m >= 60) {
            const h = Math.floor(m / 60);
            const rem = m % 60;
            return rem === 0 ? (h + "h") : (h + "h " + rem + "m");
        }
        return m + "m";
    }

    readonly property var topApps: {
        const tiers = [
            { bg: Colors.primaryContainerOn, fg: Colors.primaryContainer },
            { bg: Colors.primary, fg: Colors.primaryOn },
            { bg: Colors.primaryContainerOn, fg: Colors.primaryContainer }
        ];

        if (previewMode) {
            return [
                { name: "Zen Browser", minutes: 60, color: tiers[0].bg, textColor: tiers[0].fg },
                { name: "Kitty", minutes: 23, color: tiers[1].bg, textColor: tiers[1].fg },
                { name: "Other", minutes: 21, color: tiers[2].bg, textColor: tiers[2].fg }
            ];
        }

        const raw = WellbeingService.chartSegments || [];
        const out = [];

        for (let i = 0; i < raw.length && out.length < 3; ++i) {
            const s = raw[i];
            if (!s) continue;
            const label = s.name || s.label || s.title || "App";
            const mins = (s.minutes !== undefined)
                ? Math.round(s.minutes)
                : ((s.seconds !== undefined)
                    ? Math.max(1, Math.round(s.seconds / 60))
                    : ((s.value !== undefined) ? Math.max(1, Math.round(s.value / 60)) : 0));
            const tier = tiers[i % tiers.length];

            out.push({
                name: label,
                minutes: mins,
                color: tier.bg,
                textColor: tier.fg
            });
        }
        return out;
    }

    readonly property real baseDim: Math.min(width, height)
    readonly property real cardPad: Math.max(10, baseDim * 0.085)

    FontLoader {
        id: googleSansFlex
        source: "../fonts/GoogleSansFlex.ttf"
    }

    Rectangle {
        id: cardBg
        anchors.fill: parent
        radius: Properties.sys.shape.extraLarge
        color: Colors.surfaceContainerHigh
        clip: true

        Column {
            anchors.fill: parent
            anchors.margins: root.cardPad
            spacing: Math.max(4, root.baseDim * 0.04)

            Item {
                width: parent.width
                height: titleLbl.implicitHeight

                Text {
                    id: titleLbl
                    anchors.left: parent.left
                    anchors.right: refreshBtn.left
                    anchors.rightMargin: Properties.sys.grid.xs
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Screen time"
                    color: Colors.surfaceVariantOn
                    font.family: googleSansFlex.name
                    font.pixelSize: Math.max(10, Math.round(root.baseDim * 0.072))
                    font.weight: Font.Medium
                    elide: Text.ElideRight
                }

                Item {
                    id: refreshBtn
                    width: Math.max(16, Math.round(root.baseDim * 0.10))
                    height: width
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    z: 10

                    property real spinAngle: 0

                    NumberAnimation on spinAngle {
                        id: spinAnim
                        running: false
                        from: 0
                        to: 360
                        duration: Animations.expressiveDefaultSpatialDuration
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Animations.expressiveDefaultSpatialCurve
                    }

                    Image {
                        id: refreshImg
                        anchors.fill: parent
                        visible: false
                        source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("refresh_24dp.svg"))
                        sourceSize: Qt.size(Math.round(parent.width * 2), Math.round(parent.height * 2))
                    }

                    MultiEffect {
                        anchors.fill: refreshImg
                        source: refreshImg
                        visible: refreshImg.status === Image.Ready
                        autoPaddingEnabled: false
                        rotation: refreshBtn.spinAngle
                        colorization: 1.0
                        colorizationColor: Colors.primary
                    }

                    Item {
                        anchors.fill: parent
                        anchors.margins: -8

                        TapHandler {
                            gesturePolicy: TapHandler.ReleaseWithinBounds
                            grabPermissions: PointerHandler.CanTakeOverFromAnything
                            onTapped: {
                                spinAnim.restart();
                                if (!root.previewMode) {
                                    WellbeingService.refresh();
                                }
                            }
                        }

                        HoverHandler {
                            cursorShape: Qt.PointingHandCursor
                        }
                    }
                }
            }

            Text {
                width: parent.width
                text: root.formattedTime
                color: Colors.surfaceOn
                font.family: googleSansFlex.name
                font.pixelSize: Math.max(16, Math.round(root.baseDim * 0.165))
                font.weight: Font.Bold
                elide: Text.ElideRight
            }

            Item {
                width: parent.width
                height: Math.max(0, parent.height - titleLbl.implicitHeight - Math.max(16, Math.round(root.baseDim * 0.165)) - (parent.spacing * 2))

                Column {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    spacing: -Math.round(root.baseDim * 0.024)

                    Repeater {
                        model: root.topApps

                        Item {
                            required property var modelData
                            required property int index

                            z: 3 - index
                            readonly property real circleSize: Math.max(
                                20,
                                Math.round(root.baseDim * (index === 0 ? 0.21 : (index === 1 ? 0.18 : 0.16)))
                            )
                            readonly property real maxSlotSize: Math.max(20, Math.round(root.baseDim * 0.21))

                            width: parent.width
                            height: circleSize

                            Item {
                                id: badgeSlot
                                width: parent.maxSlotSize
                                height: parent.height
                                anchors.left: parent.left

                                Rectangle {
                                    width: parent.parent.circleSize
                                    height: width
                                    radius: width * 0.5
                                    anchors.centerIn: parent
                                    color: modelData.color

                                    Text {
                                        readonly property string badgeText: root.formatBadgeDuration(modelData.minutes)
                                        anchors.centerIn: parent
                                        text: badgeText
                                        color: modelData.textColor
                                        font.family: googleSansFlex.name
                                        font.pixelSize: Math.max(
                                            7,
                                            Math.round(parent.width * (badgeText.length > 4 ? 0.23 : 0.30))
                                        )
                                        font.weight: Font.DemiBold
                                    }
                                }
                            }

                            Text {
                                anchors.left: badgeSlot.right
                                anchors.leftMargin: Math.max(6, root.baseDim * 0.045)
                                anchors.right: parent.right
                                anchors.verticalCenter: badgeSlot.verticalCenter
                                text: modelData.name
                                color: Colors.surfaceOn
                                font.family: googleSansFlex.name
                                font.pixelSize: Math.max(10, Math.round(root.baseDim * 0.072))
                                font.weight: Font.Normal
                                elide: Text.ElideRight
                            }
                        }
                    }
                }
            }
        }
    }
}
