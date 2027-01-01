// services/NotificationService.qml

pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import "../config"
Singleton {
    id: root

    readonly property string appRulesFilePath: Quickshell.shellDir + "/app_notification_rules.json"
    // Map keyed by normalized app key: enabled, popup, lockScreen.
    property var appNotificationRules: ({})
    property bool _appRulesLoaded: false

    FileView {
        id: appRulesFile
        path: root.appRulesFilePath
        blockLoading: true
    }

    Timer {
        id: saveAppRulesDebounce
        interval: 200
        onTriggered: {
            if (!root._appRulesLoaded) return;
            appRulesFile.setText(JSON.stringify(root.appNotificationRules || {}, null, 2));
        }
    }

    function normalizeAppRuleKey(appItemOrName, desktopEntryHint) {
        let raw = "";
        if (typeof appItemOrName === "string") {
            raw = appItemOrName;
        } else if (appItemOrName) {
            raw = appItemOrName.id || appItemOrName.desktopEntry || appItemOrName.name || appItemOrName.appName || "";
        }
        return String(raw || desktopEntryHint || "").replace(/\.desktop$/i, "").trim().toLowerCase();
    }

    function getAppNotificationRule(appItemOrName, desktopEntryHint) {
        const key = normalizeAppRuleKey(appItemOrName, desktopEntryHint);
        const existing = key ? root.appNotificationRules[key] : null;
        if (existing) {
            return {
                enabled: existing.enabled !== false,
                popup: existing.popup !== false,
                lockScreen: existing.lockScreen !== false
            };
        }
        return { enabled: true, popup: true, lockScreen: true };
    }

    function setAppNotificationRule(appItemOrName, patch) {
        const key = normalizeAppRuleKey(appItemOrName, "");
        if (!key) return;
        const current = getAppNotificationRule(appItemOrName, "");
        const nextMap = Object.assign({}, root.appNotificationRules);
        nextMap[key] = Object.assign({}, current, patch || {});
        root.appNotificationRules = nextMap;
        saveAppRulesDebounce.restart();
    }

    function resolveAppRule(appName, desktopEntry) {
        const byEntry = desktopEntry ? root.appNotificationRules[normalizeAppRuleKey(desktopEntry, "")] : null;
        if (byEntry) return byEntry;
        const byName = appName ? root.appNotificationRules[normalizeAppRuleKey(appName, "")] : null;
        if (byName) return byName;
        return null;
    }

    function isAppNotificationAllowed(appName, desktopEntry) {
        const rule = resolveAppRule(appName, desktopEntry);
        return rule ? rule.enabled !== false : true;
    }

    function isAppPopupAllowed(appName, desktopEntry) {
        const rule = resolveAppRule(appName, desktopEntry);
        if (!rule) return true;
        return rule.enabled !== false && rule.popup !== false;
    }

    function isAppLockScreenAllowed(appName, desktopEntry) {
        const rule = resolveAppRule(appName, desktopEntry);
        if (!rule) return true;
        return rule.enabled !== false && rule.lockScreen !== false;
    }

    function countRecentNotificationsForApp(appItemOrName) {
        const key = normalizeAppRuleKey(appItemOrName, "");
        const altName = (appItemOrName && typeof appItemOrName === "object" && appItemOrName.name)
            ? String(appItemOrName.name).toLowerCase().trim() : key;
        const list = root.history || [];
        let hits = 0;
        for (let i = 0; i < list.length; ++i) {
            const h = list[i];
            if (!h) continue;
            const hEntry = normalizeAppRuleKey(h.desktopEntry || "", "");
            const hName = normalizeAppRuleKey(h.appName || "", "");
            if ((key && (hEntry === key || hName === key)) || (altName && hName === altName)) hits++;
        }
        return hits;
    }

    readonly property string historyFilePath: Quickshell.shellDir + "/notification_history.json"
    readonly property real retentionMs: 24 * 60 * 60 * 1000 // 24 hours

    property bool dndEnabled: Config.notifications.dndEnabled
    readonly property bool popupsSuppressed: root.dndEnabled || (GameService.active && !GameService.allowNotifications)
    readonly property bool gameModeMuted: GameService.active && !GameService.allowNotifications
    property bool soundEnabled: Config.notifications.soundEnabled
    property bool historyEnabled: Config.notifications.historyEnabled
    property bool allowSnoozing: Config.notifications.allowSnoozing
    property bool lockScreenEnabled: Config.notifications.lockScreenEnabled
    property string lockScreenStyle: Config.notifications.lockScreenStyle
    property bool lockScreenShowSensitive: Config.notifications.lockScreenShowSensitive
    property string notificationSound: Quickshell.shellDir + "/sounds/notification/pop.wav"
    readonly property string notificationSoundsDir: Quickshell.shellDir + "/sounds/notification"
    readonly property string selectedSoundCacheFile: Quickshell.env("HOME") + "/.cache/quickshell_notification_sound"
    property var availableNotificationSounds: []
    property double _lastNotifSoundMs: 0
    property var _lastNotifSoundId: null

    function formatSoundLabel(filePathOrName) {
        if (!filePathOrName) return "Default";
        const parts = String(filePathOrName).split("/");
        const file = parts[parts.length - 1] || "";
        const noExt = file.replace(/\.[^.]+$/, "");
        const spaced = noExt.replace(/[_-]+/g, " ").replace(/\s+/g, " ").trim();
        if (spaced.length === 0) return "Default";
        return spaced.charAt(0).toUpperCase() + spaced.slice(1);
    }

    function scanNotificationSounds() {
        if (scanSoundsProc.running) return;
        scanSoundsProc.buffer = [];
        scanSoundsProc.running = true;
    }

    Process {
        id: previewSoundProc
        command: ["pw-play", ""]
    }

    Process {
        id: notifSoundProc
        command: ["pw-play", ""]
    }

    function stopPreviewSound() {
        if (previewSoundProc.running) {
            previewSoundProc.running = false;
        }
    }

    function playNotificationSound(notificationId) {
        if (!Config.notifications.soundEnabled || root.popupsSuppressed || root.gameModeMuted) return;
        const now = Date.now();
        if (notificationId !== undefined && notificationId !== null
                && notificationId === _lastNotifSoundId
                && (now - _lastNotifSoundMs) < 2500) return;
        if ((now - _lastNotifSoundMs) < 800) return;
        _lastNotifSoundId = notificationId !== undefined ? notificationId : null;
        _lastNotifSoundMs = now;

        stopPreviewSound();
        notifSoundProc.running = false;
        notifSoundProc.command = ["pw-play", root.notificationSound];
        notifSoundProc.running = true;
    }

    function setNotificationSound(filePath, preview) {
        if (!filePath) return;
        notificationSound = filePath;
        Quickshell.execDetached([
            "sh", "-c",
            "mkdir -p \"$HOME/.cache\" && printf '%s' \"$1\" > \"$HOME/.cache/quickshell_notification_sound\"",
            "sh", filePath
        ]);
        if (preview) {
            previewSoundProc.running = false;
            previewSoundProc.command = ["pw-play", filePath];
            previewSoundProc.running = true;
        }
    }

    Process {
        id: loadSavedSoundProc
        command: [
            "sh", "-c",
            "if [ -f \"$1\" ]; then p=$(cat \"$1\"); [ -f \"$p\" ] && printf '%s\\n' \"$p\"; fi",
            "sh", root.selectedSoundCacheFile
        ]
        running: true
        stdout: SplitParser {
            onRead: (line) => {
                const p = line.trim();
                if (p.length > 0) root.notificationSound = p;
            }
        }
    }

    Process {
        id: scanSoundsProc
        property var buffer: []
        command: [
            "sh", "-c",
            "DIR=\"$1\"; [ -d \"$DIR\" ] || exit 0; " +
            "find \"$DIR\" -maxdepth 1 -type f \\( -iname '*.ogg' -o -iname '*.opus' -o -iname '*.wav' -o -iname '*.mp3' -o -iname '*.flac' \\) | sort",
            "sh", root.notificationSoundsDir
        ]
        stdout: SplitParser {
            onRead: (line) => {
                const p = line.trim();
                if (p.length === 0) return;
                scanSoundsProc.buffer.push({
                    path: p,
                    label: root.formatSoundLabel(p)
                });
            }
        }
        onExited: {
            const list = scanSoundsProc.buffer.slice();
            list.sort((a, b) => a.label.localeCompare(b.label));
            root.availableNotificationSounds = list;
            scanSoundsProc.buffer = [];
        }
    }

    property bool serverBooting: true
    property bool _historyLoaded: false

    property var activeToasts: []
    property var history: []
    property var lockNotifications: []
    property var shadeNotifications: []
    property var snoozedNotifications: []
    property int _nextNotifId: 10000
    property double nowMs: Date.now()

    function refreshClock() {
        nowMs = Date.now();
    }

    Timer {
        interval: 30000
        running: true
        repeat: true
        onTriggered: root.nowMs = Date.now()
    }

    onPopupsSuppressedChanged: {
        if (popupsSuppressed) {
            if (activeToasts.length > 0) activeToasts = [];
            if (notifSoundProc.running) notifSoundProc.running = false;
        }
    }

    Timer {
        id: snoozeWakeTimer
        interval: 15000
        running: root.snoozedNotifications.length > 0
        repeat: true
        onTriggered: root.processSnoozedNotifications()
    }

    readonly property int maxHistory: Config.notifications.maxHistory

    FileView {
        id: historyFile
        path: root.historyFilePath
        blockLoading: true
    }

    Timer {
        id: saveHistoryDebounce
        interval: 250
        onTriggered: {
            const cutoff = Date.now() - root.retentionMs;
            const serializable = [];
            for (let i = 0; i < root.history.length; ++i) {
                const item = root.history[i];
                const ts = item.timestamp || Date.now();
                if (ts < cutoff) continue;
                serializable.push( {
                    id: item.id,
                    appName: item.appName || "App",
                    desktopEntry: item.desktopEntry || "",
                    summary: item.summary || "",
                    body: item.body || "",
                    appIcon: item.appIcon || "",
                    image: item.image || "",
                    urgency: item.urgency ?? 1,
                    time: item.time || "",
                    timestamp: ts,
                    expired: true
                });
            }
            historyFile.setText(JSON.stringify(serializable, null, 2));
        }
    }

    function scheduleHistorySave() {
        if (!_historyLoaded) return;
        saveHistoryDebounce.restart();
    }

    function pruneExpiredHistory() {
        const cutoff = Date.now() - retentionMs;
        const filtered = history.filter(item => (item.timestamp || 0) >= cutoff);
        if (filtered.length !== history.length) {
            history = filtered;
            scheduleHistorySave();
        }
    }

    property bool dndScheduleEnabled: Config.modes.dndScheduleEnabled ?? false
    property int dndStartHour: Config.modes.dndStartHour ?? 23
    property int dndStartMinute: Config.modes.dndStartMinute ?? 0
    property int dndEndHour: Config.modes.dndEndHour ?? 7
    property int dndEndMinute: Config.modes.dndEndMinute ?? 0
    property bool _lastScheduledActive: false

    onDndScheduleEnabledChanged: {
        if (Config.modes.dndScheduleEnabled !== dndScheduleEnabled) {
            Config.modes.dndScheduleEnabled = dndScheduleEnabled;
            Config.save();
        }
        evaluateDndSchedule();
    }
    onDndStartHourChanged: {
        if (Config.modes.dndStartHour !== dndStartHour) {
            Config.modes.dndStartHour = dndStartHour;
            Config.save();
        }
        evaluateDndSchedule();
    }
    onDndStartMinuteChanged: {
        if (Config.modes.dndStartMinute !== dndStartMinute) {
            Config.modes.dndStartMinute = dndStartMinute;
            Config.save();
        }
        evaluateDndSchedule();
    }
    onDndEndHourChanged: {
        if (Config.modes.dndEndHour !== dndEndHour) {
            Config.modes.dndEndHour = dndEndHour;
            Config.save();
        }
        evaluateDndSchedule();
    }
    onDndEndMinuteChanged: {
        if (Config.modes.dndEndMinute !== dndEndMinute) {
            Config.modes.dndEndMinute = dndEndMinute;
            Config.save();
        }
        evaluateDndSchedule();
    }

    function formatScheduleTime(h, m) {
        const hh = h < 10 ? ("0" + h) : ("" + h);
        const mm = m < 10 ? ("0" + m) : ("" + m);
        return hh + ":" + mm;
    }

    function isMinuteInWindow(nowMin, startMin, endMin) {
        if (startMin === endMin) return false;
        if (startMin < endMin) {
            return nowMin >= startMin && nowMin < endMin;
        }
        return nowMin >= startMin || nowMin < endMin;
    }

    function evaluateDndSchedule() {
        if (!dndScheduleEnabled) {
            _lastScheduledActive = false;
            return;
        }
        const now = new Date();
        const nowMin = now.getHours() * 60 + now.getMinutes();
        const startMin = dndStartHour * 60 + dndStartMinute;
        const endMin = dndEndHour * 60 + dndEndMinute;
        const inWindow = isMinuteInWindow(nowMin, startMin, endMin);

        if (inWindow !== _lastScheduledActive) {
            _lastScheduledActive = inWindow;
            dndEnabled = inWindow;
            if (inWindow) activeToasts = [];
        }
    }

    Timer {
        interval: 30000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.evaluateDndSchedule()
    }

    Timer {
        interval: 15 * 60 * 1000
        running: true
        repeat: true
        onTriggered: root.pruneExpiredHistory()
    }

    Component.onCompleted: {
        try {
            const rawRules = appRulesFile.text().trim();
            if (rawRules.length > 0) {
                const parsedRules = JSON.parse(rawRules);
                if (parsedRules && typeof parsedRules === "object") root.appNotificationRules = parsedRules;
            }
        } catch (e) {}
        root._appRulesLoaded = true;
        if (historyEnabled) {
            try {
                const raw = historyFile.text().trim();
                if (raw.length > 0) {
                    const parsed = JSON.parse(raw);
                    if (Array.isArray(parsed)) {
                        const cutoff = Date.now() - retentionMs;
                        const restored = parsed
                        .filter(item => item && (item.timestamp || 0) >= cutoff)
                        .slice(0, maxHistory)
                        .map(item => ( {
                            id: item.id ?? 0,
                            appName: item.appName || "App",
                            desktopEntry: item.desktopEntry || "",
                            summary: item.summary || "",
                            body: item.body || "",
                            appIcon: item.appIcon || "",
                            image: item.image || "",
                            urgency: item.urgency ?? 1,
                            time: item.time || "",
                            timestamp: item.timestamp || Date.now(),
                            defaultAction: null,
                            actions: [],
                            hasInlineReply: false,
                            inlineReplyPlaceholder: "Reply...",
                            expired: true,
                            raw: null
                        }));
                        history = restored;
                        for (let i = 0; i < restored.length; ++i) {
                            const id = Number(restored[i].id);
                            if (Number.isFinite(id) && id >= root._nextNotifId) root._nextNotifId = id + 1;
                        }
                    }
                }
            } catch (e) {}
        }
        _historyLoaded = true;
        root.scanNotificationSounds();
    }
    onDndEnabledChanged: if (Config.notifications.dndEnabled !== dndEnabled) Config.notifications.dndEnabled = dndEnabled
    onSoundEnabledChanged: if (Config.notifications.soundEnabled !== soundEnabled) Config.notifications.soundEnabled = soundEnabled
    onHistoryEnabledChanged: {
        if (Config.notifications.historyEnabled !== historyEnabled) {
            Config.notifications.historyEnabled = historyEnabled;
        }
        if (!historyEnabled) {
            history = [];
            scheduleHistorySave();
        }
    }
    onAllowSnoozingChanged: {
        if (Config.notifications.allowSnoozing !== allowSnoozing) {
            Config.notifications.allowSnoozing = allowSnoozing;
        }
        if (!allowSnoozing) {
            // Clear inline snooze banners and restore any waiting snoozed entries
            const pending = snoozedNotifications.slice();
            snoozedNotifications = [];
            for (let i = 0; i < pending.length; ++i) {
                const entry = pending[i].entry;
                if (!entry || entry.expired) continue;
                const restored = Object.assign({}, entry, { snoozed: false });
                shadeNotifications = shadeNotifications.some(n => n.id === restored.id)
                    ? shadeNotifications.map(n => n.id === restored.id ? restored : n)
                    : [restored, ...shadeNotifications];
                if (!lockNotifications.some(n => n.id === restored.id)) {
                    lockNotifications = [restored, ...lockNotifications];
                }
            }
            flushSnoozedFromShade();
        }
    }
    onLockScreenEnabledChanged: if (Config.notifications.lockScreenEnabled !== lockScreenEnabled) Config.notifications.lockScreenEnabled = lockScreenEnabled
    onLockScreenStyleChanged: if (Config.notifications.lockScreenStyle !== lockScreenStyle) Config.notifications.lockScreenStyle = lockScreenStyle
    onLockScreenShowSensitiveChanged: if (Config.notifications.lockScreenShowSensitive !== lockScreenShowSensitive) Config.notifications.lockScreenShowSensitive = lockScreenShowSensitive

    Connections {
        target: Config.notifications
        function onDndEnabledChanged() {
            root.dndEnabled = Config.notifications.dndEnabled;
        }
        function onSoundEnabledChanged() {
            root.soundEnabled = Config.notifications.soundEnabled;
        }
        function onHistoryEnabledChanged() {
            root.historyEnabled = Config.notifications.historyEnabled;
        }
        function onAllowSnoozingChanged() {
            root.allowSnoozing = Config.notifications.allowSnoozing;
        }
        function onLockScreenEnabledChanged() {
            root.lockScreenEnabled = Config.notifications.lockScreenEnabled;
        }
        function onLockScreenStyleChanged() {
            root.lockScreenStyle = Config.notifications.lockScreenStyle;
        }
        function onLockScreenShowSensitiveChanged() {
            root.lockScreenShowSensitive = Config.notifications.lockScreenShowSensitive;
        }
    }

    // --- Shared App & Category Icon Resolution ---

    function lookupDesktopIconByName(appName, desktopEntryHint) {
        const apps = DesktopEntries.applications.values || [];
        const hintLower = (desktopEntryHint || "").toLowerCase().replace(/\.desktop$/, "");
        const nameLower = (appName || "").toLowerCase().trim();

        if (hintLower !== "") {
            for (let i = 0; i < apps.length; ++i) {
                const e = apps[i];
                if (!e || !e.icon) continue;
                const idLower = (e.id || "").toLowerCase().replace(/.desktop$/, "");
                if (idLower === hintLower || idLower.endsWith("." + hintLower)) {
                    return Quickshell.iconPath(e.icon, true);
                }
            }
        }
        if (nameLower !== "" && nameLower !== "app" && nameLower !== "notify-send") {
            for (let i = 0; i < apps.length; ++i) {
                const e = apps[i];
                if (!e || !e.icon) continue;
                const eName = (e.name || "").toLowerCase();
                const idLower = (e.id || "").toLowerCase().replace(/.desktop$/, "");
                if (eName === nameLower || idLower === nameLower || idLower.endsWith("." + nameLower)
                    || (nameLower.length >= 4 && (eName.includes(nameLower) || nameLower.includes(eName)))) {
                    return Quickshell.iconPath(e.icon, true);
                }
            }
        }
        return "";
    }
    function resolveAppIconSource(item) {
        if (!item) return "";
        const ico = item.appIcon || "";
        if (ico !== "") {
            if (ico.startsWith("file://") || ico.startsWith("image://") || ico.startsWith("/")) {
                return ico.startsWith("/") ? ("file://" + ico) : ico;
            }
            const themed = Quickshell.iconPath(ico, true);
            if (themed !== "") return themed;
        }
        return lookupDesktopIconByName(item.appName, item.desktopEntry || "");
    }
    function resolveCategorySvg(item) {
        if (!item) return Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("notifications_fill_24dp.svg"));
        const hay = ((item.appName || "") + " " + (item.summary || "") + " " + (item.body || "")).toLowerCase();
        if (hay.includes("screenshot") || hay.includes("hyprshot") || hay.includes("grim")) {
            return Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("photo_camera_24dp.svg"));
        }
        if (hay.includes("screen recording") || hay.includes("recording") || hay.includes("wf-recorder") || hay.includes("obs")) {
            return Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("movie_24dp.svg"));
        }
        if (hay.includes("battery") || hay.includes("power") || hay.includes("charger")) {
            return Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("battery_full_24dp.svg"));
        }
        if (hay.includes("update") || hay.includes("pacman") || hay.includes("yay")) {
            return Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("download_24dp.svg"));
        }
        return Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("notifications_fill_24dp.svg"));
    }
    function isScreenshotNotification(item) {
        if (!item) return false;
        const hay = (
            (item.appName || "") + " " +
            (item.desktopEntry || "") + " " +
            (item.summary || "") + " " +
            (item.body || "")
        ).toLowerCase();
        return hay.includes("screenshot") || hay.includes("hyprshot") || hay.includes("grim") || hay.includes("flameshot") || hay.includes("spectacle");
    }

    Timer {
        id: bootGraceTimer
        interval: 500
        running: true
        onTriggered: root.serverBooting = false
    }

    NotificationServer {
        id: server
        actionsSupported: true
        bodySupported: true
        bodyMarkupSupported: true
        imageSupported: true
        persistenceSupported: true
        inlineReplySupported: true
        function pushNotificationEntry(notification, isUpdate) {
            const rawActions = notification.actions ?? [];
            let defaultAct = null;
            const buttonActs = [];
            for (let i = 0; i < rawActions.length; ++i) {
                const act = rawActions[i];
                if (act.identifier === "default") {
                    defaultAct = act;
                } else {
                    buttonActs.push(act);
                }
            }
            if (!defaultAct && buttonActs.length === 1 && !notification.hasInlineReply) {
                defaultAct = buttonActs[0];
            }
            const hints = notification.hints ?? {};
            let rawImg = notification.image || hints["image-path"] || hints["image_path"] || "";
            let rawAppIcon = notification.appIcon || "";
            const isIconPath = rawImg !== "" && (
                (!rawImg.startsWith("/") && !rawImg.startsWith("file://") && !rawImg.startsWith("image://")) ||
                rawImg.includes("/share/icons/") ||
                rawImg.includes("/pixmaps/")
            );
            if (isIconPath) {
                if (rawAppIcon === "") {
                    rawAppIcon = rawImg;
                }
                rawImg = "";
            }
            const nowMs = Date.now();
            const assignedId = root._nextNotifId++;
            const entry = {
                id: assignedId,
                appName: notification.appName || "App",
                desktopEntry: notification.desktopEntry || hints["desktop-entry"] || "",
                summary: notification.summary || "",
                body: notification.body || "",
                appIcon: rawAppIcon,
                image: rawImg,
                urgency: notification.urgency,
                time: Qt.formatTime(new Date(nowMs), "HH:mm"),
                timestamp: nowMs,
                defaultAction: defaultAct,
                actions: buttonActs,
                hasInlineReply: notification.hasInlineReply ?? false,
                inlineReplyPlaceholder: notification.inlineReplyPlaceholder || "Reply...",
                expired: false,
                raw: notification
            };
            if (root.historyEnabled) {
                const cutoff = nowMs - root.retentionMs;
                const freshHistory = root.history.filter(h => (h.timestamp || 0) >= cutoff);
                const nextHistory = [entry, ...freshHistory];
                if (nextHistory.length > root.maxHistory) {
                    const dropped = nextHistory.slice(root.maxHistory);
                    for (let i = 0; i < dropped.length; ++i) {
                        if (dropped[i].raw && dropped[i].raw !== notification) {
                            dropped[i].raw.tracked = false;
                        }
                    }
                }
                root.history = nextHistory.slice(0, root.maxHistory);
                root.scheduleHistorySave();
            }
            const appAllowed = root.isAppNotificationAllowed(entry.appName, entry.desktopEntry);
            const popupAllowed = root.isAppPopupAllowed(entry.appName, entry.desktopEntry);
            const lockAllowed = root.isAppLockScreenAllowed(entry.appName, entry.desktopEntry);
            const isLowUrgency = (notification.urgency === NotificationUrgency.Low || Number(notification.urgency) === 0);
            entry.isSilent = isLowUrgency || !popupAllowed || Boolean(notification.resident) || root.isScreenshotNotification(entry);
            if (!root.serverBooting && appAllowed) {
                if (lockAllowed && !root.gameModeMuted && !entry.isSilent) {
                    root.lockNotifications = [entry, ...root.lockNotifications];
                }
                if (!root.gameModeMuted) {
                    root.shadeNotifications = [entry, ...root.shadeNotifications];
                }
                if (!root.popupsSuppressed && popupAllowed && !entry.isSilent) {
                    const filteredToasts = isUpdate
                        ? root.activeToasts.filter(t => t.raw !== notification)
                        : root.activeToasts;
                    root.activeToasts = [entry, ...filteredToasts];
                    if (!hints["suppress-sound"]) {
                        root.playNotificationSound(assignedId);
                    }
                }
            }
        }
        onNotification: (notification) => {
            notification.tracked = true;
            pushNotificationEntry(notification, false);

            notification.closed.connect((reason) => {
                root.activeToasts = root.activeToasts.filter(t => t.raw !== notification);
                root.lockNotifications = root.lockNotifications.filter(n => n.raw !== notification);
                root.markHistoryExpiredByRaw(notification);
            });

            let updateScheduled = false;
            function scheduleReplacementPush() {
                if (updateScheduled) return;
                updateScheduled = true;
                Qt.callLater(() => {
                    updateScheduled = false;
                    if (notification.tracked) {
                        pushNotificationEntry(notification, true);
                    }
                });
            }

            notification.summaryChanged.connect(scheduleReplacementPush);
            notification.bodyChanged.connect(scheduleReplacementPush);
        }
    }
    function dismissToast(id) {
        activeToasts = activeToasts.filter(n => n.id !== id);
    }
    function markHistoryExpired(id) {
        for (let i = 0; i < history.length; ++i) {
            if (history[i].id === id) {
                history[i] = Object.assign({}, history[i], { expired: true });
            }
        }
        scheduleHistorySave();
    }
    function markHistoryExpiredByRaw(raw) {
        let changed = false;
        history = history.map(item => {
            if (item.raw !== raw || item.expired) return item;
            changed = true;
            return Object.assign({}, item, { expired: true });
        });
        if (changed) scheduleHistorySave();
    }
    function dismissFromShade(id) {
        const target = shadeNotifications.find(n => n.id === id);
        if (target && target.raw && typeof target.raw.dismiss === "function") {
            try { target.raw.dismiss(); } catch (e) {}
        }
        dismissToast(id);
        markHistoryExpired(id);
        shadeNotifications = shadeNotifications.filter(n => n.id !== id);
        lockNotifications = lockNotifications.filter(n => n.id !== id);
    }
    function dismissGroupFromShade(groupItems) {
        if (!Array.isArray(groupItems) || groupItems.length === 0) return;
        const idSet = {};
        for (let i = 0; i < groupItems.length; ++i) {
            const item = groupItems[i];
            if (!item) continue;
            idSet[item.id] = true;
            if (item.raw && typeof item.raw.dismiss === "function") {
                try { item.raw.dismiss(); } catch (e) {}
            }
            markHistoryExpired(item.id);
        }
        activeToasts = activeToasts.filter(n => !idSet[n.id]);
        shadeNotifications = shadeNotifications.filter(n => !idSet[n.id]);
        lockNotifications = lockNotifications.filter(n => !idSet[n.id]);
    }
    function clearShade() {
        for (let i = 0; i < shadeNotifications.length; ++i) {
            const item = shadeNotifications[i];
            if (item && item.raw && typeof item.raw.dismiss === "function") {
                try { item.raw.dismiss(); } catch (e) {}
            }
        }
        activeToasts = [];
        shadeNotifications = [];
        lockNotifications = [];
    }
    function clearSilentShade() {
        const silentList = shadeNotifications.filter(n => n && n.isSilent);
        for (let i = 0; i < silentList.length; ++i) {
            const item = silentList[i];
            if (item && item.raw && typeof item.raw.dismiss === "function") {
                try { item.raw.dismiss(); } catch (e) {}
            }
            markHistoryExpired(item.id);
        }
        shadeNotifications = shadeNotifications.filter(n => !n || !n.isSilent);
        lockNotifications = lockNotifications.filter(n => !n || !n.isSilent);
    }
    function dismissNotification(id) {
        dismissFromShade(id);
    }
    function snoozeNotification(id, durationMs) {
        if (!allowSnoozing) return;
        const delay = (durationMs && durationMs > 0) ? durationMs : (60 * 60 * 1000);
        const target = shadeNotifications.find(n => n.id === id) || lockNotifications.find(n => n.id === id);
        if (!target) return;

        dismissToast(id);
        lockNotifications = lockNotifications.filter(n => n.id !== id);

        // Keep in shadeNotifications with `snoozed: true` for the inline duration banner.
        shadeNotifications = shadeNotifications.map(n => {
            if (n.id !== id) return n;
            const copy = Object.assign({}, n);
            copy.snoozed = true;
            copy.snoozeDurationMs = delay;
            return copy;
        });

        const remaining = snoozedNotifications.filter(s => s.entry.id !== id);
        const snoozedEntry = Object.assign({}, target, { snoozed: true, snoozeDurationMs: delay });
        snoozedNotifications = [...remaining, { entry: snoozedEntry, wakeAt: Date.now() + delay }];
    }

    function updateSnoozeDuration(id, durationMs) {
        if (!allowSnoozing || !durationMs || durationMs <= 0) return;

        shadeNotifications = shadeNotifications.map(n => {
            if (n.id !== id) return n;
            return Object.assign({}, n, { snoozeDurationMs: durationMs });
        });

        snoozedNotifications = snoozedNotifications.map(s => {
            if (s.entry.id !== id) return s;
            return {
                entry: Object.assign({}, s.entry, { snoozeDurationMs: durationMs }),
                wakeAt: Date.now() + durationMs
            };
        });
    }

    function undoSnooze(id) {
        const found = snoozedNotifications.find(s => s.entry.id === id);
        snoozedNotifications = snoozedNotifications.filter(s => s.entry.id !== id);

        shadeNotifications = shadeNotifications.map(n => {
            if (n.id !== id) return n;
            const copy = Object.assign({}, n);
            copy.snoozed = false;
            return copy;
        });

        if (found && !found.entry.expired && !lockNotifications.some(n => n.id === id)) {
            lockNotifications = [found.entry, ...lockNotifications];
        }
    }

    function flushSnoozedFromShade() {
        // Hides any inline "Snoozed for 30 minutes" placeholder cards when the shade closes or clears
        if (!shadeNotifications.some(n => n.snoozed)) return;
        shadeNotifications = shadeNotifications.filter(n => !n.snoozed);
    }

    function processSnoozedNotifications() {
        if (snoozedNotifications.length === 0) return;
        const now = Date.now();
        const due = [];
        const pending = [];

        for (let i = 0; i < snoozedNotifications.length; ++i) {
            const item = snoozedNotifications[i];
            if (item.wakeAt <= now) due.push(item.entry);
            else pending.push(item);
        }

        if (due.length === 0) return;
        snoozedNotifications = pending;

        for (let i = 0; i < due.length; ++i) {
            const entry = due[i];
            if (entry.expired) continue;
            const wokeEntry = Object.assign({}, entry, {
                snoozed: false,
                timestamp: now,
                time: Qt.formatTime(new Date(now), "HH:mm")
            });
            // Remove any leftover snoozed placeholder before re-inserting at top
            shadeNotifications = [wokeEntry, ...shadeNotifications.filter(n => n.id !== wokeEntry.id)];
            lockNotifications = [wokeEntry, ...lockNotifications.filter(n => n.id !== wokeEntry.id)];
            if (!root.popupsSuppressed) {
                activeToasts = [wokeEntry, ...activeToasts];
                playNotificationSound(entry.id);
            }
        }
    }
    function clearHistory() {
        clearShade();
        snoozedNotifications = [];
        history = [];
        scheduleHistorySave();
    }
}
