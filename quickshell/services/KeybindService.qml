// services/KeybindService.qml

pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property var binds: []
    property bool loading: true
    property string lastError: ""

    readonly property string scriptPath: Quickshell.shellDir + "/utils/keybinds_io.py"
    readonly property string hyprDir: (Quickshell.env("HOME") || "") + "/.config/hypr"
    readonly property string keybindsLuaPath: hyprDir + "/keybinds.lua"
    readonly property string hyprlandLuaPath: hyprDir + "/hyprland.lua"

    function formatCombo(mods, key) {
        const m = (mods || "").trim();
        const k = (key || "").trim();
        if (!m) return k;
        const prettyMods = m
            .replace(/SUPER|MOD4/gi, "Super")
            .replace(/CTRL|CONTROL/gi, "Ctrl")
            .replace(/ALT|MOD1/gi, "Alt")
            .replace(/SHIFT/gi, "Shift")
            .split(/[\s_+]+/)
            .filter(Boolean)
            .join(" + ");
        return prettyMods + (k ? (" + " + k) : "");
    }

    function inferCategory(dispatcher, arg) {
        const d = (dispatcher || "").trim();
        if (d.includes("workspace")) return "Workspaces";
        if (d === "exec") return "Apps & commands";
        return "System & windows";
    }

    function friendlyTitle(dispatcher, arg, desc) {
        if (desc && desc.trim().length > 0) return desc.trim();
        const d = (dispatcher || "").trim();
        const a = (arg || "").trim();
        if (d === "exec") return "Run " + a;
        if (d === "killactive") return "Close active window";
        if (d === "togglefloating") return "Toggle floating window";
        if (d === "fullscreen") return a === "maximized" ? "Toggle maximized" : "Toggle fullscreen";
        if (d === "pseudo") return "Toggle pseudo-tile";
        if (d === "togglesplit") return "Toggle split direction";
        if (d === "workspace") return "Switch to workspace " + a;
        if (d === "movetoworkspace") return "Move window to workspace " + a;
        if (d === "togglespecialworkspace") return "Toggle special workspace" + (a ? (" (" + a + ")") : "");
        if (d === "movefocus") return "Focus " + a;
        if (d === "movewindow") return "Drag/move window";
        if (d === "resizewindow") return "Resize window";
        if (d === "exit") return "Exit Hyprland";
        return a ? (d + " (" + a + ")") : d;
    }

    function reload() {
        loading = true;
        readProc.buf = "";
        readProc.running = true;
    }

    function saveAll(updatedList) {
        binds = updatedList;
        writeProc.payloadJson = JSON.stringify(updatedList);
        writeProc.running = true;
    }

    function upsertBind(index, entry) {
        const enriched = {
            mods: (entry.mods || "").trim(),
            key: (entry.key || "").trim(),
            dispatcher: (entry.dispatcher || "").trim(),
            arg: (entry.arg || "").trim(),
            options: (entry.options || "").trim(),
            description: (entry.description || "").trim(),
            combo: formatCombo(entry.mods, entry.key),
            title: friendlyTitle(entry.dispatcher, entry.arg, entry.description),
            category: inferCategory(entry.dispatcher, entry.arg)
        };

        const next = binds.slice();
        if (index >= 0 && index < next.length) {
            next[index] = enriched;
        } else {
            next.push(enriched);
        }
        saveAll(next);
    }

    function removeBind(index) {
        if (index < 0 || index >= binds.length) return;
        const next = binds.slice();
        next.splice(index, 1);
        saveAll(next);
    }

    Process {
        id: readProc
        property string buf: ""
        command: ["python3", root.scriptPath, "read", root.keybindsLuaPath, root.hyprlandLuaPath]
        stdout: SplitParser {
            onRead: (line) => {
                readProc.buf += line;
            }
        }
        onExited: {
            root.loading = false;
            try {
                const raw = JSON.parse(readProc.buf || "[]");
                root.binds = raw.map(item => ({
                    mods: item.mods || "",
                    key: item.key || "",
                    dispatcher: item.dispatcher || "",
                    arg: item.arg || "",
                    options: item.options || "",
                    description: item.description || "",
                    combo: root.formatCombo(item.mods, item.key),
                    title: root.friendlyTitle(item.dispatcher, item.arg, item.description),
                    category: root.inferCategory(item.dispatcher, item.arg)
                }));
                root.lastError = "";
            } catch (e) {
                root.lastError = "Unable to parse Hyprland Lua keybinds";
            }
            readProc.buf = "";
        }
    }

    Process {
        id: writeProc
        property string payloadJson: "[]"
        command: ["python3", root.scriptPath, "write", root.keybindsLuaPath, writeProc.payloadJson]
        onExited: (exitCode) => {
            if (exitCode === 0) {
                root.lastError = "";
                Quickshell.execDetached(["hyprctl", "reload"]);
                root.reload();
            } else {
                root.lastError = "Failed to write ~/.config/hypr/keybinds.lua";
            }
        }
    }

    Component.onCompleted: reload()
}