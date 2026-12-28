pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

// Yes, I did ask ai to generate this

Singleton {
    id: root

    property string fullName: "English (US)"
    property string shortName: "EN"
    property bool hasMultipleLayouts: false
    property var layoutCodes: ["en"]

    function normalizeLayoutCode(raw) {
        const c = String(raw || "").trim().toLowerCase();
        if (c === "us" || c === "gb" || c === "") return "en";
        return c;
    }

    function updateFromName(rawName) {
        if (!rawName) return
        root.fullName = rawName.trim()

        // Extract base language name before any "(Variant)"
        const base = root.fullName.split("(")[0].trim().toLowerCase()
        const overrides = {
            "german": "DE", "spanish": "ES", "ukrainian": "UA",
            "japanese": "JP", "chinese": "CN", "korean": "KR",
            "portuguese": "PT", "polish": "PL", "belarusian": "BY"
        }
        root.shortName = overrides[base] || base.slice(0, 2).toUpperCase()
    }

    // 1. Check active layout and layout count on startup
    Process {
        command: ["hyprctl", "-j", "devices"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(this.text)
                    const kb = data.keyboards.find(k => k.main) || data.keyboards[0]
                    if (kb) {
                        root.updateFromName(kb.active_keymap)
                        root.hasMultipleLayouts = (kb.layout || "").includes(",")
                        const rawList = String(kb.layout || "us").split(",")
                        const parsed = []
                        for (let i = 0; i < rawList.length; ++i) {
                            const code = root.normalizeLayoutCode(rawList[i])
                            if (parsed.indexOf(code) === -1) parsed.push(code)
                        }
                        root.layoutCodes = parsed.length > 0 ? parsed : ["en"]
                    }
                } catch (e) {}
            }
        }
    }

    // 2. Listen to live layout switches
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "activelayout") {
                const parts = event.data.split(",")
                if (parts.length >= 2) root.updateFromName(parts[1])
            }
        }
    }

        function switchNext() {
        Quickshell.execDetached(["hyprctl", "switchxkblayout", "all", "next"])
    }

}
