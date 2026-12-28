// layers/shell/DesktopContextMenu.qml

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import "../.."
import "../../config"
import "../../services"
import "../../M3"
import "../../components"

PanelWindow {
    id: root

    readonly property bool isOpen: Properties.desktopMenuOpen
    property bool keepMapped: false

    screen: Properties.desktopMenuScreen || (Quickshell.screens.length > 0 ? Quickshell.screens[0] : null)

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    color: "transparent"
    visible: isOpen || keepMapped

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell:desktop-menu"
    WlrLayershell.exclusiveZone: -1
    WlrLayershell.keyboardFocus: isOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    readonly property string activeWallpaperRef: WallpaperService.pendingWallpaper !== ""
    ? WallpaperService.pendingWallpaper
    : WallpaperService.currentWallpaper

    property var frozenWallpapers: []

    readonly property string selectedWallpaper: activeWallpaperRef || (frozenWallpapers.length > 0 ? frozenWallpapers[0] : "")

    Timer {
        id: unmapTimer
        interval: Animations.expressiveFastSpatialDuration + 40
        repeat: false
        onTriggered: {
            if (!root.isOpen) {
                root.keepMapped = false;
            }
        }
    }

    onIsOpenChanged: {
        if (isOpen) {
            unmapTimer.stop();
            keepMapped = true;
            cardRoot.forceActiveFocus();

            const list = WallpaperService.wallpapers || [];
            if (list.length === 0) {
                frozenWallpapers = [];
            } else {
                const active = activeWallpaperRef;
                const history = WallpaperService.wallpaperHistory || [];
                const maxCount = Math.min(4, list.length);
                const out = [];

                if (active && list.indexOf(active) !== -1) {
                    out.push(active);
                }

                for (let i = 0; i < history.length && out.length < maxCount; ++i) {
                    const h = history[i];
                    if (h !== active && list.indexOf(h) !== -1 && out.indexOf(h) === -1) {
                        out.push(h);
                    }
                }

                let activeIdx = list.indexOf(active);
                if (activeIdx < 0) activeIdx = 0;
                for (let i = 0; i < list.length && out.length < maxCount; ++i) {
                    const item = list[(activeIdx + i) % list.length];
                    if (out.indexOf(item) === -1) {
                        out.push(item);
                    }
                }

                frozenWallpapers = out;
            }
        } else {
            unmapTimer.restart();
        }
    }

    Connections {
        target: Hyprland
        function onFocusedWorkspaceChanged() {
            if (root.isOpen) Properties.closeDesktopMenu();
        }
    }

    // Click outside to dismiss

    Item {
        anchors.fill: parent

        TapHandler {
            onTapped: Properties.closeDesktopMenu()
        }
    }

    // Card geometry and transparency.

    readonly property real cardWidth: 356
    readonly property real cardHeight: cardColumn.implicitHeight + 28
    readonly property real clampedX: Math.max(16, Math.min(root.width - cardWidth - 16, Properties.desktopMenuX - cardWidth / 2))
    readonly property real clampedY: Math.max(Properties.barHeight + Properties.barMargins + 12,
        Math.min(root.height - cardHeight - 24, Properties.desktopMenuY - 48))

    Rectangle {
        id: cardRoot
        x: root.clampedX
        y: root.clampedY
        width: root.cardWidth
        height: root.cardHeight
        radius: Math.round(28 * Properties.displayScale)
        border.width: 0
        color: Qt.alpha(Colors.surfaceContainerHigh, Properties.transparency)
        layer.enabled: true
        layer.smooth: true
        layer.textureSize: Qt.size(Math.round(width * 2), Math.round(height * 2))

        Behavior on color {
            ColorAnimation {
                duration: Animations.themeEffectsDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.themeEffectsCurve
            }
        }

        scale: root.isOpen ? 1.0 : 0.88
        opacity: root.isOpen ? 1.0 : 0.0
        transformOrigin: Item.Center

        Behavior on scale {
            NumberAnimation {
                duration: Animations.expressiveFastSpatialDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveFastSpatialCurve
            }
        }

        Behavior on opacity {
            NumberAnimation {
                duration: Animations.expressiveFastEffectsDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveFastEffectsCurve
            }
        }

        Keys.onEscapePressed: event => {
            event.accepted = true;
            Properties.closeDesktopMenu();
        }

        TapHandler {}

        Column {
            id: cardColumn
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: 14
            spacing: Math.round(10 * Properties.displayScale)

            // Quick wallpaper strip.

            Row {
                id: wallpaperStrip
                width: parent.width
                height: Math.round(86 * Properties.displayScale)
                spacing: Math.round(8 * Properties.displayScale)
                visible: root.frozenWallpapers.length > 0

                readonly property int count: root.frozenWallpapers.length
                readonly property real pillWidth: 48
                readonly property real activeCardWidth: count > 1
                ? Math.max(112, width - ((count - 1) * (pillWidth + spacing)))
                : width

                Repeater {
                    model: root.frozenWallpapers

                    Rectangle {
                        id: wallThumb
                        required property string modelData
                        required property int index

                        readonly property bool isSelected: root.selectedWallpaper === modelData

                        width: isSelected ? wallpaperStrip.activeCardWidth : wallpaperStrip.pillWidth
                        height: wallpaperStrip.height
                        radius: isSelected ? 20 : width / 2
                        color: Colors.surfaceContainerHighest
                        layer.enabled: true
                        layer.smooth: true
                        layer.textureSize: Qt.size(Math.round(width * 2), Math.round(height * 2))

                        Behavior on width {
                            NumberAnimation {
                                duration: Animations.expressiveDefaultSpatialDuration
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Animations.expressiveDefaultSpatialCurve
                            }
                        }

                        Behavior on radius {
                            NumberAnimation {
                                duration: Animations.expressiveDefaultSpatialDuration
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Animations.expressiveDefaultSpatialCurve
                            }
                        }

                        // Rounded mask.

                        Item {
                            id: maskContainer
                            anchors.fill: parent
                            layer.enabled: true
                            layer.smooth: true
                            layer.textureSize: Qt.size(Math.round(width * 2), Math.round(height * 2))
                            visible: false

                            Rectangle {
                                anchors.fill: parent
                                radius: wallThumb.radius
                                color: "white"
                                antialiasing: true
                            }
                        }

                        Image {
                            id: thumbImg
                            anchors.fill: parent
                            source: {
                                void(WallpaperService.videoThumbsVersion);
                                return WallpaperService.getThumbnailUrl(wallThumb.modelData);
                            }
                            sourceSize: Qt.size(Math.max(640, Math.round(width * 2)), Math.max(360, Math.round(height * 2)))
                            fillMode: Image.PreserveAspectCrop
                            smooth: true
                            mipmap: true
                            asynchronous: true
                            visible: false
                        }

                        MultiEffect {
                            anchors.fill: parent
                            source: thumbImg
                            maskEnabled: true
                            maskSource: maskContainer
                            maskThresholdMin: 0.5
                            maskSpreadAtMin: 0.5
                            layer.enabled: true
                            layer.smooth: true
                            layer.textureSize: Qt.size(Math.round(width * 2), Math.round(height * 2))
                            visible: thumbImg.status === Image.Ready
                        }

                        // Animated circular checkmark badge on active wallpaper

                        Rectangle {
                            anchors.centerIn: parent
                            width: Math.round(30 * Properties.displayScale)
                            height: Math.round(30 * Properties.displayScale)
                            radius: Math.round(15 * Properties.displayScale)
                            color: Colors.primary
                            scale: wallThumb.isSelected ? 1.0 : 0.4
                            opacity: wallThumb.isSelected ? 1.0 : 0.0
                            visible: opacity > 0.01

                            Behavior on scale {
                                NumberAnimation {
                                    duration: Animations.expressiveFastSpatialDuration
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: Animations.expressiveFastSpatialCurve
                                }
                            }

                            Behavior on opacity {
                                NumberAnimation {
                                    duration: Animations.expressiveFastEffectsDuration
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: Animations.expressiveFastEffectsCurve
                                }
                            }

                            Behavior on color {
                                ColorAnimation {
                                    duration: Animations.themeEffectsDuration
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: Animations.themeEffectsCurve
                                }
                            }

                            Image {
                                id: checkImg
                                anchors.centerIn: parent
                                width: Math.round(17 * Properties.displayScale)
                                height: Math.round(17 * Properties.displayScale)
                                source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("check_24dp.svg"))
                                sourceSize: Qt.size(17, 17)
                                visible: false
                            }

                            MultiEffect {
                                anchors.fill: checkImg
                                source: checkImg
                                visible: checkImg.status === Image.Ready
                                colorization: 1.0
                                colorizationColor: Colors.primaryOn
                            }
                        }

                        Ripple {
                            id: wallRipple
                            anchors.fill: parent
                            rippleColor: Qt.alpha(Colors.primary, 0.25)
                        }

                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onPressed: mouse => wallRipple.burst(mouse.x, mouse.y)
                            onClicked: {
                                if (!wallThumb.isSelected) {
                                    const normX = Math.max(0.0, Math.min(1.0, Properties.desktopMenuX / Math.max(1, root.width)));
                                    const normY = Math.max(0.0, Math.min(1.0, Properties.desktopMenuY / Math.max(1, root.height)));
                                    WallpaperService.setWallpaper(wallThumb.modelData, Qt.point(normX, normY));
                                }
                            }
                        }
                    }
                }
            }
            // 2. Action Items List

                Column {
                    width: parent.width
                    spacing: Math.round(2 * Properties.displayScale)
                    readonly property var menuActions: [
                    {
                        id: "wallpaper",
                        title: "Wallpaper & style",
                        icon: "palette_fill_24dp.svg"
                    },
                    {
                        id: "display",
                        title: "Display & widgets",
                        icon: "widgets_fill_24dp.svg"
                    },
                    {
                        id: "apps",
                        title: "Apps list",
                        icon: "apps_24dp.svg"
                    },
                    {
                        id: "settings",
                        title: "Home settings",
                        icon: "settings_fill_24dp.svg"
                    }
                ]

                Repeater {
                    model: parent.menuActions

                    Rectangle {
                        id: actionRow
                        required property var modelData
                        width: parent.width
                        height: Math.round(44 * Properties.displayScale)
                        radius: Math.round(14 * Properties.displayScale)
                        color: rowMouse.containsMouse
                        ? Qt.alpha(Colors.surfaceOn, 0.08)
                        : "transparent"

                        Behavior on color {
                            ColorAnimation {
                                duration: Animations.expressiveFastEffectsDuration
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Animations.expressiveFastEffectsCurve
                            }
                        }

                        Ripple {
                            id: rowRipple
                            anchors.fill: parent
                            rippleColor: Qt.alpha(Colors.surfaceOn, 0.16)
                        }

                        Row {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            spacing: 14

                            Item {
                                width: 20
                                height: 20
                                anchors.verticalCenter: parent.verticalCenter

                                Image {
                                    id: actionIcon
                                    anchors.centerIn: parent
                                    width: 20
                                    height: 20
                                    source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + (actionRow.modelData.icon))
                                    sourceSize: Qt.size(width * 2, height * 2)
                                    smooth: true
                                    mipmap: true
                                    visible: false
                                }

                                MultiEffect {
                                    anchors.fill: actionIcon
                                    source: actionIcon
                                    visible: actionIcon.status === Image.Ready
                                    layer.enabled: true
                                    layer.smooth: true
                                    layer.textureSize: Qt.size(Math.round(width * 2), Math.round(height * 2))
                                    colorization: 1.0
                                    colorizationColor: Colors.surfaceOn
                                }
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: actionRow.modelData.title
                                color: Colors.surfaceOn
                                font.pixelSize: Properties.fontBodyMedium
                                font.weight: Font.Medium
                                elide: Text.ElideRight
                            }
                        }

                        MouseArea {
                            id: rowMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onPressed: mouse => rowRipple.burst(mouse.x, mouse.y)
                            onClicked: {
                                const act = actionRow.modelData.id;
                                Properties.closeDesktopMenu();
                                if (act === "wallpaper") {
                                    Properties.openSettingsRoute("wallpaper", "main");
                               } else if (act === "display") {
                                    WidgetService.openPicker(root.screen);
                                } else if (act === "apps") {
                                    LauncherService.openDrawer();
                                } else if (act === "settings") {
                                    Properties.openSettingsRoute("about", "main");
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
