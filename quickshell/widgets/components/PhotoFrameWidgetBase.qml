// widgets/components/PhotoFrameWidgetBase.qml
import QtQuick
import QtQuick.Effects
import Quickshell
import "../.."
import "../../config"
import "../../M3"

Item {
    id: base

    property bool previewMode: false
    property int cols: 2
    property int rows: 2
    property string instanceId: ""
    property var widgetConfig: ({})
    property var widgetService: null

    // "shape" (uses M3Shape) | "circle" | "squircle" | "pill" | "rect"
    property string frameType: "shape"
    property string m3Shape: M3Shapes.cookie4

    // Live-reactive lookup from widgetService.placedWidgets (with widgetConfig fallback)
    readonly property var liveConfig: {
        if (widgetService && instanceId.length > 0 && Array.isArray(widgetService.placedWidgets)) {
            for (let i = 0; i < widgetService.placedWidgets.length; ++i) {
                if (widgetService.placedWidgets[i].instanceId === instanceId) {
                    return widgetService.placedWidgets[i].config || ({});
                }
            }
        }
        return widgetConfig || ({});
    }

    readonly property var configuredPaths: {
        const cfg = liveConfig;
        if (!cfg) return [];
        if (Array.isArray(cfg.photoPaths) && cfg.photoPaths.length > 0) {
            return cfg.photoPaths;
        }
        if (typeof cfg.photoPath === "string" && cfg.photoPath.length > 0) {
            return [cfg.photoPath];
        }
        return [];
    }

    readonly property bool isAwaitingSetup: !previewMode && instanceId.length > 0 && !Boolean(liveConfig && liveConfig.setupComplete) && configuredPaths.length === 0

    opacity: isAwaitingSetup ? 0.0 : 1.0

    property bool _onboardingTriggered: false
    onIsAwaitingSetupChanged: {
        if (isAwaitingSetup && !_onboardingTriggered) {
            _onboardingTriggered = true;
            Qt.callLater(() => {
                if (base.isAwaitingSetup)
                    onboardingLoader.active = true;
            });
        }
    }

    Loader {
        id: onboardingLoader
        active: false
        source: Qt.resolvedUrl("../PhotoFrameView.qml")
        onLoaded: {
            if (!item) return;
            item.instanceId = base.instanceId;
            item.widgetConfig = Qt.binding(() => base.liveConfig);
            item.widgetService = base.widgetService;
            item.startOnboarding();
        }
    }

    property int currentPhotoIndex: 0
    onConfiguredPathsChanged: {
        if (currentPhotoIndex >= configuredPaths.length) {
            currentPhotoIndex = 0;
        }
    }

    Timer {
        id: slideshowTimer
        interval: (base.liveConfig && base.liveConfig.intervalMs) ? base.liveConfig.intervalMs : 3600000
        running: !base.previewMode && base.visible && base.configuredPaths.length > 1
        repeat: true
        onTriggered: {
            base.currentPhotoIndex = (base.currentPhotoIndex + 1) % base.configuredPaths.length;
        }
    }

    readonly property url fallbackPreviewUrl: Qt.resolvedUrl("fox.jpg")
    readonly property url resolvedPhotoUrl: {
        if (previewMode || configuredPaths.length === 0) return fallbackPreviewUrl;
        const p = configuredPaths[currentPhotoIndex % configuredPaths.length] || "";
        return p.startsWith("file://") ? p : ("file://" + p);
    }
    readonly property bool isPlaceholder: !previewMode && configuredPaths.length === 0

    implicitWidth: Math.round(196 * Properties.displayScale)
    implicitHeight: Math.round(196 * Properties.displayScale)

    readonly property bool isWideFrame: frameType === "pill" || frameType === "rect"
    readonly property real stageW: isWideFrame ? width : Math.min(width, height)
    readonly property real stageH: isWideFrame ? Math.min(height, width * 0.68) : Math.min(width, height)

    Item {
        id: frameStage
        anchors.centerIn: parent
        width: base.stageW
        height: base.stageH

        Image {
            id: photoSource
            anchors.fill: parent
            visible: false
            asynchronous: true
            cache: true
            smooth: true
            mipmap: true
            fillMode: Image.PreserveAspectCrop
            source: base.resolvedPhotoUrl
            layer.enabled: true
            layer.smooth: true
        }

        // 2. High-DPI Supersampled Vector Mask Layer
        Item {
            id: maskLayer
            anchors.fill: parent
            visible: false
            layer.enabled: true
            layer.smooth: true
            layer.samples: 4
            layer.textureSize: Qt.size(Math.max(1, Math.round(width * 2)), Math.max(1, Math.round(height * 2)))

            M3Shape {
                anchors.fill: parent
                visible: base.frameType === "shape"
                shape: base.m3Shape
                color: "#FFFFFF"
            }

            Rectangle {
                anchors.fill: parent
                visible: base.frameType !== "shape"
                color: "#FFFFFF"
                antialiasing: true
                radius: {
                    if (base.frameType === "circle" || base.frameType === "pill") {
                        return Math.min(width, height) * 0.5;
                    }
                    if (base.frameType === "squircle") {
                        return Math.round(Math.min(width, height) * 0.24);
                    }
                    return Math.round(Math.min(width, height) * 0.18);
                }
            }
        }

        // 3. Clean Alpha Mask Output (maskThresholdMin >= maskSpreadAtMin keeps outside strictly 0.0)
        MultiEffect {
            anchors.fill: parent
            source: photoSource
            maskEnabled: true
            maskSource: maskLayer
            maskThresholdMin: 0.5
            maskSpreadAtMin: 0.35
            visible: photoSource.status === Image.Ready
        }

        Rectangle {
            anchors.fill: parent
            visible: photoSource.status !== Image.Ready
            radius: Math.min(width, height) * 0.22
            color: Colors.surfaceContainerHigh
        }

        // Only shown when no photo is configured yet
        Rectangle {
            visible: base.isPlaceholder && width >= Math.round(120 * Properties.displayScale)
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Math.round(12 * Properties.displayScale)
            height: Math.round(28 * Properties.displayScale)
            width: hintRow.implicitWidth + Math.round(20 * Properties.displayScale)
            radius: height / 2
            color: Qt.alpha(Colors.surfaceContainerHighest, 0.88)

            Row {
                id: hintRow
                anchors.centerIn: parent
                spacing: 6

                Item {
                    width: 14
                    height: 14
                    anchors.verticalCenter: parent.verticalCenter

                    Image {
                        id: addPhotoIcon
                        anchors.fill: parent
                        visible: false
                        sourceSize: Qt.size(28, 28)
                        source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/add_photo_alternate_24dp.svg")
                    }

                    MultiEffect {
                        anchors.fill: addPhotoIcon
                        source: addPhotoIcon
                        visible: addPhotoIcon.status === Image.Ready
                        autoPaddingEnabled: false
                        colorization: 1.0
                        colorizationColor: Colors.primary
                    }
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Choose photos"
                    color: Colors.surfaceOn
                    font.pixelSize: Properties.fontLabelSmall
                    font.weight: Font.DemiBold
                }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (base.widgetService && base.instanceId.length > 0) {
                        base.widgetService.openWidgetConfig(base.instanceId);
                    }
                }
            }
        }
    }
}
