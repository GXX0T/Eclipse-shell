// services/WallpaperService.qml
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../config"

Singleton {
    id: root

    readonly property string homeDir: Quickshell.env("HOME") || "/"
    readonly property string wallpaperDir: homeDir + "/Pictures/wallpapers"
    readonly property string cachePath: homeDir + "/.cache/quickshell_wallpaper"
    readonly property string thumbPath: "/tmp/quickshell_matugen_thumb.jpg"
    readonly property string thumbCacheDir: homeDir + "/.cache/quickshell_wall_thumbs"

    property var wallpapers: []
    property string currentWallpaper: ""
    property point rippleOrigin: Qt.point(0.5, 0.5)

    property string pendingWallpaper: ""
    property point pendingOrigin: Qt.point(0.5, 0.5)
    property int videoThumbsVersion: 0

    function isVideo(path) {
        if (!path) return false;
        const lower = path.toLowerCase();
        return lower.endsWith(".mp4") || lower.endsWith(".webm") || lower.endsWith(".mkv") || lower.endsWith(".mov");
    }

    function videoThumbPathFor(path) {
        if (!path) return "";
        return "/tmp/qs_wp_thumb_" + Qt.md5(path) + ".jpg";
    }

    function getThumbnailUrl(path) {
        if (!path) return "";
        if (isVideo(path)) {
            if (videoThumbsVersion === 0) return "";
            return "file://" + videoThumbPathFor(path) + "?v=" + videoThumbsVersion;
        }
        return path.startsWith("file://") ? path : ("file://" + path);
    }

    Process {
        id: extractThumbsProc
        onExited: root.videoThumbsVersion += 1
    }

    function generateVideoThumbnails(list) {
        const pairs = [];
        for (let i = 0; i < list.length; ++i) {
            if (isVideo(list[i])) {
                pairs.push(list[i]);
                pairs.push(videoThumbPathFor(list[i]));
            }
        }
        if (pairs.length === 0) return;

        if (extractThumbsProc.running) {
            extractThumbsProc.running = false;
        }
        extractThumbsProc.command = [
            "sh", "-c",
            "while [ $# -ge 2 ]; do " +
            "  src=\"$1\"; out=\"$2\"; shift 2; " +
            "  [ -s \"$out\" ] || ffmpeg -loglevel error -y -i \"$src\" -vframes 1 -q:v 3 \"$out\" >/dev/null 2>&1; " +
            "done",
            "sh"
        ].concat(pairs);
        extractThumbsProc.running = true;
    }

    readonly property string historyCachePath: homeDir + "/.cache/quickshell_wallpaper_history.json"
    property var wallpaperHistory: []

    FileView {
        id: historyCacheFile
        path: root.historyCachePath
        blockLoading: true
        onLoaded: {
            const raw = text().trim();
            if (raw.length > 0) {
                try {
                    const parsed = JSON.parse(raw);
                    if (Array.isArray(parsed) && parsed.length > 0) {
                        let hist = parsed;
                        if (root.currentWallpaper && hist.indexOf(root.currentWallpaper) < 0) {
                            hist = [root.currentWallpaper].concat(hist);
                        }
                        if (hist.length > 4) hist = hist.slice(0, 4);
                        root.wallpaperHistory = hist;
                        return;
                    }
                } catch (e) {}
            }
            if (root.currentWallpaper) {
                root.wallpaperHistory = [root.currentWallpaper];
                historyCacheFile.setText(JSON.stringify(root.wallpaperHistory, null, 2));
            }
        }
        onLoadFailed: err => {
            if (err === FileViewError.FileNotFound) {
                if (root.currentWallpaper) {
                    root.wallpaperHistory = [root.currentWallpaper];
                    historyCacheFile.setText(JSON.stringify(root.wallpaperHistory, null, 2));
                }
            }
        }
    }

    function recordSelectedWallpaper(path) {
        if (!path) return;
        let hist = [path].concat(root.wallpaperHistory.filter(p => p !== path));
        if (hist.length > 4) hist = hist.slice(0, 4);
        root.wallpaperHistory = hist;
        historyCacheFile.setText(JSON.stringify(hist, null, 2));
    }

    FileView {
        id: cacheFile
        path: root.cachePath
        blockLoading: true
        onLoaded: {
            const saved = text().trim();
            if (saved.length > 0 && root.currentWallpaper === "") {
                root.currentWallpaper = saved;
                ColorService.lastSourcePath = saved;
            }
        }
        onLoadFailed: err => {
            if (err === FileViewError.FileNotFound && root.currentWallpaper) {
                cacheFile.setText(root.currentWallpaper);
            }
        }
    }

    Component.onCompleted: {
        refreshList();
    }

    function refreshList() {
        listProc.buffer = [];
        listProc.running = true;
    }

    // Fallback safety timer in case matugen takes longer than 400ms or fails
    Timer {
        id: rippleFallbackTimer
        interval: 400
        onTriggered: {
            if (root.pendingWallpaper !== "") {
                rippleDelayTimer.restart();
            }
        }
    }

    // Configurable delay so UI colors start fading visibly before the ripple expands
    Timer {
        id: rippleDelayTimer
        interval: Properties.wallpaperRippleDelay
        onTriggered: root.commitWallpaper()
    }

    function commitWallpaper() {
        if (pendingWallpaper === "") return;
        rippleFallbackTimer.stop();
        rippleDelayTimer.stop();
        rippleOrigin = pendingOrigin;
        currentWallpaper = pendingWallpaper;
        cacheFile.setText(pendingWallpaper);
        pendingWallpaper = "";
    }

    function runMatugenFor(path) {
        ColorService.regenerate(path);
    }

    Connections {
        target: ColorService
        function onPaletteUpdated() {
            rippleFallbackTimer.stop();
            if (root.pendingWallpaper !== "") {
                rippleDelayTimer.restart();
            }
        }
    }

    function setWallpaper(path, normalizedOrigin, recordHistory = true) {
        if (!path || typeof path !== "string") return;

        rippleDelayTimer.stop();
        if (recordHistory) {
            recordSelectedWallpaper(path);
        }

        // On cold startup when currentWallpaper is empty, set immediately
        if (currentWallpaper === "") {
            rippleOrigin = normalizedOrigin ?? Qt.point(0.5, 0.5);
            currentWallpaper = path;
            cacheFile.setText(path);
        } else {
            pendingWallpaper = path;
            pendingOrigin = normalizedOrigin ?? Qt.point(0.5, 0.5);
            rippleFallbackTimer.restart();
        }

        // Run Matugen first so UI colors start crossfading immediately
        runMatugenFor(path);
    }

    function nextWallpaper() {
        if (wallpapers.length === 0) return;
        const activeRef = pendingWallpaper !== "" ? pendingWallpaper : currentWallpaper;
        const idx = wallpapers.indexOf(activeRef);
        const nextIdx = (idx + 1) % wallpapers.length;
        setWallpaper(wallpapers[nextIdx], Qt.point(0.5, 0.5));
    }

    function prevWallpaper() {
        if (wallpapers.length === 0) return;
        const activeRef = pendingWallpaper !== "" ? pendingWallpaper : currentWallpaper;
        const idx = wallpapers.indexOf(activeRef);
        const prevIdx = (idx - 1 + wallpapers.length) % wallpapers.length;
        setWallpaper(wallpapers[prevIdx], Qt.point(0.5, 0.5));
    }

    Process {
        id: listProc
        command: [
            "find", root.wallpaperDir, "-maxdepth", "2", "-type", "f",
            "(",
            "-iname", "*.jpg", "-o", "-iname", "*.jpeg", "-o", "-iname", "*.png", "-o", "-iname", "*.webp", "-o",
            "-iname", "*.mp4", "-o", "-iname", "*.webm", "-o", "-iname", "*.mkv", "-o", "-iname", "*.mov",
            ")"
        ]
        property var buffer: []

        stdout: SplitParser {
            onRead: (line) => {
                const trimmed = line.trim();
                if (trimmed.length > 0) {
                    listProc.buffer.push(trimmed);
                }
            }
        }

        onExited: {
            root.wallpapers = listProc.buffer.sort();
            listProc.buffer = [];
            root.generateVideoThumbnails(root.wallpapers);

            if (root.wallpapers.length > 0 && (root.currentWallpaper === "" || root.wallpapers.indexOf(root.currentWallpaper) === -1)) {
                root.currentWallpaper = "";
                root.setWallpaper(root.wallpapers[0], Qt.point(0.5, 0.5), false);
            }
        }
    }

    Process {
        id: matugenProc
        stderr: SplitParser {
            onRead: (line) => console.warn("[Matugen]", line)
        }
        onExited: (exitCode, exitStatus) => {
            rippleFallbackTimer.stop();
            if (root.pendingWallpaper !== "") {
                rippleDelayTimer.restart();
            }
        }
    }

    IpcHandler {
        target: "wallpaper"
        function set(path: string): void {
            root.setWallpaper(path, Qt.point(0.5, 0.5));
        }
        function next(): void {
            root.nextWallpaper();
        }
        function prev(): void {
            root.prevWallpaper();
        }
        function refresh(): void {
            root.refreshList();
        }
    }
}
