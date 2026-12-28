// services/ScreenRecordService.qml
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import "../config"

Singleton {
    id: root

    // States: "idle" | "setup" | "countdown" | "picking" | "recording"
    property string state: "idle"
    property bool floatingPillVisible: false
    property int countdownRemaining: 0
    property int elapsedSeconds: 0

    // Native recording options (Caelestia-style)
    property string captureMode: "screen" // "screen" | "window"
    property string targetMonitor: ""     // "" = primary/focused monitor
    property bool recordAudio: true
    property string activeBackend: ""     // "gpu-screen-recorder" | "wl-screenrec" | "wf-recorder"
    property string activeOutputFile: ""
    property string lastRecordedFile: ""
    property string statusNote: ""

    readonly property bool isActive: state === "countdown" || state === "recording" || state === "picking"
    readonly property bool isRecording: state === "recording"
    readonly property bool isCountdown: state === "countdown"
    readonly property bool isPicking: state === "picking"

    readonly property string formattedDuration: {
        const total = Math.max(0, elapsedSeconds);
        const hrs = Math.floor(total / 3600);
        const mins = Math.floor((total % 3600) / 60);
        const secs = total % 60;
        const mm = (mins < 10 ? "0" : "") + mins;
        const ss = (secs < 10 ? "0" : "") + secs;
        if (hrs > 0) {
            return hrs + ":" + mm + ":" + ss;
        }
        return mm + ":" + ss;
    }

    function openSetupPill() {
        statusNote = "";
        floatingPillVisible = true;
        if (state === "idle") {
            state = "setup";
        }
    }

    function toggleFloatingPill() {
        if (state === "idle") {
            openSetupPill();
        } else {
            floatingPillVisible = !floatingPillVisible;
        }
    }

    function dismissFloatingPill() {
        if (state === "setup") {
            state = "idle";
            floatingPillVisible = false;
        } else {
            // Hide floating control pill while keeping recording + red timer chip active
            floatingPillVisible = false;
        }
    }

    function startRecordingFlow() {
        if (isActive) return;
        statusNote = "";
        floatingPillVisible = true;

        _startCountdownOrRecord(captureMode === "window" ? "window" : "");
    }

    function _startCountdownOrRecord(target) {
        pendingTarget = target || "";
        const cd = Math.max(0, Config.system.screenRecordCountdown ?? 3);
        if (cd > 0) {
            countdownRemaining = cd;
            state = "countdown";
            countdownTimer.restart();
        } else {
            beginActualRecording();
        }
    }

    property string pendingTarget: ""

    function cancelCountdown() {
        countdownTimer.stop();
        countdownRemaining = 0;
        pendingTarget = "";
        state = "setup";
    }

    function beginActualRecording() {
        countdownTimer.stop();
        countdownRemaining = 0;
        elapsedSeconds = 0;
        statusNote = "";
        floatingPillVisible = false;


        const mon = targetMonitor
            || Config.display.primaryMonitor
            || Hyprland.focusedMonitor?.name
            || "HDMI-A-1";

        recorderProc.running = false;
        recorderProc.command = [
            "sh", "-c",
            "mon=\"$1\"; audio=\"$2\"; target=\"$3\"; " +
            "dir=$(xdg-user-dir VIDEOS 2>/dev/null || echo \"$HOME/Videos\"); " +
            "mkdir -p \"$dir\"; " +
            "out=\"$dir/Recording_$(date '+%Y-%m-%d_%H-%M-%S').mp4\"; " +
            "if command -v gpu-screen-recorder >/dev/null 2>&1; then " +
            "  echo \"FILE=$out\"; " +
            "  echo \"BACKEND=gpu-screen-recorder\"; " +
            "  if [ \"$target\" = 'window' ]; then " +
            "    if [ \"$audio\" = '1' ]; then exec gpu-screen-recorder -w portal -v yes -f 60 -a default_output -o \"$out\"; " +
            "    else exec gpu-screen-recorder -w portal -v yes -f 60 -o \"$out\"; fi; " +
            "  else " +
            "    if [ \"$audio\" = '1' ]; then exec gpu-screen-recorder -w \"$mon\" -f 60 -a default_output -o \"$out\"; " +
            "    else exec gpu-screen-recorder -w \"$mon\" -f 60 -o \"$out\"; fi; " +
            "  fi; " +
            "elif [ \"$target\" = 'window' ]; then " +
            "  echo 'ERR=Window recording requires gpu-screen-recorder with portal support'; " +
            "  exit 1; " +
            "elif command -v wl-screenrec >/dev/null 2>&1; then " +
            "  echo \"FILE=$out\"; " +
            "  echo \"BACKEND=wl-screenrec\"; " +
            "  if [ \"$audio\" = '1' ]; then exec wl-screenrec -o \"$mon\" --audio -f \"$out\"; " +
            "  else exec wl-screenrec -o \"$mon\" -f \"$out\"; fi; " +
            "elif command -v wf-recorder >/dev/null 2>&1; then " +
            "  echo \"FILE=$out\"; " +
            "  echo \"BACKEND=wf-recorder\"; " +
            "  if [ \"$audio\" = '1' ]; then exec wf-recorder -o \"$mon\" -a -f \"$out\"; " +
            "  else exec wf-recorder -o \"$mon\" -f \"$out\"; fi; " +
            "else " +
            "  echo 'ERR=Install gpu-screen-recorder or wf-recorder'; " +
            "  exit 1; " +
            "fi",
            "sh",
            mon,
            recordAudio ? "1" : "0",
            pendingTarget
        ];
        state = pendingTarget === "window" ? "picking" : "recording";
        recorderProc.running = true;
    }

    function stopRecording() {
        countdownTimer.stop();
        if (!recorderProc.running) {
            state = "idle";
            floatingPillVisible = false;
            elapsedSeconds = 0;
            return;
        }
        // SIGINT lets the recorder finalize the output file.
        Quickshell.execDetached([
            "sh", "-c",
            "pkill -INT -f 'gpu-screen-recorder|wl-screenrec|wf-recorder' >/dev/null 2>&1 || true"
        ]);
    }

    function _notifyRecordingSaved(filePath) {
        const target = (filePath || "").trim();
        if (!target) return;
        lastRecordedFile = target;
        notifyProc.running = false;
        notifyProc.command = [
            "sh", "-c",
            "sleep 0.25; " +
            "if [ -f \"$1\" ]; then " +
            "  act=$(notify-send -a 'Screen Recorder' -i video-x-generic " +
            "    --action=open='Open in Dolphin' --wait " +
            "    'Screen recording saved' \"$(basename \"$1\")\" 2>/dev/null); " +
            "  if [ \"$act\" = 'open' ]; then " +
            "    if command -v dolphin >/dev/null 2>&1; then dolphin --select \"$1\" >/dev/null 2>&1 & " +
            "    else xdg-open \"$(dirname \"$1\")\" >/dev/null 2>&1 & fi; " +
            "  fi; " +
            "fi",
            "sh", target
        ];
        notifyProc.running = true;
    }

    Timer {
        id: countdownTimer
        interval: 1000
        repeat: true
        onTriggered: {
            if (root.countdownRemaining > 1) {
                root.countdownRemaining -= 1;
            } else {
                root.beginActualRecording();
            }
        }
    }

    Timer {
        id: elapsedTickTimer
        interval: 1000
        repeat: true
        running: root.state === "recording"
        onTriggered: root.elapsedSeconds += 1
    }

    // Active recorder process
    Process {
        id: recorderProc
        stderr: SplitParser {
            onRead: (line) => {
                // GPU Screen Recorder emits FPS reports after capture starts.
                if (root.isPicking && line.indexOf("update fps:") !== -1)
                    root.state = "recording";
            }
        }
        stdout: SplitParser {
            onRead: (line) => {
                const s = line.trim();
                if (s.indexOf("FILE=") === 0) {
                    root.activeOutputFile = s.slice(5);
                } else if (s.indexOf("BACKEND=") === 0) {
                    root.activeBackend = s.slice(8);
                } else if (s.indexOf("ERR=") === 0) {
                    root.statusNote = s.slice(4);
                }
            }
        }
        onExited: (code) => {
            const saved = root.activeOutputFile;
            root.activeOutputFile = "";
            root.pendingTarget = "";
            const wasRecording = (root.state === "recording");
            root.state = "idle";
            root.floatingPillVisible = false;
            root.elapsedSeconds = 0;

            if (wasRecording && saved !== "" && root.statusNote === "") {
                root._notifyRecordingSaved(saved);
            } else if (root.statusNote !== "") {
                root.floatingPillVisible = true;
                root.state = "setup";
            }
        }
    }

    Process { id: notifyProc }
}
