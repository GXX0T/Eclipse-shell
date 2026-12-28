// services/TrayFocusService.qml
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.SystemTray

Singleton {
    id: root

    function _extractTokens(trayItem) {
        if (!trayItem) return [];
        const rawSources = [
            trayItem.id || "",
            trayItem.title || "",
            trayItem.tooltipTitle || "",
            (trayItem.icon || "").toString()
        ];
        const tokens = [];
        const ignore = {
            "org": true, "com": true, "net": true, "io": true, "app": true,
            "desktop": true, "client": true, "tray": true, "indicator": true,
            "status": true, "icon": true, "svg": true, "png": true, "image": true
        };

        for (let i = 0; i < rawSources.length; ++i) {
            const s = rawSources[i].toString().toLowerCase();
            if (!s) continue;
            const base = s.split("/").pop().split("?")[0];
            const parts = base.split(/[^a-z0-9]+/);
            for (let j = 0; j < parts.length; ++j) {
                const p = parts[j];
                if (p.length >= 3 && !ignore[p] && tokens.indexOf(p) === -1) {
                    tokens.push(p);
                }
            }
        }
        return tokens;
    }

    function findMatchingToplevel(trayItem) {
        const tokens = _extractTokens(trayItem);
        if (tokens.length === 0) return null;

        const list = Hyprland.toplevels ? Hyprland.toplevels.values : [];
        let bestToplevel = null;
        let bestScore = 0;

        for (let i = 0; i < list.length; ++i) {
            const tl = list[i];
            if (!tl) continue;
            const ipc = tl.lastIpcObject || {};
            const cls = (ipc["class"] || "").toString().toLowerCase();
            const initCls = (ipc["initialClass"] || "").toString().toLowerCase();
            const title = (tl.title || ipc["title"] || "").toString().toLowerCase();

            let score = 0;
            for (let t = 0; t < tokens.length; ++t) {
                const tok = tokens[t];
                if (cls === tok || initCls === tok) {
                    score = Math.max(score, 100);
                } else if (cls.indexOf(tok) !== -1 || initCls.indexOf(tok) !== -1) {
                    score = Math.max(score, 75);
                } else if (title.indexOf(tok) !== -1) {
                    score = Math.max(score, 45);
                }
            }

            if (score > bestScore) {
                bestScore = score;
                bestToplevel = tl;
            }
        }
        return bestToplevel;
    }

    function _focusToplevel(match) {
        if (!match) return false;
        const ipc = match.lastIpcObject || {};
        const addr = (ipc["address"] || "").toString();
        const wsObj = ipc["workspace"] || {};
        const wsName = (wsObj["name"] || "").toString();

        if (wsName.indexOf("special:") === 0) {
            const currentSpecial = Hyprland.focusedMonitor?.lastIpcObject?.specialWorkspace?.name ?? "";
            if (currentSpecial !== wsName) {
                const specialShort = wsName.slice("special:".length).replace(/"/g, "");
                Hyprland.dispatch('hl.dsp.focus({ special = "' + specialShort + '" })');
            }
        }

        if (addr !== "") {
            const cleanAddr = addr.replace(/"/g, "");
            Hyprland.dispatch('hl.dsp.focus({ window = "address:' + cleanAddr + '" })');
            return true;
        }
        return false;
    }

    function focusByAppName(appName) {
        const raw = (appName || "").toString().toLowerCase().trim();
        if (!raw || raw === "app" || raw === "notify-send") return false;

        const parts = raw.split(/[^a-z0-9]+/).filter(p => p.length >= 3);
        if (parts.length === 0) return false;

        const list = Hyprland.toplevels ? Hyprland.toplevels.values : [];
        let best = null;
        let bestScore = 0;

        for (let i = 0; i < list.length; ++i) {
            const tl = list[i];
            if (!tl) continue;
            const ipc = tl.lastIpcObject || {};
            const cls = (ipc["class"] || "").toString().toLowerCase();
            const initCls = (ipc["initialClass"] || "").toString().toLowerCase();
            const title = (tl.title || ipc["title"] || "").toString().toLowerCase();

            let score = 0;
            for (let j = 0; j < parts.length; ++j) {
                const tok = parts[j];
                if (cls === tok || initCls === tok) score = Math.max(score, 100);
                else if (cls.indexOf(tok) !== -1 || initCls.indexOf(tok) !== -1) score = Math.max(score, 75);
                else if (title.indexOf(tok) !== -1) score = Math.max(score, 45);
            }
            if (score > bestScore) {
                bestScore = score;
                best = tl;
            }
        }

        return _focusToplevel(best);
    }

    function activateOrFocus(trayItem) {
        if (!trayItem) return;

        const match = findMatchingToplevel(trayItem);
        if (_focusToplevel(match)) {
            return;
        }

        trayItem.activate();
    }
}
