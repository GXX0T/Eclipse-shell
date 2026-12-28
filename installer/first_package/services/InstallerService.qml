pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // Steps: "welcome" -> "backup" -> "languages" -> "mode" -> "packages" -> "apps" -> "dotfiles" -> "hyprland" -> "review" -> "apply"
    property string currentPage: "welcome"
    property var pageHistory: []

    function navigateTo(pageName) {
        if (currentPage !== pageName) {
            pageHistory.push(currentPage);
            currentPage = pageName;
        }
    }

    function goBack() {
        if (pageHistory.length > 0) {
            const prev = pageHistory.pop();
            currentPage = prev;
        }
    }

    // Enabled via CLI flag (`quickshell -p shell.qml -- --dry-run`) or env `ECLIPSE_DRY_RUN=1`
    readonly property bool dryRun: {
        const envDry = Quickshell.env("ECLIPSE_DRY_RUN");
        if (envDry === "1" || envDry === "true") return true;
        const args = Qt.application.arguments || [];
        return args.indexOf("--dry-run") !== -1;
    }

    property string setupMode: "full" // "full" | "manual"

    property var manifest: ({
        languages: [],
        packages: [],
        apps: [],
        dotfiles: [],
        hyprModules: []
    })
    property bool manifestLoaded: false
    property var installedPkgs: []
    property var updatablePkgs: []

    function isItemInstalled(pkgField) {
        if (!pkgField || installedPkgs.length === 0) return false;
        for (const p of pkgField.split(" ")) {
            if (installedPkgs.indexOf(p) === -1) return false;
        }
        return true;
    }

    function hasItemUpdate(pkgField) {
        if (!pkgField || updatablePkgs.length === 0) return false;
        for (const p of pkgField.split(" ")) {
            if (updatablePkgs.indexOf(p) !== -1) return true;
        }
        return false;
    }

    function selectInstalledItems(items, selected) {
        const next = selected.slice();
        for (const item of (items || [])) {
            if (isItemInstalled(item.pkg) && next.indexOf(item.id) === -1) next.push(item.id);
        }
        return next;
    }

    function syncInstalledSelections() {
        selectedPackages = selectInstalledItems(manifest.packages, selectedPackages);
        selectedApps = selectInstalledItems(manifest.apps, selectedApps);
    }

    property var selectedLocales: ["en_US.UTF-8"]
    property var selectedPackages: []
    property var selectedApps: []
    property var selectedDotfiles: []
    property var selectedHyprModules: []

    // --- Hyprland Side-by-Side Preview ---
    property var hyprCurrentMap: ({})
    property var hyprReplacementMap: ({})
    property bool hyprPreviewLoading: false

    function refreshHyprPreview() {
        hyprPreviewDebounce.restart();
    }

    Timer {
        id: hyprPreviewDebounce
        interval: 30
        onTriggered: {
            root.hyprPreviewLoading = true;
            hyprPreviewProc.running = false;
            hyprPreviewProc.command = [
                "python",
                root.scriptsDir + "/hypr_engine.py",
                "--template", root.repoDir + "/dots/hypr",
                "--mode", root.setupMode === "full" ? "full" : "partial",
                "--modules", root.selectedHyprModules.join(","),
                "--locales", root.selectedLocales.join(","),
                "--stage-preview"
            ];
            hyprPreviewProc.running = true;
        }
    }

    onSelectedHyprModulesChanged: {
        if (currentPage === "hyprland") refreshHyprPreview();
    }
    onCurrentPageChanged: {
        if (currentPage === "hyprland") refreshHyprPreview();
    }

    property bool backupCreated: false
    property bool backupRunning: false
    property var latestBackup: null
    property var availableBackups: []
    property string statusMessage: ""
    property string errorMessage: ""
    property bool needsSudoPassword: false
    property string sudoAskpassPath: ""

    // --- Apply / Install Execution State ---
    property bool installRunning: false
    property bool installDone: false
    property real installProgress: 0.0
    property string installStep: "init"
    property string installStatusText: "Preparing installation..."
    property var installLogs: []
    property var hyprSummary: null

    function appendLog(line) {
        const next = installLogs.slice();
        next.push(line);
        if (next.length > 40) next.shift();
        installLogs = next;
    }

    function startInstall() {
        errorMessage = "";
        installRunning = true;
        installDone = false;
        installProgress = 0.04;
        installStep = "init";
        installStatusText = dryRun
            ? "Simulating installation (Dry Run)..."
            : "Starting Eclipse Shell installation...";
        installLogs = [installStatusText];
        hyprSummary = null;

        const payload = {
            setupMode: setupMode,
            locales: selectedLocales,
            packages: selectedPackages,
            apps: selectedApps,
            dotfiles: selectedDotfiles,
            hyprModules: selectedHyprModules
        };

        if (dryRun) {
            dryInstallStep = 0;
            dryInstallTimer.start();
            return;
        }

        payloadProc.payloadJson = JSON.stringify(payload);
        payloadProc.running = true;
    }

    function checkSudoAndInstall() {
        if (dryRun) {
            startInstall();
            return;
        }
        sudoCheckProc.running = true;
    }

    function submitSudoPassword(password) {
        errorMessage = "";
        sudoSetupProc.pw = password;
        sudoSetupProc.running = true;
    }

    property int dryInstallStep: 0

    Timer {
        id: dryInstallTimer
        interval: 600
        repeat: true
        onTriggered: {
            const steps = [
                { p: 0.25, s: "packages", m: "[Dry Run] Verified package queue (" + root.selectedPackages.length + " pkgs, " + root.selectedApps.length + " apps)" },
                { p: 0.50, s: "quickshell", m: "[Dry Run] Ready to deploy quickshell/ to ~/.config/quickshell" },
                { p: 0.72, s: "dotfiles", m: "[Dry Run] Ready to sync " + root.selectedDotfiles.length + " dotfile sets & ~/Pictures/wallpapers" },
                { p: 0.90, s: "hyprland", m: "[Dry Run] Hyprland Lua mode: " + (root.selectedHyprModules.length === 8 ? "Full (monitors preserved)" : "Partial (" + root.selectedHyprModules.length + " modules)") },
                { p: 1.00, s: "done", m: "[Dry Run] Simulation complete! No files were modified." }
            ];
            if (root.dryInstallStep < steps.length) {
                const cur = steps[root.dryInstallStep];
                root.installProgress = cur.p;
                root.installStep = cur.s;
                root.installStatusText = cur.m;
                root.appendLog(cur.m);
                root.dryInstallStep += 1;
                if (cur.s === "done") {
                    dryInstallTimer.stop();
                    root.installRunning = false;
                    root.installDone = true;
                }
            }
        }
    }

    function rebootSystem() {
        if (dryRun) {
            Qt.quit();
            return;
        }
        rebootProc.running = true;
    }

    readonly property string pkgRoot: Qt.resolvedUrl("../").toString().replace(/^file:\/\//, "").replace(/\/$/, "")
    readonly property string scriptsDir: pkgRoot + "/scripts"
    readonly property string repoDir: {
        const envRepo = Quickshell.env("ECLIPSE_REPO_DIR");
        return envRepo && envRepo.length > 0 ? envRepo : (pkgRoot + "/../..");
    }

    function toggleLocale(localeCode) {
        if (localeCode === "en_US.UTF-8") return; // English is always locked
        const next = selectedLocales.slice();
        const idx = next.indexOf(localeCode);
        if (idx >= 0) next.splice(idx, 1);
        else next.push(localeCode);
        selectedLocales = next;
    }

    function toggleListId(propName, itemId) {
        const current = root[propName] ? root[propName].slice() : [];
        const idx = current.indexOf(itemId);
        if (idx >= 0) current.splice(idx, 1);
        else current.push(itemId);
        root[propName] = current;
    }

    function applyDefaultsFromManifest(data) {
        manifest = data;
        if (selectedLocales.length === 0) selectedLocales = ["en_US.UTF-8"];

        const pkgs = [];
        for (const p of (data.packages || [])) {
            const inst = isItemInstalled(p.pkg);
            const upd = hasItemUpdate(p.pkg);
            if (p.required || (!inst && setupMode === "full") || (inst && upd)) pkgs.push(p.id);
        }
        selectedPackages = pkgs;

        const apps = [];
        for (const a of (data.apps || [])) {
            const inst = isItemInstalled(a.pkg);
            const upd = hasItemUpdate(a.pkg);
            if (a.required || (!inst && (setupMode === "full" || a.defaultSelected)) || (inst && upd)) apps.push(a.id);
        }
        selectedApps = apps;

        const dots = [];
        for (const d of (data.dotfiles || [])) {
            if (setupMode === "full" || d.defaultSelected) dots.push(d.id);
        }
        selectedDotfiles = dots;

        const hypr = [];
        for (const h of (data.hyprModules || [])) {
            if (setupMode === "full" || h.defaultSelected) hypr.push(h.id);
        }
        selectedHyprModules = hypr;
        manifestLoaded = true;
        syncInstalledSelections();
    }

    function setSetupMode(mode) {
        setupMode = mode;
        applyDefaultsFromManifest(manifest);
    }

    Process {
        id: manifestProc
        running: true
        command: ["python", root.scriptsDir + "/installer_backend.py", "manifest"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const parsed = JSON.parse(this.text);
                    root.applyDefaultsFromManifest(parsed);
                    root.errorMessage = "";
                } catch (e) {
                    root.errorMessage = "Failed to load manifest.json: " + e;
                }
            }
        }
    }

    Process {
        id: installedProc
        running: true
        command: ["python", root.scriptsDir + "/installer_backend.py", "installed"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const res = JSON.parse(this.text);
                    root.installedPkgs = res.installed || [];
                    root.updatablePkgs = res.updates || [];
                    root.syncInstalledSelections();
                } catch (e) {}
            }
        }
    }

    Process {
        id: hyprPreviewProc
        stdout: StdioCollector {
            onStreamFinished: {
                root.hyprPreviewLoading = false;
                try {
                    const res = JSON.parse(this.text);
                    if (res.ok) {
                        root.hyprCurrentMap = res.currentModules || {};
                        root.hyprReplacementMap = res.replacementModules || {};
                    }
                } catch (e) {
                    console.warn("Hypr preview parse error:", e, this.text);
                }
            }
        }
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0) root.hyprPreviewLoading = false;
        }
        stderr: StdioCollector {
            onStreamFinished: {
                if (this.text && this.text.trim().length > 0) {
                    console.warn("Hypr preview stderr:", this.text);
                }
            }
        }
    }

    Process {
        id: payloadProc
        property string payloadJson: "{}"
        command: ["python", "-c", "import pathlib,sys; pathlib.Path('/tmp/eclipse_install_payload.json').write_text(sys.argv[1], encoding='utf-8')", payloadJson]
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0) {
                root.installRunning = false;
                root.errorMessage = "Failed to write installation payload.";
                return;
            }
            applyProc.running = true;
        }
    }

    Process {
        id: sudoCheckProc
        command: ["sudo", "-n", "true"]
        onExited: (code) => {
            if (code === 0) {
                root.needsSudoPassword = false;
                root.startInstall();
            } else {
                root.needsSudoPassword = true;
            }
        }
    }

    Process {
        id: sudoSetupProc
        property string pw: ""
        command: [
            "python", "-c",
            "import os, shlex, stat, subprocess, sys\n" +
            "pw = sys.argv[1]\n" +
            "uid = os.getuid()\n" +
            "p = f'/run/user/{uid}/eclipse-askpass.sh'\n" +
            "with open(p, 'w') as f:\n" +
            "    f.write(\"#!/bin/sh\\nprintf '%s\\\\n' \" + shlex.quote(pw) + \"\\n\")\n" +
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
                    root.sudoAskpassPath = path;
                    root.needsSudoPassword = false;
                    root.startInstall();
                } else {
                    root.errorMessage = "Incorrect sudo password. Try again.";
                }
            }
        }
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0) root.errorMessage = "Incorrect sudo password. Try again.";
        }
    }

    Process {
        id: applyProc
        environment: root.sudoAskpassPath.length > 0 ? ({ "SUDO_ASKPASS": root.sudoAskpassPath }) : ({})
        command: ["python", root.scriptsDir + "/installer_backend.py", "apply", "--payload", "/tmp/eclipse_install_payload.json"]
        stdout: SplitParser {
            onRead: line => {
                const trimmed = line.trim();
                if (!trimmed) return;
                try {
                    const ev = JSON.parse(trimmed);
                    if (ev.progress !== undefined) root.installProgress = ev.progress;
                    if (ev.step) root.installStep = ev.step;
                    if (ev.message) {
                        root.installStatusText = ev.message;
                        root.appendLog(ev.message);
                    }
                    if (ev.type === "done") {
                        root.installRunning = false;
                        root.installDone = true;
                        root.hyprSummary = ev.hyprSummary || null;
                    } else if (ev.type === "error") {
                        root.installRunning = false;
                        root.errorMessage = ev.message || "Installation failed.";
                    }
                } catch (e) {
                    root.appendLog(trimmed);
                }
            }
        }
        onExited: exitCode => {
            if (exitCode !== 0 && root.installRunning) {
                root.installRunning = false;
                root.errorMessage = "Installation process exited with code " + exitCode + ".";
            }
        }
    }

    Process {
        id: rebootProc
        command: ["systemctl", "reboot"]
    }

    function refreshBackups() {
        listBackupsProc.running = true;
    }

    Process {
        id: listBackupsProc
        running: true
        command: ["python", root.scriptsDir + "/backup_manager.py", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const res = JSON.parse(this.text);
                    if (res.ok) root.availableBackups = res.backups || [];
                } catch (e) {}
            }
        }
    }

    function createBackup(label) {
        errorMessage = "";
        if (dryRun) {
            backupRunning = true;
            dryBackupTimer.start();
            return;
        }
        backupRunning = true;
        createBackupProc.backupLabel = label || "Pre-install snapshot";
        createBackupProc.running = true;
    }

    Timer {
        id: dryBackupTimer
        interval: 650
        onTriggered: {
            root.backupRunning = false;
            root.backupCreated = true;
            root.latestBackup = {
                id: "dry_run_snapshot",
                label: "Dry Run Simulated Snapshot",
                displayTime: "Simulated (Dry Run)",
                sizeBytes: 0
            };
        }
    }

    Process {
        id: createBackupProc
        property string backupLabel: "Pre-install snapshot"
        command: ["python", root.scriptsDir + "/backup_manager.py", "create", "--label", backupLabel]
        stdout: StdioCollector {
            onStreamFinished: {
                root.backupRunning = false;
                try {
                    const res = JSON.parse(this.text);
                    if (res.ok) {
                        root.backupCreated = true;
                        root.latestBackup = res.backup;
                        root.refreshBackups();
                    } else {
                        root.errorMessage = res.error || "Backup failed";
                    }
                } catch (e) {
                    root.errorMessage = "Invalid backup output: " + e;
                }
            }
        }
    }

    signal backupRestored(bool success, string message)

    function restoreBackup(snapId) {
        errorMessage = "";
        if (dryRun) {
            backupRestored(true, "Dry Run: Simulated restore of " + snapId);
            return;
        }
        restoreBackupProc.snapId = snapId;
        restoreBackupProc.running = true;
    }

    Process {
        id: restoreBackupProc
        property string snapId: ""
        command: ["python", root.scriptsDir + "/backup_manager.py", "restore", "--id", snapId]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const res = JSON.parse(this.text);
                    if (res.ok) {
                        root.backupRestored(true, "Restored snapshot " + restoreBackupProc.snapId);
                    } else {
                        root.errorMessage = res.error || "Restore failed";
                        root.backupRestored(false, root.errorMessage);
                    }
                } catch (e) {
                    root.errorMessage = "Restore error: " + e;
                    root.backupRestored(false, root.errorMessage);
                }
            }
        }
    }
}
