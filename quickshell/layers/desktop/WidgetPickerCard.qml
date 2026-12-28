// layers/desktop/WidgetPickerCard.qml
import QtQuick
import Quickshell
import QtQuick.Effects
import "../.."
import "../../config"
import "../../services"
Item {
    id: root

    required property var widgetDef
    readonly property bool isSelected: WidgetService.selectedCatalogId === widgetDef.id

    height: Math.round(216 * Properties.displayScale)

    Column {
        anchors.fill: parent
        spacing: Math.round(10 * Properties.displayScale)

        // Borderless preview.
        Item {
            id: previewBox
            width: parent.width
            height: Math.round(166 * Properties.displayScale)

            Loader {
                anchors.centerIn: parent
                width: Math.min(parent.width - Math.round(16 * Properties.displayScale), root.widgetDef.defaultCols >= 4 ? Math.round(320 * Properties.displayScale) : Math.round(152 * Properties.displayScale))
                height: Math.round(152 * Properties.displayScale)
                source: root.widgetDef.fileUrl || ""
                onLoaded: {
                    if (!item) return;
                    if ("previewMode" in item) item.previewMode = true;
                    if ("cols" in item) item.cols = root.widgetDef.defaultCols;
                    if ("rows" in item) item.rows = root.widgetDef.defaultRows;
                }
            }

        // Hold to start placing the widget.
            Timer {
                id: holdTimer
                interval: 500
                repeat: false
                onTriggered: {
                    const scenePt = previewBox.mapToItem(null, tileMouse.pressX, tileMouse.pressY);
                    WidgetService.startNewWidgetDrag(root.widgetDef.id, scenePt.x, scenePt.y);
                }
            }

            MouseArea {
                id: tileMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor

                property real pressX: 0
                property real pressY: 0

                onPressed: mouse => {
                    pressX = mouse.x;
                    pressY = mouse.y;
                    holdTimer.restart();
                }

                onPositionChanged: mouse => {
                    if (holdTimer.running) {
                        const dx = mouse.x - pressX;
                        const dy = mouse.y - pressY;
                        if ((dx * dx + dy * dy) > Math.round(10 * Properties.displayScale) * Math.round(10 * Properties.displayScale)) {
                            holdTimer.stop();
                        }
                    }
                    if (WidgetService.isDragging) {
                        const scenePt = previewBox.mapToItem(null, mouse.x, mouse.y);
                        const gX = Math.round(36 * Properties.displayScale);
                        const gY = Properties.barHeight + Properties.barMargins + Math.round(72 * Properties.displayScale);
                        WidgetService.updateDragPosition(
                            scenePt.x, scenePt.y,
                            gX, gY,
                            Math.max(Math.round(200 * Properties.displayScale), root.Window.width - gX * 2),
                            Math.max(Math.round(200 * Properties.displayScale), root.Window.height - gY - Math.round(36 * Properties.displayScale))
                        );
                    }
                }

                onReleased: {
                    if (holdTimer.running) {
                        holdTimer.stop();
                        WidgetService.selectedCatalogId = root.isSelected
                            ? ""
                            : root.widgetDef.id;
                    } else if (WidgetService.isDragging) {
                        WidgetService.finishDrag();
                    }
                }

                onCanceled: holdTimer.stop()
            }
        }

        // Add button and widget label.
            Item {
                width: parent.width
                height: Math.round(38 * Properties.displayScale)

                Row {
                    anchors.centerIn: parent
                    spacing: Math.round(8 * Properties.displayScale)
                opacity: root.isSelected ? 0.0 : 1.0
                scale: root.isSelected ? 0.85 : 1.0
                visible: opacity > 0.01

                Behavior on opacity {
                    NumberAnimation {
                        duration: Animations.standardFastEffectsDuration
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Animations.standardFastEffectsCurve
                    }
                }

                Behavior on scale {
                    NumberAnimation {
                        duration: Animations.standardFastSpatialDuration
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Animations.standardFastSpatialCurve
                    }
                }

                Rectangle {
                    width: Math.round(22 * Properties.displayScale)
                    height: Math.round(22 * Properties.displayScale)
                    radius: Math.round(11 * Properties.displayScale)
                    anchors.verticalCenter: parent.verticalCenter
                    color: Colors.primary

                    Image {
                        id: badgeIcon
                        anchors.centerIn: parent
                        width: Math.round(13 * Properties.displayScale)
                        height: Math.round(13 * Properties.displayScale)
                        source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + (root.widgetDef.icon || "category_24dp.svg"))
                        sourceSize: Qt.size(Math.round(13 * Properties.displayScale), Math.round(13 * Properties.displayScale))
                        visible: false
                    }

                    MultiEffect {
                        anchors.fill: badgeIcon
                        source: badgeIcon
                        visible: badgeIcon.status === Image.Ready
                        colorization: 1.0
                        colorizationColor: Colors.primaryOn
                    }
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.widgetDef.title
                    color: Colors.surfaceOn
                    font.pixelSize: Properties.fontBodyMedium
                    font.weight: Font.Medium
                }
            }

                Rectangle {
                    id: addPillBtn
                    anchors.centerIn: parent
                    height: Math.round(38 * Properties.displayScale)
                    width: root.isSelected ? (addRow.implicitWidth + Math.round(36 * Properties.displayScale)) : Math.round(68 * Properties.displayScale)
                radius: height / 2
                color: addMouse.containsMouse
                    ? Qt.lighter(Colors.primary, 1.08)
                    : Colors.primary
                opacity: root.isSelected ? 1.0 : 0.0
                scale: root.isSelected ? 1.0 : 0.72
                visible: opacity > 0.01

                Behavior on width {
                    NumberAnimation {
                        duration: Animations.standardFastSpatialDuration
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Animations.standardFastSpatialCurve
                    }
                }

                Behavior on scale {
                    NumberAnimation {
                        duration: Animations.standardFastSpatialDuration
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Animations.standardFastSpatialCurve
                    }
                }

                Behavior on opacity {
                    NumberAnimation {
                        duration: Animations.standardFastEffectsDuration
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Animations.standardFastEffectsCurve
                    }
                }

                    Row {
                        id: addRow
                        anchors.centerIn: parent
                        spacing: Math.round(6 * Properties.displayScale)

                        Image {
                            id: plusImg
                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.round(18 * Properties.displayScale)
                            height: Math.round(18 * Properties.displayScale)
                            source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("add_24dp.svg"))
                            sourceSize: Qt.size(Math.round(18 * Properties.displayScale), Math.round(18 * Properties.displayScale))
                        visible: false
                    }

                    MultiEffect {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.round(18 * Properties.displayScale)
                        height: Math.round(18 * Properties.displayScale)
                        source: plusImg
                        visible: plusImg.status === Image.Ready
                        colorization: 1.0
                        colorizationColor: Colors.primaryOn
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "+"
                        visible: plusImg.status !== Image.Ready
                        color: Colors.primaryOn
                        font.pixelSize: Math.round(16 * Properties.displayScale)
                        font.bold: true
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Add"
                        color: Colors.primaryOn
                        font.pixelSize: Properties.fontLabelLarge
                        font.weight: Font.DemiBold
                    }
                }

                MouseArea {
                    id: addMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: WidgetService.addWidgetAuto(root.widgetDef.id)
                }
            }
        }
    }
}
