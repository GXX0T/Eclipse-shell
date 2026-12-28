//@ pragma Env QS_NO_RELOAD_POPUP=1
//@ pragma Env QT_SCALE_FACTOR=1.0

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "bar"
import "layers"
import "layers/circle_to_search"
import "layers/desktop"
import "layers/keyboard"
import "layers/lockscreen"
import "layers/emoji"
import "services"

Scope {
    id: root
    
    property bool firstRunWizardPending: false
    property string firstRunReason: ""

    function markFirstRunComplete() {
        root.firstRunWizardPending = false;
        root.firstRunReason = "";
        Quickshell.execDetached([
            "python3", "-c",
            "import json, os\n" +
            "state_dir = os.path.join(os.environ.get('XDG_STATE_HOME') or os.path.expanduser('~/.local/state'), 'eclipse_installer')\n" +
            "os.makedirs(state_dir, exist_ok=True)\n" +
            "p = os.path.join(state_dir, 'state.json')\n" +
            "data = {}\n" +
            "if os.path.isfile(p):\n" +
            "    try:\n" +
            "        data = json.load(open(p))\n" +
            "    except Exception:\n" +
            "        data = {}\n" +
            "data['stage'] = 'done'\n" +
            "with open(p, 'w') as f:\n" +
            "    json.dump(data, f, indent=2)\n"
        ]);
    }

    Process {
        id: installerStateProc
        running: true
        command: [
            "python3", "-c",
            "import json, os\n" +
            "state_path = os.path.join(os.environ.get('XDG_STATE_HOME') or os.path.expanduser('~/.local/state'), 'eclipse_installer', 'state.json')\n" +
            "shell_cfg = os.path.join(os.environ.get('XDG_CONFIG_HOME') or os.path.expanduser('~/.config'), 'quickshell', 'shell.json')\n" +
            "if os.path.isfile(state_path):\n" +
            "    try:\n" +
            "        st = json.load(open(state_path)).get('stage', '')\n" +
            "    except Exception:\n" +
            "        st = ''\n" +
            "    if st == 'stage2':\n" +
            "        print('stage2')\n" +
            "    elif st == 'done':\n" +
            "        print('none')\n" +
            "    elif not os.path.isfile(shell_cfg) or os.path.getsize(shell_cfg) <= 4:\n" +
            "        print('fresh_shell')\n" +
            "    else:\n" +
            "        print('none')\n" +
            "elif not os.path.isfile(shell_cfg) or os.path.getsize(shell_cfg) <= 4:\n" +
            "    print('fresh_shell')\n" +
            "else:\n" +
            "    print('none')\n"
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                const mode = (this.text || "").trim();
                root.firstRunReason = mode === "none" ? "" : mode;
                root.firstRunWizardPending = (mode === "stage2" || mode === "fresh_shell");
            }
        }
    }

    IpcHandler {
        target: "firstrun"
        function trigger(): void {
            root.firstRunReason = "manual";
            root.firstRunWizardPending = true;
        }
        function complete(): void {
            root.markFirstRunComplete();
        }
    }

    readonly property var _displayService: DisplayService

    IpcHandler {
        target: "lock"
        function lock(): void {
            LockService.lock();
        }
    }

    // Resolves to the configured primary monitor name, or falls back to the first available screen
    readonly property string resolvedPrimaryName: {
        const target = DisplayService.primaryMonitor;
        if (target && target.length > 0) {
            for (let i = 0; i < Quickshell.screens.length; ++i) {
                if (Quickshell.screens[i].name === target) {
                    return target;
                }
            }
        }
        return Quickshell.screens.length > 0 ? Quickshell.screens[0].name : "";
    }

    IdleMonitor {
        timeout: Math.max(5, DisplayService.screenTimeoutSeconds)
        respectInhibitors: false
        onIsIdleChanged: {
            if (isIdle && DisplayService.screenTimeoutSeconds > 0) {
                LockService.lock();
            }
        }
    }

    // Per-screen layers
    Variants {
        model: Quickshell.screens

        delegate: Scope {
            required property ShellScreen modelData

            Wallpaper {
                screen: modelData
            }

            // Render the Bar only on the main screen
            Loader {
                active: modelData.name === resolvedPrimaryName
                sourceComponent: Bar {
                    screen: modelData
                }
            }

            // Render Desktop Widgets only on the main selected screen
            Loader {
                active: modelData.name === resolvedPrimaryName
                sourceComponent: DesktopWidgetsLayer {
                    screen: modelData
                }
            }

            PowerMenuOverlay {
                screen: modelData
            }

            CircleToSearchOverlay {
                screen: modelData
            }
        }
    }

    // Single-instance layers
    LockScreen {}
    SettingsWindow {}
    NotificationPopups {}
    KeyboardOverlay {
        id: keyboardOverlay
        Component.onCompleted: OskService.oskInstance = keyboardOverlay
    }
    EmojiPickerOverlay {}
    LauncherOverlay {}
    DesktopContextMenu {}
    WidgetPickerOverlay {}
    EclipseEasterEgg {}
    FirstRunWizard {
        active: root.firstRunWizardPending
        onCompleted: root.markFirstRunComplete()
    }
}