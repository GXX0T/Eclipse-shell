// services/LauncherService.qml
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import "."
import ".."
import "../config"
import "../utils"

Singleton {
    id: root

    // Overlay visibility & mode ("dock" | "drawer")
    property bool isOpen: false
    property string mode: "dock"
    property string query: ""

    // App state
    property var allApps: []
    property var suggestedApps: []
    property var filteredApps: []
    property string activeCommand: ""
    property string commandQuery: ""
    property var filteredSettings: []
    property var filteredFiles: []

    // Selection & inline Pixel ghost completion ("x - open" / "x - jump")
    property int selectedIndex: 0
    property string ghostSuffix: ""
    property bool primaryIsWeb: false

    // --- Hyprland Auto-Close on Focus / Workspace Change ---
    property bool ignoreFocusLoss: false

    Timer {
        id: focusGraceTimer
        interval: 250
        repeat: false
        onTriggered: root.ignoreFocusLoss = false
    }

    Connections {
        target: Hyprland
        function onFocusedWorkspaceChanged() {
            if (root.isOpen) root.close();
        }
        function onActiveToplevelChanged() {
            if (root.isOpen && !root.ignoreFocusLoss && Hyprland.activeToplevel !== null) {
                root.close();
            }
        }
    }

    // --- Meta Key State Machine (Single Press) ---
    // Closed -> Meta = Open Dock
    // Drawer -> Meta = Collapse to Dock
    // Dock   -> Meta = Close
    property double lastMetaPressMs: 0

    function metaPressed() {
        const now = Date.now();
        if (now - lastMetaPressMs < 110) return;
        lastMetaPressMs = now;

        if (!isOpen) {
            openDock();
        } else if (mode === "drawer") {
            collapseToDock();
        } else {
            close();
        }
    }

    function openDock() {
        query = "";
        selectedIndex = 0;
        ignoreFocusLoss = true;
        focusGraceTimer.restart();
        mode = "dock";
        isOpen = true;
        refreshApps();
        WindowService.refresh();
        recompute();
    }

    function openDrawer() {
        query = "";
        selectedIndex = 0;
        ignoreFocusLoss = true;
        focusGraceTimer.restart();
        mode = "drawer";
        isOpen = true;
        refreshApps();
        WindowService.refresh();
        recompute();
    }

    function expandToDrawer() {
        mode = "drawer";
    }

    function collapseToDock() {
        mode = "dock";
    }

    function close() {
        isOpen = false;
        selectedIndex = 0;
    }

    function toggle() {
        metaPressed();
    }

    onQueryChanged: {
        selectedIndex = 0;
        recompute();
    }

    onSelectedIndexChanged: updateGhostAndPrimary()

    Connections {
        target: WindowService
        function onClientsChanged() {
            if (root.isOpen) root.updateGhostAndPrimary();
        }
    }

    // --- Desktop Applications ---
    function refreshApps() {
        const rawList = DesktopEntries.applications.values || [];
        const parsed = [];
        const seen = ({});

        for (let i = 0; i < rawList.length; ++i) {
            const entry = rawList[i];
            if (!entry || entry.noDisplay) continue;

            const name = (entry.name || "").trim();
            if (name === "" || seen[name.toLowerCase()]) continue;
            seen[name.toLowerCase()] = true;

            parsed.push({
                id: entry.id || name,
                name: name,
                genericName: entry.genericName || "",
                icon: entry.icon || "",
                execString: entry.execString || "",
                keywords: (entry.keywords || []).join(" "),
                entry: entry
            });
        }

        parsed.sort((a, b) => a.name.localeCompare(b.name));
        allApps = parsed;
        rebuildSuggestedApps();
    }

    function rebuildSuggestedApps() {
        const usageMap = WellbeingService.appSecondsMap || ({});
        const scored = allApps.map(app => {
            let score = 0;
            const lower = app.name.toLowerCase();
            const keys = Object.keys(usageMap);
            for (let i = 0; i < keys.length; ++i) {
                const k = keys[i].toLowerCase();
                if (lower.includes(k) || k.includes(lower)) {
                    score += (usageMap[keys[i]] || 0);
                }
            }
            return { app: app, score: score };
        });

        scored.sort((a, b) => (b.score !== a.score) ? (b.score - a.score) : a.app.name.localeCompare(b.app.name));
        suggestedApps = scored.slice(0, 6).map(item => item.app);
    }

    // --- Search & Pixel Inline Ghost Suffix ---
    function scoreAppMatch(app, qLower) {
        const nameLower = app.name.toLowerCase();
        if (nameLower === qLower) return 1000;
        if (nameLower.startsWith(qLower)) return 800 - (nameLower.length - qLower.length);
        const words = nameLower.split(/[\s\-_]+/);
        for (let i = 0; i < words.length; ++i) {
            if (words[i].startsWith(qLower)) return 600;
        }
        if (nameLower.includes(qLower)) return 400;
        const meta = (app.genericName + " " + app.keywords).toLowerCase();
        if (meta.includes(qLower)) return 200;
        return 0;
    }

    function isSteamApp(app) {
        const exec = (app.execString || "").toLowerCase();
        const name = (app.name || "").toLowerCase();
        const kw = (app.keywords || "").toLowerCase();
        return exec.includes("steam") || exec.includes("steam://") || exec.includes("steamapp") || name.includes("steam") || kw.includes("steam");
    }

    function isGameApp(app) {
        const exec = (app.execString || "").toLowerCase();
        const name = (app.name || "").toLowerCase();
        const kw = (app.keywords || "").toLowerCase();
        const gen = (app.genericName || "").toLowerCase();
        return isSteamApp(app) || exec.includes("lutris") || exec.includes("heroic") || exec.includes("retroarch") || exec.includes("xonotic") || kw.includes("game") || gen.includes("game") || name.includes("game") || kw.includes("gaming") || gen.includes("gaming");
    }

    function filterSteamGames(arg) {
        const q = arg.toLowerCase();
        const scored = [];
        for (let i = 0; i < allApps.length; ++i) {
            const app = allApps[i];
            if (!isSteamApp(app)) continue;
            if (q === "") {
                scored.push({ item: app, score: 100 });
            } else {
                const sc = scoreAppMatch(app, q);
                if (sc > 0 || app.name.toLowerCase().includes(q)) {
                    scored.push({ item: app, score: sc > 0 ? sc : 50 });
                }
            }
        }
        scored.sort((a, b) => (b.score !== a.score) ? (b.score - a.score) : a.item.name.localeCompare(b.item.name));
        filteredApps = scored.map(x => x.item);
    }

    function filterAllGames(arg) {
        const q = arg.toLowerCase();
        const scored = [];
        for (let i = 0; i < allApps.length; ++i) {
            const app = allApps[i];
            if (!isGameApp(app)) continue;
            if (q === "") {
                scored.push({ item: app, score: 100 });
            } else {
                const sc = scoreAppMatch(app, q);
                if (sc > 0 || app.name.toLowerCase().includes(q)) {
                    scored.push({ item: app, score: sc > 0 ? sc : 50 });
                }
            }
        }
        scored.sort((a, b) => (b.score !== a.score) ? (b.score - a.score) : a.item.name.localeCompare(b.item.name));
        filteredApps = scored.map(x => x.item);
    }

    function filterSettings(arg) {
        const q = arg.toLowerCase();
        const catalog = SettingsSearch.catalog || [];
        if (q === "") {
            filteredSettings = catalog.slice(0, 30);
            return;
        }
        const matches = [];
        for (let i = 0; i < catalog.length; ++i) {
            const item = catalog[i];
            const text = (item.title + " " + item.subtitle + " " + item.group + " " + (item.keywords || "")).toLowerCase();
            if (text.includes(q)) {
                matches.push(item);
            }
        }
        filteredSettings = matches;
    }

    function openSetting(item) {
        if (!item) return;
        close();
        Properties.openSettingsRoute(item.pageId, item.subPage, item.payload || null);
    }

    Process {
        id: fileSearchProc
        command: ["bash", "-c", "echo ''"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = (this.text || "").split("\n").map(l => l.trim()).filter(l => l.length > 0);
                root.filteredFiles = lines.map(p => ({ path: p, name: p.split("/").pop() }));
            }
        }
    }

    function searchFiles(q) {
        if (!q) {
            filteredFiles = [];
            return;
        }
        const safeQ = q.replace(/['"\\]/g, "");
        fileSearchProc.command = ["bash", "-c", "find ~ -maxdepth 3 -iname '*" + safeQ + "*' 2>/dev/null | head -n 25"];
        fileSearchProc.running = false;
        fileSearchProc.running = true;
    }

    function openFile(filePath) {
        if (!filePath) return;
        close();
        Quickshell.execDetached(["xdg-open", filePath]);
    }

    function filterRegular(clean) {
        const qLower = (clean || "").toLowerCase();
        if (qLower === "") {
            filteredApps = allApps;
            return;
        }
        const scored = [];
        for (let i = 0; i < allApps.length; ++i) {
            const sc = scoreAppMatch(allApps[i], qLower);
            if (sc > 0) scored.push({ item: allApps[i], score: sc });
        }
        scored.sort((a, b) => (b.score !== a.score) ? (b.score - a.score) : a.item.name.localeCompare(b.item.name));
        filteredApps = scored.map(x => x.item);
    }

    function recompute() {
        const clean = query.trim();
        if (clean === "") {
            filteredApps = [];
            filteredSettings = [];
            activeCommand = "";
            commandQuery = "";
            ghostSuffix = "";
            primaryIsWeb = false;
            return;
        }

        if (clean.startsWith("/")) {
            const spaceIdx = clean.indexOf(" ");
            const cmd = (spaceIdx === -1 ? clean.slice(1) : clean.slice(1, spaceIdx)).toLowerCase();
            const arg = (spaceIdx === -1 ? "" : clean.slice(spaceIdx + 1)).trim();

            commandQuery = arg;

            if (cmd === "") {
                activeCommand = "";
                filteredApps = [];
                filteredSettings = [];
            } else if (cmd === "st" || cmd === "steam") {
                activeCommand = "steam";
                filteredSettings = [];
                filterSteamGames(arg);
            } else if (cmd === "play") {
                activeCommand = "play";
                filteredSettings = [];
                filterAllGames(arg);
            } else if (cmd === "web" || cmd === "g" || cmd === "google" || cmd === "search") {
                activeCommand = "web";
                filteredApps = [];
                filteredSettings = [];
            } else if (cmd === "set" || cmd === "settings" || cmd === "shell" || cmd === "eclipse") {
                activeCommand = "settings";
                filteredApps = [];
                filterSettings(arg);
            } else if (cmd === "files" || cmd === "file" || cmd === "cd") {
                activeCommand = "files";
                filteredApps = [];
                filteredSettings = [];
                searchFiles(arg);
            } else if (cmd === "lock") {
                activeCommand = "lock";
                filteredApps = [];
                filteredSettings = [];
                filteredFiles = [];
            } else if (cmd === "force") {
                activeCommand = "force";
                filteredSettings = [];
                filteredFiles = [];
                filterRegular(arg);
            } else {
                activeCommand = "";
                commandQuery = "";
                filteredSettings = [];
                filterRegular(clean);
            }
            ghostSuffix = "";
            primaryIsWeb = (activeCommand === "web" && commandQuery !== "");
            return;
        }

        activeCommand = "";
        commandQuery = "";
        filterRegular(clean);
        filterSettings(clean);
        updateGhostAndPrimary();
    }

    function updateGhostAndPrimary() {
        const clean = query.trim();
        if (clean === "") {
            ghostSuffix = "";
            primaryIsWeb = false;
            return;
        }

        if (filteredApps.length === 0) {
            ghostSuffix = "";
            primaryIsWeb = true;
            return;
        }

        const idx = Math.min(selectedIndex, filteredApps.length - 1);
        const target = filteredApps[idx];
        const qLower = clean.toLowerCase();
        const isRunning = WindowService.findClientForApp(target) !== null;
        const actionVerb = isRunning ? " - jump" : " - open";

        const completion = (idx === 0 && target.name.toLowerCase().startsWith(qLower))
            ? target.name.slice(clean.length)
            : "";

        ghostSuffix = completion !== "" ? (completion + "  " + actionVerb) : ("  " + actionVerb);
        primaryIsWeb = false;
    }

    function moveSelection(delta) {
        if (filteredApps.length === 0) return;
        const maxIdx = Math.min(filteredApps.length, 5);
        selectedIndex = Math.max(0, Math.min(maxIdx, selectedIndex + delta));
        primaryIsWeb = (selectedIndex === maxIdx);
        if (primaryIsWeb) ghostSuffix = "";
    }

    function tabComplete() {
        if (filteredApps.length === 0) return;
        const idx = Math.min(selectedIndex, filteredApps.length - 1);
        const target = filteredApps[idx];
        if (target && target.name) {
            query = target.name;
        }
    }

    // --- Execution ---
    function executePrimary(forceNew) {
        const clean = query.trim();
        if (clean === "") return;

        if (activeCommand === "web" && commandQuery !== "") {
            close();
            BrowserService.search(commandQuery);
            return;
        }

        if (activeCommand === "lock") {
            close();
            LockService.lock();
            return;
        }

        if (activeCommand === "force") {
            if (filteredApps.length > 0 && selectedIndex < filteredApps.length) {
                launchApp(filteredApps[selectedIndex], true);
            }
            return;
        }

        if (activeCommand === "files" && filteredFiles.length > 0) {
            openFile(filteredFiles[0].path);
            return;
        }

        if (activeCommand === "settings" && filteredSettings.length > 0) {
            openSetting(filteredSettings[0]);
            return;
        }

        if (!primaryIsWeb && filteredApps.length > 0 && selectedIndex < filteredApps.length) {
            launchApp(filteredApps[selectedIndex], forceNew === true);
        } else if (activeCommand === "web" && commandQuery !== "") {
            close();
            BrowserService.search(commandQuery);
        } else {
            searchWeb(clean.startsWith("/") ? commandQuery : clean);
        }
    }

    function launchApp(appItem, forceNew) {
        if (!appItem) return;

        if (!forceNew) {
            const existing = WindowService.findClientForApp(appItem);
            if (existing) {
                close();
                WindowService.focusClient(existing, 25);
                return;
            }
        }


        close();
        AppService.launchApp(appItem);
    }

    function searchWeb(searchQuery) {
        const q = (searchQuery || "").trim();
        if (!q) return;
        close();
        BrowserService.search(q);
    }

    Component.onCompleted: {
        refreshApps();
        WindowService.refresh();
    }

    IpcHandler {
        target: "launcher"
        function metaPressed(): void { root.metaPressed(); }
        function openDock(): void { root.openDock(); }
        function openDrawer(): void { root.openDrawer(); }
        function close(): void { root.close(); }
        function toggle(): void { root.toggle(); }
    }
}
