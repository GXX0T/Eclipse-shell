// layers/command_center/QuickTileRegistry.qml

import QtQuick
import "./components"
import Quickshell
import Quickshell.Services.Pipewire
import "../.."
import "../../config"
import "../../services"

QtObject {
    id: registry

    property int totalColumns: 6
    property int rowsPerPage: 4

    readonly property var defaultOrder: [
        "wifi", "bluetooth", "night_light",
        "battery", "contrast", "screen_record", "dnd", "dark_theme",
        "aod", "screenshot", "circle_search", "wallpaper", "mute", "keyboard",
        "terminal", "devices", "sysmon", "wellbeing", "settings", "privacy",
        "power_perf", "lock", "themes", "about", "modes", "game_mode", "network_details"
    ]

    readonly property var defaultWideIds: ["wifi", "bluetooth", "night_light", "battery", "contrast", "screen_record", "power_perf"]

    property var tileOrder: (Config.commandCenter && Config.commandCenter.ccTileOrder && Config.commandCenter.ccTileOrder.length > 0)
    ? Config.commandCenter.ccTileOrder.slice()
    : defaultOrder.slice()

    property var wideTileIds: (Config.commandCenter && Config.commandCenter.ccWideTileIds)
    ? Config.commandCenter.ccWideTileIds.slice()
    : defaultWideIds.slice()

    property var snapshotOrder: []
    property var snapshotWideIds: []

    readonly property bool hasUndo: snapshotOrder.length > 0 &&
    (JSON.stringify(snapshotOrder) !== JSON.stringify(tileOrder) ||
        JSON.stringify(snapshotWideIds) !== JSON.stringify(wideTileIds))

    function beginEditSession() {
        snapshotOrder = tileOrder.slice();
        snapshotWideIds = wideTileIds.slice();
    }

    function undoEditSession() {
        if (!hasUndo) return;
        tileOrder = snapshotOrder.slice();
        wideTileIds = snapshotWideIds.slice();
    }

    function saveToConfig() {
        if (Config.commandCenter) {
            Config.commandCenter.ccTileOrder = tileOrder.slice();
            Config.commandCenter.ccWideTileIds = wideTileIds.slice();
            Config.save();
        }
        snapshotOrder = [];
        snapshotWideIds = [];
    }

    // Quick tile catalog grouped by category.

    readonly property var tileGroups: [
        {
            name: "Connectivity",
            icon: "wifi_24dp.svg",
            ids: ["wifi", "bluetooth", "hotspot", "audio_streams", "network_details", "devices"]
        },
        {
            name: "Display",
            icon: "palette_24dp.svg",
            ids: ["night_light", "dark_theme", "aod", "contrast", "font_size", "wallpaper", "themes"]
        },
        {
            name: "Utilities",
            icon: "settings_fill_24dp.svg",
            ids: ["game_mode", "screen_record", "screenshot", "qr_scanner", "circle_search", "battery", "power_perf", "dnd", "modes", "mute", "keyboard"]
        },
        {
            name: "Privacy & Accessibility",
            icon: "accessibility_24dp.svg",
            ids: ["privacy", "mic_access", "camera_access"]
        },
        {
            name: "From system apps",
            icon: "apps_24dp.svg",
            ids: ["emoji_picker", "calculator", "storage"]
        },
        {
            name: "System & Security",
            icon: "encrypted_fill_24dp.svg",
            ids: ["terminal", "sysmon", "wellbeing", "settings", "lock", "about"]
        }
    ]

    readonly property var textTileIds: ["wifi", "bluetooth", "night_light", "battery", "contrast", "screen_record", "power_perf"]
    readonly property var fixedWideTextTileIds: ["night_light", "battery", "contrast", "power_perf"]

    function isActiveTile(id) {
        return tileOrder.indexOf(id) !== -1;
    }

    function isWide(id) {
        return wideTileIds.indexOf(id) !== -1;
    }

    function usesQuickTileComponent(id) {
        return textTileIds.indexOf(id) !== -1 && isWide(id);
    }

    function canResize(id) {
        return fixedWideTextTileIds.indexOf(id) === -1;
    }

    function addTile(id) {
        if (isActiveTile(id)) return;
        const next = tileOrder.slice();
        next.push(id);
        tileOrder = next;
        if ((fixedWideTextTileIds.indexOf(id) !== -1 || id === "screen_record") && !isWide(id)) {
            const nextW = wideTileIds.slice();
            nextW.push(id);
            wideTileIds = nextW;
        }
    }

    function removeTile(id) {
        const idx = tileOrder.indexOf(id);
        if (idx === -1 || tileOrder.length <= 1) return;
        const next = tileOrder.slice();
        next.splice(idx, 1);
        tileOrder = next;
    }

    function setTileWide(id, makeWide) {
        if (!canResize(id)) return;
        const next = wideTileIds.slice();
        const idx = next.indexOf(id);
        if (makeWide && idx === -1) {
            next.push(id);
            wideTileIds = next;
        } else if (!makeWide && idx !== -1) {
            next.splice(idx, 1);
            wideTileIds = next;
        }
    }

    function buildPages(orderList) {
        const allRows = [];
        let curRow = [];
        let usedCols = 0;

        for (let i = 0; i < orderList.length; ++i) {
            const id = orderList[i];
            const span = isWide(id) ? 2 : 1;
            if (usedCols + span > totalColumns) {
                allRows.push(curRow);
                curRow = [];
                usedCols = 0;
            }
            curRow.push( {
                id: id,
                span: span,
                globalIndex: i
            });
            usedCols += span;
        }
        if (curRow.length > 0) allRows.push(curRow);

        const resultPages = [];
        for (let r = 0; r < allRows.length; r += rowsPerPage) {
            resultPages.push(allRows.slice(r, r + rowsPerPage));
        }
        return resultPages.length > 0 ? resultPages : [[]];
    }

    function tileMeta(id, closeFn) {
        const muted = AudioService.mediaMuted;
        const source = Pipewire.defaultAudioSource;
        const micMuted = source?.audio?.muted ?? false;

        switch (id) {
            // Connectivity

            case "wifi":
            return {
                title: "Wi-Fi",
                subtitle: !WifiService.enabled ? "Off" : (WifiService.connectingSsid !== "" ? "Connecting..." : (WifiService.hasConnected ? WifiService.activeSsid : "Not connected")),
                icon: WifiService.enabled ? "wifi_24dp.svg" : "wifi_off_24dp.svg",
                checked: WifiService.enabled,
                solid: false,
                toggle: () => WifiService.toggle(),
                click: () => {
                    closeFn();
                    Properties.openSettingsRoute("network", "internet");
                },
                hold: () => {
                    closeFn();
                    Properties.openSettingsRoute("network", "internet");
                }
            };
            case "bluetooth": {
                const btCount = BluetoothService.connectedDevices.length;
                return {
                    title: "Bluetooth",
                    subtitle: !BluetoothService.enabled ? "Off" : (btCount === 0 ? "On" : (btCount === 1 ? (BluetoothService.connectedDevices[0].name || "1 device") : (btCount + " devices"))),
                    icon: BluetoothService.hasConnected ? "bluetooth_connected_24dp.svg" : (BluetoothService.enabled ? "bluetooth_24dp.svg" : "bluetooth_disabled_24dp.svg"),
                    checked: BluetoothService.enabled,
                    solid: false,
                    toggle: () => BluetoothService.toggle(),
                    click: () => {
                        closeFn();
                        Properties.openSettingsRoute("bluetooth", "main");
                    },
                    hold: () => {
                        closeFn();
                        Properties.openSettingsRoute("bluetooth", "main");
                    }
                };
            }
            case "hotspot":
            return {
                title: "Hotspot",
                subtitle: "Share",
                icon: "wifi_tethering_24dp.svg",
                checked: false,
                solid: false,
                toggle: () => {
                    closeFn();
                    Properties.openSettingsRoute("network", "main");
                },
                click: () => {
                    closeFn();
                    Properties.openSettingsRoute("network", "main");
                },
                hold: () => {
                    closeFn();
                    Properties.openSettingsRoute("network", "main");
                }
            };
            case "audio_streams":
            return {
                title: "Audio output",
                subtitle: AudioService.deviceLabel(AudioService.sink),
                icon: AudioService.deviceIcon(AudioService.sink),
                checked: false,
                solid: false,
                toggle: () => {
                    closeFn();
                    Properties.openSettingsRoute("sound", "output");
                },
                click: () => {
                    closeFn();
                    Properties.openSettingsRoute("sound", "output");
                },
                hold: () => {
                    closeFn();
                    Properties.openSettingsRoute("sound", "output");
                }
            };
            case "devices":
            return {
                title: "Devices",
                subtitle: "Connected",
                icon: "devices_24dp.svg",
                checked: false,
                solid: false,
                toggle: () => {
                    closeFn();
                    Properties.openSettingsRoute("bluetooth", "main");
                },
                click: () => {
                    closeFn();
                    Properties.openSettingsRoute("bluetooth", "main");
                },
                hold: () => {}
            };
            // Display

            case "night_light":
            return {
                title: "Night Light",
                subtitle: DisplayService.nightLightEnabled ? (DisplayService.nightLightTemp + "K") : "Off",
                icon: "brightness_6_24dp.svg",
                checked: DisplayService.nightLightEnabled,
                solid: false,
                toggle: () => {
                    DisplayService.nightLightEnabled = !DisplayService.nightLightEnabled;
                },
                click: () => {
                    closeFn();
                    Properties.openSettingsRoute("display", "night_light");
                },
                hold: () => {
                    closeFn();
                    Properties.openSettingsRoute("display", "night_light");
                }
            };
            case "dark_theme":
            return {
                title: "Dark Theme",
                subtitle: DisplayService.darkTheme ? "On" : "Off",
                icon: "contrast_inverse_24dp.svg",
                checked: DisplayService.darkTheme,
                solid: false,
                toggle: () => {
                    DisplayService.darkTheme = !DisplayService.darkTheme;
                },
                click: () => {
                    DisplayService.darkTheme = !DisplayService.darkTheme;
                },
                hold: () => {
                    closeFn();
                    Properties.openSettingsRoute("display", "dark_theme");
                }
            };
            case "aod":
            return {
                title: "Always-On",
                subtitle: DisplayService.alwaysOnDisplay ? "On" : "Off",
                icon: DisplayService.alwaysOnDisplay ? "visibility_filled_24dp.svg" : "visibility_24dp.svg",
                checked: DisplayService.alwaysOnDisplay,
                solid: false,
                toggle: () => {
                    DisplayService.alwaysOnDisplay = !DisplayService.alwaysOnDisplay;
                },
                click: () => {
                    DisplayService.alwaysOnDisplay = !DisplayService.alwaysOnDisplay;
                },
                hold: () => {
                    closeFn();
                    Properties.openSettingsRoute("display", "aod");
                }
            };
            case "contrast": {
                const c = Config.colors.colorContrast || "default";
                return {
                    title: "Contrast",
                    subtitle: c.charAt(0).toUpperCase() + c.slice(1),
                    icon: "auto_awesome_24dp.svg",
                    checked: c !== "default",
                    solid: true,
                    toggle: () => {
                        const order = ["default", "medium", "high"];
                        Config.colors.colorContrast = order[(order.indexOf(c) + 1) % order.length];
                        Config.save();
                    },
                    click: () => {
                        closeFn();
                        Properties.openSettingsRoute("wallpaper", "contrast");
                    },
                    hold: () => {
                        closeFn();
                        Properties.openSettingsRoute("wallpaper", "contrast");
                    }
                };
            }
            case "font_size":
            return {
                title: "Display size",
                subtitle: Math.round((Properties.displayScale || 1.0) * 100) + "%",
                icon: "translate_24dp.svg",
                checked: (Properties.displayScale || 1.0) !== 1.0,
                solid: false,
                toggle: () => {
                    closeFn();
                    Properties.openSettingsRoute("display", "main");
                },
                click: () => {
                    closeFn();
                    Properties.openSettingsRoute("display", "main");
                },
                hold: () => {
                    closeFn();
                    Properties.openSettingsRoute("display", "main");
                }
            };
            case "wallpaper":
            return {
                title: "Wallpaper",
                subtitle: "Next",
                icon: "wallpaper_24dp.svg",
                checked: false,
                solid: false,
                toggle: () => WallpaperService.nextWallpaper(),
                click: () => WallpaperService.nextWallpaper(),
                hold: () => {
                    closeFn();
                    Properties.openSettingsRoute("wallpaper", "main");
                }
            };
            case "themes":
            return {
                title: "Colors",
                subtitle: "Palette",
                icon: "palette_fill_24dp.svg",
                checked: false,
                solid: false,
                toggle: () => {
                    closeFn();
                    Properties.openSettingsRoute("wallpaper", "colors");
                },
                click: () => {
                    closeFn();
                    Properties.openSettingsRoute("wallpaper", "colors");
                },
                hold: () => {}
            };
            // Utilities

            case "screen_record":
            return {
                title: "Screen record",
                subtitle: ScreenRecordService.isRecording
                ? ("Recording • " + ScreenRecordService.formattedDuration)
                : (ScreenRecordService.isCountdown ? ("Starting in " + ScreenRecordService.countdownRemaining + "s") : "Start"),
                icon: "screen_record_24dp.svg",
                checked: ScreenRecordService.isActive,
                solid: false,
                toggle: () => {
                    closeFn();
                    if (ScreenRecordService.isActive) {
                        ScreenRecordService.stopRecording();
                    } else {
                        ScreenRecordService.openSetupPill();
                    }
                },
                click: () => {
                    closeFn();
                    if (ScreenRecordService.isActive) {
                        ScreenRecordService.toggleFloatingPill();
                    } else {
                        ScreenRecordService.openSetupPill();
                    }
                },
                hold: () => {
                    closeFn();
                    ScreenRecordService.openSetupPill();
                }
            };
            case "screenshot":
            return {
                title: "Screenshot",
                subtitle: "Area",
                icon: "photo_camera_fill_24dp.svg",
                checked: false,
                solid: false,
                toggle: () => {
                    closeFn();
                    Quickshell.execDetached(["sh", "-c", 'sleep 0.2 && grim -g "$(slurp)" - | wl-copy']);
                },
                click: () => {
                    closeFn();
                    Quickshell.execDetached(["sh", "-c", 'sleep 0.2 && grim -g "$(slurp)" - | wl-copy']);
                },
                hold: () => {}
            };
            case "qr_scanner":
            return {
                title: "QR scanner",
                subtitle: "Screen",
                icon: "qr_code_scanner_24dp.svg",
                checked: false,
                solid: false,
                toggle: () => {
                    closeFn();
                    Quickshell.execDetached([
                        "sh", "-c",
                        'sleep 0.2 && RES=$(grim -g "$(slurp)" - | zbarimg --raw -q - 2>/dev/null); ' +
                        'if [ -n "$RES" ]; then printf "%s" "$RES" | wl-copy && notify-send -a "QR Scanner" "Copied to clipboard" "$RES"; ' +
                        'else notify-send -a "QR Scanner" "No QR code found" "Make sure zbar is installed and code is visible"; fi'
                    ]);
                },
                click: () => {
                    closeFn();
                    Quickshell.execDetached([
                        "sh", "-c",
                        'sleep 0.2 && RES=$(grim -g "$(slurp)" - | zbarimg --raw -q - 2>/dev/null); ' +
                        'if [ -n "$RES" ]; then printf "%s" "$RES" | wl-copy && notify-send -a "QR Scanner" "Copied to clipboard" "$RES"; ' +
                        'else notify-send -a "QR Scanner" "No QR code found" "Make sure zbar is installed and code is visible"; fi'
                    ]);
                },
                hold: () => {}
            };
            case "circle_search":
            return {
                title: "Circle Search",
                subtitle: "Screen",
                icon: "search_24dp.svg",
                checked: false,
                solid: false,
                toggle: () => {
                    closeFn();
                    CircleSearchService.open("");
                },
                click: () => {
                    closeFn();
                    CircleSearchService.open("");
                },
                hold: () => {}
            };
                        case "battery":
                return {
                    title: "Battery Saver",
                    subtitle: BatteryService.batterySaverEnabled ? "On" : "Off",
                    icon: "battery_full_24dp.svg",
                    checked: BatteryService.batterySaverEnabled,
                    solid: false,
                    toggle: () => {
                        const next = !BatteryService.batterySaverEnabled;
                        BatteryService.batterySaverEnabled = next;
                        if (next && BatteryService.powerProfile === "performance") {
                            BatteryService.setPowerProfile("balanced");
                        }
                    },
                    click: () => {
                        closeFn();
                        Properties.openSettingsRoute("battery", "saver");
                    },
                    hold: () => {
                        closeFn();
                        Properties.openSettingsRoute("battery", "saver");
                    }
                };
            case "power_perf": {
                const isPerf = !BatteryService.batterySaverEnabled && BatteryService.powerProfile === "performance";
                return {
                    title: "Performance",
                    subtitle: isPerf ? "On" : "Off",
                    icon: "developer_board_24dp.svg",
                    checked: isPerf,
                    solid: false,
                    toggle: () => {
                        const next = !isPerf;
                        if (next) {
                            BatteryService.batterySaverEnabled = false;
                            BatteryService.setPowerProfile("performance");
                        } else {
                            BatteryService.setPowerProfile("balanced");
                        }
                    },
                    click: () => {
                        closeFn();
                        Properties.openSettingsRoute("battery", "main");
                    },
                    hold: () => {
                        closeFn();
                        Properties.openSettingsRoute("battery", "main");
                    }
                };
            }


            case "dnd":
            return {
                title: "Do Not Disturb",
                subtitle: NotificationService.dndEnabled ? "On" : "Off",
                icon: NotificationService.dndEnabled ? "do_not_disturb_on_fill_24dp.svg" : "do_not_disturb_on_24dp.svg",
                checked: NotificationService.dndEnabled,
                solid: false,
                toggle: () => {
                    NotificationService.dndEnabled = !NotificationService.dndEnabled;
                    if (NotificationService.dndEnabled) NotificationService.activeToasts = [];
                },
                click: () => {
                    NotificationService.dndEnabled = !NotificationService.dndEnabled;
                    if (NotificationService.dndEnabled) NotificationService.activeToasts = [];
                },
                hold: () => {
                    closeFn();
                    Properties.openSettingsRoute("modes", "dnd");
                }
            };
            case "modes":
            return {
                title: "Modes",
                subtitle: "Focus",
                icon: "schedule_fill_24dp.svg",
                checked: false,
                solid: false,
                toggle: () => {
                    closeFn();
                    Properties.openSettingsRoute("modes", "main");
                },
                click: () => {
                    closeFn();
                    Properties.openSettingsRoute("modes", "main");
                },
                hold: () => {}
            };
            case "game_mode":
            return {
                title: "Game Mode",
                subtitle: GameService.statusSubtitle,
                icon: "sports_esports_24dp.svg",
                checked: GameService.active,
                blocked: false,
                solid: false,
                 toggle: () => GameService.setManual(!GameService.active),
                 click: () => GameService.setManual(!GameService.active),
                hold: () => {
                    closeFn();
                    Properties.openSettingsRoute("modes", "main");
                }
            };
            case "mute":
            return {
                title: "Sound",
                subtitle: muted ? "Muted" : "Active",
                icon: muted ? "volume_off_24dp.svg" : "volume_up_fill_24dp.svg",
                checked: !muted,
                solid: false,
                toggle: () => AudioService.toggleMediaMute(),
                click: () => AudioService.toggleMediaMute(),
                hold: () => {
                    closeFn();
                    Properties.openSettingsRoute("sound", "output");
                }
            };
                        case "keyboard": {
                const oskOn = Config.system?.onScreenKeyboardEnabled ?? false;
                return {
                    title: "Keyboard",
                    subtitle: oskOn ? "On" : "Off",
                    icon: "keyboard_24dp.svg",
                    checked: oskOn,
                    solid: false,
                    toggle: () => {
                        if (Config.system) {
                            Config.system.onScreenKeyboardEnabled = !oskOn;
                            Config.save();
                        }
                    },
                    click: () => {
                        if (Config.system) {
                            Config.system.onScreenKeyboardEnabled = !oskOn;
                            Config.save();
                        }
                    },
                    hold: () => {
                        closeFn();
                        Properties.openSettingsRoute("system", "keyboard");
                    }
                };
            }

            // Privacy & Accessibility

            case "privacy": {
                const privOn = Config.appearance ? Config.appearance.privacyMode : Properties.privacyMode;
                return {
                    title: "Privacy",
                    subtitle: privOn ? "Protected" : "Standard",
                    icon: privOn ? "shield_fill_24dp.svg" : "remove_moderator_fill_24dp.svg",
                    checked: privOn,
                    solid: false,
                    toggle: () => {
                        if (Config.appearance) {
                            Config.appearance.privacyMode = !privOn;
                            Config.save();
                        }
                    },
                    click: () => {
                        if (Config.appearance) {
                            Config.appearance.privacyMode = !privOn;
                            Config.save();
                        }
                    },
                    hold: () => {
                        closeFn();
                        Properties.openSettingsRoute("privacy", "main");
                    }
                };
            }
            case "mic_access":
                return {
                    title: "Mic access",
                    subtitle: !MicService.hasMic ? "Unavailable" : (MicService.accessAllowed ? "Allowed" : "Blocked"),
                    icon: (MicService.hasMic && MicService.accessAllowed) ? "mic_fill_24dp.svg" : "mic_off_fill_24dp.svg",
                    checked: MicService.hasMic && MicService.accessAllowed,
                    blocked: !MicService.hasMic,
                    solid: false,
                    toggle: () => MicService.toggle(),
                    click: () => MicService.toggle(),
                    hold: () => {
                        closeFn();
                        Properties.openSettingsRoute("privacy", "main");
                    }
                };
            case "camera_access":
                return {
                    title: "Camera access",
                    subtitle: !CameraService.hasCamera ? "Unavailable" : (CameraService.accessAllowed ? "Allowed" : "Blocked"),
                    icon: (CameraService.hasCamera && CameraService.accessAllowed) ? "videocam_fill_24dp.svg" : "videocam_off_fill_24dp.svg",
                    checked: CameraService.hasCamera && CameraService.accessAllowed,
                    blocked: !CameraService.hasCamera,
                    solid: false,
                    toggle: () => CameraService.toggle(),
                    click: () => CameraService.toggle(),
                    hold: () => {
                        closeFn();
                        Properties.openSettingsRoute("privacy", "main");
                    }
                };

            // From system apps

            case "emoji_picker":
            return {
                title: "Emoji",
                subtitle: "Picker",
                icon: "mood_fill_24dp.svg",
                checked: false,
                solid: false,
                toggle: () => {
                    closeFn();
                    Quickshell.execDetached(["qs", "ipc", "call", "emoji", "toggle"]);
                },
                click: () => {
                    closeFn();
                    Quickshell.execDetached(["qs", "ipc", "call", "emoji", "toggle"]);
                },
                hold: () => {}
            };
            case "calculator":
            return {
                title: "Calculator",
                subtitle: "App",
                icon: "calculate_24dp.svg",
                checked: false,
                solid: false,
                toggle: () => {
                    closeFn();
                    Quickshell.execDetached([
                        "sh", "-c",
                        'for app in qalculate-gtk gnome-calculator kcalc mate-calc galculator; do if command -v $app >/dev/null 2>&1; then exec $app; fi; done; notify-send -a "Calculator" "No calculator app found"'
                    ]);
                },
                click: () => {
                    closeFn();
                    Quickshell.execDetached([
                        "sh", "-c",
                        'for app in qalculate-gtk gnome-calculator kcalc mate-calc galculator; do if command -v $app >/dev/null 2>&1; then exec $app; fi; done; notify-send -a "Calculator" "No calculator app found"'
                    ]);
                },
                hold: () => {}
            };
            case "storage":
            return {
                title: "Storage",
                subtitle: StorageService.totalBytes > 0
                ? (StorageService.formatSize(StorageService.usedBytes) + " / " + StorageService.formatSize(StorageService.totalBytes))
                : "Disks",
                icon: "storage_fill_24dp.svg",
                checked: false,
                solid: false,
                toggle: () => {
                    closeFn();
                    Properties.openSettingsRoute("storage", "main");
                },
                click: () => {
                    closeFn();
                    Properties.openSettingsRoute("storage", "main");
                },
                hold: () => {}
            };
            // System & Security

            case "terminal":
            return {
                title: "Terminal",
                subtitle: "Kitty",
                icon: "terminal_24dp.svg",
                checked: false,
                solid: false,
                toggle: () => {
                    closeFn();
                    Quickshell.execDetached(["kitty"]);
                },
                click: () => {
                    closeFn();
                    Quickshell.execDetached(["kitty"]);
                },
                hold: () => {}
            };
            case "sysmon":
            return {
                title: "System",
                subtitle: "About",
                icon: "memory_24dp.svg",
                checked: false,
                solid: false,
                toggle: () => {
                    closeFn();
                    Properties.openSettingsRoute("about", "main");
                },
                click: () => {
                    closeFn();
                    Properties.openSettingsRoute("about", "main");
                },
                hold: () => {}
            };
            case "wellbeing":
            return {
                title: "Wellbeing",
                subtitle: "Screen time",
                icon: "digital_wellbeing_24dp.svg",
                checked: false,
                solid: false,
                toggle: () => {
                    closeFn();
                    Properties.openSettingsRoute("wellbeing", "main");
                },
                click: () => {
                    closeFn();
                    Properties.openSettingsRoute("wellbeing", "main");
                },
                hold: () => {}
            };
            case "settings":
            return {
                title: "Settings",
                subtitle: "Shell",
                icon: "settings_fill_24dp.svg",
                checked: false,
                solid: false,
                toggle: () => {
                    closeFn();
                    Properties.settingsOpen = true;
                },
                click: () => {
                    closeFn();
                    Properties.settingsOpen = true;
                },
                hold: () => {}
            };
            case "lock":
            return {
                title: "Lock",
                subtitle: "Screen",
                icon: "lock_fill_24dp.svg",
                checked: false,
                solid: false,
                toggle: () => {
                    closeFn();
                    LockService.lock();
                },
                click: () => {
                    closeFn();
                    LockService.lock();
                },
                hold: () => {}
            };
            case "about":
            return {
                title: "Build",
                subtitle: EclipseManifest.codename,
                icon: "info_fill_24dp.svg",
                checked: false,
                solid: false,
                toggle: () => {
                    closeFn();
                    Properties.openSettingsRoute("about", "main");
                },
                click: () => {
                    closeFn();
                    Properties.openSettingsRoute("about", "main");
                },
                hold: () => {}
            };
            default:
            return {
                title: "Network",
                subtitle: "Details",
                icon: "lan_24dp.svg",
                checked: false,
                solid: false,
                toggle: () => {
                    closeFn();
                    Properties.openSettingsRoute("network", "main");
                },
                click: () => {
                    closeFn();
                    Properties.openSettingsRoute("network", "main");
                },
                hold: () => {}
            };
        }
    }
}
