// services/DisplayService.qml

pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../config"

Singleton {
    id: root

    property var monitors: []
    property real brightness: Config.display.brightness ?? 0.95
    property bool hasBacklight: false
    property bool enhancedHdr: Config.display.enhancedHdr ?? false
    property bool alwaysOnDisplay: Config.display.alwaysOnDisplay ?? true
    property string aodMode: Config.display.aodMode || "blackout"
    property string lockScreenClockStyle: Config.display.lockScreenClockStyle ?? "default"
    property string lockScreenClockColor: Config.display.lockScreenClockColor ?? ""
    property string lockScreenClockSize: Config.display.lockScreenClockSize ?? "large"
    property int screenTimeoutSeconds: Config.display.screenTimeoutSeconds ?? 120
    property bool darkTheme: Config.display.darkTheme ?? true
    property string darkThemeSchedule: Config.display.darkThemeSchedule ?? "never"
    property real fontScale: Config.display.fontScale ?? 1.0
    property real displayScale: Config.display.displayScale ?? 1.0
    property bool boldText: Config.display.boldText ?? false
    property bool outlineText: Config.display.outlineText ?? false
    property string navigationMode: Config.display.navigationMode ?? "gesture"

    property bool nightLightEnabled: Config.display.nightLightEnabled ?? false
    property int nightLightTemp: Config.display.nightLightTemp ?? 4200
    property string nightLightSchedule: Config.display.nightLightSchedule ?? "never"
    property int nightLightStartHour: Config.display.nightLightStartHour ?? 0
    property int nightLightStartMinute: Config.display.nightLightStartMinute ?? 0
    property int nightLightEndHour: Config.display.nightLightEndHour ?? 6
    property int nightLightEndMinute: Config.display.nightLightEndMinute ?? 0

    property bool darkThemeScheduleEnabled: Config.display.darkThemeScheduleEnabled ?? false
    property int darkThemeStartHour: Config.display.darkThemeStartHour ?? 21
    property int darkThemeStartMinute: Config.display.darkThemeStartMinute ?? 0
    property int darkThemeEndHour: Config.display.darkThemeEndHour ?? 7
    property int darkThemeEndMinute: Config.display.darkThemeEndMinute ?? 0
    property bool _lastDarkThemeScheduled: false

    property var knownMonitorsByName: ( {}
    )

    property string lockScreenText: Config.display.lockScreenText ?? ""
    property string primaryMonitor: Config.display.primaryMonitor ?? ""

    // Maps 0.0..1.0 slider intensity <-> 6000K..2500K color temperature

    readonly property real nightLightIntensity: Math.max(0.0, Math.min(1.0, (6000 - nightLightTemp) / 3500.0))
    property bool _lastNightLightScheduled: false
    property string nightLightBackend: ""

    function setNightLightIntensity(val) {
        const clamped = Math.max(0.0, Math.min(1.0, val));
        nightLightTemp = Math.round(6000 - clamped * 3500);
    }

    function formatTime12(h24, m) {
        const h = h24 % 12 === 0 ? 12 : (h24 % 12);
        const mm = m < 10 ? ("0" + m) : ("" + m);
        const ampm = h24 >= 12 ? "PM" : "AM";
        return h + ":" + mm + " " + ampm;
    }

    function isNowInNightLightWindow() {
        const startMin = nightLightStartHour * 60 + nightLightStartMinute;
        const endMin = nightLightEndHour * 60 + nightLightEndMinute;
        if (startMin === endMin) return false;
        const now = new Date();
        const nowMin = now.getHours() * 60 + now.getMinutes();
        return startMin < endMin
        ? (nowMin >= startMin && nowMin < endMin)
        : (nowMin >= startMin || nowMin < endMin);
    }

    function evaluateDarkThemeSchedule(forceSync) {
        if (!darkThemeScheduleEnabled) {
            _lastDarkThemeScheduled = false;
            return;
        }
        const inWindow = TimeService.isInWindow(darkThemeStartHour, darkThemeStartMinute, darkThemeEndHour, darkThemeEndMinute);
        if (forceSync || inWindow !== _lastDarkThemeScheduled) {
            _lastDarkThemeScheduled = inWindow;
            darkTheme = inWindow;
        }
    }

    onDarkThemeScheduleEnabledChanged: {
        if (Config.display.darkThemeScheduleEnabled !== darkThemeScheduleEnabled) {
            Config.display.darkThemeScheduleEnabled = darkThemeScheduleEnabled;
            Config.save();
        }
        evaluateDarkThemeSchedule(true);
    }
    onDarkThemeStartHourChanged: {
        if (Config.display.darkThemeStartHour !== darkThemeStartHour) {
            Config.display.darkThemeStartHour = darkThemeStartHour;
            Config.save();
        }
        evaluateDarkThemeSchedule(true);
    }
    onDarkThemeStartMinuteChanged: {
        if (Config.display.darkThemeStartMinute !== darkThemeStartMinute) {
            Config.display.darkThemeStartMinute = darkThemeStartMinute;
            Config.save();
        }
        evaluateDarkThemeSchedule(true);
    }
    onDarkThemeEndHourChanged: {
        if (Config.display.darkThemeEndHour !== darkThemeEndHour) {
            Config.display.darkThemeEndHour = darkThemeEndHour;
            Config.save();
        }
        evaluateDarkThemeSchedule(true);
    }
    onDarkThemeEndMinuteChanged: {
        if (Config.display.darkThemeEndMinute !== darkThemeEndMinute) {
            Config.display.darkThemeEndMinute = darkThemeEndMinute;
            Config.save();
        }
        evaluateDarkThemeSchedule(true);
    }

    onNightLightStartHourChanged: {
        if (Config.display.nightLightStartHour !== nightLightStartHour) {
            Config.display.nightLightStartHour = nightLightStartHour;
            Config.save();
        }
        evaluateNightLightSchedule(true);
    }
    onNightLightStartMinuteChanged: {
        if (Config.display.nightLightStartMinute !== nightLightStartMinute) {
            Config.display.nightLightStartMinute = nightLightStartMinute;
            Config.save();
        }
        evaluateNightLightSchedule(true);
    }
    onNightLightEndHourChanged: {
        if (Config.display.nightLightEndHour !== nightLightEndHour) {
            Config.display.nightLightEndHour = nightLightEndHour;
            Config.save();
        }
        evaluateNightLightSchedule(true);
    }
    onNightLightEndMinuteChanged: {
        if (Config.display.nightLightEndMinute !== nightLightEndMinute) {
            Config.display.nightLightEndMinute = nightLightEndMinute;
            Config.save();
        }
        evaluateNightLightSchedule(true);
    }

    function evaluateNightLightSchedule(forceSync) {
        const startMin = nightLightStartHour * 60 + nightLightStartMinute;
        const endMin = nightLightEndHour * 60 + nightLightEndMinute;
        if (startMin === endMin) {
            _lastNightLightScheduled = false;
            return;
        }
        const inWindow = isNowInNightLightWindow();
        if (forceSync || inWindow !== _lastNightLightScheduled) {
            _lastNightLightScheduled = inWindow;
            nightLightEnabled = inWindow;
        }
    }

    Process {
        id: applyLayoutProc
        onExited: refreshDelayTimer.restart()
    }

    function applyMonitorLayouts(layoutList) {
        if (!layoutList || layoutList.length === 0) return;

        // Normalize bounding box so top-leftmost coordinate is always (0, 0)

        let minX = Infinity;
        let minY = Infinity;
        for (let i = 0; i < layoutList.length; ++i) {
            if (layoutList[i].x < minX) minX = layoutList[i].x;
            if (layoutList[i].y < minY) minY = layoutList[i].y;
        }
        if (!isFinite(minX)) minX = 0;
        if (!isFinite(minY)) minY = 0;

        const luaLines = [
            "-- Auto-generated by Quickshell Display Settings",
            ""
        ];

        let touchOutput = "HDMI-A-2";
        let touchTransform = 0;
        let foundTouchOutput = false;

        for (let i = 0; i < layoutList.length; ++i) {
            const m = layoutList[i];
            const nx = Math.round(m.x - minX);
            const ny = Math.round(m.y - minY);
            const hzStr = (Math.abs(m.refreshRate - Math.round(m.refreshRate)) < 0.05)
            ? String(Math.round(m.refreshRate))
            : Number(m.refreshRate).toFixed(2);
            const modeStr = m.width + "x" + m.height + "@" + hzStr;
            const posStr = nx + "x" + ny;
            const scaleStr = Number(m.scale).toFixed(2);
            const rot = m.transform || 0;
            const hasMirror = m.mirrorOf && m.mirrorOf.length > 0 && m.mirrorOf !== m.name;

            if (m.isPrimary) {
                primaryMonitor = m.name;
            }

            if (m.name === "HDMI-A-2") {
                touchOutput = m.name;
                touchTransform = rot;
                foundTouchOutput = true;
            } else if (!foundTouchOutput && (m.isPrimary || rot !== 0)) {
                touchOutput = m.name;
                touchTransform = rot;
            }

            luaLines.push("hl.monitor({");
            luaLines.push("    output    = \"" + m.name + "\",");
            luaLines.push("    mode      = \"" + modeStr + "\",");
            luaLines.push("    position  = \"" + posStr + "\",");
            luaLines.push("    scale     = \"" + scaleStr + "\",");
            luaLines.push("    transform = " + rot + ",");
            if (hasMirror) {
                luaLines.push("    mirror    = \"" + m.mirrorOf + "\",");
            }
            luaLines.push("})");
            luaLines.push("");
        }

        luaLines.push("hl.device({");
        luaLines.push("    name      = \"hid-222a:0335\",");
        luaLines.push("    output    = \"" + touchOutput + "\",");
        luaLines.push("    transform = " + touchTransform + ",");
        luaLines.push("})");
        luaLines.push("");

        const luaBody = luaLines.join("\n");
        const script = "mkdir -p \"$HOME/.config/hypr\" && cat <<'EOF' > \"$HOME/.config/hypr/monitors.lua\"\n" + luaBody + "\nEOF\nhyprctl reload";
        applyLayoutProc.command = ["sh", "-c", script];
        applyLayoutProc.running = true;
    }

    Timer {
        id: refreshDelayTimer
        interval: 350
        onTriggered: root.refreshMonitors()
    }

    Timer {
        interval: 30000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.evaluateNightLightSchedule()
    }

    Timer {
        id: hyprsunsetSettleTimer
        interval: 150
        onTriggered: {
            if (root.nightLightBackend === "hyprsunset") {
                if (root.nightLightEnabled) {
                    Quickshell.execDetached(["hyprctl", "hyprsunset", "temperature", String(root.nightLightTemp)]);
                }
                if (!root.hasBacklight && root.brightness < 0.995) {
                    const pct = Math.round(5 + root.brightness * 95);
                    Quickshell.execDetached(["hyprctl", "hyprsunset", "gamma", String(pct)]);
                }
            }
        }
    }

    Timer {
        id: hyprsunsetStopTimer
        interval: 150
        onTriggered: {
            if (!root.nightLightEnabled && (root.hasBacklight || root.brightness >= 0.995)) {
                hyprsunsetDaemon.running = false;
                Quickshell.execDetached(["sh", "-c", "pkill -x hyprsunset >/dev/null 2>&1 || true"]);
            }
        }
    }

    readonly property string monitorsSummary: {
        if (!monitors || monitors.length === 0) return "Detecting displays...";
        if (monitors.length === 1) {
            const m = monitors[0];
            return (m.description || m.name) + " • " + m.width + "×" + m.height;
        }
        return monitors.length + " displays connected";
    }

    readonly property string screenTimeoutLabel: {
        const s = screenTimeoutSeconds;
        if (s <= 0) return "Never";
        if (s < 60) return "After " + s + " seconds of inactivity";
        const mins = Math.round(s / 60);
        return mins === 1 ? "After 1 minute of inactivity" : ("After " + mins + " minutes of inactivity");
    }

    readonly property string darkThemeSubtitle: {
        if (darkThemeSchedule === "custom") return "Turns on at custom schedule";
        if (darkThemeSchedule === "sunset") return "Turns on from sunset to sunrise";
        return darkTheme ? "Will never turn off automatically" : "Will never turn on automatically";
    }

    readonly property string nightLightSubtitle: {
        const startMin = nightLightStartHour * 60 + nightLightStartMinute;
        const endMin = nightLightEndHour * 60 + nightLightEndMinute;
        if (startMin === endMin) return nightLightEnabled ? "On" : "Off";
        if (nightLightEnabled) {
            return isNowInNightLightWindow()
            ? ("On until " + formatTime12(nightLightEndHour, nightLightEndMinute))
            : ("On • Scheduled " + formatTime12(nightLightStartHour, nightLightStartMinute) + " – " + formatTime12(nightLightEndHour, nightLightEndMinute));
        }
        return "Will turn on automatically at " + formatTime12(nightLightStartHour, nightLightStartMinute);
    }

    readonly property bool hasHdrSupport: {
        if (!monitors || monitors.length === 0) return false;
        for (let i = 0; i < monitors.length; ++i) {
            const m = monitors[i];
            if (m && (m.hdr === true || (m.colorManagementPreset && String(m.colorManagementPreset).toLowerCase().includes("hdr")))) {
                return true;
            }
        }
        return false;
    }

    onPrimaryMonitorChanged: {
        if (Config.display.primaryMonitor !== primaryMonitor) {
            Config.display.primaryMonitor = primaryMonitor;
            Config.save();
        }
    }

    onLockScreenTextChanged: {
        if (Config.display.lockScreenText !== lockScreenText) {
            Config.display.lockScreenText = lockScreenText;
            Config.save();
        }
    }

    onBrightnessChanged: {
        if (Math.abs((Config.display.brightness ?? 0.95) - brightness) > 0.005) {
            Config.display.brightness = brightness;
            Config.save();
        }
    }
    onEnhancedHdrChanged: {
        if (Config.display.enhancedHdr !== enhancedHdr) {
            Config.display.enhancedHdr = enhancedHdr;
            Config.save();
        }
    }
    onAlwaysOnDisplayChanged: {
        if (Config.display.alwaysOnDisplay !== alwaysOnDisplay) {
            Config.display.alwaysOnDisplay = alwaysOnDisplay;
            Config.save();
        }
    }
    onScreenTimeoutSecondsChanged: {
        if (Config.display.screenTimeoutSeconds !== screenTimeoutSeconds) {
            Config.display.screenTimeoutSeconds = screenTimeoutSeconds;
            Config.save();
        }
    }
    onDarkThemeChanged: {
        if (Config.display.darkTheme !== darkTheme) {
            Config.display.darkTheme = darkTheme;
            Config.save();
        }
    }
    onDarkThemeScheduleChanged: {
        if (Config.display.darkThemeSchedule !== darkThemeSchedule) {
            Config.display.darkThemeSchedule = darkThemeSchedule;
            Config.save();
        }
    }
    onFontScaleChanged: {
        if (Math.abs((Config.display.fontScale ?? 1.0) - fontScale) > 0.005) {
            Config.display.fontScale = fontScale;
            Config.save();
        }
    }
    onDisplayScaleChanged: {
        if (Math.abs((Config.display.displayScale ?? 1.0) - displayScale) > 0.005) {
            Config.display.displayScale = displayScale;
            Config.save();
        }
    }
    onBoldTextChanged: {
        if (Config.display.boldText !== boldText) {
            Config.display.boldText = boldText;
            Config.save();
        }
    }
    onOutlineTextChanged: {
        if (Config.display.outlineText !== outlineText) {
            Config.display.outlineText = outlineText;
            Config.save();
        }
    }
    onNavigationModeChanged: {
        if (Config.display.navigationMode !== navigationMode) {
            Config.display.navigationMode = navigationMode;
            Config.save();
        }
    }
    onNightLightEnabledChanged: {
        if (Config.display.nightLightEnabled !== nightLightEnabled) {
            Config.display.nightLightEnabled = nightLightEnabled;
            Config.save();
        }
        applyNightLight();
    }
    onNightLightTempChanged: {
        if (Config.display.nightLightTemp !== nightLightTemp) {
            Config.display.nightLightTemp = nightLightTemp;
            Config.save();
        }
        if (nightLightEnabled) applyNightLight();
    }
    onAodModeChanged: {
        if (Config.display.aodMode !== aodMode) {
            Config.display.aodMode = aodMode;
            Config.save();
        }
    }
    onLockScreenClockStyleChanged: {
        if (Config.display.lockScreenClockStyle !== lockScreenClockStyle) { Config.display.lockScreenClockStyle = lockScreenClockStyle; Config.save(); }
    }
    onLockScreenClockColorChanged: {
        if (Config.display.lockScreenClockColor !== lockScreenClockColor) { Config.display.lockScreenClockColor = lockScreenClockColor; Config.save(); }
    }
    onLockScreenClockSizeChanged: {
        if (Config.display.lockScreenClockSize !== lockScreenClockSize) { Config.display.lockScreenClockSize = lockScreenClockSize; Config.save(); }
    }

    function applyNightLight() {
        if (nightLightBackend === "hyprsunset") {
            if (nightLightEnabled) {
                hyprsunsetStopTimer.stop();
                if (!hyprsunsetDaemon.running) {
                    hyprsunsetDaemon.running = true;
                } else {
                    Quickshell.execDetached(["hyprctl", "hyprsunset", "temperature", String(nightLightTemp)]);
                }
            } else {
                Quickshell.execDetached(["hyprctl", "hyprsunset", "identity"]);
                hyprsunsetStopTimer.restart();
            }
        } else if (nightLightBackend === "gammastep") {
            if (nightLightEnabled) {
                Quickshell.execDetached(["sh", "-c", "pkill -x gammastep >/dev/null 2>&1; nohup gammastep -O " + nightLightTemp + " >/dev/null 2>&1 &"]);
            } else {
                Quickshell.execDetached(["sh", "-c", "pkill -x gammastep >/dev/null 2>&1 || true"]);
            }
        }
    }

    function setBrightness(val) {
        const clamped = Math.max(0.0, Math.min(1.0, val));
        brightness = clamped;
        const pct = Math.round(5 + clamped * 95);

        if (hasBacklight) {
            Quickshell.execDetached(["brightnessctl", "-q", "-c", "backlight", "set", pct + "%"]);
        } else if (nightLightBackend === "hyprsunset") {
            hyprsunsetStopTimer.stop();
            if (!hyprsunsetDaemon.running) {
                hyprsunsetDaemon.running = true;
            } else {
                Quickshell.execDetached(["hyprctl", "hyprsunset", "gamma", String(pct)]);
            }
        }
    }

    function refreshMonitors() {
        monitorsProc.buf = "";
        monitorsProc.running = true;
    }

    Process {
        id: hyprsunsetDaemon
        command: ["hyprsunset"]
        running: root.nightLightBackend === "hyprsunset" && (root.nightLightEnabled || (!root.hasBacklight && root.brightness < 0.995))
        onStarted: hyprsunsetSettleTimer.restart()
    }

    Process {
        id: nlBackendProbe
        command: ["sh", "-c", "if command -v hyprsunset >/dev/null 2>&1; then echo hyprsunset; elif command -v gammastep >/dev/null 2>&1; then echo gammastep; fi"]
        stdout: SplitParser {
            onRead: (line) => {
                const t = line.trim();
                if (t.length > 0) root.nightLightBackend = t;
            }
        }
        onExited: {
            if (root.nightLightEnabled && root.nightLightBackend !== "") {
                root.applyNightLight();
            }
        }
    }

    Process {
        id: monitorsProc
        command: ["hyprctl", "monitors", "all", "-j"]
        property string buf: ""
        stdout: SplitParser {
            onRead: (line) => {
                monitorsProc.buf += line;
            }
        }
        onExited: {
            try {
                const parsed = JSON.parse(monitorsProc.buf);
                if (Array.isArray(parsed)) {
                    root.monitors = parsed;
                }
            } catch (e) {}
            monitorsProc.buf = "";
        }
    }

    Process {
        id: backlightProbeProc
        command: ["sh", "-c", "if command -v brightnessctl >/dev/null 2>&1 && [ -n '$(brightnessctl -l -c backlight 2>/dev/null)' ]; then echo 1; brightnessctl -m -c backlight 2>/dev/null | cut -d, -f4 | tr -d '%'; else echo 0; fi"]
        property var lines: []
        stdout: SplitParser {
            onRead: (line) => {
                const t = line.trim();
                if (t.length > 0) backlightProbeProc.lines.push(t);
            }
        }
        onExited: {
            if (lines.length >= 1 && lines[0] === "1") {
                root.hasBacklight = true;
                if (lines.length >= 2) {
                    const pct = parseInt(lines[1], 10);
                    if (!isNaN(pct) && pct > 0) root.brightness = pct / 100.0;
                }
            } else {
                root.hasBacklight = false;
            }
            lines = [];
        }
    }
    Component.onCompleted: {
        refreshMonitors();
        backlightProbeProc.running = true;
        nlBackendProbe.running = true;
        if (nightLightEnabled) applyNightLight();
    }
}
