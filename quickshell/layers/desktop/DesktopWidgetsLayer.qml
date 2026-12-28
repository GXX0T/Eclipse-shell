// layers/desktop/DesktopWidgetsLayer.qml
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import "./"
import "./components"
import "../.."
import "../../config"
import "../../services"
PanelWindow {
    id: root

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "quickshell:desktop-widgets"
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    readonly property string screenName: root.screen ? root.screen.name : ""
    readonly property var screenWidgets: WidgetService.widgetsForScreen(screenName)
    readonly property bool isTargetScreen: WidgetService.dragScreenName === screenName
    readonly property bool isEditingThisScreen: WidgetService.isDragging && isTargetScreen

    readonly property bool isResizeActiveThisScreen: {
        if (WidgetService.resizingInstanceId === "") return false;
        for (let i = 0; i < screenWidgets.length; ++i) {
            if (screenWidgets[i].instanceId === WidgetService.resizingInstanceId) return true;
        }
        return false;
    }

    readonly property var configWidgetData: {
        if (WidgetService.configInstanceId === "") return null;
        for (let i = 0; i < screenWidgets.length; ++i) {
            if (screenWidgets[i].instanceId === WidgetService.configInstanceId) return screenWidgets[i];
        }
        return null;
    }

    readonly property bool isConfigActiveThisScreen: configWidgetData !== null

    readonly property bool captureFullScreenMask: root.isEditingThisScreen || root.isResizeActiveThisScreen || root.isConfigActiveThisScreen

    visible: screenWidgets.length > 0 || captureFullScreenMask || WidgetService.showDebugGrid

    readonly property var hyprMonitor: Hyprland.monitorFor(root.screen)
    property bool inSpecialWorkspace: false

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "activespecial") {
                const parts = event.data.split(",");
                const wsName = (parts.length > 0 ? parts[0] : "").trim();
                const monName = (parts.length > 1 ? parts[1] : "").trim();
                if (!root.hyprMonitor || monName === "" || monName === root.hyprMonitor.name) {
                    root.inSpecialWorkspace = wsName.length > 0;
                    if (root.inSpecialWorkspace) {
                        WidgetService.closeWidgetConfig();
                        WidgetService.clearResizeSelection();
                    }
                }
            } else if (
                event.name === "workspace" ||
                event.name === "workspacev2" ||
                event.name === "focusedmon" ||
                event.name === "activewindow"
            ) {
                WidgetService.closeWidgetConfig();
                WidgetService.clearResizeSelection();
            }
        }
    }

    Connections {
        target: Properties
        function onCommandCenterOpenChanged() {
            if (Properties.commandCenterOpen) WidgetService.closeWidgetConfig();
        }
        function onSettingsOpenChanged() {
            if (Properties.settingsOpen) WidgetService.closeWidgetConfig();
        }
        function onDesktopMenuOpenChanged() {
            if (Properties.desktopMenuOpen) WidgetService.closeWidgetConfig();
        }
        function onPowerMenuOpenChanged() {
            if (Properties.powerMenuOpen) WidgetService.closeWidgetConfig();
        }
    }

    // Usable desktop grid bounds (below top bar + space for top Remove pill)
    readonly property real gridX: Math.round(36 * Properties.displayScale)
    readonly property real gridY: Properties.barHeight + Properties.barMargins + Math.round(72 * Properties.displayScale)
    readonly property real gridW: Math.max(200, root.width - gridX * 2)
    readonly property real gridH: Math.max(Math.round(200 * Properties.displayScale), root.height - gridY - Math.round(36 * Properties.displayScale))

    readonly property real cellW: gridW / WidgetService.gridCols
    readonly property real cellH: gridH / WidgetService.gridRows

    mask: Region {
        item: root.captureFullScreenMask ? fullMaskItem : null
        regions: root.captureFullScreenMask ? [] : widgetRegions.instances
    }

    Item {
        id: fullMaskItem
        anchors.fill: parent

        TapHandler {
            enabled: (root.isResizeActiveThisScreen || root.isConfigActiveThisScreen) && !WidgetService.isResizingHandle
            onTapped: {
                WidgetService.clearResizeSelection();
                WidgetService.closeWidgetConfig();
            }
        }
    }

    Variants {
        id: widgetRegions
        model: root.screenWidgets

        delegate: Region {
            required property var modelData
            x: root.gridX + modelData.col * root.cellW + 6
            y: root.gridY + modelData.row * root.cellH + 6
            width: modelData.cols * root.cellW - 12
            height: modelData.rows * root.cellH - 12
        }
    }

    // Remove target shown while dragging a widget.
    Rectangle {
        id: topRemovePill
        readonly property bool showRemove: root.isEditingThisScreen
        readonly property bool activeHover: WidgetService.overRemoveZone

        anchors.horizontalCenter: parent.horizontalCenter
        y: showRemove ? (Properties.barHeight + Properties.barMargins + Math.round(14 * Properties.displayScale)) : (Properties.barHeight - Math.round(44 * Properties.displayScale))
        width: removePillRow.implicitWidth + Math.round(44 * Properties.displayScale)
        height: Math.round(44 * Properties.displayScale)
        radius: Math.round(22 * Properties.displayScale)
        opacity: showRemove ? 1.0 : 0.0
        scale: activeHover ? 1.05 : 1.0
        visible: opacity > 0.01
        z: 20

        color: activeHover
            ? Colors.errorContainer
            : Qt.alpha(Colors.surfaceContainerHigh, Math.max(0.75, Properties.transparency))
        border.width: Math.round(1.5 * Properties.displayScale)
        border.color: activeHover
            ? Colors.error
            : Qt.alpha(Colors.surfaceOn, 0.65)

    Behavior on y {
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

        Behavior on scale {
            NumberAnimation {
                duration: Animations.standardFastSpatialDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.standardFastSpatialCurve
            }
        }

        Behavior on color {
            ColorAnimation {
                duration: Animations.standardFastEffectsDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.standardFastEffectsCurve
            }
        }

        Row {
            id: removePillRow
            anchors.centerIn: parent
            spacing: Math.round(8 * Properties.displayScale)

            Image {
                id: closeIcon
                anchors.verticalCenter: parent.verticalCenter
                width: Math.round(18 * Properties.displayScale)
                height: Math.round(18 * Properties.displayScale)
                source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("close_24dp.svg"))
                sourceSize: Qt.size(Math.round(18 * Properties.displayScale), Math.round(18 * Properties.displayScale))
                visible: false
            }

                MultiEffect {
                anchors.verticalCenter: parent.verticalCenter
                width: Math.round(18 * Properties.displayScale)
                height: Math.round(18 * Properties.displayScale)
                source: closeIcon
                visible: closeIcon.status === Image.Ready
                colorization: 1.0
                colorizationColor: topRemovePill.activeHover ? Colors.errorContainerOn : Colors.surfaceOn
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "Remove"
                color: topRemovePill.activeHover ? Colors.errorContainerOn : Colors.surfaceOn
                font.pixelSize: Properties.fontBodyMedium
                font.weight: Font.Medium
            }
        }
    }

    // Desktop grid and work area.
    Item {
        id: gridCanvas
        x: root.gridX
        y: root.gridY
        width: root.gridW
        height: root.gridH
        opacity: root.inSpecialWorkspace ? 0.0 : 1.0
        visible: opacity > 0.01

        Behavior on opacity {
            NumberAnimation {
                duration: Animations.standardFastEffectsDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.standardFastEffectsCurve
            }
        }

        // Work area shown while moving a widget.
        Rectangle {
            id: workableAreaFrame
            anchors.fill: parent
            anchors.margins: -Math.round(6 * Properties.displayScale)
            radius: Math.round(32 * Properties.displayScale)
            color: Qt.alpha(Colors.surfaceOn, 0.08)
        border.width: Math.round(1.5 * Properties.displayScale)
            border.color: Qt.alpha(Colors.surfaceOn, 0.55)
            opacity: root.isEditingThisScreen ? 1.0 : 0.0
            scale: root.isEditingThisScreen ? 1.0 : 0.98
            visible: opacity > 0.01

            Behavior on opacity {
                NumberAnimation {
                    duration: Animations.standardDefaultEffectsDuration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Animations.standardDefaultEffectsCurve
                }
            }

            Behavior on scale {
                NumberAnimation {
                    duration: Animations.standardFastSpatialDuration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Animations.standardFastSpatialCurve
                }
            }
        }

        // 1. Optional Debug Grid Cell Guides (off by default)
        Repeater {
            model: WidgetService.showDebugGrid
                ? (WidgetService.gridCols * WidgetService.gridRows)
                : 0

            Item {
                required property int index
                readonly property int c: index % WidgetService.gridCols
                readonly property int r: Math.floor(index / WidgetService.gridCols)

                x: c * root.cellW
                y: r * root.cellH
                width: root.cellW
                height: root.cellH

                Rectangle {
                    anchors.fill: parent
                    anchors.margins: Math.round(6 * Properties.displayScale)
                    radius: Math.round(20 * Properties.displayScale)
                    color: Qt.alpha(Colors.surfaceContainerHigh, 0.24)
                    border.width: Math.round(1 * Properties.displayScale)
                    border.color: Qt.alpha(Colors.outlineVariant, 0.40)
                }
            }
        }

        // Snap-to-grid target frame.
        Rectangle {
            id: dropTargetPreview
            visible: root.isEditingThisScreen
                     && !WidgetService.overRemoveZone
                     && WidgetService.hoverCol >= 0
                     && WidgetService.hoverRow >= 0
            x: WidgetService.hoverCol * root.cellW + 6
            y: WidgetService.hoverRow * root.cellH + 6
            width: WidgetService.dragCols * root.cellW - Math.round(12 * Properties.displayScale)
            height: WidgetService.dragRows * root.cellH - Math.round(12 * Properties.displayScale)
            radius: Math.round(26 * Properties.displayScale)
            color: WidgetService.hoverValid
                ? Qt.alpha(Colors.surfaceOn, 0.06)
                : Qt.alpha(Colors.error, 0.16)
            border.width: Math.round(2 * Properties.displayScale)
            border.color: WidgetService.hoverValid
? Qt.alpha(Colors.surfaceOn, 0.75)
: Colors.error
Behavior on x {
NumberAnimation {
duration: Animations.standardFastSpatialDuration
easing.type: Easing.BezierSpline
easing.bezierCurve: Animations.standardFastSpatialCurve
}
}
Behavior on y {
NumberAnimation {
duration: Animations.standardFastSpatialDuration
easing.type: Easing.BezierSpline
easing.bezierCurve: Animations.standardFastSpatialCurve
}
}
}
// 3. Placed Desktop Widgets for this screen
Repeater {
model: root.screenWidgets
        DesktopWidgetSlot {
required property var modelData
widgetData: modelData
cellW: root.cellW
cellH: root.cellH
gridX: root.gridX
gridY: root.gridY
gridW: root.gridW
gridH: root.gridH
        }
        }

    }

    PanelWindow {
        id: floatingConfigWin
        screen: root.screen
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "quickshell:desktop-menu"
        WlrLayershell.keyboardFocus: root.isConfigActiveThisScreen
            ? WlrKeyboardFocus.OnDemand
            : WlrKeyboardFocus.None
        visible: root.isConfigActiveThisScreen || floatingConfigCard.opacity > 0.01

        Item {
            anchors.fill: parent

            TapHandler {
                enabled: root.isConfigActiveThisScreen
                onTapped: WidgetService.closeWidgetConfig()
            }
        }

        WidgetFloatingConfigComponent {
            id: floatingConfigCard
            windowOffsetX: root.gridX
            windowOffsetY: root.gridY
            widgetData: root.configWidgetData
            widgetDef: root.configWidgetData
                ? WidgetService.getWidgetDef(root.configWidgetData.widgetId)
                : null
            anchorRect: root.configWidgetData
                ? Qt.rect(
                    root.gridX + root.configWidgetData.col * root.cellW + 6,
                    root.gridY + root.configWidgetData.row * root.cellH + 6,
                    root.configWidgetData.cols * root.cellW - 12,
                    root.configWidgetData.rows * root.cellH - 12
                )
                : Qt.rect(0, 0, 0, 0)
            boundsW: root.width
            boundsH: root.height
        }
    }
}
