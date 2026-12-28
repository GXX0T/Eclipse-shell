// services/StorageService.qml
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property bool loading: false
    property real totalBytes: 0
    property real usedBytes: 0
    property string osName: "Arch Linux"

    property real appsBytes: 0
    property real imagesBytes: 0
    property real videosBytes: 0
    property real gamesBytes: 0
    property real trashBytes: 0
    property real otherBytes: 0
    property real audioBytes: 0
    property real documentsBytes: 0
    property real systemBytes: 0
    property real tempBytes: 0

    readonly property real usedRatio: totalBytes > 0 ? Math.max(0.0, Math.min(1.0, usedBytes / totalBytes)) : 0.0

    function formatSize(bytes) {
        const b = Math.max(0, Number(bytes) || 0);
        const gb = 1000 * 1000 * 1000;
        const mb = 1000 * 1000;
        const kb = 1000;
        if (b >= gb) {
            const val = b / gb;
            return (val >= 10 ? Math.round(val) : val.toFixed(1).replace(/\.0$/, "")) + " GB";
        }
        if (b >= mb) {
            const val = b / mb;
            return (val >= 10 ? Math.round(val) : val.toFixed(1).replace(/\.0$/, "")) + " MB";
        }
        if (b >= kb) {
            return Math.round(b / kb) + " KB";
        }
        return Math.round(b) + " B";
    }

    function formatNumberOnly(bytes) {
        const b = Math.max(0, Number(bytes) || 0);
        const gb = 1000 * 1000 * 1000;
        const val = b / gb;
        return val >= 10 ? String(Math.round(val)) : val.toFixed(1).replace(/\.0$/, "");
    }

    function refresh() {
        if (scanProc.running) return;
        loading = true;
        scanProc.buffer = "";
        scanProc.running = true;
    }

    Process {
        id: scanProc
        property string buffer: ""

        command: [
            "sh", "-c",
            "python3 -c '\n" +
            "import os, shutil, subprocess, json\n" +
            "home = os.path.expanduser(\"~\")\n" +
            "st = shutil.disk_usage(\"/\")\n" +
            "def du(paths):\n" +
            "  existing = [p for p in paths if os.path.exists(p)]\n" +
            "  if not existing: return 0\n" +
            "  res = subprocess.run([\"du\", \"-sb\"] + existing, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)\n" +
            "  out = res.stdout.decode(\"utf-8\", \"ignore\")\n" +
            "  total = 0\n" +
            "  for line in out.strip().splitlines():\n" +
            "    parts = line.split(None, 1)\n" +
            "    if parts and parts[0].isdigit(): total += int(parts[0])\n" +
            "  return total\n" +
            "os_name = \"Linux\"\n" +
            "if os.path.exists(\"/etc/os-release\"):\n" +
            "  for l in open(\"/etc/os-release\"):\n" +
            "    if l.startswith(\"PRETTY_NAME=\"):\n" +
            "      os_name = l.split(\"=\", 1)[1].strip().strip(\"\\\"\")\n" +
            "      break\n" +
            "images = du([os.path.join(home, \"Pictures\")])\n" +
            "videos = du([os.path.join(home, \"Videos\")])\n" +
            "audio = du([os.path.join(home, \"Music\")])\n" +
            "docs = du([os.path.join(home, \"Documents\")])\n" +
            "trash = du([os.path.join(home, \".local/share/Trash/files\")])\n" +
            "games = du([os.path.join(home, \".local/share/Steam\"), os.path.join(home, \".local/share/lutris\"), os.path.join(home, \"Games\")])\n" +
            "apps = du([\"/usr/lib\", \"/usr/share\", \"/opt\", os.path.join(home, \".local/share/flatpak\"), \"/var/lib/flatpak\"])\n" +
            "temp = du([\"/tmp\", os.path.join(home, \".cache\")])\n" +
            "sys_b = du([\"/usr/bin\", \"/usr/include\", \"/boot\", \"/var/lib/pacman\", \"/var/log\"])\n" +
            "known = images + videos + audio + docs + trash + games + apps + temp + sys_b\n" +
            "other = max(0, st.used - known)\n" +
            "print(json.dumps({\n" +
            "  \"total\": st.total, \"used\": st.used, \"os\": os_name,\n" +
            "  \"apps\": apps, \"images\": images, \"videos\": videos, \"games\": games,\n" +
            "  \"trash\": trash, \"other\": other, \"audio\": audio, \"docs\": docs,\n" +
            "  \"system\": sys_b, \"temp\": temp\n" +
            "}))\n" +
            "'"
        ]

        stdout: SplitParser {
            splitMarker: ""
            onRead: (chunk) => scanProc.buffer += chunk
        }

        onExited: (code) => {
            root.loading = false;
            if (code !== 0 || scanProc.buffer.trim() === "") return;
            try {
                const d = JSON.parse(scanProc.buffer);
                root.totalBytes = d.total || 0;
                root.usedBytes = d.used || 0;
                root.osName = d.os || "Arch Linux";
                root.appsBytes = d.apps || 0;
                root.imagesBytes = d.images || 0;
                root.videosBytes = d.videos || 0;
                root.gamesBytes = d.games || 0;
                root.trashBytes = d.trash || 0;
                root.otherBytes = d.other || 0;
                root.audioBytes = d.audio || 0;
                root.documentsBytes = d.docs || 0;
                root.systemBytes = d.system || 0;
                root.tempBytes = d.temp || 0;
            } catch (e) {
                console.warn("[StorageService] Parse error:", e);
            }
        }
    }

    Component.onCompleted: refresh()
}
