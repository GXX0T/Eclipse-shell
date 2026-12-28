// services/BatteryService.qml

pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../config"

Singleton {
    id: root

    property bool hasBattery: false
    property bool hasPowerProfiles: true
    property int percentage: 0
    property bool charging: false
    property bool pluggedIn: false
    property string timeEstimateText: ""

    // Simulated battery mode for desktop testing.

    property bool debugFakeBattery: false
    property int debugFakePercentage: 78
    property bool debugFakeCharging: false
    property string debugFakeEstimate: "Until 11:45 PM"

    property bool batteryPercentageInBar: Config.battery?.batteryPercentageInBar ?? true
    property bool batterySaverEnabled: Config.battery?.batterySaverEnabled ?? false
    property string batterySaverMode: Config.battery?.batterySaverMode || "standard"
    property bool batterySaverScheduleEnabled: Config.battery?.batterySaverScheduleEnabled ?? true
    property int batterySaverThreshold: Config.battery?.batterySaverThreshold ?? 20
    property string powerProfile: Config.battery?.powerProfile || "balanced"

    readonly property string batterySaverSubtitle: {
        if (batterySaverEnabled) {
            return batterySaverMode === "extreme" ? "Extreme Battery Saver on" : "On";
        }
        if (batterySaverScheduleEnabled) return "Will turn on at " + batterySaverThreshold + "%";
        return "Off";
    }

    IpcHandler {
        target: "battery"
        function setFake(pct: int, charging: bool): void {
            root.debugFakeBattery = true;
            root.debugFakePercentage = Math.max(0, Math.min(100, pct));
            root.debugFakeCharging = charging;
            root.debugFakeEstimate = charging ? "Charging • 32 min until full" : "Until 11:45 PM";
            root.refresh();
        }
        function clearFake(): void {
            root.debugFakeBattery = false;
            root.refresh();
        }
    }

    onBatteryPercentageInBarChanged: {
        if (Config.battery && Config.battery.batteryPercentageInBar !== batteryPercentageInBar) {
            Config.battery.batteryPercentageInBar = batteryPercentageInBar;
            Config.save();
        }
    }

    onBatterySaverEnabledChanged: {
        if (Config.battery && Config.battery.batterySaverEnabled !== batterySaverEnabled) {
            Config.battery.batterySaverEnabled = batterySaverEnabled;
            Config.save();
        }
        applyBatterySaverEffects(batterySaverEnabled);
    }

    onBatterySaverModeChanged: {
        if (Config.battery && Config.battery.batterySaverMode !== batterySaverMode) {
            Config.battery.batterySaverMode = batterySaverMode;
            Config.save();
        }
        if (batterySaverEnabled) {
            applyBatterySaverEffects(true);
        }
    }

    onBatterySaverScheduleEnabledChanged: {
        if (Config.battery && Config.battery.batterySaverScheduleEnabled !== batterySaverScheduleEnabled) {
            Config.battery.batterySaverScheduleEnabled = batterySaverScheduleEnabled;
            Config.save();
        }
    }

    onBatterySaverThresholdChanged: {
        if (Config.battery && Config.battery.batterySaverThreshold !== batterySaverThreshold) {
            Config.battery.batterySaverThreshold = batterySaverThreshold;
            Config.save();
        }
    }

    function applyBatterySaverEffects(active) {
        if (active) {
            if (hasPowerProfiles) setPowerProfile("power-saver");
            if (!DisplayService.darkTheme) DisplayService.darkTheme = true;

            const isExtreme = (batterySaverMode === "extreme");
            if (isExtreme) {
                Config.modes.dndEnabled = true;
                Config.save();
            }

            saverEffectsProc.running = false;
            saverEffectsProc.command = [
                "sh", "-c",
                "if command -v hyprctl >/dev/null 2>&1; then " +
                "  if [ \"$1\" = \"1\" ]; then " +
                "    hyprctl --batch 'keyword decoration:blur:enabled false; keyword animations:enabled false' >/dev/null 2>&1 || true; " +
                "  else " +
                "    hyprctl --batch 'keyword decoration:blur:enabled true; keyword animations:enabled true' >/dev/null 2>&1 || true; " +
                "  fi; " +
                "fi",
                "sh", isExtreme ? "1" : "0"
            ];
            saverEffectsProc.running = true;
        } else {
            if (hasPowerProfiles && powerProfile === "power-saver") {
                setPowerProfile("balanced");
            }
            saverEffectsProc.running = false;
            saverEffectsProc.command = [
                "sh", "-c",
                "if command -v hyprctl >/dev/null 2>&1; then " +
                "  hyprctl --batch 'keyword decoration:blur:enabled true; keyword animations:enabled true' >/dev/null 2>&1 || true; " +
                "fi"
            ];
            saverEffectsProc.running = true;
        }
    }

    function setPowerProfile(profile) {
        if (!profile) return;
        powerProfile = profile;
        if (Config.battery && Config.battery.powerProfile !== profile) {
            Config.battery.powerProfile = profile;
            Config.save();
        }
        applyProfileProc.running = false;
        applyProfileProc.command = [
            "sh", "-c",
            "if command -v powerprofilesctl >/dev/null 2>&1; then " +
            "  powerprofilesctl set \"$1\" >/dev/null 2>&1 || true; " +
            "elif [ -w /sys/firmware/acpi/platform_profile ]; then " +
            "  printf '%s' \"$1\" > /sys/firmware/acpi/platform_profile 2>/dev/null || true; " +
            "elif command -v cpupower >/dev/null 2>&1; then " +
            "  GOV=\"schedutil\"; [ \"$1\" = \"performance\" ] && GOV=\"performance\"; [ \"$1\" = \"power-saver\" ] && GOV=\"powersave\"; " +
            "  cpupower frequency-set -g \"$GOV\" >/dev/null 2>&1 || true; " +
            "fi",
            "sh", profile
        ];
        applyProfileProc.running = true;
    }

    function refresh() {
        if (pollProc.running) return;
        pollProc.buffer = "";
        pollProc.running = true;
    }

    Process {
        id: applyProfileProc
    }

    Process {
        id: saverEffectsProc
    }

    Process {
        id: pollProc
        property string buffer: ""

        command: [
            "sh", "-c",
            "python3 -c '\n" +
            "import os, glob, json, subprocess, datetime\n" +
            "bats = sorted(glob.glob(\"/sys/class/power_supply/BAT*\"))\n" +
            "has_bat = len(bats) > 0\n" +
            "pct = 0\n" +
            "charging = False\n" +
            "plugged = False\n" +
            "est = \"No battery detected\"\n" +
            "if has_bat:\n" +
            "  b = bats[0]\n" +
            "  def read_int(name):\n" +
            "    p = os.path.join(b, name)\n" +
            "    if os.path.exists(p):\n" +
            "      try: return int(open(p).read().strip())\n" +
            "      except Exception: pass\n" +
            "    return None\n" +
            "  def read_str(name):\n" +
            "    p = os.path.join(b, name)\n" +
            "    if os.path.exists(p):\n" +
            "      try: return open(p).read().strip()\n" +
            "      except Exception: pass\n" +
            "    return \"\"\n" +
            "  cap = read_int(\"capacity\")\n" +
            "  if cap is not None: pct = max(0, min(100, cap))\n" +
            "  status = read_str(\"status\")\n" +
            "  charging = (status == \"Charging\")\n" +
            "  plugged = status in (\"Charging\", \"Full\", \"Not charging\")\n" +
            "  now_e = read_int(\"energy_now\") or read_int(\"charge_now\")\n" +
            "  full_e = read_int(\"energy_full\") or read_int(\"charge_full\")\n" +
            "  pwr = read_int(\"power_now\") or read_int(\"current_now\")\n" +
            "  est = \"\"\n" +
            "  if pwr and pwr > 0 and now_e is not None:\n" +
            "    if status == \"Discharging\":\n" +
            "      hrs = now_e / float(pwr)\n" +
            "      if 0.05 <= hrs <= 72:\n" +
            "        target = datetime.datetime.now() + datetime.timedelta(hours=hrs)\n" +
            "        est = \"Until \" + target.strftime(\"%-I:%M %p\")\n" +
            "    elif status == \"Charging\" and full_e and full_e > now_e:\n" +
            "      mins = int(((full_e - now_e) / float(pwr)) * 60)\n" +
            "      if 1 <= mins <= 1440:\n" +
            "        h, m = divmod(mins, 60)\n" +
            "        est = \"Charging • \" + (f\"{h} hr {m} min\" if h else f\"{m} min\") + \" until full\"\n" +
            "  if not est:\n" +
            "    est = \"Charging\" if charging else (\"Plugged in\" if plugged else \"\")\n" +
            "prof = \"\"\n" +
            "has_prof = False\n" +
            "try:\n" +
            "  out = subprocess.check_output([\"powerprofilesctl\", \"get\"], stderr=subprocess.DEVNULL).decode().strip()\n" +
            "  if out:\n" +
            "    prof = out\n" +
            "    has_prof = True\n" +
            "except Exception:\n" +
            "  if os.path.exists(\"/sys/firmware/acpi/platform_profile\"):\n" +
            "    try:\n" +
            "      prof = open(\"/sys/firmware/acpi/platform_profile\").read().strip()\n" +
            "      has_prof = len(prof) > 0\n" +
            "    except Exception: pass\n" +
            "  elif os.path.exists(\"/sys/devices/system/cpu/cpu0/cpufreq/scaling_governor\"):\n" +
            "    has_prof = True\n" +
            "    try:\n" +
            "      gov = open(\"/sys/devices/system/cpu/cpu0/cpufreq/scaling_governor\").read().strip()\n" +
            "      prof = \"performance\" if gov == \"performance\" else (\"power-saver\" if gov == \"powersave\" else \"balanced\")\n" +
            "    except Exception: pass\n" +
            "print(json.dumps(dict(hasBattery=has_bat, hasPowerProfiles=has_prof, percentage=pct, charging=charging, pluggedIn=plugged, estimate=est, profile=prof)))\n" +

            "'"
        ]
        stdout: SplitParser {
            splitMarker: ""
            onRead: (chunk) => pollProc.buffer += chunk
        }
        onExited: (code) => {
            if (code !== 0 || pollProc.buffer.trim() === "") return;
            try {
                const d = JSON.parse(pollProc.buffer);
                if (!d.hasBattery && root.debugFakeBattery) {
                    root.hasBattery = true;
                    root.percentage = root.debugFakePercentage;
                    root.charging = root.debugFakeCharging;
                    root.pluggedIn = root.debugFakeCharging;
                    root.timeEstimateText = root.debugFakeEstimate;
                } else {
                    root.hasBattery = !!d.hasBattery;
                    root.percentage = d.percentage ?? 0;
                    root.charging = !!d.charging;
                    root.pluggedIn = !!d.pluggedIn;
                    root.timeEstimateText = d.estimate ?? "";
                }
                root.hasPowerProfiles = !!d.hasPowerProfiles;
                if ((!Config.battery || !Config.battery.powerProfile) &&
                    d.profile && (d.profile === "performance" || d.profile === "balanced" || d.profile === "power-saver")) {
                    root.powerProfile = d.profile;
                }
            } catch (e) {
                console.warn("[BatteryService] Parse error:", e);
            }
        }
    }

    Timer {
        interval: 30000
        running: true
        repeat: true
        onTriggered: root.refresh()
    }
    Component.onCompleted: refresh()
}
