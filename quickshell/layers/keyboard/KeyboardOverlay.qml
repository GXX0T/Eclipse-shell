// layers/keyboard/KeyboardOverlay.qml

import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import QtQuick.Effects
import "../.."
import "../../config"
import "../../components"
import "../../services"
Scope {
    id: oskScope

    readonly property bool oskEnabled: Config.system.onScreenKeyboardEnabled
    readonly property bool oskTouchEnabled: Config.system.oskOnTouchScreens
    property bool keyboardExpanded: false

    property bool externalTarget: false

    property bool isDragging: false
    property string _dragOriginScreen: ""
    property bool hasCustomPos: false
    property string savedScreenName: ""
    property real savedX: -1
    property real savedY: -1
    property real savedWidth: -1
    property real savedHeight: -1
    property bool isDocked: false
    property real dockedHeight: 339
    property string keyboardStyle: "gboard"

    readonly property string stateUrl: Qt.resolvedUrl("osk_state.json").toString()
    readonly property string statePath: stateUrl.indexOf("file://") === 0 ? stateUrl.slice(7) : stateUrl

    property var _cachedScreens: []
    property var _screenByNameCache: ( {}
    )

    readonly property string targetScreenName: {
        const screens = oskScope._cachedScreens;
        if (!screens || screens.length === 0) return "";
        if (savedScreenName.length > 0) {
            const cached = oskScope._screenByNameCache[savedScreenName];
            if (cached) return savedScreenName;
        }
        return (screens[0] && screens[0].name) ? screens[0].name : "";
    }

    readonly property string effectiveHostScreenName: {
        if (isDragging && _dragOriginScreen.length > 0) {
            return _dragOriginScreen;
        }
        return targetScreenName;
    }

    FileView {
        id: stateFile
        path: oskScope.statePath
        blockLoading: false
        onLoaded: {
            try {
                const parsed = JSON.parse(stateFile.text());
                if (parsed && typeof parsed === "object") {
                    if (parsed.hasCustomPos) {
                        oskScope.hasCustomPos = true;
                        oskScope.savedScreenName = parsed.screenName || "";
                        oskScope.savedX = Number(parsed.x);
                        oskScope.savedY = Number(parsed.y);
                    }
                    if (Number(parsed.customWidth) > 0) {
                        oskScope.savedWidth = Number(parsed.customWidth);
                    }
                    if (Number(parsed.customHeight) > 0) {
                        oskScope.savedHeight = Number(parsed.customHeight);
                    }
                    if (typeof parsed.isDocked === "boolean") {
                        oskScope.isDocked = parsed.isDocked;
                    }
                    if (Number(parsed.dockedHeight) > 0) {
                        oskScope.dockedHeight = Number(parsed.dockedHeight);
                    }
                    if (typeof parsed.keyboardStyle === "string" && (parsed.keyboardStyle === "gboard" || parsed.keyboardStyle === "desktop")) {
                        oskScope.keyboardStyle = parsed.keyboardStyle;
                    }
                }
            } catch (e) {
            }
        }
    }

    property bool _persistDirty: false

    Timer {
        id: persistTimer
        interval: 300
        repeat: false
        onTriggered: {
            oskScope._persistDirty = false;
            oskScope.persistStateSync();
        }
    }

    function persistState() {
        if (!oskScope._persistDirty) {
            oskScope._persistDirty = true;
            persistTimer.restart();
        }
    }

    function persistStateSync() {
        const payload = JSON.stringify( {
            hasCustomPos: hasCustomPos,
            screenName: savedScreenName,
            x: Math.round(savedX),
            y: Math.round(savedY),
            customWidth: savedWidth > 0 ? Math.round(savedWidth) : -1,
            customHeight: savedHeight > 0 ? Math.round(savedHeight) : -1,
            isDocked: isDocked,
            dockedHeight: Math.round(dockedHeight),
            keyboardStyle: keyboardStyle
        });

        Quickshell.execDetached([
            "sh", "-c",
            "printf '%s\\n' \"$1\" > \"$2\"",
            "sh", payload, oskScope.statePath
        ]);
    }

    function updateScreenCache() {
        const screens = Quickshell.screens;
        oskScope._cachedScreens = screens || [];
        const cache = {}
        ;
        if (screens) {
            for (let i = 0; i < screens.length; ++i) {
                if (screens[i] && screens[i].name) {
                    cache[screens[i].name] = screens[i];
                }
            }
        }
        oskScope._screenByNameCache = cache;
    }

    Component.onCompleted: updateScreenCache()

    function findScreenByName(name) {
        return oskScope._screenByNameCache[name] || (oskScope._cachedScreens.length > 0 ? oskScope._cachedScreens[0] : null);
    }

    function findNearestScreen(gx, gy) {
        const screens = oskScope._cachedScreens;
        if (!screens || screens.length === 0) return null;

        let bestScreen = screens[0];
        let bestDistSq = 1e18;

        for (let i = 0; i < screens.length; ++i) {
            const s = screens[i];
            if (gx >= s.x && gx < s.x + s.width && gy >= s.y && gy < s.y + s.height) {
                return s;
            }
            const clampedX = Math.max(s.x, Math.min(s.x + s.width, gx));
            const clampedY = Math.max(s.y, Math.min(s.y + s.height, gy));
            const dx = gx - clampedX;
            const dy = gy - clampedY;
            const d2 = dx * dx + dy * dy;
            if (d2 < bestDistSq) {
                bestDistSq = d2;
                bestScreen = s;
            }
        }
        return bestScreen;
    }

    onOskEnabledChanged: {
        if (!oskEnabled) {
            keyboardExpanded = false;
            isDragging = false;
            _dragOriginScreen = "";
        }
    }

    Connections {
        target: Quickshell
        function onScreensChanged() {
            updateScreenCache()
        }
    }

    IpcHandler {
        target: "osk"
        function toggle(): void {
            if (!Config.system.onScreenKeyboardEnabled) {
                Config.system.onScreenKeyboardEnabled = true;
                Config.save();
            }
            oskScope.keyboardExpanded = !oskScope.keyboardExpanded;
        }
        function show(): void {
            if (!Config.system.onScreenKeyboardEnabled) {
                Config.system.onScreenKeyboardEnabled = true;
                Config.save();
            }
            oskScope.keyboardExpanded = true;
        }
        function hide(): void {
            oskScope.keyboardExpanded = false;
        }
        function setStyle(style: string): void {
            if (style === "gboard" || style === "desktop") {
                oskScope.keyboardStyle = style;
                oskScope.persistState();
            }
        }
    }

    Variants {
        model: oskScope._cachedScreens
        delegate: Item {
            required property var modelData

            readonly property bool isHostScreen: modelData.name === oskScope.effectiveHostScreenName
            readonly property bool isDragPreviewScreen: oskScope.isDragging && !isHostScreen && modelData.name === oskScope.savedScreenName

            // Exclusive bottom strut window in Full-Width Docked mode

            PanelWindow {
                id: dockedStrutWin
                screen: modelData
                visible: oskScope.oskEnabled && oskScope.keyboardExpanded && oskScope.isDocked && isHostScreen

                anchors {
                    bottom: true
                    left: true
                    right: true
                }
                implicitHeight: Math.max(220, Math.min(modelData.height * 0.65, oskScope.dockedHeight))
                exclusionMode: ExclusionMode.Auto
                WlrLayershell.namespace: "quickshell:osk-strut"
                WlrLayershell.layer: WlrLayer.Bottom
                WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
                color: "transparent"
                mask: Region {}
            }

            // Live cross-monitor drag preview so the keyboard is visible on the target screen mid-drag

            PanelWindow {
                id: dragPreviewWin
                screen: modelData
                visible: oskScope.oskEnabled && oskScope.keyboardExpanded && isDragPreviewScreen

                anchors {
                    top: true
                    bottom: true
                    left: true
                    right: true
                }
                exclusionMode: ExclusionMode.Ignore
                WlrLayershell.namespace: "quickshell:osk-drag-preview"
                WlrLayershell.layer: WlrLayer.Overlay
                WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
                color: "transparent"
                mask: Region {}

                Loader {
                    active: oskScope.oskEnabled && oskScope.keyboardExpanded && isDragPreviewScreen
                    sourceComponent: VirtualKeyboard {
                        lightweight: true
                        dragging: true
                        docked: false
                        keyboardStyle: oskScope.keyboardStyle

                        readonly property real winW: dragPreviewWin.width > 0 ? dragPreviewWin.width : modelData.width
                        readonly property real winH: dragPreviewWin.height > 0 ? dragPreviewWin.height : modelData.height
                        readonly property real defaultW: Math.min(oskScope.keyboardStyle === "desktop" ? 840 : 720, winW - 32)

                        width: oskScope.savedWidth > 0 ? Math.max(460, Math.min(winW - 16, oskScope.savedWidth)) : defaultW
                        height: oskScope.savedHeight > 0 ? Math.max(220, Math.min(winH - 16, oskScope.savedHeight)) : implicitHeight
                        x: oskScope.savedX
                        y: oskScope.savedY
                    }
                }
            }
            // Main Keyboard Overlay Window

            PanelWindow {
                id: oskWin
                screen: modelData
                visible: oskScope.oskEnabled && oskScope.keyboardExpanded && isHostScreen && vkbLoader.item !== null
                anchors {
                    top: true
                    bottom: true
                    left: true
                    right: true
                }
                exclusionMode: ExclusionMode.Ignore
                WlrLayershell.namespace: "quickshell:osk"
                WlrLayershell.layer: WlrLayer.Overlay
                WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
                color: "transparent"
                mask: Region {
                    item: vkbLoader.item
                }

                Loader {
                    id: vkbLoader
                    active: oskScope.oskEnabled && oskScope.keyboardExpanded && isHostScreen
                    sourceComponent: VirtualKeyboard {
                        id: vkb
                        externalTarget: oskScope.externalTarget
                        dragging: oskScope.isDragging
                        docked: oskScope.isDocked
                        keyboardStyle: oskScope.keyboardStyle
                        readonly property real winW: oskWin.width > 0 ? oskWin.width : modelData.width
                        readonly property real winH: oskWin.height > 0 ? oskWin.height : modelData.height
                        readonly property real defaultWidth: Math.min(oskScope.keyboardStyle === "desktop" ? 840 : 720, winW - 32)
                        readonly property real defaultHeight: vkb.implicitHeight
                        readonly property real floatingWidth: oskScope.savedWidth > 0
                        ? Math.max(460, Math.min(winW - 16, oskScope.savedWidth))
                        : defaultWidth
                        readonly property real floatingHeight: oskScope.savedHeight > 0
                        ? Math.max(220, Math.min(winH - 16, oskScope.savedHeight))
                        : defaultHeight
                        readonly property real clampedDockedHeight: Math.max(220, Math.min(winH * 0.65, oskScope.dockedHeight))
                        width: oskScope.isDocked ? winW : floatingWidth
                        height: oskScope.isDocked ? clampedDockedHeight : floatingHeight
                        readonly property real defaultX: Math.max(16, (winW - width) * 0.5)
                        readonly property real defaultY: Math.max(16, winH - height - 14)
                        x: oskScope.isDocked
                        ? 0
                        : (oskScope.hasCustomPos
                            ? (oskScope.isDragging
                                ? ((oskScope.findScreenByName(oskScope.savedScreenName) || modelData).x - modelData.x + oskScope.savedX)
                                : Math.max(8, Math.min(Math.max(8, winW - width - 8), oskScope.savedX)))
                            : defaultX)
                        y: oskScope.isDocked
                        ? (winH - height)
                        : (oskScope.hasCustomPos
                            ? (oskScope.isDragging
                                ? ((oskScope.findScreenByName(oskScope.savedScreenName) || modelData).y - modelData.y + oskScope.savedY)
                                : Math.max(8, Math.min(Math.max(8, winH - height - 8), oskScope.savedY)))
                            : defaultY)
                        onDragStateChanged: (active) => {
                            if (active) {
                                oskScope._dragOriginScreen = modelData.name;
                                oskScope.isDragging = true;
                                if (!oskScope.isDocked && !oskScope.hasCustomPos) {
                                    oskScope.hasCustomPos = true;
                                    oskScope.savedScreenName = modelData.name;
                                    oskScope.savedX = vkb.x;
                                    oskScope.savedY = vkb.y;
                                }
                            } else {
                                oskScope.isDragging = false;
                                oskScope._dragOriginScreen = "";
                            }
                        }
                        onMoveRequested: (dx, dy) => {
                            if (oskScope.isDocked) return;
                            const originScr = oskScope.findScreenByName(oskScope._dragOriginScreen || oskScope.targetScreenName) || modelData;
                            const curScr = oskScope.findScreenByName(oskScope.savedScreenName) || originScr;
                            const nextGlobalX = curScr.x + oskScope.savedX + dx;
                            const nextGlobalY = curScr.y + oskScope.savedY + dy;
                            const centerGlobalX = nextGlobalX + width * 0.5;
                            const centerGlobalY = nextGlobalY + height * 0.5;
                            const targetScr = oskScope.findNearestScreen(centerGlobalX, centerGlobalY) || originScr;
                            oskScope.hasCustomPos = true;
                            oskScope.savedScreenName = targetScr.name;
                            oskScope.savedX = nextGlobalX - targetScr.x;
                            oskScope.savedY = nextGlobalY - targetScr.y;
                        }
                        onMoveFinished: {
                            if (oskScope.isDocked) {
                                oskScope.isDragging = false;
                                oskScope._dragOriginScreen = "";
                                oskScope.persistState();
                                return;
                            }
                            const finalScr = oskScope.findScreenByName(oskScope.savedScreenName) || modelData;
                            const effW = Math.min(finalScr.width - 16, width);
                            const effH = Math.min(finalScr.height - 16, height);
                            oskScope.savedScreenName = finalScr.name;
                            oskScope.savedX = Math.max(8, Math.min(Math.max(8, finalScr.width - effW - 8), oskScope.savedX));
                            oskScope.savedY = Math.max(8, Math.min(Math.max(8, finalScr.height - effH - 8), oskScope.savedY));
                            oskScope.isDragging = false;
                            oskScope._dragOriginScreen = "";
                            oskScope.persistState();
                        }
                        onDockedResizeRequested: (dy) => {
                            if (!oskScope.isDocked) return;
                            oskScope.dockedHeight = Math.max(220, Math.min(winH * 0.65, oskScope.dockedHeight - dy));
                        }
                        onToggleDockedRequested: {
                            oskScope.isDragging = false;
                            oskScope._dragOriginScreen = "";
                            if (!oskScope.isDocked) {
                                if (!oskScope.hasCustomPos) {
                                    oskScope.hasCustomPos = true;
                                    oskScope.savedScreenName = modelData.name;
                                    oskScope.savedX = vkb.x;
                                    oskScope.savedY = vkb.y;
                                }
                                if (oskScope.savedWidth <= 0) oskScope.savedWidth = vkb.width;
                                if (oskScope.savedHeight <= 0) oskScope.savedHeight = vkb.height;
                                oskScope.isDocked = true;
                            } else {
                                oskScope.isDocked = false;
                            }
                            oskScope.persistState();
                        }
                        onResizeRequested: (dw, dh) => {
                            if (oskScope.isDocked) return;
                            oskScope.savedWidth = Math.max(460, Math.min(winW - vkb.x - 8, vkb.width + dw));
                            oskScope.savedHeight = Math.max(220, Math.min(winH - vkb.y - 8, vkb.height + dh));
                        }
                        onResizeFinished: {
                            oskScope.isDragging = false;
                            oskScope._dragOriginScreen = "";
                            oskScope.persistState();
                        }
                        onResetPositionRequested: {
                            oskScope.isDragging = false;
                            oskScope._dragOriginScreen = "";
                            oskScope.hasCustomPos = false;
                            oskScope.savedScreenName = "";
                            oskScope.savedX = -1;
                            oskScope.savedY = -1;
                            oskScope.savedWidth = -1;
                            oskScope.savedHeight = -1;
                            oskScope.isDocked = false;
                            oskScope.dockedHeight = 339;
                            oskScope.persistState();
                        }
                        onDismissRequested: oskScope.keyboardExpanded = false
                        onOpenSettingsRequested: (pageId, subPageId) => {
                            Properties.openSettingsRoute(pageId, subPageId, null);
                        }
                    }
                }
            }
            // Floating bottom-right keyboard restore pill on the active screen when minimized

            PanelWindow {
                id: restorePillWin
                screen: modelData
                visible: oskScope.oskEnabled && !oskScope.keyboardExpanded && (modelData.name === oskScope.targetScreenName)
                anchors {
                    bottom: true
                    right: true
                }
                margins.bottom: 16
                margins.right: 16
                implicitWidth: 48
                implicitHeight: 48
                exclusionMode: ExclusionMode.Ignore
                WlrLayershell.namespace: "quickshell:osk-pill"
                WlrLayershell.layer: WlrLayer.Overlay
                WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
                color: "transparent"

                Rectangle {
                    anchors.fill: parent
                    radius: 24
                    color: pillMouse.containsMouse ? Colors.primaryContainer : Colors.surfaceContainerHigh
                    border.width: 1
                    border.color: Colors.outlineVariant

                    Item {
                        anchors.centerIn: parent
                        width: Math.round(22 * Properties.displayScale)
                        height: Math.round(22 * Properties.displayScale)

                        Image {
                            id: kbPillSvg
                            anchors.fill: parent
                            visible: false
                            sourceSize: Qt.size(Math.round(44 * Properties.displayScale), Math.round(44 * Properties.displayScale))
                            source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("keyboard_24dp.svg"))
                        }

                        MultiEffect {
                            anchors.fill: kbPillSvg
                            source: kbPillSvg
                            autoPaddingEnabled: false
                            colorization: 1.0
                            colorizationColor: pillMouse.containsMouse ? Colors.primaryContainerOn : Colors.primary
                        }
                    }

                    MouseArea {
                        id: pillMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: oskScope.keyboardExpanded = true
                    }
                }
            }
        }
    }
}
