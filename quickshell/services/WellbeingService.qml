// services/WellbeingService.qml

pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import ".."
import "../config"

Singleton {
    id: root

    readonly property string dataFilePath: Quickshell.shellDir + "/wellbeing_today.json"

    // Live reactive metrics for today

    property string dateKey: todayDateString()
    property int totalSeconds: 0
    property int sessionSeconds: 0
    property int unlockCount: 1
    property var appSecondsMap: ( {}
    )
    property string currentApp: "Desktop"
    property string currentAppClass: ""

    // Set this to true only when the Wellbeing page/popup is visible to avoid background sorting

    property bool uiActive: true

    // Derived properties for UI

    readonly property int totalMinutes: Math.floor(totalSeconds / 60)
    readonly property int notificationsToday: NotificationService.history.length

    // Cached lists updated only when uiActive is true

    property var appUsageList: []
    property var chartSegments: []

    readonly property var appAliases: ( {
        "zen": "Zen Browser",
        "firefox": "Firefox",
        "chromium": "Browser",
        "chrome": "Browser",
        "brave": "Browser",
        "vesktop": "Discord",
        "discord": "Discord",
        "telegram": "Telegram",
        "spotify": "Spotify",
        "kitty": "Terminal",
        "alacritty": "Terminal",
        "foot": "Terminal",
        "wezterm": "Terminal",
        "code": "VS Code",
        "codium": "VS Code",
        "steam": "Steam",
        "prismlauncher": "Minecraft",
        "minecraft": "Minecraft",
        "dolphin": "Files",
        "thunar": "Files",
        "nautilus": "Files",
        "mpv": "Media Player",
        "vlc": "Media Player",
        "obs": "OBS Studio"
    })

    // Refresh Hyprland state immediately when focus or window title changes

    Connections {
        target: Hyprland
        function onActiveToplevelChanged() {
            root.updateCurrentApp();
        }
        function onRawEvent(event) {
            const n = event.name;
            if (n === "activewindow" || n === "activewindowv2" || n === "windowtitle" || n === "windowtitlev2" || n === "workspace" || n === "workspacev2") {
                Hyprland.refreshToplevels();
                root.updateCurrentApp();
            }
        }
    }

    Connections {
        target: Hyprland.activeToplevel ?? null
        ignoreUnknownSignals: true
        function onTitleChanged() {
            root.updateCurrentApp();
        }
        function onAppIdChanged() {
            root.updateCurrentApp();
        }
    }

    // Reliable fallback query when Hyprland.activeToplevel hasn't populated appId yet

    Process {
        id: activeWinProc
        command: ["hyprctl", "activewindow", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const obj = JSON.parse(this.text || "{}");
                    const cls = (obj.class || obj.initialClass || "").trim();
                    const title = (obj.title || "").trim();
                    root.currentAppClass = cls;
                    root.currentApp = root.prettyAppName(cls, title);
                } catch (e) {
                }
            }
        }
    }

    function updateCurrentApp() {
        const win = Hyprland.activeToplevel;
        if (win) {
            const waylandObj = win.wayland || null;
            const rawId = (win.appId || (waylandObj ? waylandObj.appId : "") || "").trim();
            const rawTitle = (win.title || (waylandObj ? waylandObj.title : "") || "").trim();
            if (rawId !== "" || rawTitle !== "") {
                currentAppClass = rawId;
                currentApp = prettyAppName(rawId, rawTitle);
                return;
            }
        }
        if (!activeWinProc.running) {
            activeWinProc.running = true;
        }
    }

    function rebuildUiData() {
        if (!uiActive) return;

        const map = appSecondsMap || {}
        ;
        const keys = Object.keys(map);
        const entries = [];

        for (let i = 0; i < keys.length; i++) {
            const name = keys[i];
            const sec = map[name] || 0;
            if (sec > 0) {
                entries.push( {
                    name: name,
                    seconds: sec,
                    minutes: Math.max(1, Math.round(sec / 60))
                });
            }
        }

        entries.sort((a, b) => b.seconds - a.seconds);

        const palette = [Colors.tertiaryContainer, Colors.tertiary, Colors.primary, Colors.secondary];
        for (let i = 0; i < entries.length; i++) {
            entries[i].color = palette[i % palette.length];
        }

        appUsageList = entries;

        if (entries.length === 0) {
            chartSegments = [];
        } else if (entries.length <= 3) {
            chartSegments = entries.map(item => ( {
                label: item.name,
                value: item.seconds,
                color: item.color
            }));
        } else {
            let otherSeconds = 0;
            for (let i = 2; i < entries.length; i++) {
                otherSeconds += entries[i].seconds;
            }
            chartSegments = [
                {
                    label: entries[0].name, value: entries[0].seconds, color: Colors.tertiaryContainer
                },
                {
                    label: entries[1].name, value: entries[1].seconds, color: Colors.tertiary
                },
                {
                    label: "Other", value: otherSeconds, color: Colors.primary
                }
            ];
        }
    }

    function refresh() {
        Hyprland.refreshToplevels();
        updateCurrentApp();
        rebuildUiData();
    }

    onUiActiveChanged: {
        if (uiActive) rebuildUiData();
    }

    function todayDateString() {
        const d = new Date();
        const y = d.getFullYear();
        const m = String(d.getMonth() + 1).padStart(2, "0");
        const day = String(d.getDate()).padStart(2, "0");
        return y + "-" + m + "-" + day;
    }

    function formatDuration(totalSec) {
        const mins = Math.floor(totalSec / 60);
        const h = Math.floor(mins / 60);
        const m = mins % 60;
        if (h > 0 && m > 0) return h + " hr, " + m + " min";
        if (h > 0) return h + " hr";
        if (mins > 0) return mins + " min";
        return totalSec + " sec";
    }

    function prettyAppName(rawClass, rawTitle) {
        const c = (rawClass || "").trim();
        const t = (rawTitle || "").trim();
        if (!c && !t) return "Desktop";

        const lower = c.toLowerCase();
        const titleLower = t.toLowerCase();

        if (titleLower.includes("youtube")) return "YouTube";

        // Keep Steam games separate from the Steam client itself
        if (lower.startsWith("steam_app_")) {
            return t !== "" ? t : "Steam Game";
        }

        const parts = lower.split(".");
        const base = parts[parts.length - 1];
        if (appAliases[lower]) return appAliases[lower];
        if (appAliases[base]) return appAliases[base];

        if (c !== "") {
            const rawParts = c.split(".");
            const rawBase = rawParts[rawParts.length - 1];
            return rawBase.charAt(0).toUpperCase() + rawBase.slice(1);
        }

        return t;
    }

    function checkDateRollover() {
        const today = todayDateString();
        if (dateKey !== today) {
            dateKey = today;
            totalSeconds = 0;
            appSecondsMap = ( {}
            );
            rebuildUiData();
            saveTimer.start();
        }
    }

    function recordTick(elapsedSec) {
        checkDateRollover();
        updateCurrentApp();
        totalSeconds += elapsedSec;
        sessionSeconds += elapsedSec;

        const app = currentApp || "Desktop";
        appSecondsMap[app] = (appSecondsMap[app] || 0) + elapsedSec;

        if (uiActive && !GameService.active) {
            rebuildUiData();
        }
        if (!saveTimer.running) {
            saveTimer.start();
        }
    }

    function resetToday() {
        dateKey = todayDateString();
        totalSeconds = 0;
        sessionSeconds = 0;
        unlockCount = 1;
        appSecondsMap = ( {}
        );
        rebuildUiData();
        saveTimer.start();
    }

    Timer {
        id: unlockTransitionTimer
        interval: 750
        repeat: false
        onTriggered: {
            if (!LockService.locked) {
                root.checkDateRollover();
                root.unlockCount += 1;
                root.sessionSeconds = 0;
                Hyprland.refreshToplevels();
                root.updateCurrentApp();
                if (!saveTimer.running) saveTimer.start();
            }
        }
    }

    Connections {
        target: LockService
        function onLockedChanged() {
            if (LockService.locked) {
                unlockTransitionTimer.stop();
                saveTimer.stop();
                flushToDisk();
            } else {
                unlockTransitionTimer.restart();
            }
        }
    }

    // Tick every 5 seconds while unlocked

    Timer {
        interval: 5000
        repeat: true
        running: !LockService.locked && !unlockTransitionTimer.running
        onTriggered: root.recordTick(5)
    }

    function flushToDisk() {
        adapter.dateKey = root.dateKey;
        adapter.totalSeconds = root.totalSeconds;
        adapter.unlockCount = root.unlockCount;
        adapter.appSecondsJson = JSON.stringify(root.appSecondsMap || {}
        );
        fileView.writeAdapter();
    }

    // Batch disk writes to once every 60 seconds

    Timer {
        id: saveTimer
        interval: 60000
        repeat: false
        onTriggered: {
            if (!LockService.locked && !unlockTransitionTimer.running) {
                root.flushToDisk();
            }
        }
    }

    FileView {
        id: fileView
        path: root.dataFilePath

        onLoaded: {
            const today = root.todayDateString();
            if (adapter.dateKey === today) {
                root.dateKey = adapter.dateKey;
                root.totalSeconds = adapter.totalSeconds;
                root.unlockCount = Math.max(1, adapter.unlockCount);
                try {
                    root.appSecondsMap = JSON.parse(adapter.appSecondsJson || "{}");
                } catch (e) {
                    root.appSecondsMap = ( {}
                    );
                }
            } else {
                root.dateKey = today;
                root.totalSeconds = 0;
                root.unlockCount = 1;
                root.appSecondsMap = ( {}
                );
                saveTimer.start();
            }
            Hyprland.refreshToplevels();
            root.updateCurrentApp();
            root.rebuildUiData();
        }
        onLoadFailed: err => {
            if (err === FileViewError.FileNotFound) {
                Hyprland.refreshToplevels();
                root.updateCurrentApp();
                saveTimer.start();
            }
        }
        adapter: JsonAdapter {
            id: adapter
            property string dateKey: ""
            property int totalSeconds: 0
            property int unlockCount: 1
            property string appSecondsJson: "{}"
        }
    }
}
