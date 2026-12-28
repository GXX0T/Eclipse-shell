// services/MicService.qml
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import "../config"

Singleton {
    id: root

    readonly property PwNode source: Pipewire.defaultAudioSource

    PwObjectTracker {
        objects: {
            const list = [];
            const nodes = Pipewire.nodes?.values ?? [];
            for (let i = 0; i < nodes.length; ++i) {
                if (nodes[i]) list.push(nodes[i]);
            }
            const links = Pipewire.links?.values ?? [];
            for (let i = 0; i < links.length; ++i) {
                if (links[i]) list.push(links[i]);
            }
            if (root.source && list.indexOf(root.source) === -1) {
                list.push(root.source);
            }
            return list;
        }
    }

    readonly property var inputDevices: {
        const nodes = Pipewire.nodes?.values ?? [];
        const out = [];
        for (let i = 0; i < nodes.length; ++i) {
            const n = nodes[i];
            if (n && n.isSource && !n.isStream) {
                out.push(n);
            }
        }
        return out;
    }

    readonly property var captureStreams: {
        const nodes = Pipewire.nodes?.values ?? [];
        const out = [];
        const ignored = ["pavucontrol", "cava", "easyeffects", "quickshell"];
        for (let i = 0; i < nodes.length; ++i) {
            const n = nodes[i];
            if (!n || !n.isStream || n.isSource || n.isSink) continue;

            const appName = (n.nickname || n.name || "").toLowerCase();
            if (ignored.some(ig => appName.includes(ig))) continue;

            out.push(n);
        }
        return out;
    }

    readonly property var activeCaptureStreams: {
        const links = Pipewire.links?.values ?? [];
        const activeTargets = [];
        for (let i = 0; i < links.length; ++i) {
            const link = links[i];
            if (!link || link.state !== PwLinkState.Active) continue;

            const dst = link.target;
            if (dst && captureStreams.indexOf(dst) !== -1) {
                if (activeTargets.indexOf(dst) === -1) {
                    activeTargets.push(dst);
                }
            }
        }
        return activeTargets;
    }

    property bool _streamActive: false
    property string activeAppLabel: ""
    property bool debugForceActive: false

    readonly property bool hasMic: inputDevices.length > 0 || (source !== null && source !== undefined) || _streamActive || debugForceActive

    readonly property bool muted: {
        if (source?.ready && source.audio?.muted) return true;
        if (inputDevices.length > 0) {
            let allMuted = true;
            let anyReady = false;
            for (let i = 0; i < inputDevices.length; ++i) {
                const dev = inputDevices[i];
                if (dev?.ready && dev?.audio) {
                    anyReady = true;
                    if (!dev.audio.muted) {
                        allMuted = false;
                        break;
                    }
                }
            }
            if (anyReady) return allMuted;
        }
        return false;
    }

    readonly property bool accessAllowed: hasMic && !muted
    readonly property real volume: source?.ready ? (source.audio?.volume ?? 0.0) : 0.0
    readonly property bool inUse: (!muted && _streamActive) || debugForceActive

    // Check running state only when a capture link exists.
    Timer {
        id: stateCheckTimer
        interval: 1000
        running: root.activeCaptureStreams.length > 0
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!runningStateCheck.running) {
                runningStateCheck.running = true;
            }
        }
    }

    onActiveCaptureStreamsChanged: {
        if (activeCaptureStreams.length === 0) {
            stateCheckTimer.stop();
            if (_streamActive && !releaseTimer.running) {
                releaseTimer.start();
            }
        } else {
            stateCheckTimer.restart();
        }
    }

    Process {
        id: runningStateCheck
        command: [
            "python3", "-c",
            "import subprocess, json\n" +
            "data = json.loads(subprocess.check_output(['pw-dump'], text=True, stderr=subprocess.DEVNULL))\n" +
            "rows = []\n" +
            "source_running = False\n" +
            "for obj in data:\n" +
            "    if obj.get('type') != 'PipeWire:Interface:Node': continue\n" +
            "    info = obj.get('info') or {}\n" +
            "    props = info.get('props') or {}\n" +
            "    mclass = props.get('media.class') or ''\n" +
            "    state = info.get('state')\n" +
            "    if mclass in ('Audio/Source', 'Audio/Source/Virtual') and state == 'running':\n" +
            "        source_running = True\n" +
            "    if mclass == 'Stream/Input/Audio' and state == 'running':\n" +
            "        label = props.get('application.name') or props.get('node.name') or 'App'\n" +
            "        if any(x in label.lower() for x in ('pavucontrol', 'cava', 'easyeffects', 'quickshell')): continue\n" +
            "        param_props = (info.get('params') or {}).get('Props') or []\n" +
            "        is_muted = any(p.get('mute') is True for p in param_props if isinstance(p, dict))\n" +
            "        tag = 'MUTED' if is_muted else 'LIVE'\n" +
            "        row = f'{tag}\\t{label}'\n" +
            "        if row not in rows: rows.append(row)\n" +
            "if source_running and rows:\n" +
            "    print('\\n'.join(rows))\n"
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = this.text.split("\n").map(s => s.trim()).filter(Boolean);
                const allowedLines = [];
                for (let i = 0; i < lines.length; ++i) {
                    const sep = lines[i].indexOf("\t");
                    if (sep === -1) continue;
                    const tag = lines[i].slice(0, sep);
                    const label = lines[i].slice(sep + 1).trim();
                    let allowed = true;
                    try {
                        const item = { id: label, name: label };
                        allowed = AppService.isAppPermissionAllowed(item, "microphone");
                        if (!allowed && tag === "LIVE") {
                            AppService.setAppPermissionAllowed(item, "microphone", false);
                        } else if (allowed && tag === "MUTED") {
                            AppService.setAppPermissionAllowed(item, "microphone", true);
                        }
                    } catch (e) {
                        allowed = true;
                    }
                    if (allowed && tag === "LIVE") allowedLines.push(label);
                }
                if (allowedLines.length > 0) {
                    releaseTimer.stop();
                    root._streamActive = true;
                    root.activeAppLabel = allowedLines.length > 1
                        ? `${allowedLines[0]} +${allowedLines.length - 1}`
                        : allowedLines[0];
                } else if (root._streamActive && !releaseTimer.running) {
                    releaseTimer.start();
                }
            }
        }
    }


    IpcHandler {
        target: "privacy"
        function test(): void {
            root.debugForceActive = !root.debugForceActive;
            root.activeAppLabel = root.debugForceActive ? "Debug Test" : "";
        }
    }

    Timer {
        id: releaseTimer
        interval: 1500
        repeat: false
        onTriggered: {
            root._streamActive = false;
            if (!root.debugForceActive) {
                root.activeAppLabel = "";
            }
        }
    }

    function deviceLabel(node) {
        if (!node) return "Default microphone";
        return node.description || node.nickname || node.name || "Microphone";
    }

    function setDefaultInput(node) {
        if (node) {
            Pipewire.preferredDefaultAudioSource = node;
        }
    }

    function setVolume(val) {
        if (source?.ready && source?.audio) {
            source.audio.muted = false;
            source.audio.volume = Math.max(0.0, Math.min(1.0, val));
        }
    }

    function setAccessAllowed(allow) {
        if (!hasMic) return;
        const targetMuted = !allow;
        if (source?.ready && source?.audio) {
            source.audio.muted = targetMuted;
        }
        for (let i = 0; i < inputDevices.length; ++i) {
            const dev = inputDevices[i];
            if (dev?.ready && dev?.audio) {
                dev.audio.muted = targetMuted;
            }
        }
    }

    function toggle() {
        if (!hasMic) return;
        setAccessAllowed(!accessAllowed);
    }
}
