// services/TimeService.qml
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../config"

Singleton {
    id: root

    // Keep this bound to Config.use24Hour.
    property bool use24Hour: Config.use24Hour
    property string timeZone: Config.system.timeZone || "Europe/Moscow"
    property date now: new Date()

    function cleanPlainText(raw) {
        return String(raw || "")
            .replace(/\x1b\[[0-9;]*[A-Za-z]/g, "")
            .trim();
    }

    Timer {
        interval: 15000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.now = new Date()
    }

    onUse24HourChanged: {
        if (Config.use24Hour !== use24Hour) {
            Config.use24Hour = use24Hour;
            Config.save();
        }
    }

    onTimeZoneChanged: {
        const cleaned = cleanPlainText(timeZone).replace(/[}{]/g, "");
        if (timeZone !== cleaned) {
            timeZone = cleaned;
            return;
        }
        if (Config.system && Config.system.timeZone !== cleaned) {
            Config.system.timeZone = cleaned;
            Config.save();
        }
        applyUserEnvTz(cleaned);
    }

    Process {
        id: tzLookupProc
        command: [
            "sh", "-c",
            "tz=$(timedatectl show -p Timezone --value 2>/dev/null | tr -d '\\r\\n'); " +
            "if [ -n \"$tz\" ]; then printf '%s\\n' \"$tz\"; " +
            "else curl -fsS --max-time 4 'http://ip-api.com/line/?fields=timezone' 2>/dev/null | head -n1; fi"
        ]
        stdout: SplitParser {
            onRead: (line) => {
                const cleaned = root.cleanPlainText(line);
                if (cleaned.length > 0 && cleaned.indexOf("/") !== -1) {
                    root.timeZone = cleaned;
                }
            }
        }
    }

    Component.onCompleted: tzLookupProc.running = true

    function applyUserEnvTz(tz) {
        if (!tz) return;
        envTzProc.running = false;
        envTzProc.command = [
            "sh", "-c",
            "mkdir -p \"$HOME/.config/environment.d\" && printf 'TZ=%s\\n' \"$1\" > \"$HOME/.config/environment.d/timezone.conf\"; " +
            "if command -v hyprctl >/dev/null 2>&1; then hyprctl setenv TZ \"$1\" >/dev/null 2>&1 || true; fi",
            "sh", tz
        ];
        envTzProc.running = true;
    }

    Process {
        id: envTzProc
    }

    function _tzHoursMinutes(dateObj) {
        const d = dateObj || now;
        try {
            const parts = new Intl.DateTimeFormat("en-GB", {
                timeZone: root.timeZone,
                hour: "2-digit",
                minute: "2-digit",
                hourCycle: "h23"
            }).formatToParts(d);
            let h = -1, m = -1;
            for (let i = 0; i < parts.length; ++i) {
                if (parts[i].type === "hour") h = parseInt(parts[i].value, 10);
                else if (parts[i].type === "minute") m = parseInt(parts[i].value, 10);
            }
            if (!isNaN(h) && !isNaN(m) && h >= 0 && m >= 0) {
                return { h: h % 24, m: m };
            }
        } catch (e) {}
        return { h: d.getHours(), m: d.getMinutes() };
    }

    function formatClockTime(dateObj) {
        const hm = _tzHoursMinutes(dateObj);
        return root.use24Hour ? formatTime24(hm.h, hm.m) : formatTime12(hm.h, hm.m);
    }

    function formatLockTime(dateObj) {
        const hm = _tzHoursMinutes(dateObj);
        if (root.use24Hour) {
            return formatTime24(hm.h, hm.m);
        }
        const h12 = hm.h % 12 === 0 ? 12 : (hm.h % 12);
        const mm = hm.m < 10 ? ("0" + hm.m) : ("" + hm.m);
        return h12 + ":" + mm;
    }

    function formatClockDate(dateObj) {
        const d = dateObj || now;
        try {
            const parts = new Intl.DateTimeFormat("en-GB", {
                timeZone: root.timeZone,
                weekday: "short",
                day: "numeric",
                month: "short"
            }).formatToParts(d);
            let wk = "", day = "", mon = "";
            for (let i = 0; i < parts.length; ++i) {
                if (parts[i].type === "weekday") wk = parts[i].value;
                else if (parts[i].type === "day") day = parts[i].value;
                else if (parts[i].type === "month") mon = parts[i].value;
            }
            if (wk && day && mon) return wk + ", " + day + " " + mon;
        } catch (e) {}
        return Qt.formatDateTime(d, "ddd, d MMM");
    }

    function formatTime12(h24, m) {
        const h = h24 % 12 === 0 ? 12 : (h24 % 12);
        const mm = m < 10 ? ("0" + m) : ("" + m);
        const ampm = h24 >= 12 ? "PM" : "AM";
        return h + ":" + mm + " " + ampm;
    }

    function formatTime24(h24, m) {
        const hh = h24 < 10 ? ("0" + h24) : ("" + h24);
        const mm = m < 10 ? ("0" + m) : ("" + m);
        return hh + ":" + mm;
    }

    function formatTime(h24, m) {
        return use24Hour ? formatTime24(h24, m) : formatTime12(h24, m);
    }

    function formatRange(startH, startM, endH, endM) {
        return formatTime(startH, startM) + " – " + formatTime(endH, endM);
    }

    function isInWindow(startH, startM, endH, endM) {
        const startMin = startH * 60 + startM;
        const endMin = endH * 60 + endM;
        if (startMin === endMin) return false;
        const cur = new Date();
        const nowMin = cur.getHours() * 60 + cur.getMinutes();
        return startMin < endMin
            ? (nowMin >= startMin && nowMin < endMin)
            : (nowMin >= startMin || nowMin < endMin);
    }
}
