// services/GameService.qml
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import "../config"

Singleton {
    id: root

    property bool manualEnabled: false
    property bool suppressed: false
    property bool autoDetected: false
    property string detectedGameName: ""
    property bool appliedPerfState: false

    // Saved Hyprland option values so turning Game Mode off restores your exact setup
    property var _savedOptions: null

    property bool autoEnable: (Config.adapter && Config.adapter.gameAutoEnable !== undefined)
        ? Config.adapter.gameAutoEnable
        : true
    property bool allowNotifications: (Config.adapter && Config.adapter.gameAllowNotifications !== undefined)
        ? Config.adapter.gameAllowNotifications
        : false
    readonly property var registeredGameIds: (Config.adapter && Array.isArray(Config.adapter.gameRegisteredIds))
        ? Config.adapter.gameRegisteredIds
        : []
    readonly property var removedGameIds: (Config.adapter && Array.isArray(Config.adapter.gameRemovedIds))
        ? Config.adapter.gameRemovedIds
        : []

    function detectGameSource(appItem) {
        if (!appItem) return "Installed locally";
        const entry = appItem.entry || AppService.resolveDesktopEntry(appItem.id || appItem.name);
        const fp = (entry && (entry.filePath || entry.path)) ? String(entry.filePath || entry.path).toLowerCase() : "";
        const execStr = (entry && entry.execString) ? String(entry.execString).toLowerCase() : "";
        const idStr = String(appItem.id || "").toLowerCase();
        const blob = fp + " " + execStr + " " + idStr;

        if (blob.indexOf("steam") !== -1) return "Steam";
        if (blob.indexOf("heroic") !== -1) return "Heroic";
        if (blob.indexOf("lutris") !== -1) return "Lutris";
        if (blob.indexOf("prismlauncher") !== -1 || blob.indexOf("modrinth") !== -1) return "Prism Launcher";
        if (blob.indexOf("bottles") !== -1) return "Bottles";
        if (blob.indexOf("wine") !== -1 || blob.indexOf("proton") !== -1) return "Wine / Proton";
        if (blob.indexOf("flatpak") !== -1) return "Flatpak";
        if (blob.indexOf("appimage") !== -1) return "AppImage";
        return "Installed locally";
    }

    function isLikelyGame(appItem) {
        if (!appItem) return false;
        const cats = (appItem.categories || []).map(c => String(c).toLowerCase());
        if (cats.indexOf("game") !== -1) return true;
        const entry = appItem.entry || AppService.resolveDesktopEntry(appItem.id || appItem.name);
        const execStr = (entry && entry.execString) ? String(entry.execString).toLowerCase() : "";
        const idStr = String(appItem.id || "").toLowerCase();
        if (execStr.indexOf("steam://rungameid/") !== -1 || idStr.indexOf("steam_app_") !== -1) {
            return true;
        }
        const src = detectGameSource(appItem);
        return src === "Heroic" || src === "Lutris" || src === "Prism Launcher" || src === "Bottles";
    }

    readonly property var registeredGames: {
        const addedMap = {};
        for (let i = 0; i < root.registeredGameIds.length; ++i) {
            addedMap[String(root.registeredGameIds[i]).replace(/\.desktop$/i, "").toLowerCase()] = true;
        }
        const removedMap = {};
        for (let i = 0; i < root.removedGameIds.length; ++i) {
            removedMap[String(root.removedGameIds[i]).replace(/\.desktop$/i, "").toLowerCase()] = true;
        }
        const apps = AppService.allApps || [];
        const seen = {};
        const out = [];
        for (let i = 0; i < apps.length; ++i) {
            const item = apps[i];
            const clean = String(item.id || "").replace(/\.desktop$/i, "").toLowerCase();
            if (!clean || removedMap[clean]) continue;
            if (addedMap[clean] || isLikelyGame(item)) {
                seen[clean] = true;
                out.push({
                    id: item.id,
                    name: item.name,
                    sourceLabel: detectGameSource(item),
                    iconUrl: item.iconUrl,
                    appItem: item
                });
            }
        }
        for (let i = 0; i < root.registeredGameIds.length; ++i) {
            const rawId = String(root.registeredGameIds[i] || "");
            const clean = rawId.replace(/\.desktop$/i, "").toLowerCase();
            if (!clean || seen[clean] || removedMap[clean]) continue;
            out.push({
                id: rawId,
                name: rawId.replace(/\.desktop$/i, ""),
                sourceLabel: detectGameSource({ id: rawId }),
                iconUrl: AppService.fallbackAppIconUrl,
                appItem: { id: rawId, name: rawId.replace(/\.desktop$/i, ""), entry: AppService.resolveDesktopEntry(rawId) }
            });
        }
        out.sort((a, b) => a.name.localeCompare(b.name));
        return out;
    }

    readonly property var availableGamesToAdd: {
        const present = {};
        for (let i = 0; i < root.registeredGames.length; ++i) {
            present[String(root.registeredGames[i].id).replace(/\.desktop$/i, "").toLowerCase()] = true;
        }
        const apps = AppService.allApps || [];
        const games = [];
        const others = [];
        for (let i = 0; i < apps.length; ++i) {
            const item = apps[i];
            const clean = String(item.id || "").replace(/\.desktop$/i, "").toLowerCase();
            if (!clean || present[clean]) continue;
            const row = {
                id: item.id,
                name: item.name,
                sourceLabel: detectGameSource(item),
                iconUrl: item.iconUrl,
                appItem: item
            };
            if (isLikelyGame(item)) games.push(row);
            else others.push(row);
        }
        return games.concat(others);
    }

    function addRegisteredGame(appId) {
        const clean = String(appId || "").trim();
        if (!clean || !Config.adapter) return;
        const low = clean.replace(/\.desktop$/i, "").toLowerCase();

        const removed = Array.isArray(Config.adapter.gameRemovedIds)
            ? Config.adapter.gameRemovedIds
            : [];
        Config.adapter.gameRemovedIds = removed.filter(
            id => String(id).replace(/\.desktop$/i, "").toLowerCase() !== low
        );

        const current = Array.isArray(Config.adapter.gameRegisteredIds)
            ? Config.adapter.gameRegisteredIds.slice()
            : [];
        const exists = current.some(id => String(id).replace(/\.desktop$/i, "").toLowerCase() === low);
        if (!exists) current.push(clean);
        Config.adapter.gameRegisteredIds = current;
        Config.save();
    }

    function removeRegisteredGame(appId) {
        if (!Config.adapter) return;
        const clean = String(appId || "").trim();
        const low = clean.replace(/\.desktop$/i, "").toLowerCase();

        const current = Array.isArray(Config.adapter.gameRegisteredIds)
            ? Config.adapter.gameRegisteredIds
            : [];
        Config.adapter.gameRegisteredIds = current.filter(
            id => String(id).replace(/\.desktop$/i, "").toLowerCase() !== low
        );

        const removed = Array.isArray(Config.adapter.gameRemovedIds)
            ? Config.adapter.gameRemovedIds.slice()
            : [];
        if (!removed.some(id => String(id).replace(/\.desktop$/i, "").toLowerCase() === low)) {
            removed.push(clean);
        }
        Config.adapter.gameRemovedIds = removed;
        Config.save();
    }

    readonly property bool active: manualEnabled || (autoEnable && autoDetected && !suppressed)
    readonly property string statusSubtitle: {
        if (manualEnabled && autoEnable && autoDetected && detectedGameName.length > 0) return detectedGameName;
        if (manualEnabled) return "On";
        if (autoEnable && autoDetected) return detectedGameName.length > 0 ? detectedGameName : "Auto";
        return "Off";
    }

    function setAutoEnable(enabled) {
        const next = Boolean(enabled);
        if (Config.adapter) {
            Config.adapter.gameAutoEnable = next;
            Config.save();
        }
        if (next) {
            checkNow();
        } else {
            autoDetected = false;
            detectedGameName = "";
        }
        syncPerformanceState();
    }

    function setAllowNotifications(allowed) {
        const next = Boolean(allowed);
        if (Config.adapter) {
            Config.adapter.gameAllowNotifications = next;
            Config.save();
        }
    }

    function toggleManual() {
        setManual(!manualEnabled);
    }

    function setManual(enabled) {
        const next = Boolean(enabled);
        manualEnabled = next;
        suppressed = !next;
        syncPerformanceState();
    }

    function checkNow() {
        if (!autoEnable) {
            autoDetected = false;
            detectedGameName = "";
            return;
        }
        if (!detectProc.running) {
            detectProc.running = true;
        }
    }

    onActiveChanged: syncPerformanceState()
    onSuppressedChanged: syncPerformanceState()
    onAutoEnableChanged: {
        if (!autoEnable) {
            autoDetected = false;
            detectedGameName = "";
        } else {
            checkNow();
        }
        syncPerformanceState();
    }
    onAutoDetectedChanged: syncPerformanceState()

    Component.onCompleted: {
        checkNow();
        syncPerformanceState();
    }

    Component.onDestruction: {
        if (appliedPerfState) {
            restoreHyprlandOptions();
        }
    }

    function syncPerformanceState() {
        if (active && !appliedPerfState) {
            appliedPerfState = true;
            applyGameHyprlandOptions();
        } else if (!active && appliedPerfState) {
            appliedPerfState = false;
            restoreHyprlandOptions();
        }
    }

    function applyGameHyprlandOptions() {
        if (!root.active) return;
        const luaCode =
            "hl.config({" +
            "animations = { enabled = false }," +
            "decoration = { rounding = 0, blur = { enabled = false }, shadow = { enabled = false } }," +
            "general = { gaps_in = 0, gaps_out = 0, border_size = 0 }," +
            "misc = { vrr = 2 }" +
            "})";
        Quickshell.execDetached([
            "sh", "-c",
            "hyprctl eval \"$1\" >/dev/null 2>&1 || hyprctl --batch " +
            "'keyword animations:enabled 0;keyword decoration:blur:enabled 0;keyword decoration:shadow:enabled 0;" +
            "keyword general:gaps_in 0;keyword general:gaps_out 0;keyword general:border_size 0;" +
            "keyword decoration:rounding 0;keyword misc:vrr 2' >/dev/null 2>&1",
            "sh", luaCode
        ]);
    }

    function restoreHyprlandOptions() {
        Quickshell.execDetached(["hyprctl", "reload"]);
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (!root.autoEnable) return;
            const n = event.name;
            if (
                n === "activewindow" ||
                n === "activewindowv2" ||
                n === "fullscreen" ||
                n === "openwindow" ||
                n === "closewindow"
            ) {
                root.checkNow();
            }
        }
    }

    // Fallback poll in case a game launches without firing a window focus transition
    Timer {
        interval: root.active ? 8000 : 4000
        running: root.autoEnable
        repeat: true
        onTriggered: {
            if (root.autoEnable) root.checkNow();
        }
    }

    Process {
        id: snapshotProc
        command: [
            "python3", "-c",
            "import json, subprocess\n" +
            "def get_opt(name, key='int'):\n" +
            "    try:\n" +
            "        raw = subprocess.check_output(['hyprctl', '-j', 'getoption', name], text=True, stderr=subprocess.DEVNULL)\n" +
            "        obj = json.loads(raw)\n" +
            "        return obj.get(key, obj.get('custom', 0))\n" +
            "    except Exception:\n" +
            "        return 0\n" +
            "print(json.dumps({\n" +
            "    'anim': get_opt('animations:enabled'),\n" +
            "    'blur': get_opt('decoration:blur:enabled'),\n" +
            "    'shadow': get_opt('decoration:shadow:enabled'),\n" +
            "    'gapsIn': str(get_opt('general:gaps_in', 'custom')).split()[0],\n" +
            "    'gapsOut': str(get_opt('general:gaps_out', 'custom')).split()[0],\n" +
            "    'border': get_opt('general:border_size'),\n" +
            "    'rounding': get_opt('decoration:rounding'),\n" +
            "    'vrr': get_opt('misc:vrr'),\n" +
            "}))\n"
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root._savedOptions = JSON.parse(this.text || "{}");
                } catch (e) {
                    root._savedOptions = null;
                }
                if (root.active) {
                    root.applyGameHyprlandOptions();
                }
            }
        }
    }

    Process {
        id: detectProc
        command: [
            "python3", "-c",
            "import json, re, subprocess, sys\n" +
            "registered = {x.strip().lower() for x in sys.argv[1:] if x.strip()}\n" +
            "GENERIC_RE = re.compile(r'(steam_app_\\d+|gamescope|wine|proton|lutris|heroic)', re.I)\n" +
            "NON_GAMES = {'firefox', 'zen', 'chromium', 'chrome', 'brave', 'mpv', 'vlc', 'kitty', 'alacritty', 'foot', 'wezterm'}\n" +
            "found = ''\n" +
            "try:\n" +
            "    clients = json.loads(subprocess.check_output(['hyprctl', '-j', 'clients'], text=True, stderr=subprocess.DEVNULL))\n" +
            "    for c in clients:\n" +
            "        cls = (c.get('class') or '').strip()\n" +
            "        init = (c.get('initialClass') or '').strip()\n" +
            "        title = (c.get('title') or '').strip()\n" +
            "        fs = int(c.get('fullscreen') or 0) > 0\n" +
            "        if cls.lower() in registered or init.lower() in registered:\n" +
            "            found = title or cls\n" +
            "            break\n" +
            "        if GENERIC_RE.search(cls) or GENERIC_RE.search(init):\n" +
            "            found = title or cls\n" +
            "            break\n" +
            "        if fs and cls.lower() not in NON_GAMES:\n" +
            "            found = title or cls\n" +
            "            break\n" +
            "except Exception:\n" +
            "    pass\n" +
            "print(found)\n"
        ].concat(
            root.registeredGames.map(g => String(g.id || "").replace(/\.desktop$/i, ""))
        )
        stdout: StdioCollector {
            onStreamFinished: {
                if (!root.autoEnable) {
                    root.autoDetected = false;
                    root.detectedGameName = "";
                    return;
                }
                const name = (this.text || "").trim();
                root.autoDetected = name.length > 0;
                root.detectedGameName = name;
            }
        }
    }
}
