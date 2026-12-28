// config/Properties.qml

pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../"
import "../services"

Singleton {
    id: root

    // Unified settings persisted to shell.json via Config singleton with safe initialization fallbacks

    readonly property real displayScale: (Config.adapter && Config.display.displayScale !== undefined) ? Config.display.displayScale : 1.0
    readonly property real fontScale: (Config.adapter && Config.display.fontScale !== undefined) ? Config.display.fontScale : 1.0

    property int barHeight: Math.round(((Config.adapter && Config.adapter.barHeight !== undefined) ? Config.adapter.barHeight : 48) * (Config.display.displayScale ?? 1.0))
    property int barSpacing: (Config.adapter && Config.adapter.barSpacing !== undefined) ? Config.adapter.barSpacing : 16
    property int barMargins: (Config.adapter && Config.adapter.barMargins !== undefined) ? Config.adapter.barMargins : 12
    property int cornerRadius: (Config.adapter && Config.adapter.cornerRadius !== undefined) ? Config.adapter.cornerRadius : (radius + unionMargin)

    property bool settingsOpen: false
    readonly property int settingsSidebarWidth: 300

    property bool commandCenterOpen: false
    property bool commandCenterExpanded: false
    property bool commandCenterDirectNotifications: false
    property real commandCenterDragProgress: 0.0
    property bool commandCenterDragging: false
    property real commandCenterExpandDragProgress: 0.0

    property bool brightnessAdjusting: false
    property bool powerMenuOpen: false
    property bool desktopMenuOpen: false
    property var desktopMenuScreen: null
    property real desktopMenuX: 0
    property real desktopMenuY: 0

    function openDesktopMenu(targetScreen, xPos, yPos) {
        desktopMenuScreen = targetScreen;
        desktopMenuX = xPos;
        desktopMenuY = yPos;
        desktopMenuOpen = true;
    }

    function closeDesktopMenu() {
        desktopMenuOpen = false;
    }



    property string workspaceContent: (Config.adapter && Config.adapter.workspaceContent !== undefined) ? Config.adapter.workspaceContent : "dotsAlt"
    property bool workspaceContainer: (Config.adapter && Config.adapter.workspaceContainer !== undefined) ? Config.adapter.workspaceContainer : true

    property real transparency: (GameService.active || DevOptionsService.disableOpacity)
        ? 1.0
        : ((Config.adapter && Config.adapter.transparency !== undefined) ? Config.adapter.transparency : 0.7)
    property real expandButtonAmount: (Config.adapter && Config.adapter.expandButtonAmount !== undefined) ? Config.adapter.expandButtonAmount : 0.4
    readonly property bool privacyMode: (Config.adapter && Config.adapter.privacyMode !== undefined)
        ? Config.adapter.privacyMode
        : true
    property int wallpaperRippleDelay: (Config.adapter && Config.adapter.wallpaperRippleDelay !== undefined) ? Config.adapter.wallpaperRippleDelay : 100

    // Proportional Base Tokens (Relational arithmetic: a - b = c)

    readonly property int unionMargin: Math.round(12 * root.displayScale)
    readonly property int windowPadding: cornerRadius - radius // 30 - 18 = 12 (aligns with pill radius & window corner radius)

    readonly property int unionPadding: Math.round(8 * root.displayScale) // 8

    readonly property int unionSpacing: Math.round(6 * root.displayScale) // 6

    // Chips and Pills

    readonly property int pillHeight: barHeight - unionMargin // 48 - 12 = 36

    readonly property int radius: pillHeight / 2 // 36 / 2 = 18

    // Popups (Preserving exact visual fidelity with relational derivation)

    readonly property int popupWidth: Math.round(400 * (barHeight / 48))
    readonly property int popupRadius: radius + unionMargin // 18 + 12 = 30

    readonly property int popupPadding: unionMargin // 12

    readonly property int popupSpacing: unionSpacing // 6

    readonly property int popupItemRadius: Math.max(Math.round(8 * root.displayScale), radius - Math.round(3 * root.displayScale))

    readonly property int popupItemPadding: unionPadding // 8

    readonly property int popupIconSize: Math.round(16 * root.displayScale)

    // Segmented Lists & Items (Preserving exact spacing and height)

    readonly property int popupItemHeight: pillHeight + unionMargin // 36 + 12 = 48

    readonly property int popupItemOuterRadius: radius // 18

    readonly property int popupItemInnerRadius: sliderInnerRadius // 3

    readonly property int popupItemBadgeSize: popupItemHeight - unionPadding - unionMargin // 48 - 8 - 12 = 28

    readonly property int popupListSpacing: Math.max(Math.round(1 * root.displayScale), popupItemInnerRadius - Math.round(1 * root.displayScale))

    readonly property int popupListMaxVisible: 6

    // Switches (Exact visual metrics, scaled by displayScale)

    readonly property int switchWidth: Math.round(36 * root.displayScale)
    readonly property int switchHeight: Math.round(24 * root.displayScale)
    readonly property int switchHandleOn: Math.round(18 * root.displayScale)
    readonly property int switchHandleOff: Math.round(12 * root.displayScale)

    // Workspaces

    readonly property int workspaceContainerPadding: unionPadding / 2 // 4

    // Clock & Language

    readonly property int clockPadding: pillHeight // 36

    readonly property int clockSpacing: unionSpacing // 6

    readonly property int langPadding: pillHeight // 36

    readonly property int langSpacing: unionSpacing // 6

    // Tray (Exact visual proportions)

    readonly property int trayIconSize: Math.round(20 * root.displayScale)
    readonly property int trayPadding: pillHeight - trayIconSize // 36 - 20 = 16

    readonly property int traySpacing: trayPadding / 2 // 8

    readonly property int trayMargins: trayPadding / 2 // 8

    // Volume & Slider

    readonly property int volumeSliderWidth: Math.round(pillHeight * 4.5)
    readonly property int sliderTrackHeight: Math.round(14 * root.displayScale)
    readonly property int sliderHandleWidth: Math.round(4 * root.displayScale)
    readonly property int sliderHandleHeight: Math.round(pillHeight * 0.72)
    readonly property int sliderHandleGap: sliderHandleWidth // 4

    readonly property int sliderOuterRadius: sliderTrackHeight / 2 // 7

    readonly property int sliderInnerRadius: Math.round(3 * root.displayScale)

    // Buttons

    readonly property int buttonWidth: pillHeight + switchHeight + unionMargin // 36 + 24 + 12 = 72

    readonly property int buttonHeight: popupItemHeight // 48

    // Media Player

    readonly property int mediaWidth: Math.round(popupWidth)
    readonly property int mediaHeight: Math.round(popupWidth * 0.45)
    readonly property int mediaPadding: popupPadding + unionSpacing // 12 + 6 = 18

    readonly property int mediaSourceButtonSize: pillHeight // 36

    readonly property int mediaSourceIconSize: Math.round(28 * root.displayScale)
    readonly property int mediaDevicePillHeight: pillHeight - unionPadding // 36 - 8 = 28

    readonly property int mediaDeviceIconSize: popupIconSize // 16

    readonly property int mediaPlayIconSize: Math.round(26 * root.displayScale)
    readonly property int mediaPlaySquircleRadius: popupItemRadius + popupListSpacing // 15 + 2 = 17

    readonly property int mediaNavButtonSize: pillHeight - unionPadding // 28

    readonly property int mediaNavIconSize: popupIconSize + unionSpacing // 16 + 6 = 22

    // Carousel (Exact visual metrics)

    readonly property int carouselLarge: Math.round(158 * root.displayScale)
    readonly property int carouselMedium: Math.round(96 * root.displayScale)
    readonly property int carouselSmall: Math.round(44 * root.displayScale)
    readonly property int carouselGap: Math.round(8 * root.displayScale)
    readonly property int carouselItemRadius: Math.round(28 * root.displayScale)
    readonly property real carouselSpring: 2.5
    readonly property real carouselDamping: 0.28
    readonly property real carouselFling: 0.35
    readonly property real carouselMaxFling: 4.0
    readonly property int flingStaleMs: 120
    readonly property int wheelNotch: 120

    // Fonts (Exact visual typography metrics)

    readonly property int fontDisplayLarge: Math.round(57 * (barHeight / 48) * (Config.display.fontScale ?? 1.0))
    readonly property int fontDisplayMedium: Math.round(45 * (barHeight / 48) * (Config.display.fontScale ?? 1.0))
    readonly property int fontDisplaySmall: Math.round(36 * (barHeight / 48) * (Config.display.fontScale ?? 1.0))

    readonly property int fontHeadlineLarge: Math.round(32 * (barHeight / 48) * (Config.display.fontScale ?? 1.0))
    readonly property int fontHeadlineMedium: Math.round(28 * (barHeight / 48) * (Config.display.fontScale ?? 1.0))
    readonly property int fontHeadlineSmall: Math.round(24 * (barHeight / 48) * (Config.display.fontScale ?? 1.0))

    readonly property int fontTitleLarge: Math.round(22 * (barHeight / 48) * (Config.display.fontScale ?? 1.0))
    readonly property int fontTitleMedium: Math.round(16 * (barHeight / 48) * (Config.display.fontScale ?? 1.0))
    readonly property int fontTitleSmall: Math.round(14 * (barHeight / 48) * (Config.display.fontScale ?? 1.0))

    readonly property int fontBodyLarge: Math.round(16 * (barHeight / 48) * (Config.display.fontScale ?? 1.0))
    readonly property int fontBodyMedium: Math.round(14 * (barHeight / 48) * (Config.display.fontScale ?? 1.0))
    readonly property int fontBodySmall: Math.round(12 * (barHeight / 48) * (Config.display.fontScale ?? 1.0))

    readonly property int fontLabelLarge: Math.round(14 * (barHeight / 48) * (Config.display.fontScale ?? 1.0))
    readonly property int fontLabelMedium: Math.round(12 * (barHeight / 48) * (Config.display.fontScale ?? 1.0))
    readonly property int fontLabelSmall: Math.round(11 * (barHeight / 48) * (Config.display.fontScale ?? 1.0))

    readonly property int logoIconSize: Math.round(22 * root.displayScale)

    // Material 3 Semantic Tokens System (Properties as main)

    readonly property QtObject sys: QtObject {
        // 1. Semantic Color Tokens

        readonly property QtObject color: QtObject {
            readonly property color primary: Colors.primary
            readonly property color primaryOn: Colors.primaryOn
            readonly property color primaryContainer: Colors.primaryContainer
            readonly property color primaryContainerOn: Colors.primaryContainerOn
            readonly property color secondary: Colors.secondary
            readonly property color secondaryOn: Colors.secondaryOn
            readonly property color secondaryContainer: Colors.secondaryContainer
            readonly property color secondaryContainerOn: Colors.secondaryContainerOn
            readonly property color tertiary: Colors.tertiary
            readonly property color tertiaryOn: Colors.tertiaryOn
            readonly property color tertiaryContainer: Colors.tertiaryContainer
            readonly property color tertiaryContainerOn: Colors.tertiaryContainerOn
            readonly property color background: Colors.background
            readonly property color backgroundOn: Colors.backgroundOn
            readonly property color surface: Colors.surface
            readonly property color surfaceOn: Colors.surfaceOn
            readonly property color surfaceVariant: Colors.surfaceVariant
            readonly property color surfaceVariantOn: Colors.surfaceVariantOn
            readonly property color surfaceContainerLowest: Colors.surfaceContainerLowest
            readonly property color surfaceContainerLow: Colors.surfaceContainerLow
            readonly property color surfaceContainer: Colors.surfaceContainer
            readonly property color surfaceContainerHigh: Colors.surfaceContainerHigh
            readonly property color surfaceContainerHighest: Colors.surfaceContainerHighest
            readonly property color outline: Colors.outline
            readonly property color outlineVariant: Colors.outlineVariant
            readonly property color error: Colors.error
            readonly property color errorOn: Colors.errorOn
            readonly property color errorContainer: Colors.errorContainer
            readonly property color errorContainerOn: Colors.errorContainerOn
            readonly property color inverseSurface: Colors.inverseSurface
            readonly property color inverseSurfaceOn: Colors.inverseSurfaceOn
            readonly property color inversePrimary: Colors.inversePrimary
            readonly property color scrim: Colors.scrim
            readonly property color shadow: Colors.shadow
        }

        // 2. Shape Scale Tokens (Proportional scaling & nesting)

        readonly property QtObject shape: QtObject {
            readonly property int none: 0
            readonly property int extraSmall: Math.round(4 * root.displayScale)
            readonly property int small: Math.round(8 * root.displayScale)
            readonly property int medium: Math.round(12 * root.displayScale)
            readonly property int large: Math.round(16 * root.displayScale)
            readonly property int largeIncreased: Math.round(20 * root.displayScale)
            readonly property int extraLarge: Math.round(28 * root.displayScale)
            readonly property int full: 9999

            function innerRadius(outerRadius, padding) {
                return Math.max(0, outerRadius - padding);
            }
        }

        // 3. Typescale Tokens (5 roles x 3 sizes + Emphasized weights)

        readonly property QtObject typescale: QtObject {
            readonly property int weightRegular: Font.Normal
            readonly property int weightMedium: Font.Medium
            readonly property int weightBold: Font.Bold
            readonly property int weightEmphasized: Font.DemiBold

            readonly property int displayLarge: root.fontDisplayLarge
            readonly property int displayMedium: root.fontDisplayMedium
            readonly property int displaySmall: root.fontDisplaySmall

            readonly property int headlineLarge: root.fontHeadlineLarge
            readonly property int headlineMedium: root.fontHeadlineMedium
            readonly property int headlineSmall: root.fontHeadlineSmall

            readonly property int titleLarge: root.fontTitleLarge
            readonly property int titleMedium: root.fontTitleMedium
            readonly property int titleSmall: root.fontTitleSmall

            readonly property int bodyLarge: root.fontBodyLarge
            readonly property int bodyMedium: root.fontBodyMedium
            readonly property int bodySmall: root.fontBodySmall

            readonly property int labelLarge: root.fontLabelLarge
            readonly property int labelMedium: root.fontLabelMedium
            readonly property int labelSmall: root.fontLabelSmall
        }

        // 4. Grid & Spacing Tokens (8dp / 4dp grid)

        readonly property QtObject grid: QtObject {
            readonly property int micro: Math.round(2 * root.displayScale)
            readonly property int xs: Math.round(4 * root.displayScale)
            readonly property int sm: Math.round(8 * root.displayScale)
            readonly property int md: Math.round(12 * root.displayScale)
            readonly property int lg: Math.round(16 * root.displayScale)
            readonly property int xl: Math.round(20 * root.displayScale)
            readonly property int xxl: Math.round(24 * root.displayScale)
            readonly property int xxxl: Math.round(32 * root.displayScale)
            readonly property int unit4: Math.round(4 * root.displayScale)
            readonly property int unit8: Math.round(8 * root.displayScale)
            readonly property int unit12: Math.round(12 * root.displayScale)
            readonly property int unit16: Math.round(16 * root.displayScale)
            readonly property int unit20: Math.round(20 * root.displayScale)
            readonly property int unit24: Math.round(24 * root.displayScale)
            readonly property int unit32: Math.round(32 * root.displayScale)
            readonly property int unit48: Math.round(48 * root.displayScale) // minimum touch target

            readonly property int unit64: Math.round(64 * root.displayScale)
        }

        // 5. Window Size Class Breakpoints

        readonly property QtObject breakpoints: QtObject {
            readonly property int compactMax: 600
            readonly property int mediumMax: 839

            function sizeClass(width) {
                if (width < 600) return "compact";
                if (width <= 839) return "medium";
                return "expanded";
            }

            function isCompact(width) {
                return width < 600;
            }
            function isMedium(width) {
                return width >= 600 && width <= 839;
            }
            function isExpanded(width) {
                return width >= 840;
            }
        }
    }

    // Deep-link target when opening SettingsWindow from a bar popup

    property string settingsTargetPage: ""
    property string settingsTargetSubPage: ""
    property var settingsTargetPayload: null

    function openSettingsRoute(pageId, subPage, payload) {
        settingsTargetPage = pageId || "network";
        settingsTargetSubPage = subPage || "main";
        settingsTargetPayload = payload !== undefined ? payload : null;
        settingsOpen = true;
    }

    // Unified Persistence via Config singleton (shell.json)

    function save() {
        if (!Config.adapter) return;
        Config.adapter.barHeight = barHeight;
        Config.adapter.barSpacing = barSpacing;
        Config.adapter.barMargins = barMargins;
        Config.adapter.cornerRadius = cornerRadius;
        Config.adapter.workspaceContent = workspaceContent;
        Config.adapter.workspaceContainer = workspaceContainer;
        // Game Mode and Disable opacity are temporary/override states and must not
        // overwrite the saved transparency preference.
        if (!GameService.active && !DevOptionsService.disableOpacity) {
            Config.adapter.transparency = transparency;
        }
        Config.adapter.expandButtonAmount = expandButtonAmount;
        Config.adapter.privacyMode = privacyMode;
        Config.adapter.wallpaperRippleDelay = wallpaperRippleDelay;
        Config.save();
    }

    onBarHeightChanged: save()
    onBarSpacingChanged: save()
    onBarMarginsChanged: save()
    onCornerRadiusChanged: save()
    onWorkspaceContentChanged: save()
    onWorkspaceContainerChanged: save()
    onTransparencyChanged: save()
    onExpandButtonAmountChanged: save()
    onWallpaperRippleDelayChanged: save()

    function resetDefaults() {
        Config.reset();
    }

    // M3 Component Metrics System

    readonly property int m3CarouselItemHeight: Math.round(196 * root.displayScale)
    readonly property real m3CarouselLargeRatio: 0.44
    readonly property real m3CarouselMediumRatio: 0.22
    readonly property int m3CarouselSmallWidth: Math.round(22 * root.displayScale)
    readonly property int m3CarouselLoopCycles: 200
    readonly property int m3CarouselImplicitWidth: Math.round(540 * root.displayScale)
    readonly property int m3CarouselFlickDeceleration: 2200
    readonly property int m3CarouselMaxFlickVelocity: 2800
    readonly property int m3CarouselSourceWidth: Math.round(320 * root.displayScale)
    readonly property int m3CarouselSourceHeight: Math.round(180 * root.displayScale)

    readonly property int m3CircularProgressSize: Math.round(20 * root.displayScale)
    readonly property real m3CircularProgressStrokeWidth: Math.round(2.5 * root.displayScale)
    readonly property real m3CircularProgressArcSweep: 36

    readonly property int m3ClockDialImplicitWidth: Math.round(256 * root.displayScale)
    readonly property int m3ClockDialImplicitHeight: Math.round(256 * root.displayScale)
    readonly property int m3ClockDialNumberRadius: Math.round(96 * root.displayScale)
    readonly property int m3ClockDialButtonSize: Math.round(44 * root.displayScale)
    readonly property int m3ClockDialButtonRadius: Math.round(22 * root.displayScale)
    readonly property int m3ClockDialHoverSize: Math.round(40 * root.displayScale)

    readonly property int m3DropdownMaxMenuHeight: Math.round(280 * root.displayScale)
    readonly property int m3DropdownMinTriggerWidth: Math.round(104 * root.displayScale)
    readonly property int m3DropdownDefaultMenuHeight: Math.round(200 * root.displayScale)
    readonly property int m3DropdownTriggerSpacing: Math.round(10 * root.displayScale)
    readonly property int m3DropdownChevronSize: Math.round(18 * root.displayScale)
    readonly property int m3DropdownOptionHorizontalPad: Math.round(14 * root.displayScale)
    readonly property int m3DropdownOptionHeight: Math.round(44 * root.displayScale)
    readonly property int m3DropdownCheckIconSpace: Math.round(26 * root.displayScale)

    readonly property int m3GlobalLoadingWidth: Math.round(250 * root.displayScale)
    readonly property int m3GlobalLoadingHeight: Math.round(240 * root.displayScale)
    readonly property real m3GlobalLoadingOvalRx: Math.round(20.0 * root.displayScale)
    readonly property real m3GlobalLoadingOvalRy: Math.round(58.0 * root.displayScale)
    readonly property real m3GlobalLoadingTiltDeg: 14.0

    readonly property int m3HeroButtonWidth: Math.round(78 * root.displayScale)
    readonly property int m3HeroButtonHeight: Math.round(52 * root.displayScale)
    readonly property int m3HeroButtonRadius: Math.round(26 * root.displayScale)

    readonly property int m3HeroSwitchRadius: Math.round(28 * root.displayScale)

    readonly property int m3LinearProgressImplicitWidth: Math.round(240 * root.displayScale)
    readonly property int m3LinearProgressCycleDuration: 1800
    readonly property int m3LinearProgressIndicatorImplicitWidth: Math.round(220 * root.displayScale)

    readonly property int m3LoadingIndicatorSize: Math.round(40 * root.displayScale)

    readonly property int m3PasswordMaxGlyphs: 18
    readonly property real m3PasswordEnterScale: 0.05

    readonly property int m3ProgressBarImplicitWidth: Math.round(220 * root.displayScale)
    readonly property int m3ProgressBarImplicitHeight: Math.round(22 * root.displayScale)
    readonly property int m3RadioButtonImplicitWidth: Math.round(22 * root.displayScale)
    readonly property int m3RadioButtonImplicitHeight: Math.round(22 * root.displayScale)
    readonly property int m3SelectionTileSize: Math.round(92 * root.displayScale)
    readonly property real m3SubPageSlideDistance: Math.round(28.0 * root.displayScale)
    readonly property int m3TextFieldWidth: Math.round(260 * root.displayScale)
    readonly property int m3TextFieldHeight: Math.round(58 * root.displayScale)
    readonly property int m3TimePickerImplicitWidth: Math.round(328 * root.displayScale)
    readonly property int m3TimePickerSpacing: Math.round(22 * root.displayScale)
    readonly property int m3VerticalButtonGroupItemHeight: Math.round(38 * root.displayScale)

    readonly property int themeAnimMs: 200
    readonly property int mediaPlayButtonWidth: Math.round(72 * root.displayScale)
    readonly property int mediaPlayButtonHeight: Math.round(48 * root.displayScale)

    readonly property int m3QuickTileHeight: Math.round(66 * root.displayScale)
    readonly property int m3QuickTileBadgeSize: Math.round(44 * root.displayScale)
    readonly property int m3QuickTileIconSize: Math.round(22 * root.displayScale)
    readonly property int m3QuickIconTileSize: Math.round(66 * root.displayScale)
    readonly property int m3QuickIconGlyphSize: Math.round(24 * root.displayScale)
    readonly property int m3ThickSliderHeight: Math.round(52 * root.displayScale)

}
