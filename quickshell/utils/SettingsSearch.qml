// utils/SettingsSearch.qml
pragma Singleton
import QtQuick
import Quickshell
import "../services"
import "../config"

Singleton {
    id: root

    // Central index of all settings & sub-pages across the Settings app
    readonly property var catalog: [
        // Network
        {
            group: "Network",
            pageId: "network",
            subPage: "main",
            type: "toggle",
            title: "Wi-Fi",
            subtitle: WifiService.hasConnected ? ("Connected to " + WifiService.activeSsid) : (WifiService.enabled ? "On" : "Off"),
            keywords: "wifi wireless internet network",
            getChecked: () => WifiService.enabled,
            toggleValue: () => WifiService.toggle()
        },
        {
            group: "Network",
            pageId: "network",
            subPage: "saved",
            type: "link",
            title: "Saved networks",
            subtitle: "View and manage saved Wi-Fi networks",
            keywords: "saved wifi passwords forget networks"
        },

        // Connected devices (Bluetooth)
        {
            group: "Connected devices",
            pageId: "bluetooth",
            subPage: "main",
            type: "toggle",
            title: "Bluetooth",
            subtitle: BluetoothService.enabled ? "On" : "Off",
            keywords: "bluetooth wireless audio devices",
            getChecked: () => BluetoothService.enabled,
            toggleValue: () => BluetoothService.toggle()
        },
        {
            group: "Connected devices",
            pageId: "bluetooth",
            subPage: "pair",
            type: "link",
            title: "Pair new device",
            subtitle: "Scan and pair nearby Bluetooth devices",
            keywords: "pair bluetooth scan connect headphones speaker"
        },
        {
            group: "Connected devices",
            pageId: "bluetooth",
            subPage: "saved",
            type: "link",
            title: "Saved devices",
            subtitle: "Previously connected Bluetooth devices",
            keywords: "saved paired bluetooth devices"
        },

        // Notifications
        {
            group: "Notifications",
            pageId: "notifications",
            subPage: "history",
            type: "link",
            title: "Notification history",
            subtitle: "Show recent and snoozed notifications",
            keywords: "history dismissed notifications log 24h"
        },
        {
            group: "Notifications › Notification history",
            pageId: "notifications",
            subPage: "history",
            type: "toggle",
            title: "Use notification history",
            subtitle: "Keep a 24-hour log of recent notifications",
            keywords: "notification history enable save",
            getChecked: () => NotificationService.historyEnabled,
            toggleValue: () => { NotificationService.historyEnabled = !NotificationService.historyEnabled; }
        },
        {
            group: "Notifications",
            pageId: "notifications",
            subPage: "lockscreen",
            type: "link",
            title: "Notifications on lock screen",
            subtitle: NotificationService.lockScreenEnabled
                ? (NotificationService.lockScreenStyle === "compact" ? "Compact" : "Full list")
                : "Don't show any notifications",
            keywords: "lock screen notifications style compact full"
        },
        {
            group: "Notifications › Notifications on lock screen",
            pageId: "notifications",
            subPage: "lockscreen",
            type: "toggle",
            title: "Show sensitive content",
            subtitle: "Display message details on the lock screen",
            keywords: "sensitive privacy lock screen hide content",
            getChecked: () => NotificationService.lockScreenShowSensitive,
            toggleValue: () => { NotificationService.lockScreenShowSensitive = !NotificationService.lockScreenShowSensitive; }
        },
        {
            group: "Notifications",
            pageId: "notifications",
            subPage: "main",
            type: "toggle",
            title: "Allow notification snoozing",
            subtitle: "Snooze notifications to reappear later",
            keywords: "snooze notifications delay",
            getChecked: () => NotificationService.allowSnoozing,
            toggleValue: () => { NotificationService.allowSnoozing = !NotificationService.allowSnoozing; }
        },

        // Sound
        {
            group: "Sound",
            pageId: "sound",
            subPage: "output_device",
            type: "link",
            title: "Play media on",
            subtitle: AudioService.deviceLabel(AudioService.sink),
            keywords: "output device speaker headphones audio sink pipewire"
        },
        {
            group: "Sound",
            pageId: "sound",
            subPage: "main",
            type: "link",
            title: "Media & notification volume",
            subtitle: "Adjust media and notification sound levels",
            keywords: "volume slider media notification sound level"
        },
        {
            group: "Sound",
            pageId: "sound",
            subPage: "notification_sound",
            type: "link",
            title: "Notification sound",
            subtitle: AudioService.notificationSoundName,
            keywords: "notification ringtone chime sound tone"
        },
        {
            group: "Sound",
            pageId: "sound",
            subPage: "media_player",
            type: "link",
            title: "Media",
            subtitle: AudioService.showMediaOnLockScreen ? "Show player" : "Hide player",
            keywords: "media player lock screen panel menu"
        },
        {
            group: "Sound › Media",
            pageId: "sound",
            subPage: "media_player",
            type: "toggle",
            title: "Pin media player",
            subtitle: "To quickly resume playback, media player stays open in Panel menu",
            keywords: "pin media player panel menu resume",
            getChecked: () => AudioService.pinMediaPlayer,
            toggleValue: () => { AudioService.pinMediaPlayer = !AudioService.pinMediaPlayer; }
        },
        {
            group: "Sound › Media",
            pageId: "sound",
            subPage: "media_player",
            type: "toggle",
            title: "Show media on lock screen",
            subtitle: "Display active media controls while locked",
            keywords: "show media lock screen player controls",
            getChecked: () => AudioService.showMediaOnLockScreen,
            toggleValue: () => { AudioService.showMediaOnLockScreen = !AudioService.showMediaOnLockScreen; }
        },
        {
            group: "Sound",
            pageId: "sound",
            subPage: "main",
            type: "toggle",
            title: "Screen locking sounds",
            subtitle: "Play sound when locking and unlocking screen",
            keywords: "screen locking sounds lock unlock chime",
            getChecked: () => AudioService.screenLockingSounds,
            toggleValue: () => { AudioService.screenLockingSounds = !AudioService.screenLockingSounds; }
        },

        // Modes
        {
            group: "Modes › Do Not Disturb",
            pageId: "modes",
            subPage: "dnd",
            type: "toggle",
            title: "Do Not Disturb",
            subtitle: "Mute notification popups and sounds",
            keywords: "dnd do not disturb silent mute notifications modes",
            getChecked: () => NotificationService.dndEnabled,
            toggleValue: () => {
                NotificationService.dndEnabled = !NotificationService.dndEnabled;
                if (NotificationService.dndEnabled) NotificationService.activeToasts = [];
            }
        },
        {
            group: "Modes › Do Not Disturb",
            pageId: "modes",
            subPage: "dnd",
            type: "toggle",
            title: "Automatic schedule",
            subtitle: NotificationService.dndScheduleEnabled
                ? ("Daily, " + NotificationService.formatScheduleTime(NotificationService.dndStartHour, NotificationService.dndStartMinute) + " – " + NotificationService.formatScheduleTime(NotificationService.dndEndHour, NotificationService.dndEndMinute))
                : "Off",
            keywords: "dnd schedule timer night automatic do not disturb",
            getChecked: () => NotificationService.dndScheduleEnabled,
            toggleValue: () => { NotificationService.dndScheduleEnabled = !NotificationService.dndScheduleEnabled; }
        },

        // Account
        {
            group: "Account",
            pageId: "account",
            subPage: "main",
            type: "link",
            title: "Choose photo",
            subtitle: "Sets ~/.face for lockscreen, greeter and shell",
            keywords: "profile picture avatar photo choose face camera"
        },
        {
            group: "Account",
            pageId: "account",
            subPage: "main",
            type: "link",
            title: "Remove photo",
            subtitle: "Revert to default initial badge",
            keywords: "remove avatar photo delete face profile picture"
        },
        {
            group: "Account",
            pageId: "account",
            subPage: "main",
            type: "link",
            title: "Display name",
            subtitle: "Change your account display name",
            keywords: "display name gecos chfn account user name"
        },

        // Display & touch
        {
            group: "Display & touch",
            pageId: "display",
            subPage: "main",
            type: "link",
            title: "Brightness level",
            subtitle: Math.round(DisplayService.brightness * 100) + "%",
            keywords: "brightness level screen dim"
        },
        {
            group: "Display & touch",
            pageId: "display",
            subPage: "arrangement",
            type: "link",
            title: "Monitor arrangement",
            subtitle: DisplayService.monitorsSummary,
            keywords: "monitor arrangement display screen layout position"
        },
        {
            group: "Display & touch",
            pageId: "display",
            subPage: "main",
            type: "toggle",
            title: "Enhanced HDR brightness",
            subtitle: "Displays HDR content in full vibrant brightness",
            keywords: "hdr enhanced high dynamic range brightness",
            getChecked: () => DisplayService.enhancedHdr,
            toggleValue: () => { DisplayService.enhancedHdr = !DisplayService.enhancedHdr; }
        },
        {
            group: "Display & touch",
            pageId: "display",
            subPage: "lock_screen",
            type: "link",
            title: "Lock screen",
            subtitle: "Notifications, media, and lock screen text",
            keywords: "lock screen notifications media text"
        },
        {
            group: "Display & touch",
            pageId: "display",
            subPage: "aod",
            type: "toggle",
            title: "Always-on display",
            subtitle: DisplayService.alwaysOnDisplay ? (DisplayService.aodMode === "blackout" ? "On • Blackout after 5 min" : "On • Dim screen after 5 min") : "Off",
            keywords: "always on display aod blackout dim screen",
            getChecked: () => DisplayService.alwaysOnDisplay,
            toggleValue: () => { DisplayService.alwaysOnDisplay = !DisplayService.alwaysOnDisplay; }
        },
        {
            group: "Display & touch",
            pageId: "display",
            subPage: "screen_timeout",
            type: "link",
            title: "Screen timeout",
            subtitle: DisplayService.screenTimeoutLabel,
            keywords: "screen timeout sleep lock delay"
        },
        {
            group: "Display & touch",
            pageId: "display",
            subPage: "dark_theme",
            type: "toggle",
            title: "Dark theme",
            subtitle: DisplayService.darkThemeSubtitle,
            keywords: "dark theme light mode appearance night",
            getChecked: () => DisplayService.darkTheme,
            toggleValue: () => { DisplayService.darkTheme = !DisplayService.darkTheme; }
        },
        {
            group: "Display & touch",
            pageId: "display",
            subPage: "display_size",
            type: "link",
            title: "Display size & text",
            subtitle: "Font " + Math.round(DisplayService.fontScale * 100) + "% • Display " + Math.round(DisplayService.displayScale * 100) + "%",
            keywords: "display size text font scale zoom accessibility"
        },
        {
            group: "Display & touch",
            pageId: "display",
            subPage: "night_light",
            type: "toggle",
            title: "Night Light",
            subtitle: DisplayService.nightLightSubtitle,
            keywords: "night light color temperature blue warm",
            getChecked: () => DisplayService.nightLightEnabled,
            toggleValue: () => { DisplayService.nightLightEnabled = !DisplayService.nightLightEnabled; }
        },

        // Wallpaper & style
        {
            group: "Wallpaper & style",
            pageId: "wallpaper",
            subPage: "main",
            type: "link",
            title: "Wallpaper",
            subtitle: "Choose a wallpaper for your home and lock screen",
            keywords: "wallpaper background image home lock screen"
        },
        {
            group: "Wallpaper & style",
            pageId: "wallpaper",
            subPage: "main",
            type: "link",
            title: "More wallpapers",
            subtitle: "Browse wallpapers in your Pictures folder",
            keywords: "more wallpapers folder dolphin download browse"
        },
        {
            group: "Wallpaper & style",
            pageId: "wallpaper",
            subPage: "colors",
            type: "link",
            title: "Colors",
            subtitle: "Material You colors from your wallpaper",
            keywords: "colors material you palette wallpaper dynamic"
        },
        {
            group: "Wallpaper & style",
            pageId: "wallpaper",
            subPage: "contrast",
            type: "link",
            title: "Contrast",
            subtitle: "Adjust color contrast for your theme",
            keywords: "contrast high medium default color theme"
        },

        // Storage
        {
            group: "Storage",
            pageId: "storage",
            subPage: "main",
            type: "link",
            title: "Storage",
            subtitle: StorageService.formatSize(StorageService.usedBytes) + " used of " + StorageService.formatSize(StorageService.totalBytes),
            keywords: "storage space disk usage used free total"
        },
        {
            group: "Storage",
            pageId: "storage",
            subPage: "main",
            type: "link",
            title: "Apps",
            subtitle: StorageService.formatSize(StorageService.appsBytes),
            keywords: "apps applications storage size"
        },
        {
            group: "Storage",
            pageId: "storage",
            subPage: "main",
            type: "link",
            title: "Images",
            subtitle: StorageService.formatSize(StorageService.imagesBytes),
            keywords: "images pictures storage size photos"
        },
        {
            group: "Storage",
            pageId: "storage",
            subPage: "main",
            type: "link",
            title: "Videos",
            subtitle: StorageService.formatSize(StorageService.videosBytes),
            keywords: "videos storage size movies"
        },
        {
            group: "Storage",
            pageId: "storage",
            subPage: "main",
            type: "link",
            title: "Games",
            subtitle: StorageService.formatSize(StorageService.gamesBytes),
            keywords: "games steam storage size"
        },
        {
            group: "Storage",
            pageId: "storage",
            subPage: "main",
            type: "link",
            title: "Trash",
            subtitle: StorageService.formatSize(StorageService.trashBytes),
            keywords: "trash deleted files storage size empty"
        },
        {
            group: "Storage",
            pageId: "storage",
            subPage: "main",
            type: "link",
            title: "Documents",
            subtitle: StorageService.formatSize(StorageService.documentsBytes),
            keywords: "documents files storage size"
        },
        {
            group: "Storage",
            pageId: "storage",
            subPage: "main",
            type: "link",
            title: "Temporary system files",
            subtitle: StorageService.formatSize(StorageService.tempBytes),
            keywords: "temporary cache temp system files storage"
        },

        // Battery & performance
        {
            group: "Battery & performance",
            pageId: "battery",
            subPage: "battery_saver",
            type: "link",
            title: "Battery Saver",
            subtitle: BatteryService.hasBattery ? BatteryService.batterySaverSubtitle : "Battery unavailable",
            keywords: "battery saver power extend life"
        },
        {
            group: "Battery & performance",
            pageId: "battery",
            subPage: "main",
            type: "toggle",
            title: "Battery percentage",
            subtitle: "Show battery percentage in status bar",
            keywords: "battery percentage status bar indicator",
            getChecked: () => BatteryService.batteryPercentageInBar,
            toggleValue: () => { BatteryService.batteryPercentageInBar = !BatteryService.batteryPercentageInBar; }
        },
        {
            group: "Battery & performance",
            pageId: "battery",
            subPage: "main",
            type: "link",
            title: "Performance",
            subtitle: "Prioritize maximum speed and responsiveness",
            keywords: "performance power profile speed"
        },
        {
            group: "Battery & performance",
            pageId: "battery",
            subPage: "main",
            type: "link",
            title: "Balanced",
            subtitle: "Automatically balance performance and energy use",
            keywords: "balanced power profile performance energy"
        },
        {
            group: "Battery & performance",
            pageId: "battery",
            subPage: "main",
            type: "link",
            title: "Power Saver",
            subtitle: "Reduce power usage to extend battery life",
            keywords: "power saver profile battery usage"
        },

        // System
        {
            group: "System",
            pageId: "system",
            subPage: "software_updates",
            type: "link",
            title: "Software updates",
            subtitle: UpdateService.statusHeadline,
            keywords: "software updates update system upgrade"
        },
        {
            group: "System › Software updates",
            pageId: "system",
            subPage: "system_update",
            type: "link",
            title: "System update",
            subtitle: "Check for operating system and package updates",
            keywords: "system update packages os upgrade"
        },
        {
            group: "System › Software updates",
            pageId: "system",
            subPage: "eclipse_update",
            type: "link",
            title: "Eclipse update",
            subtitle: "Check for Eclipse updates",
            keywords: "eclipse shell update upgrade version"
        },
        {
            group: "System",
            pageId: "system",
            subPage: "language",
            type: "link",
            title: "Language & region",
            subtitle: "System languages, app languages, regional preferences",
            keywords: "language region locale formats"
        },
        {
            group: "System › Language & region",
            pageId: "system",
            subPage: "language",
            type: "link",
            title: "Regional preferences",
            subtitle: "Region, temperature, measurement system and first day of week",
            keywords: "locale celsius fahrenheit metric imperial calendar week"
        },
        {
            group: "System › Language & region",
            pageId: "system",
            subPage: "add_language",
            type: "link",
            title: "Add a language",
            subtitle: "Add a preferred language",
            keywords: "language translation locale preferred"
        },
        {
            group: "System",
            pageId: "system",
            subPage: "navigation_mode",
            type: "link",
            title: "Navigation mode",
            subtitle: DisplayService.navigationMode === "buttons" ? "3-button navigation" : "Gesture navigation",
            keywords: "navigation mode gesture buttons bar"
        },
        {
            group: "System",
            pageId: "system",
            subPage: "keyboard",
            type: "link",
            title: "Keyboard",
            subtitle: "On-screen keyboard",
            keywords: "keyboard on screen osk typing input"
        },
        {
            group: "System › Keyboard",
            pageId: "system",
            subPage: "keyboard",
            type: "link",
            title: "On-screen keyboard settings",
            subtitle: "Keyboard layout, lock screen and touch screen options",
            keywords: "virtual keyboard osk qboard desktop layout touch lock screen"
        },
        {
            group: "System",
            pageId: "system",
            subPage: "keybinds",
            type: "link",
            title: "Keyboard shortcuts",
            subtitle: "View and customize Hyprland keybinds",
            keywords: "keyboard shortcuts keybinds hotkeys bindings hyprland"
        },
        {
            group: "System",
            pageId: "system",
            subPage: "circle_to_search",
            type: "toggle",
            title: "Circle to Search",
            subtitle: "Touch and hold the Home button or the navigation handle to search your screen",
            keywords: "circle to search gesture screen lens",
            getChecked: () => Config.system?.circleToSearchEnabled ?? true,
            toggleValue: () => { Config.system.circleToSearchEnabled = !(Config.system?.circleToSearchEnabled ?? true); Config.save(); }
        },
        {
            group: "System › Circle to Search",
            pageId: "system",
            subPage: "circle_to_search",
            type: "link",
            title: "Preferred image search engine",
            subtitle: "Choose Google or Yandex for image search",
            keywords: "circle search image engine google yandex lens"
        },
        {
            group: "System",
            pageId: "system",
            subPage: "date_time",
            type: "link",
            title: "Date & time",
            subtitle: Config.system?.autoTimeZone ? "Automatic date & time" : (TimeService.timeZone || "Automatic date & time"),
            keywords: "date time timezone clock automatic"
        },
        {
            group: "System › Date & time",
            pageId: "system",
            subPage: "date_time",
            type: "link",
            title: "Time zone",
            subtitle: "Set the time zone automatically or manually",
            keywords: "timezone automatic network region clock"
        },
        {
            group: "System › Date & time",
            pageId: "system",
            subPage: "time_format",
            type: "link",
            title: "12-hour / 24-hour format",
            subtitle: "Choose the clock time format",
            keywords: "clock time format 12 hour 24 hour am pm"
        },
        {
            group: "System",
            pageId: "system",
            subPage: "bug_report",
            type: "link",
            title: "Report a bug",
            subtitle: "Send diagnostics and open an issue on GitHub",
            keywords: "feedback support bug report issue diagnostics logs"
        },
        {
            group: "System",
            pageId: "account",
            subPage: "main",
            type: "link",
            title: "Account",
            subtitle: "Manage your user account and profile",
            keywords: "account user signed in profile"
        },
        {
            group: "System",
            pageId: "system",
            subPage: "developer_options",
            type: "link",
            title: "Developer options",
            subtitle: "Advanced developer settings",
            keywords: "developer options advanced adb debug"
        },

        // About device
        {
            group: "About device",
            pageId: "about",
            subPage: "main",
            type: "link",
            title: "Device name",
            subtitle: "Change the device hostname",
            keywords: "device name hostname rename"
        },
        {
            group: "About device",
            pageId: "about",
            subPage: "eclipse_version",
            type: "link",
            title: "Eclipse version",
            subtitle: EclipseManifest.versionLabel,
            keywords: "eclipse version build release"
        },
        {
            group: "About device",
            pageId: "about",
            subPage: "main",
            type: "link",
            title: "Build number",
            subtitle: EclipseManifest.buildNumber,
            keywords: "build number version"
        },
        {
            group: "About device",
            pageId: "about",
            subPage: "main",
            type: "link",
            title: "IP address",
            subtitle: "View your device IP address",
            keywords: "ip address network"
        },
        {
            group: "About device",
            pageId: "about",
            subPage: "main",
            type: "link",
            title: "Wi-Fi MAC address",
            subtitle: "View your wireless hardware address",
            keywords: "wifi mac address hardware wireless"
        },
        {
            group: "About device",
            pageId: "about",
            subPage: "main",
            type: "link",
            title: "Bluetooth address",
            subtitle: "View your Bluetooth hardware address",
            keywords: "bluetooth mac address hardware"
        },
        {
            group: "About device",
            pageId: "about",
            subPage: "main",
            type: "toggle",
            title: "Device identifiers",
            subtitle: "Show device identifiers like IP and MAC addresses",
            keywords: "device identifiers privacy show hide ip mac",
            getChecked: () => !Config.appearance.privacyMode,
            toggleValue: () => { Config.appearance.privacyMode = !Config.appearance.privacyMode; Config.save(); }
        },

        // Security & privacy
        {
            group: "Security & privacy",
            pageId: "privacy",
            subPage: "main",
            type: "toggle",
            title: "Hide sensitive content",
            subtitle: "Mask Wi-Fi network names, IP addresses, and MAC addresses by default",
            keywords: "privacy sensitive content hide mask wifi ip mac",
            getChecked: () => Config.appearance.privacyMode,
            toggleValue: () => { Config.appearance.privacyMode = !Config.appearance.privacyMode; Config.save(); }
        },

        // Digital Wellbeing
        {
            group: "Digital Wellbeing",
            pageId: "wellbeing",
            subPage: "activity_details",
            type: "link",
            title: "App activity details",
            subtitle: "View app usage and screen time details",
            keywords: "wellbeing app activity screen time usage details"
        },
        {
            group: "Digital Wellbeing",
            pageId: "wellbeing",
            subPage: "main",
            type: "link",
            title: "Screen time",
            subtitle: WellbeingService.formatDuration(WellbeingService.totalSeconds),
            keywords: "screen time wellbeing digital usage"
        },
        {
            group: "Digital Wellbeing",
            pageId: "wellbeing",
            subPage: "main",
            type: "link",
            title: "Unlocks",
            subtitle: String(WellbeingService.unlockCount),
            keywords: "unlocks wellbeing screen time"
        }
    ]

    function search(query) {
        const q = (query || "").trim().toLowerCase();
        if (q === "") return [];

        const byGroup = ({});
        const order = [];

        for (let i = 0; i < catalog.length; ++i) {
            const entry = catalog[i];
            if (entry.pageId === "system" && entry.subPage === "developer_options" && !DevOptionsService.devOptionsUnlocked) continue;
            if (entry.pageId === "system" && entry.subPage === "navigation_mode" && !DevOptionsService.showNavigationMode) continue;
            if (entry.pageId === "accessibility" && !DevOptionsService.showAccessibility) continue;

            const hay = (entry.title + " " + entry.subtitle + " " + entry.group + " " + (entry.keywords || "")).toLowerCase();
            if (!hay.includes(q)) continue;

            if (!byGroup[entry.group]) {
                byGroup[entry.group] = [];
                order.push(entry.group);
            }
            byGroup[entry.group].push(entry);
        }

        const result = [];
        for (let j = 0; j < order.length; ++j) {
            const grpName = order[j];
            result.push({
                group: grpName,
                items: byGroup[grpName]
            });
        }
        return result;
    }
}
