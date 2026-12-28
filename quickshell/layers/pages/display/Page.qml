// layers/pages/display/Page.qml

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "./"
import "../../.."
import "../../../config"
import "../../../components"
import "../../../M3"
import "../../../services"
Column {
    id: pageRoot
    property var settingsRoot: null
    width: parent ? parent.width : 540
    spacing: Properties.sys.grid.xl

    property string subPage: "main"
    property bool brightnessPopupOpen: false

    readonly property var validSubPages: [
        "main",
        "arrangement",
        "lock_screen",
        "aod",
        "screen_timeout",
        "dark_theme",
        "display_size",
        "night_light"
    ]

    function applyRoute(targetSubPage, payload) {
        const next = validSubPages.indexOf(targetSubPage) !== -1 ? targetSubPage : "main";
        subPage = next;
        subNav.resetImmediate(next);
    }

    onVisibleChanged: {
        if (!visible) {
            brightnessPopupOpen = false;
            subPage = "main";
            subNav.resetImmediate("main");
        }
    }

    readonly property string activeHeaderTitle: {
        switch (subPage) {
            case "arrangement": return "Monitor arrangement";
            case "lock_screen": return "Lock screen";
            case "aod": return "Always-on display";
            case "screen_timeout": return "Screen timeout";
            case "dark_theme": return "Dark theme";
            case "display_size": return "Display size & text";
            case "night_light": return "Night Light";
            default: return "";
        }
    }

    M3SubPageContainer {
        id: subNav
        width: parent.width
        currentPage: pageRoot.subPage
        headerTitle: pageRoot.activeHeaderTitle
        onBackRequested: pageRoot.subPage = "main"

        // Main Display & Touch Overview

        Column {
            visible: pageRoot.subPage === "main"
            width: subNav.width
            spacing: Properties.sys.grid.xl

            // Section 1: Brightness

            Column {
                width: parent.width
                spacing: Properties.unionPadding

                Text {
                    text: "Brightness"
                    color: Colors.primary
                    font.pixelSize: Properties.fontLabelSmall
                    font.weight: Font.DemiBold
                    leftPadding: Properties.sys.grid.xs
                }

                Column {
                    width: parent.width
                    spacing: Properties.popupListSpacing

                    readonly property int rowTotal: DisplayService.hasHdrSupport ? 3 : 2

                    // Brightness level (opens standalone CC brightness slider pill on click)

                    M3SegmentedItem {
                        width: parent.width
                        rowIndex: 0
                        count: parent.rowTotal
                        title: "Brightness level"
                        subtitle: Math.round(DisplayService.brightness * 100) + "%"
                        hideIcon: true
                        showChevron: false
                        onClicked: pageRoot.brightnessPopupOpen = true
                    }

                    M3SegmentedItem {
                        width: parent.width
                        rowIndex: 1
                        count: parent.rowTotal
                        title: "Monitor arrangement"
                        subtitle: DisplayService.monitorsSummary
                        hideIcon: true
                        showChevron: true
                        onClicked: pageRoot.subPage = "arrangement"
                    }

                    M3SegmentedItem {
                        visible: DisplayService.hasHdrSupport
                        width: parent.width
                        rowIndex: 2
                        count: parent.rowTotal
                        title: "Enhanced HDR brightness"
                        subtitle: "Displays HDR content in full vibrant brightness"
                        hideIcon: true
                        showSwitch: true
                        checked: DisplayService.enhancedHdr
                        onToggled: DisplayService.enhancedHdr = !DisplayService.enhancedHdr
                        onClicked: DisplayService.enhancedHdr = !DisplayService.enhancedHdr
                    }
                }
            }

            // Section 2: Lock display

            Column {
                width: parent.width
                spacing: Properties.unionPadding

                Text {
                    text: "Lock display"
                    color: Colors.primary
                    font.pixelSize: Properties.fontLabelSmall
                    font.weight: Font.DemiBold
                    leftPadding: Properties.sys.grid.xs
                }

                Column {
                    width: parent.width
                    spacing: Properties.popupListSpacing

                    M3SegmentedItem {
                        width: parent.width
                        rowIndex: 0
                        count: 3
                        title: "Lock screen"
                        subtitle: "Notifications, media, and lock screen text"
                        hideIcon: true
                        showChevron: true
                        onClicked: pageRoot.subPage = "lock_screen"
                    }

                    M3SegmentedItem {
                        width: parent.width
                        rowIndex: 1
                        count: 3
                        title: "Always-on display"
                        subtitle: DisplayService.alwaysOnDisplay
                        ? (DisplayService.aodMode === "blackout" ? "On • Blackout after 5 min" : "On • Dim screen after 5 min")
                        : "Off"
                        hideIcon: true
                        showChevron: true
                        showSwitch: true
                        checked: DisplayService.alwaysOnDisplay
                        onToggled: DisplayService.alwaysOnDisplay = !DisplayService.alwaysOnDisplay
                        onClicked: pageRoot.subPage = "aod"
                    }

                    M3SegmentedItem {
                        width: parent.width
                        rowIndex: 2
                        count: 3
                        title: "Screen timeout"
                        subtitle: DisplayService.screenTimeoutLabel
                        hideIcon: true
                        showChevron: true
                        onClicked: pageRoot.subPage = "screen_timeout"
                    }
                }
            }

            // Section 3: Appearance

            Column {
                width: parent.width
                spacing: Properties.unionPadding

                Text {
                    text: "Appearance"
                    color: Colors.primary
                    font.pixelSize: Properties.fontLabelSmall
                    font.weight: Font.DemiBold
                    leftPadding: Properties.sys.grid.xs
                }

                Column {
                    width: parent.width
                    spacing: Properties.popupListSpacing

                    M3SegmentedItem {
                        width: parent.width
                        rowIndex: 0
                        count: 2
                        title: "Dark theme"
                        subtitle: DisplayService.darkThemeSubtitle
                        hideIcon: true
                        showChevron: true
                        showSwitch: true
                        checked: DisplayService.darkTheme
                        onToggled: DisplayService.darkTheme = !DisplayService.darkTheme
                        onClicked: pageRoot.subPage = "dark_theme"
                    }

                    M3SegmentedItem {
                        width: parent.width
                        rowIndex: 1
                        count: 2
                        title: "Display size & text"
                        subtitle: "Font " + Math.round(DisplayService.fontScale * 100) + "% • Display " + Math.round(DisplayService.displayScale * 100) + "%"
                        hideIcon: true
                        showChevron: true
                        onClicked: pageRoot.subPage = "display_size"
                    }
                }
            }

            // Section 4: Color

            Column {
                width: parent.width
                spacing: Properties.unionPadding

                Text {
                    text: "Color"
                    color: Colors.primary
                    font.pixelSize: Properties.fontLabelSmall
                    font.weight: Font.DemiBold
                    leftPadding: Properties.sys.grid.xs
                }

                M3SegmentedItem {
                    width: parent.width
                    rowIndex: 0
                    count: 1
                    title: "Night Light"
                    subtitle: DisplayService.nightLightSubtitle
                    hideIcon: true
                    showChevron: true
                    showSwitch: true
                    checked: DisplayService.nightLightEnabled
                    onToggled: DisplayService.nightLightEnabled = !DisplayService.nightLightEnabled
                    onClicked: pageRoot.subPage = "night_light"
                }
            }
        }

        // Sub-page: Monitor Arrangement

        MonitorArrangementView {
            visible: pageRoot.subPage === "arrangement"
            width: subNav.width
        }

        // Sub-page: Lock screen

        LockScreenDisplayView {
            visible: pageRoot.subPage === "lock_screen"
            width: subNav.width
            settingsRoot: pageRoot.settingsRoot
        }

        // Sub-page: Always-on display

        AlwaysOnDisplayView {
            visible: pageRoot.subPage === "aod"
            width: subNav.width
        }
        // Sub-page: Screen timeout

        ScreenTimeoutView {
            visible: pageRoot.subPage === "screen_timeout"
            width: subNav.width
        }
        // Sub-page: Dark theme

        DarkThemeView {
            visible: pageRoot.subPage === "dark_theme"
            width: subNav.width
            settingsRoot: pageRoot.settingsRoot
        }
        // Sub-page: Night Light

        NightLightView {
            visible: pageRoot.subPage === "night_light"
            width: subNav.width
            settingsRoot: pageRoot.settingsRoot
        }
        // Sub-page: Display size & text

        DisplaySizeView {
            visible: pageRoot.subPage === "display_size"
            width: subNav.width
            settingsRoot: pageRoot.settingsRoot
        }
    }
    // Standalone Floating Brightness Slider (identical to CC brightnessPillFrame)

    PanelWindow {
        id: brightnessPopupWin
        visible: pageRoot.brightnessPopupOpen
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "quickshell:brightness-slider"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
        color: "transparent"

        FocusScope {
            anchors.fill: parent
            focus: brightnessPopupWin.visible
            Keys.onEscapePressed: pageRoot.brightnessPopupOpen = false
        }
        // Click anywhere outside the slider pill to dismiss

        MouseArea {
            anchors.fill: parent
            onClicked: pageRoot.brightnessPopupOpen = false
        }
        // Exact CC Brightness Pill Frame

        Item {
            id: hudPillFrame
            anchors.horizontalCenter: parent.horizontalCenter
            y: Math.round(parent.height * 0.16)
            width: Math.min(460, parent.width - 48)
            height: Properties.sys.grid.unit48

            Rectangle {
                anchors.fill: parent
                anchors.margins: -Properties.unionPadding
                radius: Properties.sys.shape.extraLarge
                color: Qt.alpha(Colors.surfaceContainerLow, 0.94)
            }

            M3Slider {
                id: brightnessHudSlider
                anchors.fill: parent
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
                onMoved: (val) => DisplayService.setBrightness(val)
                onWheelAdjusted: (delta) => DisplayService.setBrightness(DisplayService.brightness + delta)
            }
        }
    }
}
