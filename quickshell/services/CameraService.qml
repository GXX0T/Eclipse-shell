// services/CameraService.qml
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property bool hasCamera: false
    property bool accessAllowed: true
    property bool busy: false
    property string deviceSummary: ""
    property bool inUse: false
    property string activeAppLabel: ""
    property bool debugForceActive: false

    // Remember if a camera was seen before unloading uvcvideo so toggle() can re-enable it
    property bool _knownCameraHardware: false

    function refresh() {
        if (probeProc.running) return;
        probeProc.buf = "";
        probeProc.running = true;
    }

    function setAccessAllowed(allow) {
        if (!hasCamera || busy || accessAllowed === allow) return;
        busy = true;
        toggleProc.targetAllow = allow;
        toggleProc.command = [
            "sh", "-c",
            allow
                ? "pkexec modprobe uvcvideo 2>/dev/null || modprobe uvcvideo 2>/dev/null"
                : "pkexec modprobe -r uvcvideo 2>/dev/null || modprobe -r uvcvideo 2>/dev/null"
        ];
        toggleProc.running = true;
    }

    function toggle() {
        if (!hasCamera) return;
        setAccessAllowed(!accessAllowed);
    }

    IpcHandler {
        target: "camera"
        function test(): void {
            root.debugForceActive = !root.debugForceActive;
            root.inUse = root.debugForceActive;
            root.activeAppLabel = root.debugForceActive ? "Camera Test" : "";
        }
    }

    Process {
        id: probeProc
        property string buf: ""
        command: [
            "sh", "-c",
            "if ls /dev/video* >/dev/null 2>&1; then " +
            "  if command -v v4l2-ctl >/dev/null 2>&1; then " +
            "    v4l2-ctl --list-devices 2>/dev/null | head -n 1; " +
            "  else echo 'Camera'; fi; " +
            "elif ! lsmod | grep -q '^uvcvideo'; then " +
            "  echo 'UNLOADED'; " +
            "fi"
        ]
        stdout: SplitParser {
            onRead: (line) => { if (!probeProc.buf) probeProc.buf = line.trim(); }
        }
        onExited: {
            const out = probeProc.buf.replace(/:$/, "").trim();
            if (out === "UNLOADED") {
                if (root._knownCameraHardware) {
                    root.hasCamera = true;
                    root.accessAllowed = false;
                    root.deviceSummary = "Camera (Blocked)";
                } else {
                    root.hasCamera = false;
                    root.deviceSummary = "No camera";
                }
            } else if (out.length > 0) {
                root._knownCameraHardware = true;
                root.hasCamera = true;
                root.accessAllowed = true;
                root.deviceSummary = out;
            } else {
                root.hasCamera = false;
                root.deviceSummary = "No camera";
            }
        }
    }

    Timer {
        id: releaseTimer
        interval: 1500
        repeat: false
        onTriggered: {
            if (!root.debugForceActive) {
                root.inUse = false;
                root.activeAppLabel = "";
            }
        }
    }

    Timer {
        interval: 1500
        running: root.hasCamera && root.accessAllowed && !root.debugForceActive
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!usageProc.running) {
                usageProc.running = true;
            }
        }
    }

    // Check PipeWire streams and direct /dev/video* access.
    Process {
        id: usageProc
        command: [
            "python3", "-c",
            "import subprocess, json, glob\n" +
            "def uses_fake_cam(pid):\n" +
            "    try:\n" +
            "        cmd = open(f'/proc/{pid}/cmdline', 'rb').read()\n" +
            "        return b'--use-fake-device-for-media-stream' in cmd\n" +
            "    except Exception:\n" +
            "        return False\n" +
            "apps = []\n" +
            "try:\n" +
            "    data = json.loads(subprocess.check_output(['pw-dump'], text=True, stderr=subprocess.DEVNULL))\n" +
            "    cam_running = False\n" +
            "    for obj in data:\n" +
            "        if obj.get('type') != 'PipeWire:Interface:Node': continue\n" +
            "        info = obj.get('info') or {}\n" +
            "        props = info.get('props') or {}\n" +
            "        mclass = props.get('media.class') or ''\n" +
            "        state = info.get('state')\n" +
            "        if mclass == 'Video/Source' and state == 'running':\n" +
            "            cam_running = True\n" +
            "        if mclass == 'Stream/Input/Video' and state == 'running':\n" +
            "            param_props = (info.get('params') or {}).get('Props') or []\n" +
            "            if any(p.get('mute') is True for p in param_props if isinstance(p, dict)):\n" +
            "                continue\n" +
            "            pid = str(props.get('application.process.id') or '')\n" +
            "            if pid.isdigit() and uses_fake_cam(pid):\n" +
            "                continue\n" +
            "            label = props.get('application.name') or props.get('node.name') or 'App'\n" +
            "            if label not in apps: apps.append(label)\n" +
            "    if not cam_running:\n" +
            "        apps = []\n" +
            "except Exception:\n" +
            "    pass\n" +
            "if not apps:\n" +
            "    devs = glob.glob('/dev/video*')\n" +
            "    if devs:\n" +
            "        res = subprocess.run(['fuser'] + devs, capture_output=True, text=True)\n" +
            "        pids = set(res.stdout.split())\n" +
            "        for pid in pids:\n" +
            "            if not pid.isdigit() or uses_fake_cam(pid): continue\n" +
            "            try:\n" +
            "                comm = open(f'/proc/{pid}/comm').read().strip()\n" +
            "                if comm.lower() in ('pipewire', 'wireplumber', 'xdg-desktop-por'): continue\n" +
            "                if comm not in apps: apps.append(comm)\n" +
            "            except Exception:\n" +
            "                pass\n" +
            "print('\\n'.join(apps))\n"
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                if (root.debugForceActive) return;
                const lines = this.text.split("\n").map(s => s.trim()).filter(Boolean);
                const allowedLines = [];
                for (let i = 0; i < lines.length; ++i) {
                    const label = lines[i];
                    if (!AppService.isAppPermissionAllowed({ id: label, name: label }, "camera")) {
                        Quickshell.execDetached(["pkill", "-TERM", "-ix", label]);
                    } else {
                        allowedLines.push(label);
                    }
                }
                if (allowedLines.length > 0) {
                    releaseTimer.stop();
                    root.inUse = true;
                    root.activeAppLabel = allowedLines.length > 1
                        ? `${allowedLines[0]} +${allowedLines.length - 1}`
                        : allowedLines[0];
                } else if (root.inUse && !releaseTimer.running) {
                    releaseTimer.start();
                }
            }
        }
    }

    Process {
        id: toggleProc
        property bool targetAllow: true
        onExited: (code) => {
            root.busy = false;
            if (code === 0) {
                root.accessAllowed = targetAllow;
                if (!targetAllow) {
                    root.inUse = false;
                    root.activeAppLabel = "";
                }
            }
            root.refresh();
        }
    }

    Component.onCompleted: refresh()
}
