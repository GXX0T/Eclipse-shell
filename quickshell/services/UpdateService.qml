// services/UpdateService.qml

pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../config"

Singleton {
    id: root

    // Set to true to test the full check -> install -> restart flow without touching pacman

    property bool debugSimulateUpdate: false
    property string _pendingAuthTarget: ""
    property string _sudoAskpassPath: ""
    property string upgradeErrorText: ""
    signal passwordRequired(string target)

    // "idle" | "checking" | "updating" | "restart_required"

    property string state: "idle"
    readonly property bool checking: state === "checking"
    readonly property bool updating: state === "updating"
    readonly property bool restartRequired: state === "restart_required"

    property bool _procFinished: false
    property bool _minDelayDone: false

    property int updateCount: 0
    property var pendingPackages: []
    property string osVersionText: "CachyOS"
    property string lastUpdateDateText: "Recently"
    property string lastCheckTimeText: ""

    property real updateProgress: 0.0
    property bool updateIndeterminate: true
    property string updateStepText: "Opening terminal to install updates..."

    readonly property bool hasUpdates: updateCount > 0

    readonly property string statusHeadline: {
        if (restartRequired) return "Restart required to finish updating";
        if (updating) return "Installing system update...";
        if (hasUpdates) {
            return updateCount === 1
            ? "1 update available"
            : (updateCount + " updates available");
        }
        return "Your device is up to date";
    }

    readonly property string systemHeadline: {
        if (restartRequired) return "Restart to finish\nupdating";
        if (updating) return "Installing system\nupdate...";
        if (hasUpdates) {
            return updateCount === 1
            ? "System update\navailable (1)"
            : ("System update\navailable (" + updateCount + ")");
        }
        return "Your system is up to\ndate";
    }

    // --- Eclipse Shell Self-Update State ---
    property bool debugSimulateEclipseUpdate: false
    property string eclipseState: "idle" // "idle" | "checking" | "updating" | "updated"
    readonly property bool eclipseChecking: eclipseState === "checking"
    readonly property bool eclipseUpdating: eclipseState === "updating"
    readonly property bool eclipseUpdated: eclipseState === "updated"

    property bool eclipseHasUpdate: false
    property string eclipseCurrentVersion: "1.0.0"
    property string eclipseRemoteVersion: ""
    property string eclipseCodename: ""
    property string eclipseLastUpdateText: "Recently"
    property string eclipseLastCheckText: ""
    property string eclipseSummary: ""
    property var eclipseHighlights: []
    property real eclipseProgress: 0.0
    property string eclipseStepText: "Preparing Eclipse update..."

    readonly property string eclipseStatusSubtitle: {
        if (eclipseUpdating) return "Installing Eclipse update...";
        if (eclipseUpdated) return "Updated to " + eclipseRemoteVersion;
        if (eclipseHasUpdate) return "Update available (" + eclipseRemoteVersion + ")";
        return "Check for updates";
    }

    readonly property string eclipseHeadline: {
        if (eclipseUpdated) return "Eclipse Shell\nupdated";
        if (eclipseUpdating) return "Updating Eclipse\nShell...";
        if (eclipseHasUpdate) {
            return eclipseCodename.length > 0
                ? ("Eclipse " + eclipseRemoteVersion + "\n" + eclipseCodename)
                : ("Eclipse update\navailable (" + eclipseRemoteVersion + ")");
        }
        return "Eclipse Shell is\nup to date";
    }

    function simulateFakeEclipseUpdate() {
        debugSimulateEclipseUpdate = true;
        eclipseHasUpdate = true;
        eclipseCurrentVersion = "1.1.0";
        eclipseRemoteVersion = "1.2.0";
        eclipseCodename = "Lunar Drift";
        eclipseSummary = "Smoother Material 3 Expressive springs, live Hyprland Lua diffing, and faster Matugen theme reloads.";
        eclipseHighlights = [
            "New: Interactive side-by-side Hyprland Lua diff preview with line gutters",
            "Improved: Instant Material You color syncing across Kitty, Vesktop, and Spicetify",
            "Fixed: Dynamic user home path resolution on fresh installations"
        ];
        eclipseState = "idle";
        eclipseLastCheckText = TimeService.formatClockTime(new Date());
    }

    function checkEclipseUpdates() {
        if (eclipseCheckProc.running || eclipseUpdating) return;
        eclipseState = "checking";
        if (debugSimulateEclipseUpdate) {
            eclipseSimCheckTimer.restart();
            return;
        }
        eclipseCheckProc.buffer = "";
        eclipseCheckProc.running = true;
    }

    function startEclipseUpgrade() {
        if (eclipseUpgradeProc.running || eclipseUpdating) return;
        if (debugSimulateEclipseUpdate) {
            eclipseState = "updating";
            eclipseProgress = 0.08;
            eclipseStepText = "Preparing Eclipse update...";
            eclipseSimInstallTimer.step = 0;
            eclipseSimInstallTimer.restart();
            return;
        }
        _requestAuthFor("eclipse");
    }

    function _requestAuthFor(target) {
        _pendingAuthTarget = target;
        upgradeErrorText = "";
        sudoProbeProc.running = true;
    }

    function submitUpdatePassword(password) {
        sudoAskpassSetupProc.pw = password;
        sudoAskpassSetupProc.running = true;
    }

    function _proceedAfterAuth() {
        const target = _pendingAuthTarget;
        _pendingAuthTarget = "";
        if (target === "system") {
            _launchTerminalLessUpgrade();
        } else if (target === "eclipse") {
            _launchEclipseUpgrade();
        }
    }

    function _launchEclipseUpgrade() {
        eclipseState = "updating";
        eclipseProgress = 0.08;
        eclipseStepText = "Preparing Eclipse update...";
        eclipseUpgradeProc.running = true;
    }

    function simulateFakeUpdate() {
        debugSimulateUpdate = true;
        if (osVersionText === "CachyOS") {
            osVersionText = "CachyOS (Linux 7.3.6)";
        }
        updateCount = 12;
        pendingPackages = [
            "linux-cachyos 7.3.6-3 -> 7.3.7-1",
            "linux-cachyos-headers 7.3.6-3 -> 7.3.7-1",
            "mesa 26.2.1-1 -> 26.2.2-1",
            "vulkan-radeon 26.2.1-1 -> 26.2.2-1",
            "hyprland 0.54.1-1 -> 0.54.2-1",
            "xdg-desktop-portal-hyprland 1.3.11-2 -> 1.3.12-1",
            "quickshell-git 0.2.1.r40 -> 0.2.1.r45",
            "qt6-base 6.10.2-1 -> 6.10.3-1",
            "qt6-declarative 6.10.2-1 -> 6.10.3-1",
            "qt6-wayland 6.10.2-1 -> 6.10.3-1",
            "pipewire 1.4.2-1 -> 1.4.3-1",
            "wireplumber 0.5.9-1 -> 0.5.10-1",
            "kitty 0.42.0-1 -> 0.42.1-1",
            "neovim 0.11.2-1 -> 0.11.3-1",
            "systemd 258.4-1 -> 258.5-1",
            "openssl 3.5.1-1 -> 3.5.2-1",
            "pacman 7.0.0.r10 -> 7.0.0.r12",
            "corn-simualtor 0.67.0 -> 0.69.2",
            "potato-physics-engine 1.4.0-1 -> 2.0.0-1",
            "libovercooked-noodles 3.1.4-2 -> 3.1.5-1"
        ];

        state = "idle";
        lastCheckTimeText = TimeService.formatClockTime(new Date());
    }

    function finishCheckIfReady() {
        if (_procFinished && _minDelayDone) {
            if (state === "checking") {
                state = "idle";
            }
            lastCheckTimeText = TimeService.formatClockTime(new Date());
        }
    }

    function checkSystemUpdates(isManual) {
        if (checkProc.running || updating) return;
        state = "checking";
        _procFinished = false;
        _minDelayDone = false;
        minHoldTimer.interval = isManual ? 20000 : 5000;
        minHoldTimer.restart();

        if (debugSimulateUpdate) {
            simulateFakeUpdate();
            state = "checking";
            _procFinished = true;
            return;
        }

        checkProc.buffer = "";
        checkProc.running = true;
    }

    function startSystemUpgrade() {
        if (upgradeProc.running || updating) return;

        if (debugSimulateUpdate) {
            state = "updating";
            updateProgress = 0.08;
            updateIndeterminate = true;
            updateStepText = "Preparing system update...";
            fakeInstallTimer.step = 0;
            fakeInstallTimer.restart();
            return;
        }

        _requestAuthFor("system");
    }

    function _launchTerminalLessUpgrade() {
        state = "updating";
        updateProgress = 0.06;
        updateIndeterminate = true;
        updateStepText = "Synchronizing package databases...";
        upgradeProc.totalPkgs = Math.max(1, updateCount);
        upgradeProc.upgradedCount = 0;
        upgradeStallTimer.restart();
        upgradeProc.running = true;
    }

    function restartDevice() {
        if (debugSimulateUpdate) {
            debugSimulateUpdate = false;
            state = "idle";
            return;
        }
        Quickshell.execDetached(["sh", "-c", "systemctl reboot || loginctl reboot"]);
    }

    Timer {
        id: startupUpdateCheckTimer
        interval: 12000
        running: true
        repeat: false
        onTriggered: {
            root.checkEclipseUpdates();
            root.checkSystemUpdates(false);
        }
    }

    Timer {
        id: minHoldTimer
        interval: 2400
        repeat: false
        onTriggered: {
            root._minDelayDone = true;
            root.finishCheckIfReady();
        }
    }

    Timer {
        id: upgradeStallTimer
        interval: 30000
        repeat: false
        onTriggered: {
            if (upgradeProc.running) {
                upgradeProc.running = false;
                root.updating = false;
                root.updateIndeterminate = false;
                root.upgradeErrorText = "System update timed out after 30s (mirror stalled or /var/lib/pacman/db.lck is locked).";
                root.state = "idle";
            }
        }
    }

    // Fake install progression timer for testing UI states

    Timer {
        id: fakeInstallTimer
        interval: 900
        repeat: true
        property int step: 0
        onTriggered: {
            step += 1;
            const pkgs = root.pendingPackages;
            if (step === 1) {
                root.updateIndeterminate = true;
                root.updateStepText = "Synchronizing CachyOS package databases...";
            } else if (step === 2) {
                root.updateIndeterminate = false;
                root.updateProgress = 0.22;
                root.updateStepText = "Downloading packages (4/4)...";
            } else if (step >= 3 && step <= 6) {
                const idx = step - 3;
                const rawPkg = (pkgs && pkgs[idx]) ? String(pkgs[idx]).trim() : "package";
                const spaceIdx = rawPkg.indexOf(" ");
                const name = spaceIdx > 0 ? rawPkg.substring(0, spaceIdx) : rawPkg;
                root.updateIndeterminate = false;
                root.updateProgress = 0.30 + ((idx + 1) / 4.0) * 0.55;
                root.updateStepText = "Upgrading " + name + " (" + (idx + 1) + "/4)...";
            } else if (step === 7) {
                root.updateProgress = 0.94;
                root.updateStepText = "Running post-transaction hooks (mkinitcpio)...";
            } else {
                fakeInstallTimer.stop();
                root.updateProgress = 1.0;
                root.updateCount = 0;
                root.pendingPackages = [];
                root.lastUpdateDateText = Qt.formatDate(new Date(), "MMMM d, yyyy");
                root.state = "restart_required";
            }
        }
    }

    Timer {
        id: eclipseSimCheckTimer
        interval: 1200
        onTriggered: {
            root.simulateFakeEclipseUpdate();
            root.eclipseState = "idle";
        }
    }

    Timer {
        id: eclipseSimInstallTimer
        interval: 750
        repeat: true
        property int step: 0
        onTriggered: {
            step += 1;
            if (step === 1) {
                root.eclipseProgress = 0.30;
                root.eclipseStepText = "Creating automatic safety snapshot...";
            } else if (step === 2) {
                root.eclipseProgress = 0.65;
                root.eclipseStepText = "Updating Quickshell components & layers...";
            } else if (step === 3) {
                root.eclipseProgress = 0.90;
                root.eclipseStepText = "Syncing Matugen templates & Hyprland Lua...";
            } else {
                eclipseSimInstallTimer.stop();
                root.eclipseProgress = 1.0;
                root.eclipseHasUpdate = false;
                root.eclipseCurrentVersion = root.eclipseRemoteVersion;
                root.eclipseLastUpdateText = Qt.formatDate(new Date(), "MMMM d, yyyy");
                root.eclipseState = "updated";
            }
        }
    }

    Process {
        id: eclipseCheckProc
        property string buffer: ""
        command: ["python3", Quickshell.env("HOME") + "/.config/quickshell/utils/eclipse_updater.py", "check"]
        stdout: SplitParser {
            splitMarker: ""
            onRead: (chunk) => eclipseCheckProc.buffer += chunk
        }
        onExited: (code) => {
            if (code === 0 && eclipseCheckProc.buffer.trim() !== "") {
                try {
                    const d = JSON.parse(eclipseCheckProc.buffer);
                    if (d.ok) {
                        root.eclipseHasUpdate = Boolean(d.hasUpdate);
                        root.eclipseCurrentVersion = d.currentVersion || "1.0.0";
                        root.eclipseRemoteVersion = d.remoteVersion || "";
                        root.eclipseCodename = d.codename || "";
                        root.eclipseLastUpdateText = d.lastUpdate || "Recently";
                        root.eclipseSummary = d.summary || "";
                        root.eclipseHighlights = d.highlights || [];
                    }
                } catch (e) {}
            }
            root.eclipseLastCheckText = TimeService.formatClockTime(new Date());
            if (root.eclipseState === "checking") root.eclipseState = "idle";
        }
    }

    Process {
        id: eclipseUpgradeProc
        environment: {
            const env = {
                "PAGER": "cat",
                "GIT_PAGER": "cat",
                "LC_ALL": "C.UTF-8"
            };
            if (root._sudoAskpassPath.length > 0) {
                env["SUDO_ASKPASS"] = root._sudoAskpassPath;
                env["PACMAN_AUTH"] = "sudo -A";
            }
            return env;
        }
        command: [
            "sh", "-c",
            "cleanup() { [ -n \"$SUDO_ASKPASS\" ] && rm -f \"$SUDO_ASKPASS\"; }; " +
            "trap cleanup EXIT; " +
            "python3 \"$HOME/.config/quickshell/utils/eclipse_updater.py\" update"
        ]
        stdout: SplitParser {
            onRead: (line) => {
                upgradeStallTimer.restart();
                const t = line.trim();
                if (!t) return;
                try {
                    const ev = JSON.parse(t);
                    if (ev.progress !== undefined) root.eclipseProgress = ev.progress;
                    if (ev.message) root.eclipseStepText = ev.message;
                    if (ev.type === "done") {
                        root.eclipseHasUpdate = false;
                        if (ev.version) root.eclipseCurrentVersion = ev.version;
                        root.eclipseLastUpdateText = Qt.formatDate(new Date(), "MMMM d, yyyy");
                        root.eclipseState = "updated";
                    } else if (ev.type === "error") {
                        root.eclipseState = "idle";
                    }
                } catch (e) {}
            }
        }
        onExited: () => {
            root._sudoAskpassPath = "";
        }
    }

    Process {
        id: sudoProbeProc
        command: ["sudo", "-n", "true"]
        onExited: (code) => {
            if (code === 0) {
                root._sudoAskpassPath = "";
                root._proceedAfterAuth();
            } else {
                root.passwordRequired(root._pendingAuthTarget);
            }
        }
    }

    Process {
        id: sudoAskpassSetupProc
        property string pw: ""
        command: [
            "python3", "-c",
            "import os, stat, subprocess, sys\n" +
            "pw = sys.argv[1]\n" +
            "p = f'/run/user/{os.getuid()}/eclipse-upd-askpass.sh'\n" +
            "with open(p, 'w') as f:\n" +
            "    f.write('#!/bin/sh\\nprintf \"%s\\\\n\" ' + repr(pw) + '\\n')\n" +
            "os.chmod(p, stat.S_IRWXU)\n" +
            "env = dict(os.environ, SUDO_ASKPASS=p)\n" +
            "r = subprocess.run(['sudo', '-A', '-v'], env=env)\n" +
            "if r.returncode != 0:\n" +
            "    os.unlink(p)\n" +
            "    sys.exit(1)\n" +
            "print(p)\n",
            pw
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                const path = this.text.trim();
                if (path.length > 0) {
                    root._sudoAskpassPath = path;
                    root._proceedAfterAuth();
                } else {
                    root.upgradeErrorText = "Incorrect password. Try again.";
                    root.passwordRequired(root._pendingAuthTarget);
                }
            }
        }
    }

    Process {
        id: upgradeProc
        property int totalPkgs: 1
        property int upgradedCount: 0

        environment: {
            const env = {
                "PAGER": "cat",
                "GIT_PAGER": "cat",
                "LC_ALL": "C.UTF-8"
            };
            if (root._sudoAskpassPath.length > 0) {
                env["SUDO_ASKPASS"] = root._sudoAskpassPath;
                env["PACMAN_AUTH"] = "sudo -A";
            }
            return env;
        }

        command: [
            "sh", "-c",
            "cleanup() { [ -n \"$SUDO_ASKPASS\" ] && rm -f \"$SUDO_ASKPASS\"; }; " +
            "trap cleanup EXIT; " +
            "if command -v paru >/dev/null 2>&1; then " +
            "  paru -Syu --noconfirm --ask=4 --skipreview --noprovides --sudoflags '-A' </dev/null; " +
            "elif command -v yay >/dev/null 2>&1; then " +
            "  yay -Syu --noconfirm --ask=4 --answerclean None --answerdiff None --answeredit None --sudoflags '-A' </dev/null; " +
            "elif [ -n \"$SUDO_ASKPASS\" ]; then " +
            "  sudo -A pacman -Syu --noconfirm --ask=4 </dev/null; " +
            "else " +
            "  sudo pacman -Syu --noconfirm --ask=4 </dev/null; " +
            "fi"
        ]

        stdout: SplitParser {
            onRead: (line) => {
                const t = line.trim();
                if (!t) return;

                if (t.indexOf("Synchronizing package databases") !== -1) {
                    root.updateIndeterminate = true;
                    root.updateStepText = "Synchronizing package databases...";
                } else if (t.indexOf("downloading...") !== -1 || t.indexOf("retrieving packages") !== -1) {
                    root.updateIndeterminate = false;
                    root.updateProgress = Math.max(root.updateProgress, 0.22);
                    root.updateStepText = "Downloading system packages...";
                } else if (t.indexOf("upgrading ") !== -1 || t.indexOf("installing ") !== -1) {
                    upgradeProc.upgradedCount += 1;
                    const m = t.match(/(?:upgrading|installing)\s+([^\s.]+)/);
                    const pkgName = m ? m[1] : "packages";
                    const ratio = Math.min(1.0, upgradeProc.upgradedCount / upgradeProc.totalPkgs);
                    root.updateIndeterminate = false;
                    root.updateProgress = 0.25 + ratio * 0.62;
                    root.updateStepText = "Upgrading " + pkgName + " (" + upgradeProc.upgradedCount + "/" + upgradeProc.totalPkgs + ")...";
                } else if (t.indexOf("Running post-transaction hooks") !== -1) {
                    root.updateIndeterminate = false;
                    root.updateProgress = 0.92;
                    root.updateStepText = "Running post-transaction hooks...";
                }
            }
        }

        onExited: (code) => {
            upgradeStallTimer.stop();
            root._sudoAskpassPath = "";
            root.updateIndeterminate = false;
            if (code === 0) {
                root.updateProgress = 1.0;
                root.updateCount = 0;
                root.pendingPackages = [];
                root.lastUpdateDateText = Qt.formatDate(new Date(), "MMMM d, yyyy");
                root.state = "restart_required";
                if (Config.system && "systemUpdateState" in Config.system) {
                    Config.system.systemUpdateState = "up to date";
                    Config.save();
                }
            } else {
                root.upgradeErrorText = "System update exited with status " + code + ". Try running paru -Syu if manual intervention is required.";
                root.state = "idle";
            }
        }
    }

    Process {
        id: checkProc
        property string buffer: ""

        command: [
            "sh", "-c",
            "python3 - << 'PY'\n" +
            "import os, re, json, shutil, subprocess, datetime\n" +
            "\n" +
            "os_ver = 'CachyOS'\n" +
            "if os.path.exists('/etc/os-release'):\n" +
            "    with open('/etc/os-release', 'r', errors='ignore') as f:\n" +
            "        for l in f:\n" +
            "            if l.startswith('PRETTY_NAME='):\n" +
            "                _, val = l.split('=', 1)\n" +
            "                os_ver = val.strip().strip('\"')\n" +
            "                break\n" +
            "\n" +
            "kern, _, _ = os.uname().release.partition('-')\n" +
            "os_ver = f'{os_ver} (Linux {kern})'\n" +
            "\n" +
            "last_dt = 'Recently'\n" +
            "p = '/var/log/pacman.log'\n" +
            "if os.path.exists(p):\n" +
            "    found = None\n" +
            "    with open(p, 'r', errors='ignore') as f:\n" +
            "        for line in f:\n" +
            "            if 'starting full system upgrade' in line or 'upgraded ' in line:\n" +
            "                m = re.match(r'^\\[(\\d{4}-\\d{2}-\\d{2})', line)\n" +
            "                if m:\n" +
            "                    found = m.group(1)\n" +
            "    if found:\n" +
            "        last_dt = datetime.date.fromisoformat(found).strftime('%B %-d, %Y')\n" +
            "\n" +
            "pkgs = []\n" +
            "candidates = []\n" +
            "if shutil.which('checkupdates'):\n" +
            "    candidates.append(['checkupdates'])\n" +
            "if shutil.which('pacman'):\n" +
            "    candidates.append(['pacman', '-Qu'])\n" +
            "for cmd in candidates:\n" +
            "    try:\n" +
            "        res = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, timeout=60)\n" +
            "        lines = [x.strip() for x in res.stdout.decode('utf-8', 'ignore').splitlines() if x.strip()]\n" +
            "        if lines:\n" +
            "            pkgs = lines\n" +
            "            break\n" +
            "    except Exception:\n" +
            "        pass\n" +
            "\n" +
            "print(json.dumps({\n" +
            "    'osVersion': os_ver,\n" +
            "    'lastUpdate': last_dt,\n" +
            "    'count': len(pkgs),\n" +
            "    'packages': pkgs[:12]\n" +
            "}))\n" +
            "PY\n"
        ]

        stdout: SplitParser {
            splitMarker: ""
            onRead: (chunk) => checkProc.buffer += chunk
        }

        onExited: (code) => {
            if (code === 0 && checkProc.buffer.trim() !== "") {
                try {
                    const d = JSON.parse(checkProc.buffer);
                    root.osVersionText = d.osVersion || "CachyOS";
                    root.lastUpdateDateText = d.lastUpdate || "Recently";
                    root.updateCount = d.count || 0;
                    root.pendingPackages = d.packages || [];
                    if (Config.system && "systemUpdateState" in Config.system) {
                        const nextState = root.hasUpdates
                        ? (root.updateCount === 1 ? "1 update available" : (root.updateCount + " updates available"))
                        : "up to date";
                        if (Config.system.systemUpdateState !== nextState) {
                            Config.system.systemUpdateState = nextState;
                            Config.save();
                        }
                    }
                } catch (e) {
                    console.warn("[UpdateService] Parse error:", e);
                }
            }
            root._procFinished = true;
            root.finishCheckIfReady();
        }
    }
}
