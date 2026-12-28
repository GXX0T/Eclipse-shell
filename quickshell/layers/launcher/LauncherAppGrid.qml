// layers/launcher/LauncherAppGrid.qml
import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Widgets
import "../.."
import "../../config"
import "../../services"
import "../../components"

Item {
    id: root

    property int columns: Math.max(4, Math.min(6, Math.floor(width / Math.round(108 * Properties.displayScale))))

    function scrollToTop() {
        drawerFlickable.contentY = 0;
    }

    component PixelAppTile: Item {
        id: tileRoot
        required property var appData
        property real tileWidth: Math.round(96 * Properties.displayScale)

        width: tileWidth
        height: Math.round(98 * Properties.displayScale)

        Column {
            anchors.centerIn: parent
            width: parent.width - Math.round(8 * Properties.displayScale)
            spacing: Math.round(8 * Properties.displayScale)

            Rectangle {
                id: iconCircle
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.round(56 * Properties.displayScale)
                height: Math.round(56 * Properties.displayScale)
                radius: Math.round(28 * Properties.displayScale)
                border.width: 0
                color: tileMouse.containsMouse
                    ? Colors.surfaceContainerHighest
                    : Colors.surfaceContainerHigh

                Behavior on color {
                    ColorAnimation {
                        duration: Animations.expressiveFastEffectsDuration
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Animations.expressiveFastEffectsCurve
                    }
                }

                Ripple {
                    id: tileRipple
                    anchors.fill: parent
                    rippleColor: Qt.alpha(Colors.primary, 0.24)
                }

                IconImage {
                    id: appIcon
                    anchors.centerIn: parent
                    width: Math.round(36 * Properties.displayScale)
                    height: Math.round(36 * Properties.displayScale)
                    source: tileRoot.appData && tileRoot.appData.icon
                        ? Quickshell.iconPath(tileRoot.appData.icon, true)
                        : ""
                    visible: status === Image.Ready
                }

                Text {
                    anchors.centerIn: parent
                    visible: !appIcon.visible
                    text: tileRoot.appData && tileRoot.appData.name
                        ? tileRoot.appData.name.charAt(0).toUpperCase()
                        : "?"
                    color: Colors.primary
                    font.pixelSize: Math.round(22 * Properties.displayScale)
                    font.weight: Font.DemiBold
                }
            }

            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: tileRoot.appData ? tileRoot.appData.name : ""
                color: Colors.surfaceOn
                font.pixelSize: Properties.fontBodySmall
                font.weight: Font.Medium
                elide: Text.ElideRight
                maximumLineCount: 1
            }
        }

        MouseArea {
            id: tileMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onPressed: mouse => {
                const local = iconCircle.mapFromItem(tileRoot, mouse.x, mouse.y);
                tileRipple.burst(local.x, local.y);
            }
            onClicked: mouse => {
                if (tileRoot.appData) {
                    const forceNew = (mouse.modifiers & Qt.ShiftModifier) !== 0;
                    LauncherService.launchApp(tileRoot.appData, forceNew);
                }
            }
            onPressAndHold: mouse => {
                if (tileRoot.appData) {
                    LauncherService.launchApp(tileRoot.appData, true);
                }
            }
        }
    }

    Flickable {
        id: drawerFlickable
        anchors.fill: parent
        contentWidth: width
        contentHeight: drawerColumn.implicitHeight + 24
        clip: true
        boundsBehavior: Flickable.DragOverBounds

        ScrollBar.vertical: ScrollBar {
            policy: ScrollBar.AsNeeded
        }

            Column {
                id: drawerColumn
                width: parent.width
                spacing: Math.round(18 * Properties.displayScale)

                // 1. Top Suggested Apps Row
                Row {
                    id: suggestedRow
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: Math.round(8 * Properties.displayScale)
                visible: LauncherService.suggestedApps.length > 0

                readonly property int visibleCount: Math.min(root.columns, LauncherService.suggestedApps.length)
                readonly property real computedTileWidth: Math.floor((drawerColumn.width - (visibleCount - 1) * spacing) / Math.max(1, visibleCount))

                Repeater {
                    model: LauncherService.suggestedApps.slice(0, suggestedRow.visibleCount)

                    PixelAppTile {
                        required property var modelData
                        appData: modelData
                        tileWidth: suggestedRow.computedTileWidth
                    }
                }
            }

            // 2. Clean Centered "All apps" Label
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: LauncherService.allApps.length > 0
                text: "All apps"
                color: Colors.surfaceVariantOn
                font.pixelSize: Properties.fontLabelMedium
                font.weight: Font.Medium
            }

            // 3. Alphabetical App Grid
            Grid {
                id: appsGrid
                anchors.horizontalCenter: parent.horizontalCenter
                columns: root.columns
                rowSpacing: Math.round(14 * Properties.displayScale)
                columnSpacing: Math.round(8 * Properties.displayScale)

                readonly property real cellWidth: Math.floor((drawerColumn.width - (columns - 1) * columnSpacing) / Math.max(1, columns))

                Repeater {
                    model: LauncherService.allApps

                    PixelAppTile {
                        required property var modelData
                        appData: modelData
                        tileWidth: appsGrid.cellWidth
                    }
                }
            }
        }
    }
}
