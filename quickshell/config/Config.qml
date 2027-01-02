// config/Config.qml

pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string filePath: Quickshell.shellDir + "/shell.json"
    readonly property alias notifications: adapter
    readonly property alias network: adapter
    readonly property alias bluetooth: adapter
    readonly property alias sound: adapter
    readonly property alias modes: adapter
    readonly property alias display: adapter
    readonly property alias colors: adapter
    readonly property alias appearance: adapter
    readonly property alias battery: adapter
    readonly property alias system: adapter
    readonly property alias commandCenter: adapter
    readonly property alias adapter: adapter
    readonly property alias use24Hour: adapter.use24Hour

    function save() {
        saveTimer.restart();
    }

    function reset() {
        adapter.dndEnabled = false;
        adapter.soundEnabled = true;
        adapter.historyEnabled = true;
        adapter.allowSnoozing = true;
        adapter.lockScreenEnabled = true;
        adapter.lockScreenStyle = "compact";
        adapter.lockScreenShowSensitive = false;
        adapter.maxHistory = 100;

        adapter.dndScheduleEnabled = false;
        adapter.dndStartHour = 23;
        adapter.dndStartMinute = 0;
        adapter.dndEndHour = 7;
        adapter.dndEndMinute = 0;
        adapter.gameAutoEnable = true;
        adapter.gameAllowNotifications = false;
        adapter.gameRegisteredIds = [];
        adapter.gameRemovedIds = [];

        adapter.wifiEnabled = true;
        adapter.defaultMacMode = "random";
        adapter.defaultAutoConnect = true;
        adapter.defaultSendHostname = true;

        adapter.bluetoothEnabled = true;

        adapter.notificationVolume = 0.85;
        adapter.notificationMuted = false;
        adapter.notificationSoundName = "Default";
        adapter.notificationSoundFile = "notification.mp3";
        adapter.pinMediaPlayer = true;
        adapter.showMediaOnLockScreen = true;
        adapter.screenLockingSounds = true;

        adapter.brightness = 0.95;
        adapter.enhancedHdr = false;
        adapter.alwaysOnDisplay = true;
        adapter.aodMode = "blackout";
        adapter.lockScreenClockStyle = "default";
        adapter.lockScreenClockColor = "";
        adapter.lockScreenClockSize = "large";
        adapter.screenTimeoutSeconds = 120;
        adapter.darkTheme = true;
        adapter.darkThemeSchedule = "never";
        adapter.darkThemeScheduleEnabled = false;
        adapter.darkThemeStartHour = 21;
        adapter.darkThemeStartMinute = 0;
        adapter.darkThemeEndHour = 7;
        adapter.darkThemeEndMinute = 0;
        adapter.fontScale = 1.0;
        adapter.displayScale = 1.0;
        adapter.boldText = false;
        adapter.outlineText = false;
        adapter.navigationMode = "gesture";
        adapter.nightLightEnabled = false;
        adapter.nightLightTemp = 4200;
        adapter.nightLightSchedule = "never";
        adapter.nightLightStartHour = 0;
        adapter.nightLightStartMinute = 0;
        adapter.nightLightEndHour = 6;
        adapter.nightLightEndMinute = 0;

        adapter.colorSourceMode = "wallpaper";
        adapter.paletteStyle = "bright";
        adapter.basicColorHex = "";
        adapter.colorContrast = "default";

        adapter.barHeight = 48;
        adapter.barSpacing = 16;
        adapter.barMargins = 12;
        adapter.cornerRadius = 38;
        adapter.workspaceContent = "dotsAlt";
        adapter.workspaceContainer = true;
        adapter.transparency = 0.75;
        adapter.expandButtonAmount = 0.4;
        adapter.privacyMode = true;
        adapter.wallpaperRippleDelay = 100;

        adapter.devShowNavigationMode = false;
        adapter.devShowDisplaySlider = false;
        adapter.devShowAccessibility = false;
        adapter.devDisableOpacity = false;

        adapter.circleToSearchEnabled = true;
        adapter.ctsImageSearchEngine = "google";


        adapter.ccTileOrder = [
            "wifi", "bluetooth", "night_light",
            "battery", "contrast", "dnd", "dark_theme",
            "aod", "screenshot", "circle_search", "wallpaper", "mute", "keyboard",
            "terminal", "devices", "sysmon", "wellbeing", "settings", "privacy",
            "power_perf", "lock", "themes", "about", "modes", "network_details"
        ];
        adapter.ccWideTileIds = ["wifi", "bluetooth", "night_light", "battery", "contrast", "power_perf"];

        fileView.writeAdapter();
    }

    Timer {
        id: saveTimer
        interval: 150
        onTriggered: fileView.writeAdapter()
    }

    FileView {
        id: fileView
        path: root.filePath
        watchChanges: true
        blockLoading: true

        onFileChanged: reload()
        onAdapterUpdated: saveTimer.restart()
        onLoadFailed: err => {
            if (err === FileViewError.FileNotFound) {
                writeAdapter();
            }
        }

        adapter: JsonAdapter {
            id: adapter

            // Notifications

            property bool dndEnabled: false
            property bool soundEnabled: true
            property bool historyEnabled: true
            property bool allowSnoozing: true
            property bool lockScreenEnabled: true
            property string lockScreenStyle: "compact"
            property bool lockScreenShowSensitive: false
            property int maxHistory: 50
            property int toastTimeoutMs: 3500

            // Modes & DND Schedule

            property bool dndScheduleEnabled: false
            property int dndStartHour: 23
            property int dndStartMinute: 0
            property int dndEndHour: 7
            property int dndEndMinute: 0
            property bool gameAutoEnable: true
            property bool gameAllowNotifications: false
            property var gameRegisteredIds: []
            property var gameRemovedIds: []

            // Network / Wi-Fi

            property bool wifiEnabled: true
            property string defaultMacMode: "random"
            property bool defaultAutoConnect: true
            property bool defaultSendHostname: true

            // Bluetooth

            property bool bluetoothEnabled: true

            // Sound & Media

            property real notificationVolume: 0.85
            property bool notificationMuted: false
            property string notificationSoundName: "Default"
            property string notificationSoundFile: "notification.mp3"
            property bool pinMediaPlayer: true
            property bool showMediaOnLockScreen: true
            property bool screenLockingSounds: true

            // Time & Locale

            property bool use24Hour: false

            // Display & Touch

            property real brightness: 0.95
            property bool enhancedHdr: false
            property string lockScreenText: ""
            property string primaryMonitor: ""
            property bool alwaysOnDisplay: true
            property string aodMode: "blackout"
            property string lockScreenClockStyle: "default"
            property string lockScreenClockColor: ""
            property string lockScreenClockSize: "large"
            property int screenTimeoutSeconds: 120
            property bool darkTheme: true
            property string darkThemeSchedule: "never"
            property bool darkThemeScheduleEnabled: false
            property int darkThemeStartHour: 21
            property int darkThemeStartMinute: 0
            property int darkThemeEndHour: 7
            property int darkThemeEndMinute: 0
            property real fontScale: 1.0
            property real displayScale: 1.0
            property bool boldText: false
            property bool outlineText: false
            property string navigationMode: "gesture"
            property bool nightLightEnabled: false
            property int nightLightTemp: 4200
            property string nightLightSchedule: "never"
            property int nightLightStartHour: 0
            property int nightLightStartMinute: 0
            property int nightLightEndHour: 6
            property int nightLightEndMinute: 0

            // Wallpaper & Style Colors

            property string colorSourceMode: "wallpaper"
            property string paletteStyle: "bright"
            property string basicColorHex: ""
            property string colorContrast: "default"

            // Layout & Appearance Settings

            property int barHeight: 48
            property int barSpacing: 16
            property int barMargins: 12
            property int cornerRadius: 38
            property string workspaceContent: "dotsAlt"
            property bool workspaceContainer: true
            property real transparency: 0.75
            property real expandButtonAmount: 0.4
            property bool privacyMode: true
            property int wallpaperRippleDelay: 100

            // Battery & Performance

            property bool batteryPercentageInBar: true
            property bool batterySaverEnabled: false
            property string batterySaverMode: "standard"
            property bool batterySaverScheduleEnabled: true
            property int batterySaverThreshold: 20
            property string powerProfile: "balanced"

            // System

            property string systemUpdateState: "up to date"
            property bool autoTimeZone: true
            property string timeZone: "Europe/Moscow"

            // On-screen keyboard

            property bool onScreenKeyboardEnabled: false
            property bool oskOnLockScreen: true
            property bool oskOnTouchScreens: true

            // Language & Regional Preferences

            property string preferredLanguagesJson: '[{"code":"en_US.UTF-8","title":"English (United States)"}]'
            property string regionPreference: "United States"
            property string temperatureUnit: "celsius"
            property string measurementSystem: "metric"
            property string firstDayOfWeek: "monday"

            // Screen Recording

            property int screenRecordCountdown: 3

            // Developer Options Features (persisted across reboots; unlock itself is session-only)

            property bool devShowNavigationMode: false
            property bool devShowDisplaySlider: false
            property bool devShowAccessibility: false
            property bool devDisableOpacity: false

            // Circle To Search

            property bool circleToSearchEnabled: true;
            property string ctsImageSearchEngine: "google";


            // Command Center Quick Tiles

            property var ccTileOrder: [
                "wifi", "bluetooth", "night_light",
                "battery", "contrast", "dnd", "dark_theme",
                "aod", "screenshot", "circle_search", "wallpaper", "mute", "keyboard",
                "terminal", "devices", "sysmon", "wellbeing", "settings", "privacy",
                "power_perf", "lock", "themes", "about", "modes", "network_details"
            ]
            property var ccWideTileIds: ["wifi", "bluetooth", "night_light", "battery", "contrast", "power_perf"]
        }
    }
}
