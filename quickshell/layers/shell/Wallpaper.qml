// layers/shell/Wallpaper.qml
import QtQuick
import QtQuick.Effects
import QtMultimedia
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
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

    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "quickshell:wallpaper"
    WlrLayershell.layer: WlrLayer.Background
    color: Colors.background

    // Alternate A/B slots to preserve video playback during transitions.
    property int activeSlot: 0
    property string sourceA: ""
    property string sourceB: ""
    property bool transitioning: false
    property real rippleProgress: 0.0

    readonly property string activePath: WallpaperService.currentWallpaper
    readonly property var hyprMonitor: Hyprland.monitorFor(root.screen)
    property bool inSpecialWorkspace: false

    function toFileUrl(path) {
        if (!path) return "";
        return path.startsWith("file://") ? path : ("file://" + path);
    }

    function isVideo(url) {
        if (!url) return false;
        const lower = url.toLowerCase();
        return lower.endsWith(".mp4") || lower.endsWith(".webm") || lower.endsWith(".mkv") || lower.endsWith(".mov");
    }

    Component.onCompleted: {
        if (activePath !== "") {
            sourceA = toFileUrl(activePath);
            activeSlot = 0;
        }
        Hyprland.refreshMonitors();
    }

    Connections {
        target: Hyprland

        function onRawEvent(event) {
            if (event.name === "activespecial") {
                const parts = event.data.split(",");
                const wsName = (parts.length > 0 ? parts[0] : "").trim();
                const monName = (parts.length > 1 ? parts[1] : "").trim();

                if (!root.hyprMonitor || monName === "" || monName === root.hyprMonitor.name) {
                    root.inSpecialWorkspace = wsName.length > 0;
                }
            }
        }
    }

    property bool waitingForVideoReady: false

    Timer {
        id: videoReadyTimeout
        interval: 600
        onTriggered: {
            if (root.waitingForVideoReady) {
                root.waitingForVideoReady = false;
                revealAnim.restart();
            }
        }
    }

    onActivePathChanged: {
        videoReadyTimeout.stop();
        waitingForVideoReady = false;
        const url = toFileUrl(activePath);
        if (!url) return;

        const currentActiveUrl = (activeSlot === 0) ? sourceA : sourceB;
        if (currentActiveUrl === "") {
            sourceA = url;
            activeSlot = 0;
            return;
        }

        // Finish the current transition before starting another.
        if (transitioning) {
            revealAnim.stop();
            const oldSlot = activeSlot;
            activeSlot = 1 - activeSlot;
            if (oldSlot === 0) sourceA = "";
            else sourceB = "";
            transitioning = false;
            rippleProgress = 0.0;
        }

        const refreshedActiveUrl = (activeSlot === 0) ? sourceA : sourceB;
        if (url === refreshedActiveUrl) return;

        // Load incoming wallpaper into the inactive slot
        const targetSlot = 1 - activeSlot;
        if (targetSlot === 0) sourceA = url;
        else sourceB = url;

        rippleProgress = 0.0;
        transitioning = true;

        if (isVideo(url)) {
            waitingForVideoReady = true;
            videoReadyTimeout.restart();
        } else {
            revealAnim.restart();
        }
    }

    NumberAnimation {
        id: revealAnim
        target: root
        property: "rippleProgress"
        from: 0.0
        to: 1.08
        duration: Animations.expressiveSlowSpatialDuration
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Animations.expressiveSlowSpatialCurve

        onFinished: {
            const oldSlot = root.activeSlot;
            root.activeSlot = 1 - root.activeSlot;
            root.transitioning = false;
            root.rippleProgress = 0.0;

            // Unload the previous slot without stopping the active player.
            if (oldSlot === 0) root.sourceA = "";
            else root.sourceB = "";
        }
    }

    // Apply blur and dim to both wallpaper layers and transitions.
    Item {
        id: wallpaperStage
        anchors.fill: parent

        // Slot A
        Item {
            id: slotAContainer
            anchors.fill: parent
            visible: root.sourceA !== "" && (root.activeSlot === 0 || root.transitioning)
            readonly property bool showingVideo: root.isVideo(root.sourceA)

            Image {
                anchors.fill: parent
                source: slotAContainer.showingVideo
                    ? WallpaperService.getThumbnailUrl(root.sourceA.replace(/^file:\/\//, ""))
                    : root.sourceA
                sourceSize.height: root.height
                fillMode: Image.PreserveAspectCrop
                asynchronous: false
                cache: false
            }

            MediaPlayer {
                id: playerA
                source: slotAContainer.showingVideo ? root.sourceA : ""
                loops: MediaPlayer.Infinite
                audioOutput: null
                videoOutput: videoOutputA
                onSourceChanged: {
                    if (source != "") play();
                    else stop();
                }
                onPositionChanged: pos => {
                    if (root.waitingForVideoReady && root.activeSlot === 1 && pos > 0) {
                        root.waitingForVideoReady = false;
                        videoReadyTimeout.stop();
                        revealAnim.restart();
                    }
                }

            }

            VideoOutput {
                id: videoOutputA
                anchors.fill: parent
                visible: slotAContainer.showingVideo
                fillMode: VideoOutput.PreserveAspectCrop
            }
        }

        // Slot B
        Item {
            id: slotBContainer
            anchors.fill: parent
            visible: root.sourceB !== "" && (root.activeSlot === 1 || root.transitioning)
            readonly property bool showingVideo: root.isVideo(root.sourceB)

            Image {
                anchors.fill: parent
                source: slotBContainer.showingVideo
                    ? WallpaperService.getThumbnailUrl(root.sourceB.replace(/^file:\/\//, ""))
                    : root.sourceB
                sourceSize.height: root.height
                fillMode: Image.PreserveAspectCrop
                asynchronous: false
                cache: false
            }

            MediaPlayer {
                id: playerB
                source: slotBContainer.showingVideo ? root.sourceB : ""
                loops: MediaPlayer.Infinite
                audioOutput: null
                videoOutput: videoOutputB
                onSourceChanged: {
                    if (source != "") play();
                    else stop();
                }
                onPositionChanged: pos => {
                    if (root.waitingForVideoReady && root.activeSlot === 0 && pos > 0) {
                        root.waitingForVideoReady = false;
                        videoReadyTimeout.stop();
                        revealAnim.restart();
                    }
                }

            }

            VideoOutput {
                id: videoOutputB
                anchors.fill: parent
                visible: slotBContainer.showingVideo
                fillMode: VideoOutput.PreserveAspectCrop
            }
        }

        // Texture capture sources for the shader
        ShaderEffectSource {
            id: textureA
            sourceItem: slotAContainer
            live: true
            hideSource: false
            visible: false
        }

        ShaderEffectSource {
            id: textureB
            sourceItem: slotBContainer
            live: true
            hideSource: false
            visible: false
        }

        // Ripple transition shader (maps activeSlot -> source1, incoming slot -> source2)
        ShaderEffect {
            id: rippleShader
            anchors.fill: parent
            visible: root.transitioning

            property variant source1: root.activeSlot === 0 ? textureA : textureB
            property variant source2: root.activeSlot === 0 ? textureB : textureA
            property real progress: root.rippleProgress
            property real feather: 0.08
            property real aspectRatio: root.width / Math.max(1, root.height)
            property point center: WallpaperService.rippleOrigin
            property size size1: Qt.size(root.width, root.height)
            property size size2: Qt.size(root.width, root.height)

            fragmentShader: Qt.resolvedUrl("../../shaders/ripple.frag.qsb")
        }
    }

        // Mask the desktop area during widget dragging.
    Item {
        id: widgetAreaMask
        anchors.fill: parent
        layer.enabled: true
        layer.smooth: true
        visible: false

        Rectangle {
            x: 30
            y: Properties.barHeight + Properties.barMargins + 66
            width: Math.max(200, parent.width - 60)
            height: Math.max(200, parent.height - y - 30)
            radius: 32
            color: "white"
            antialiasing: true
        }
    }

    // Blur the screen for special workspaces or outside the widget work area.
    MultiEffect {
        id: specialBlur
        anchors.fill: wallpaperStage
        source: wallpaperStage
        autoPaddingEnabled: false
        blurEnabled: blur > 0.001
        blurMax: 64

        readonly property bool isWidgetDragHere: WidgetService.isDragging
            && root.screen
            && WidgetService.dragScreenName === root.screen.name

        maskEnabled: !root.inSpecialWorkspace && isWidgetDragHere
        maskSource: widgetAreaMask
        maskInverted: true

        blur: root.inSpecialWorkspace ? 0.85 : (isWidgetDragHere ? 0.45 : 0.0)

        Behavior on blur {
            NumberAnimation {
                duration: Animations.expressiveFastSpatialDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveFastSpatialCurve
            }
        }
    }


    // Special workspace dim scrim
    Rectangle {
        id: specialDim
        anchors.fill: parent
        color: Colors.surface ?? "#000000"
        opacity: root.inSpecialWorkspace ? 0.75 : 0.0
        visible: opacity > 0.001

        Behavior on opacity {
            NumberAnimation {
duration: Animations.expressiveFastEffectsDuration
easing.type: Easing.BezierSpline
easing.bezierCurve: Animations.expressiveFastEffectsCurve
}
}
}
// Open the desktop context menu on hold or right-click.
MouseArea {
id: desktopHoldArea
anchors.fill: parent
acceptedButtons: Qt.LeftButton | Qt.RightButton
enabled: !root.inSpecialWorkspace
property real pressX: 0
property real pressY: 0
Timer {
id: longPressTimer
interval: 420
repeat: false
onTriggered: {
Properties.openDesktopMenu(root.screen, desktopHoldArea.pressX, desktopHoldArea.pressY);
}
}
onPressed: mouse => {
pressX = mouse.x;
pressY = mouse.y;
if (mouse.button === Qt.RightButton) {
longPressTimer.stop();
Properties.openDesktopMenu(root.screen, mouse.x, mouse.y);
} else if (mouse.button === Qt.LeftButton) {
longPressTimer.restart();
}
}
onPositionChanged: mouse => {
if (!longPressTimer.running) return;
const dx = mouse.x - pressX;
const dy = mouse.y - pressY;
if ((dx * dx + dy * dy) > 64) {
longPressTimer.stop();
}
}
onReleased: longPressTimer.stop()
onCanceled: longPressTimer.stop()
}
}
