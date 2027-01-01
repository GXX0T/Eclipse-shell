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
    property var specialMonitorIds: ({})

    function isScreenFullscreen(screen) {
        if (!screen || !screen.name) return false;
        return Boolean(fullscreenMonitorIds[screen.name]);
    }

    function isScreenSpecialOpen(screen) {
        if (!screen || !screen.name) return false;
        return Boolean(specialMonitorIds[screen.name]);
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
        atomicStateProc.running = false;
        atomicStateProc.running = true;
    }

    Process {
        id: atomicStateProc
        command: [
            "python3", "-c",
            "import json, subprocess\n" +
            "mons = json.loads(subprocess.check_output(['hyprctl', 'monitors', '-j'], text=True))\n" +
            "clients = json.loads(subprocess.check_output(['hyprctl', 'clients', '-j'], text=True))\n" +
            "print(json.dumps({'monitors': mons, 'clients': clients}))\n"
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const payload = JSON.parse(this.text || "{}");
                    const mons = payload.monitors || [];
                    const parsedClients = payload.clients || [];
                    parsedClients.sort((a, b) => (a.focusHistoryID ?? 999) - (b.focusHistoryID ?? 999));

                    const fsByWs = {};
                    for (let i = 0; i < parsedClients.length; ++i) {
                        const c = parsedClients[i];
                        if (!c || !c.mapped) continue;
                        if ((Number(c.fullscreen) || 0) > 0 && c.workspace && c.workspace.id !== undefined) {
                            fsByWs[String(c.workspace.id)] = true;
                        }
                    }

                    const wsMap = {};
                    const nextFs = {};
                    const nextSpec = {};
                    for (let j = 0; j < mons.length; ++j) {
                        const m = mons[j];
                        if (!m || !m.name) continue;
                        const specId = (m.specialWorkspace && m.specialWorkspace.id !== undefined)
                            ? Number(m.specialWorkspace.id)
                            : 0;
                        const baseWsId = (m.activeWorkspace && m.activeWorkspace.id !== undefined)
                            ? Number(m.activeWorkspace.id)
                            : 0;

                        wsMap[m.name] = (specId !== 0) ? specId : baseWsId;
                        if (specId !== 0) {
                            nextSpec[m.name] = true;
                        }
                        if (fsByWs[String(baseWsId)] || (specId !== 0 && fsByWs[String(specId)])) {
                            nextFs[m.name] = true;
                        }
                    }

                    root.clients = parsedClients;
                    root.activeWorkspaceByMonitor = wsMap;
                    root.specialMonitorIds = nextSpec;
                    root.fullscreenMonitorIds = nextFs;
                } catch (e) {}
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
