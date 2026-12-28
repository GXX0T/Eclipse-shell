// layers/desktop/WidgetPickerOverlay.qml
import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import "./"
import "../.."
import "../../config"
import "../../services"
import "../../M3"

PanelWindow {
    id: root

    readonly property bool isOpen: WidgetService.pickerOpen
    readonly property bool isNewWidgetDrag: WidgetService.isDragging && WidgetService.movingInstanceId === ""
    property bool keepMapped: false
    property string searchQuery: ""

    screen: WidgetService.targetScreen || (Quickshell.screens.length > 0 ? Quickshell.screens[0] : null)

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    color: "transparent"
    visible: isOpen || isNewWidgetDrag || keepMapped

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell:widget-picker"
    WlrLayershell.exclusiveZone: -1
    WlrLayershell.keyboardFocus: isOpen ? WlrKeyboardFocus.Exclusive : (isNewWidgetDrag ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None)

    Timer {
        id: unmapTimer
        interval: Animations.standardDefaultSpatialDuration + 40
        repeat: false
        onTriggered: {
            if (!root.isOpen) {
                root.keepMapped = false;
                root.searchQuery = "";
            }
        }
    }

    onIsOpenChanged: {
        if (isOpen) {
            unmapTimer.stop();
            keepMapped = true;
            sheetCard.forceActiveFocus();
        } else {
            unmapTimer.restart();
        }
    }

    Connections {
        target: Hyprland
        function onFocusedWorkspaceChanged() {
            if (root.isOpen) WidgetService.closePicker();
            if (WidgetService.isDragging) WidgetService.cancelDrag();
        }
    }

    readonly property var filteredWidgets: {
        const list = (WidgetService.availableWidgets || []).filter(w => !w.hiddenInPicker);
        const q = searchQuery.trim().toLowerCase();
        if (q === "") return list;
        return list.filter(w =>
            w.title.toLowerCase().includes(q) ||
            w.category.toLowerCase().includes(q) ||
            (w.description || "").toLowerCase().includes(q)
        );
    }

    property real openSlide: isOpen ? 1.0 : 0.0
    Behavior on openSlide {
        NumberAnimation {
            duration: Animations.standardDefaultSpatialDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.standardDefaultSpatialCurve
        }
    }

    // Transparent click-outside backdrop
    Item {
        anchors.fill: parent
        visible: root.isOpen
        TapHandler {
            onTapped: WidgetService.closePicker()
        }
    }

    readonly property real sheetWidth: Math.min(540, root.width - 32)
    readonly property real sheetHeight: Math.min(root.height - (Properties.barHeight + Properties.barMargins * 2), Math.round(680 * Properties.displayScale))
    readonly property real closedOffsetY: sheetHeight + Math.round(48 * Properties.displayScale)

    Rectangle {
        id: sheetCard
        width: root.sheetWidth
        height: root.sheetHeight
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: -((1.0 - root.openSlide) * root.closedOffsetY)
        visible: root.isOpen || root.keepMapped

        topLeftRadius: Math.round(32 * Properties.displayScale)
        topRightRadius: Math.round(32 * Properties.displayScale)
        bottomLeftRadius: 0
        bottomRightRadius: 0
        border.width: 0
        color: Qt.alpha(Colors.surfaceContainerLow, Properties.transparency)

        Keys.onEscapePressed: event => {
            event.accepted = true;
            if (WidgetService.selectedCatalogId !== "") {
                WidgetService.selectedCatalogId = "";
            } else {
                WidgetService.closePicker();
            }
        }

        TapHandler {
            onTapped: WidgetService.selectedCatalogId = ""
        }

        Column {
            id: sheetColumn
            anchors.fill: parent
            anchors.leftMargin: Math.round(18 * Properties.displayScale)
            anchors.rightMargin: Math.round(18 * Properties.displayScale)
            anchors.topMargin: Math.round(10 * Properties.displayScale)
            anchors.bottomMargin: Math.round(16 * Properties.displayScale)
            spacing: Math.round(14 * Properties.displayScale)

            // Top Drag Handle Pill
                Item {
                    width: parent.width
                    height: Math.round(16 * Properties.displayScale)

                    Rectangle {
                        anchors.centerIn: parent
                        width: Math.round(36 * Properties.displayScale)
                        height: Math.round(4 * Properties.displayScale)
                        radius: Math.round(2 * Properties.displayScale)
                    color: Qt.alpha(Colors.surfaceVariantOn, 0.65)
                }

                TapHandler {
                    onTapped: WidgetService.closePicker()
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Widgets"
                color: Colors.surfaceOn
                font.pixelSize: Properties.fontHeadlineSmall
                font.weight: Font.DemiBold
            }

            M3Searchbar {
                id: widgetSearch
                width: parent.width
                barHeight: 50
                fontPixelSize: Properties.fontBodyLarge
                color: Qt.alpha(Colors.surfaceContainerLowest, Math.max(0.75, Properties.transparency))
                focusedBorder: false
                border.width: 0
                placeholderText: "Search widgets"
                text: root.searchQuery
                onTextChanged: {
                    if (root.searchQuery !== text) root.searchQuery = text;
                }
                onEscapePressed: WidgetService.closePicker()
            }

    // Container for the widget previews.
            Flickable {
                width: parent.width
                height: Math.max(140, sheetColumn.height - y)
                contentWidth: width
                contentHeight: sharedStageContainer.implicitHeight + 24
                clip: true
                boundsBehavior: Flickable.DragOverBounds

                ScrollBar.vertical: ScrollBar {
                    policy: ScrollBar.AsNeeded
                }

                Rectangle {
                    id: sharedStageContainer
                    width: parent.width
                    implicitHeight: widgetsFlow.implicitHeight + 32
                    radius: Math.round(28 * Properties.displayScale)
                    color: Qt.alpha(Colors.surfaceOn, 0.06)

                    Flow {
                        id: widgetsFlow
                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.margins: Math.round(16 * Properties.displayScale)
                        spacing: Math.round(16 * Properties.displayScale)

                        readonly property real halfWidth: Math.floor((width - spacing) / 2)

                        Repeater {
                            model: root.filteredWidgets

                            WidgetPickerCard {
                                required property var modelData
                                widgetDef: modelData
                                width: modelData.defaultCols >= 4
                                    ? widgetsFlow.width
                                    : widgetsFlow.halfWidth
                            }
                        }
                    }
                }
            }
        }
    }

    // Drag preview for a new widget.
    Item {
        id: dragGhostLayer
        anchors.fill: parent
        visible: root.isNewWidgetDrag

        readonly property real gridX: Math.round(36 * Properties.displayScale)
        readonly property real gridY: Properties.barHeight + Properties.barMargins + Math.round(72 * Properties.displayScale)
        readonly property real gridW: Math.max(200, root.width - gridX * 2)
        readonly property real gridH: Math.max(Math.round(200 * Properties.displayScale), root.height - gridY - Math.round(36 * Properties.displayScale))
        readonly property real cellW: gridW / WidgetService.gridCols
        readonly property real cellH: gridH / WidgetService.gridRows

        readonly property var draggingDef: {
            void(WidgetService.availableWidgets);
            return WidgetService.getWidgetDef(WidgetService.draggingWidgetId);
        }

        Keys.onEscapePressed: event => {
            event.accepted = true;
            WidgetService.cancelDrag();
        }

            Item {
                width: WidgetService.dragCols * dragGhostLayer.cellW - Math.round(12 * Properties.displayScale)
                height: WidgetService.dragRows * dragGhostLayer.cellH - Math.round(12 * Properties.displayScale)
            x: WidgetService.dragScreenX - width * 0.5
            y: WidgetService.dragScreenY - height * 0.5
            opacity: WidgetService.overRemoveZone ? 0.55 : 0.92
            scale: WidgetService.overRemoveZone ? 0.86 : 1.04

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

            Loader {
                anchors.fill: parent
                source: dragGhostLayer.draggingDef ? dragGhostLayer.draggingDef.fileUrl : ""
                onLoaded: {
                    if (!item) return;
                    if ("previewMode" in item) item.previewMode = true;
                    if ("cols" in item) item.cols = WidgetService.dragCols;
                    if ("rows" in item) item.rows = WidgetService.dragRows;
                }
            }
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.ClosedHandCursor

            onPositionChanged: mouse => {
                WidgetService.updateDragPosition(
mouse.x, mouse.y,
dragGhostLayer.gridX, dragGhostLayer.gridY,
dragGhostLayer.gridW, dragGhostLayer.gridH
);
}
onPressed: mouse => {
WidgetService.updateDragPosition(
mouse.x, mouse.y,
dragGhostLayer.gridX, dragGhostLayer.gridY,
dragGhostLayer.gridW, dragGhostLayer.gridH
);
}
onReleased: WidgetService.finishDrag()
}
}
}
