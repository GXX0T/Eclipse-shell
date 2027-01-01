// layers/command_center/CommandCenter.qml

import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import "../.."
import "../../config"
import "../../components"
import "../../M3"
import "../../services"
import "../../widgets"

Item {
    id: root

    property real shadeProgress: 0.0
    property real expandProgress: 0.0
    property real maxScreenWidth: 1920
    property real maxScreenHeight: 1080

    readonly property bool isSecondStage: expandProgress > 0.5
    readonly property bool blockShadeGestures: brightnessSlider.dragging || quickGrid.editMode
    readonly property real uniformMargin: Properties.unionMargin + Properties.unionPadding

    readonly property real maxUsableNotchWidth: Math.max(360, maxScreenWidth - (uniformMargin * 4))
    readonly property real wideNotchWidth: Math.min(
        maxUsableNotchWidth,
        Math.min(
            Math.round(920 * Properties.displayScale),
            Math.max(540, Math.round(maxScreenWidth * 0.40))
        )
    )
    readonly property real slimNotchWidth: Math.min(
        maxUsableNotchWidth,
        Math.min(Math.round(480 * Properties.displayScale), Math.max(360, maxScreenWidth - (uniformMargin * 2)))
    )

    readonly property real rawNotchWidth: wideNotchWidth + (slimNotchWidth - wideNotchWidth) * expandProgress
    readonly property real notchWidth: Math.round(rawNotchWidth / 2) * 2

    readonly property real stage1Height: Properties.barHeight + stage1Col.implicitHeight + (uniformMargin * 2)
    readonly property real stage2Height: Properties.barHeight + stage2Col.implicitHeight + uniformMargin
    readonly property real contentHeight: stage1Height + (stage2Height - stage1Height) * expandProgress

    implicitHeight: contentHeight
    opacity: Math.max(0.0, Math.min(1.0, (shadeProgress - 0.15) / 0.45))

    visible: shadeProgress > 0.01

    Connections {
        target: Properties
        function onCommandCenterOpenChanged() {
            if (!Properties.commandCenterOpen) {
                if (quickGrid.editMode) quickGrid.editMode = false;
                NotificationService.flushSnoozedFromShade();
            }
        }
    }

    IpcHandler {
        target: "commandCenter"
        function toggle(): void {
            Properties.commandCenterOpen = !Properties.commandCenterOpen;
        }
        function open(): void {
            Properties.commandCenterOpen = true;
        }
        function close(): void {
            Properties.commandCenterOpen = false;
        }
        function expand(): void {
            Properties.commandCenterOpen = true;
            Properties.commandCenterExpanded = true;
        }
        function collapse(): void {
            Properties.commandCenterExpanded = false;
        }
    }

    focus: Properties.commandCenterOpen
    Keys.onEscapePressed: {
        if (quickGrid.editMode) {
            quickGrid.editMode = false;
        } else {
            Properties.commandCenterExpanded = false;
            Properties.commandCenterOpen = false;
        }
    }

    FontLoader {
        id: googleSansFlex
        source: "../../fonts/GoogleSansFlex.ttf"
    }

    // First pull: quick controls.
    ColumnLayout {
        id: stage1Col
        anchors.top: parent.top
        anchors.topMargin: Properties.barHeight + root.uniformMargin
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.max(300, root.notchWidth - (root.uniformMargin * 2))
        spacing: Properties.unionPadding

        opacity: Math.max(0.0, 1.0 - (root.expandProgress * 2.5))
        scale: 1.0 - (0.04 * root.expandProgress)
        visible: opacity > 0.01
        enabled: root.expandProgress < 0.35

        Item {
            id: brightnessPillFrame
            Layout.fillWidth: true
            implicitHeight: Properties.sys.grid.unit48

            Rectangle {
                anchors.fill: parent
                anchors.margins: -Properties.unionPadding
                radius: Properties.sys.shape.extraLarge
                color: brightnessSlider.dragging
                    ? Qt.alpha(Colors.surfaceContainerLow, Properties.transparency)
                    : "transparent"

                Behavior on color {
                    ColorAnimation {
                        duration: Animations.expressiveFastEffectsDuration
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Animations.expressiveFastEffectsCurve
                    }
                }
            }

            M3Slider {
                id: brightnessSlider
                anchors.fill: parent
                enabled: root.shadeProgress >= 0.98 || dragging
                variant: "brightness"
                minValue: 0.05
                maxValue: 1.0
                minActiveWidth: 0
                value: DisplayService.brightness
                iconSource: {
                    const b = DisplayService.brightness;
                    if (b <= 0.33) return Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("brightness_empty_24dp.svg"));
                    if (b <= 0.66) return Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("brightness_6_24dp.svg"));
                    return Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("brightness_7_fill_24dp.svg"));
                }
                onDraggingChanged: Properties.brightnessAdjusting = dragging
                onMoved: (val) => DisplayService.setBrightness(val)
                onWheelAdjusted: (delta) => DisplayService.setBrightness(DisplayService.brightness + delta)
            }
        }

        PagedQuickGrid {
            id: quickGrid
            Layout.fillWidth: true
            totalColumns: 6
            rowsPerPage: 2

            readonly property real maxCellForWidth: Math.floor((stage1Col.width - (tileGap * (totalColumns - 1))) / totalColumns)
            readonly property real baseCellSide: Math.max(40, Math.min(Properties.sys.grid.unit64 + Properties.sys.grid.micro, maxCellForWidth))
            readonly property real openSquish: 0.52 + 0.48 * Math.min(1.0, root.shadeProgress)
            readonly property real stageSquish: 1.0 - (0.48 * Math.min(1.0, root.expandProgress * 1.4))
            rowHeight: Math.max(24, Math.round(baseCellSide * openSquish * stageSquish))

            tileGap: Properties.unionPadding
            opacity: brightnessSlider.dragging ? 0.0 : 1.0
            onCloseRequested: Properties.commandCenterOpen = false

            Behavior on opacity {
                NumberAnimation {
                    duration: Animations.expressiveFastEffectsDuration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Animations.expressiveFastEffectsCurve
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: Math.round(240 * Properties.displayScale)
            visible: quickGrid.editMode && !brightnessSlider.dragging
            radius: Properties.sys.shape.extraLarge
            color: Qt.alpha(
                Colors.surfaceContainerLow,
                Properties.transparency * Math.max(0.0, Math.min(1.0, (root.shadeProgress - 0.45) / 0.55))
            )

            QuickTileCatalog {
                anchors.fill: parent
                anchors.margins: Properties.unionMargin
                registry: quickGrid.registry
                circleSize: Properties.sys.grid.unit64 + Properties.sys.grid.micro
                itemGap: Properties.unionPadding
            }
        }

        CommandCenterFooter {
            Layout.fillWidth: true
            opacity: brightnessSlider.dragging ? 0.0 : 1.0
            onCloseRequested: Properties.commandCenterOpen = false
            onPowerClicked: Properties.powerMenuOpen = true

            Behavior on opacity {
                NumberAnimation {
                    duration: Animations.expressiveFastEffectsDuration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Animations.expressiveFastEffectsCurve
                }
            }
        }
    }

    // Second pull: media and notifications.
    ColumnLayout {
        id: stage2Col
        anchors.top: parent.top
        anchors.topMargin: Properties.barHeight + root.uniformMargin
        anchors.horizontalCenter: parent.horizontalCenter
        width: root.slimNotchWidth
        height: Math.max(0, (root.contentHeight * root.shadeProgress) - Properties.barHeight - root.uniformMargin)
        spacing: root.uniformMargin

        opacity: Math.max(0.0, (root.expandProgress - 0.35) / 0.65)
        scale: 0.96 + (0.04 * root.expandProgress)
        visible: opacity > 0.01
        enabled: root.expandProgress > 0.65

        readonly property bool showMediaWidget: AudioService.pinMediaPlayer

        property real mediaExpandAnim: showMediaWidget ? 1.0 : 0.0
        Behavior on mediaExpandAnim {
            NumberAnimation {
                duration: Animations.expressiveFastSpatialDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveFastSpatialCurve
            }
        }

        Item {
            id: mediaWrapper
            Layout.fillWidth: true
            Layout.leftMargin: root.uniformMargin
            Layout.rightMargin: root.uniformMargin
            Layout.bottomMargin: -root.uniformMargin * (1.0 - stage2Col.mediaExpandAnim)
            implicitHeight: mediaObj.hasActiveMedia
                ? Math.round(Properties.mediaHeight * stage2Col.mediaExpandAnim)
                : 0
            opacity: stage2Col.mediaExpandAnim
            visible: stage2Col.mediaExpandAnim > 0.01 && mediaObj.hasActiveMedia
            clip: true

            MediaWidget {
                id: mediaObj
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                height: Properties.mediaHeight
                visible: hasActiveMedia
                radius: Properties.sys.shape.extraLarge
                onAudioDeviceClicked: {
                    Properties.commandCenterOpen = false;
                    Properties.openSettingsRoute("sound", "output");
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            implicitHeight: Math.round((500 - 90 * stage2Col.mediaExpandAnim) * Properties.displayScale)
            topLeftRadius: Properties.sys.shape.extraLarge
            topRightRadius: Properties.sys.shape.extraLarge
            bottomLeftRadius: Math.round(32 * Math.min(1.0, root.shadeProgress * 2.0))
            bottomRightRadius: Math.round(32 * Math.min(1.0, root.shadeProgress * 2.0))
            color: Qt.alpha(Colors.surfaceContainerLow, Properties.transparency)
            clip: true

            ShadeNotifications {
                anchors.fill: parent
                anchors.margins: root.uniformMargin
                onCloseRequested: Properties.commandCenterOpen = false
            }
        }
    }
}
