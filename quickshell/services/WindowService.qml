// services/WindowService.qml
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

Singleton {
    id: root

    property var clients: []
    property string pendingFocusAddress: ""
    property var activeWorkspaceByMonitor: ({})
    property var fullscreenMonitorIds: ({})

    function isScreenFullscreen(screen) {
        if (!screen || !screen.name) return false;
        return Boolean(fullscreenMonitorIds[screen.name]);
    }

    // 1-frame timer so Wayland commits WlrKeyboardFocus.None before Hyprland processes focuswindow
    Timer {
        id: focusDispatchTimer
        interval: 25
        repeat: false
        onTriggered: {
            if (root.pendingFocusAddress !== "") {
                const target = "address:" + root.pendingFocusAddress;
                root.pendingFocusAddress = "";
                Hyprland.dispatch('hl.dsp.focus({ window = "' + target + '" })');
                Hyprland.dispatch('hl.dsp.exec_cmd("hyprctl dispatch alterzorder top,' + target + '")');
            }
        }
    }



    function refresh() {
        monitorsScanProc.running = false;
        monitorsScanProc.running = true;
        clientsScanProc.running = false;
        clientsScanProc.running = true;
    }

    function recomputeFullscreenMonitors() {
        const wsMap = root.activeWorkspaceByMonitor || {};
        const monNames = Object.keys(wsMap);
        const fsByWs = {};
        const list = root.clients || [];

        for (let i = 0; i < list.length; ++i) {
            const c = list[i];
            if (!c || !c.mapped) continue;
            if ((Number(c.fullscreen) || 0) > 0 && c.workspace && c.workspace.id !== undefined) {
                fsByWs[String(c.workspace.id)] = true;
            }
        }

        const nextFs = {};
        for (let j = 0; j < monNames.length; ++j) {
            const mName = monNames[j];
            const wsId = String(wsMap[mName]);
            if (fsByWs[wsId]) {
                nextFs[mName] = true;
            }
        }
        root.fullscreenMonitorIds = nextFs;
    }

    Process {
        id: monitorsScanProc
        command: ["hyprctl", "monitors", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const mons = JSON.parse(this.text || "[]");
                    const map = {};
                    for (let i = 0; i < mons.length; ++i) {
                        if (mons[i] && mons[i].name && mons[i].activeWorkspace) {
                            map[mons[i].name] = mons[i].activeWorkspace.id;
                        }
                    }
                    root.activeWorkspaceByMonitor = map;
                    root.recomputeFullscreenMonitors();
                } catch (e) {}
            }
        }
    }

    Process {
        id: clientsScanProc
        command: ["hyprctl", "clients", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const parsed = JSON.parse(this.text || "[]");
                    parsed.sort((a, b) => (a.focusHistoryID ?? 999) - (b.focusHistoryID ?? 999));
                    root.clients = parsed;
                    root.recomputeFullscreenMonitors();
                } catch (e) {
                    root.clients = [];
                    root.recomputeFullscreenMonitors();
                }
            }
        }
    }

    function findClientForApp(appItem) {
        if (!appItem || !clients || clients.length === 0) return null;

        const idLower = (appItem.id || "").toLowerCase().replace(/\.desktop$/, "");
        const idShort = idLower.split(".").pop();
        const nameLower = (appItem.name || "").toLowerCase();
        const execParts = (appItem.execString || "").trim().split(/\s+/);
        let execBin = "";

        for (let p = 0; p < execParts.length; ++p) {
            const tok = execParts[p];
            if (!tok || tok.includes("=") || tok === "env" || tok === "flatpak" || tok === "run" || tok.startsWith("-")) continue;
            execBin = tok.split("/").pop().toLowerCase();
            break;
        }

        for (let i = 0; i < clients.length; ++i) {
            const c = clients[i];
            if (!c || !c.address || !c.mapped) continue;

            const cls = (c.class || "").toLowerCase();
            const initCls = (c.initialClass || "").toLowerCase();
            const title = (c.title || "").toLowerCase();

            if ((execBin !== "" && (cls === execBin || initCls === execBin || cls.includes(execBin) || initCls.includes(execBin)))
                || (idShort.length >= 3 && (cls.includes(idShort) || initCls.includes(idShort)))
                || (idLower !== "" && (cls.includes(idLower) || idLower.includes(cls)))
                || (nameLower.length >= 3 && (cls.includes(nameLower) || initCls.includes(nameLower) || title.includes(nameLower)))) {
                return c;
            }
        }
        return null;
    }

    function findBrowserClient() {
        if (!clients || clients.length === 0) return null;
        const browserRegex = /(zen|firefox|chrom|brave|vivaldi|opera|librewolf|floorp|waterfox|edge)/i;

        for (let i = 0; i < clients.length; ++i) {
            const c = clients[i];
            if (!c || !c.address || !c.mapped) continue;
            if (browserRegex.test(c.class || "") || browserRegex.test(c.initialClass || "")) {
                return c;
            }
        }
        return null;
    }

    // Native Caelestia-style Hyprland.dispatch focus handoff
    function focusClient(client, delayMs) {
        if (!client || !client.address) return false;
        pendingFocusAddress = client.address;
        focusDispatchTimer.interval = delayMs !== undefined ? delayMs : 25;
        focusDispatchTimer.restart();
        return true;
    }

    function jumpToApp(appItem, delayMs) {
        const existing = findClientForApp(appItem);
        if (!existing) return false;
        return focusClient(existing, delayMs);
    }

    Connections {
        target: Hyprland
        function onActiveToplevelChanged() {
            root.refresh();
        }
        function onFocusedWorkspaceChanged() {
            root.refresh();
        }
        function onRawEvent(event) {
            const n = event.name;
            if (n === "fullscreen" ||
                n === "workspace" ||
                n === "workspacev2" ||
                n === "activespecial" ||
                n === "focusedmon" ||
                n === "openwindow" ||
                n === "closewindow" ||
                n === "movewindow") {
                root.refresh();
            }
        }
    }

    Component.onCompleted: refresh()
}
