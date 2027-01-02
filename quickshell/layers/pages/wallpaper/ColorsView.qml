// layers/pages/wallpaper/ColorsView.qml

import QtQuick
import QtQuick.Layouts
import QtQuick.Window
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import "../../.."
import "../../../config"
import "../../../components"
import "../../../M3"
import "../../../services"
import "../../../utils"

Column {
    id: colorsRoot
    width: parent ? parent.width : 540
    spacing: Properties.sys.grid.xl

    property string activeTab: ColorService.colorSourceMode

    // Fixed seed colors extracted from current wallpaper

    property color seedPrimary: "#FFB77C"
    property color seedSecondary: "#E5BFA8"
    property color seedTertiary: "#C9C991"
    property color seedContainer: "#693C00"
    property string _extractedForPath: ""
    property var extractedPresets: ({
        neutral: { top: "#B0A8A0", bottom: "#908880" },
        soft: { top: "#E0C8B0", bottom: "#C0A890" },
        bright: { top: "#FFB77C", bottom: "#E5BFA8" },
        bold: { top: "#FF9040", bottom: "#D06020" }
    })

    function refreshSeedColors() {
        const src = ColorService.lastSourcePath || WallpaperService.currentWallpaper || "";
        if (!src || src === _extractedForPath) return;
        _extractedForPath = src;

        const target = WallpaperService.isVideo(src) ? ColorService.thumbPath : src;
        seedExtractProc.running = false;
        seedExtractProc.command = [
            "python3", Quickshell.shellDir + "/utils/extract_colors.py", target
        ];
        seedExtractProc.running = true;
    }

    Process {
        id: seedExtractProc
        property string buffer: ""
        stdout: SplitParser {
            splitMarker: ""
            onRead: (chunk) => seedExtractProc.buffer += chunk
        }
        onStarted: buffer = ""
        onExited: (code) => {
            if (buffer.trim() === "") return;
            try {
                const parsed = JSON.parse(buffer);
                if (parsed.primary) seedPrimary = parsed.primary;
                if (parsed.secondary) seedSecondary = parsed.secondary;
                if (parsed.tertiary) seedTertiary = parsed.tertiary;
                if (parsed.container) seedContainer = parsed.container;
                if (parsed.presets) extractedPresets = parsed.presets;
            } catch (e) {}
        }
    }

    Connections {
        target: WallpaperService
        function onCurrentWallpaperChanged() {
            colorsRoot._extractedForPath = "";
            colorsRoot.refreshSeedColors();
        }
    }

    Component.onCompleted: {
        if (Colors.primary) seedPrimary = Colors.primary;
        if (Colors.secondary) seedSecondary = Colors.secondary;
        if (Colors.tertiary) seedTertiary = Colors.tertiary;
        if (Colors.primaryContainer) seedContainer = Colors.primaryContainer;
        refreshSeedColors();
    }

    function presetTop(id) {
        return extractedPresets[id] ? extractedPresets[id].top : seedPrimary;
    }

    function presetBottom(id) {
        return extractedPresets[id] ? extractedPresets[id].bottom : seedSecondary;
    }

    readonly property var stylePresets: [
        {
            id: "neutral", label: "Neutral"
        },
        {
            id: "soft", label: "Soft"
        },
        {
            id: "bright", label: "Bright"
        },
        {
            id: "bold", label: "Bold"
        }
    ]

    readonly property var basicColors: [
        {
            name: "Blue", hex: "#4285F4"
        },
        {
            name: "Lavender", hex: "#9A82DB"
        },
        {
            name: "Pink", hex: "#F06292"
        },
        {
            name: "Rose", hex: "#E91E63"
        },
        {
            name: "Coral", hex: "#EA4335"
        },
        {
            name: "Orange", hex: "#FF7043"
        },
        {
            name: "Amber", hex: "#FB8C00"
        },
        {
            name: "Yellow", hex: "#FBC02D"
        },
        {
            name: "Lime", hex: "#9E9D24"
        },
        {
            name: "Emerald", hex: "#34A853"
        },
        {
            name: "Teal", hex: "#00ACC1"
        },
        {
            name: "Cyan", hex: "#26C6DA"
        },
        {
            name: "Indigo", hex: "#5C6BC0"
        },
        {
            name: "Slate", hex: "#78909C"
        }
    ]

    readonly property string activeSummary: {
        if (ColorService.colorSourceMode === "basic" && ColorService.basicColorHex !== "") {
            for (let i = 0; i < basicColors.length; ++i) {
                if (basicColors[i].hex === ColorService.basicColorHex) return basicColors[i].name;
            }
            return "Basic colors";
        }
        switch (ColorService.paletteStyle) {
            case "neutral": return "Neutral";
            case "soft": return "Soft";
            case "bold": return "Bold";
            default: return "Bright";
        }
    }

    readonly property string resolvedPreviewImage: {
        const p = WallpaperService.currentWallpaper || "";
        if (!p) return "";
        if (WallpaperService.isVideo(p)) {
            return "file://" + ColorService.thumbPath;
        }
        return p.startsWith("file://") ? p : ("file://" + p);
    }

    FontLoader {
        id: googleSansFlex
        source: "../../../fonts/GoogleSansFlex.ttf"
    }

    // Live Home Screen Preview Card (wallpaper + top bar only)

    ClippingRectangle {
        id: homePreviewCard
        anchors.horizontalCenter: parent.horizontalCenter
        readonly property real screenAspect: (Screen.width > 0 && Screen.height > 0)
        ? Math.max(1.2, Math.min(2.4, Screen.width / Screen.height))
        : (16.0 / 9.0)
        width: Math.min(340, Math.max(240, parent.width * 0.64))
        height: Math.round(width / screenAspect)
        radius: Math.round(24 * Properties.displayScale)
        color: Colors.surfaceContainerLowest

        Image {
            id: colorsPreviewImg
            anchors.fill: parent
            visible: colorsRoot.resolvedPreviewImage !== ""
            source: colorsRoot.resolvedPreviewImage
            sourceSize.width: Math.round(540 * Properties.displayScale)
            sourceSize.height: Math.round(304 * Properties.displayScale)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: true
        }

        M3CircularProgressIndicator {
            anchors.centerIn: parent
            visible: colorsRoot.resolvedPreviewImage === "" || colorsPreviewImg.status === Image.Loading
            running: visible
        }

        // Top Bar Pill

        Rectangle {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: 10
            height: Math.round(16 * Properties.displayScale)
            radius: Properties.sys.shape.small
            color: Qt.alpha(Colors.surfaceContainerHigh, 0.92)

            Row {
                anchors.left: parent.left
                anchors.leftMargin: 7
                anchors.verticalCenter: parent.verticalCenter
                spacing: Properties.sys.grid.xs

                Rectangle {
                    width: Math.round(14 * Properties.displayScale);
                    height: Math.round(6 * Properties.displayScale);
                    radius: Math.round(3 * Properties.displayScale);
                    color: Colors.primary
                }

                Rectangle {
                    width: Math.round(6 * Properties.displayScale);
                    height: Math.round(6 * Properties.displayScale);
                    radius: Math.round(3 * Properties.displayScale);
                    color: Colors.secondary
                }

                Rectangle {
                    width: Math.round(6 * Properties.displayScale);
                    height: Math.round(6 * Properties.displayScale);
                    radius: Math.round(3 * Properties.displayScale);
                    color: Colors.tertiary
                }
            }
        }
    }

    // Enclosed ButtonGroup ("Wallpaper colors" | "Basic colors")

    ButtonGroup {
        id: sourceButtonGroup
        anchors.horizontalCenter: parent.horizontalCenter
        height: Math.round(42 * Properties.displayScale)
        spacing: Properties.unionSpacing
        activeIndex: colorsRoot.activeTab === "wallpaper" ? 0 : 1

        Repeater {
            model: [
                {
                    id: "wallpaper", label: "Wallpaper colors"
                },
                {
                    id: "basic", label: "Basic colors"
                }
            ]

            Rectangle {
                required property var modelData
                required property int index

                property bool inButtonGroup: true
                readonly property bool isSelected: colorsRoot.activeTab === modelData.id
                readonly property real baseWidth: 164

                height: sourceButtonGroup.height
                radius: height / 2
                clip: true
                color: isSelected
                ? Colors.secondaryContainer
                : (modeMouse.containsMouse ? Qt.alpha(Colors.secondary, 0.16) : Qt.alpha(Colors.secondary, 0.10))

                Behavior on color {
                    ColorAnimation {
                        duration: Animations.expressiveFastEffectsDuration
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Animations.expressiveFastEffectsCurve
                    }
                }

                Ripple {
                    id: modeRipple
                    anchors.fill: parent
                    rippleColor: Qt.alpha(Colors.surfaceOn, 0.14)
                }

                Text {
                    id: modeLbl
                    anchors.centerIn: parent
                    width: parent.width - 16
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                    text: modelData.label
                    font.family: googleSansFlex.name
                    font.pixelSize: Properties.fontLabelMedium
                    font.weight: isSelected ? Font.DemiBold : Font.Medium
                    color: isSelected ? Colors.secondaryContainerOn : Colors.surfaceVariantOn
                }

                MouseArea {
                    id: modeMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onPressed: (m) => modeRipple.burst(m.x, m.y)
                    onClicked: {
                        colorsRoot.activeTab = modelData.id;
                        sourceButtonGroup.activeIndex = index;
                    }
                }
            }
        }
    }
    // Swatch Card Container

    Rectangle {
        width: parent.width
        height: colorsRoot.activeTab === "wallpaper"
        ? (styleRow.implicitHeight + 32)
        : (basicFlick.height + 28)
        radius: Math.round(26 * Properties.displayScale)
        clip: true
        color: Qt.alpha(Colors.secondary, 0.10)
        // 1. Wallpaper Colors: Neutral / Soft / Bright / Bold

        RowLayout {
            id: styleRow
            visible: colorsRoot.activeTab === "wallpaper"
            anchors.centerIn: parent
            width: parent.width - 32
            spacing: Math.round(10 * Properties.displayScale)

            Repeater {
                model: colorsRoot.stylePresets

                Item {
                    required property var modelData
                    readonly property bool isSelected: ColorService.colorSourceMode === "wallpaper"
                    && ColorService.paletteStyle === modelData.id
                    Layout.fillWidth: true
                    implicitHeight: styleCol.implicitHeight

                    Column {
                        id: styleCol
                        anchors.horizontalCenter: parent.horizontalCenter
                        spacing: Properties.unionPadding
                        // Border frame with a shape-changing gradient swatch.

                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: Math.round(64 * Properties.displayScale)
                            height: Math.round(64 * Properties.displayScale)
                            radius: Math.round(18 * Properties.displayScale)
                            color: "transparent"
                            border.width: isSelected ? 2 : 0
                            border.color: Colors.primary

                            Rectangle {
                                anchors.centerIn: parent
                                width: Math.round(50 * Properties.displayScale)
                                height: Math.round(50 * Properties.displayScale)
                                radius: isSelected ? 13 : 25
                                gradient: Gradient {
                                    GradientStop {
                                        position: 0.0;
                                        color: colorsRoot.presetTop(modelData.id)
                                    }

                                    GradientStop {
                                        position: 1.0;
                                        color: colorsRoot.presetBottom(modelData.id)
                                    }
                                }

                                Behavior on radius {
                                    NumberAnimation {
                                        duration: Animations.expressiveFastSpatialDuration
                                        easing.type: Easing.BezierSpline
                                        easing.bezierCurve: Animations.expressiveFastSpatialCurve
                                    }
                                }
                            }
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: modelData.label
                            font.family: googleSansFlex.name
                            font.pixelSize: Properties.fontLabelSmall
                            font.weight: isSelected ? Font.DemiBold : Font.Medium
                            color: isSelected ? Colors.surfaceOn : Colors.surfaceVariantOn
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ColorService.setPaletteStyle(modelData.id)
                    }
                }
            }
        }
        // Basic colors in a horizontally scrollable row.

        Flickable {
            id: basicFlick
            visible: colorsRoot.activeTab === "basic"
            anchors.centerIn: parent
            width: parent.width - 28
            height: Math.round(64 * Properties.displayScale)
            contentWidth: basicRow.implicitWidth
            contentHeight: height
            flickableDirection: Flickable.HorizontalFlick
            boundsBehavior: Flickable.StopAtBounds
            clip: true

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.NoButton
                onWheel: (wheel) => {
                    const delta = Math.abs(wheel.angleDelta.x) > Math.abs(wheel.angleDelta.y)
                    ? wheel.angleDelta.x
                    : wheel.angleDelta.y;
                    const maxX = Math.max(0, basicFlick.contentWidth - basicFlick.width);
                    basicFlick.contentX = Math.max(0, Math.min(maxX, basicFlick.contentX - delta * 0.8));
                    wheel.accepted = true;
                }
            }

            Row {
                id: basicRow
                height: parent.height
                spacing: Properties.unionMargin

                Repeater {
                    model: colorsRoot.basicColors

                    Rectangle {
                        required property var modelData
                        readonly property bool isSelected: ColorService.colorSourceMode === "basic"
                        && ColorService.basicColorHex === modelData.hex
                        width: Math.round(62 * Properties.displayScale)
                        height: Math.round(62 * Properties.displayScale)
                        anchors.verticalCenter: parent.verticalCenter
                        radius: Math.round(18 * Properties.displayScale)
                        color: "transparent"
                        border.width: isSelected ? 2 : 0
                        border.color: Colors.primary

                        Rectangle {
                            anchors.centerIn: parent
                            width: Math.round(48 * Properties.displayScale)
                            height: Math.round(48 * Properties.displayScale)
                            radius: isSelected ? 13 : 24
                            color: modelData.hex

                            Behavior on radius {
                                NumberAnimation {
                                    duration: Animations.expressiveFastSpatialDuration
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: Animations.expressiveFastSpatialCurve
                                }
                            }
                        }

                        TapHandler {
                            onTapped: ColorService.setBasicColor(modelData.hex)
                        }
                    }
                }
            }
        }
    }
    // Segmented list with Dark theme toggle

    M3SegmentedItem {
        width: parent.width
        rowIndex: 0
        count: 1
        title: "Dark theme"
        subtitle: DisplayService.darkTheme ? "On" : "Off"
        hideIcon: true
        showSwitch: true
        checked: DisplayService.darkTheme
        onToggled: DisplayService.darkTheme = !DisplayService.darkTheme
        onClicked: DisplayService.darkTheme = !DisplayService.darkTheme
    }
}
