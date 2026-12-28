// services/CircleSearchService.qml
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../config"

Singleton {
    id: root

    property bool active: false
    property string stage: "calling" // "calling" | "drawing" | "results"
    property string targetScreenName: ""
    property string fullScreenshotUrl: ""
    property string croppedImageUrl: ""
    property string fallbackLensUrl: "https://google.com"
    property string aiOverview: ""
    property bool searching: false
    property string errorMessage: ""
    property var results: []
    property string methodLabel: preferredEngine === "yandex" ? "Yandex" : "Google"

    readonly property bool enabled: Config.system?.circleToSearchEnabled ?? true
    readonly property string preferredEngine: (Config.system?.ctsImageSearchEngine === "yandex") ? "yandex" : "google"

    readonly property string progressPath: "/tmp/qs_cts_progress.txt"

    Component.onCompleted: {
        // Initialize progress file to avoid warnings
        Quickshell.execDetached(["sh", "-c", "echo '" + methodLabel + "' > " + progressPath]);
    }

    Loader {
        id: progressLoader
        active: root.searching
        sourceComponent: Component {
            Item {
                FileView {
                    id: progressView
                    path: root.progressPath
                    onLoaded: {
                        const t = (progressView.text() || "").trim();
                        if (t.length > 0 && t !== root.methodLabel)
                            root.methodLabel = t;
                    }
                }
                Timer {
                    interval: 250
                    repeat: true
                    running: true
                    onTriggered: progressView.reload()
                }
            }
        }
    }

    property real selectionX: 0
    property real selectionY: 0
    property real selectionW: 0
    property real selectionH: 0

    readonly property string rawCapturePath: "/tmp/qs_cts_screen.png"
    readonly property string cropCapturePath: "/tmp/qs_cts_crop.jpg"
    readonly property string scriptPath: {
        const u = Qt.resolvedUrl("../utils/circle_search.py").toString();
        return u.indexOf("file://") === 0 ? u.slice(7) : u;
    }

    function open(screenName) {
        if (!root.enabled) return;

        const fallbackScr = (Quickshell.screens && Quickshell.screens.length > 0)
            ? Quickshell.screens[0].name
            : "";
        targetScreenName = (screenName && screenName.length > 0) ? screenName : fallbackScr;
        stage = "calling";
        searching = false;
        errorMessage = "";
        aiOverview = "";
        results = [];
        croppedImageUrl = "";
        fullScreenshotUrl = "";
        selectionW = 0;
        selectionH = 0;
        methodLabel = root.preferredEngine === "yandex" ? "Yandex" : "Google";

        captureProc.running = false;
        captureProc.targetOutput = targetScreenName;
        captureProc.running = true;
    }

    function close() {
        searchProc.running = false;
        captureProc.running = false;
        active = false;
        stage = "calling";
        searching = false;
        results = [];
        aiOverview = "";
    }

    function searchText(query) {
        const q = (query || "").trim();
        if (q.length === 0) return;
        const url = "https://google.com" + encodeURIComponent(q);
        openResultUrl(url);
    }

    function submitRegion(x, y, w, h, logicalScreenW, logicalScreenH) {
        selectionX = x;
        selectionY = y;
        selectionW = w;
        selectionH = h;
        stage = "results";
        searching = true;
        errorMessage = "";
        aiOverview = "";
        results = [];
        methodLabel = root.preferredEngine === "yandex" ? "Yandex" : "Google";

        searchProc.running = false;
        searchProc.command = [
            "python3",
            root.scriptPath,
            root.rawCapturePath,
            root.cropCapturePath,
            String(x),
            String(y),
            String(w),
            String(h),
            String(logicalScreenW),
            String(logicalScreenH),
            root.preferredEngine
        ];
        searchProc.running = true;
    }

    function openResultUrl(url) {
        if (!url || url.length === 0) return;
        Quickshell.execDetached(["xdg-open", url]);
        close();
    }

    function copyRegionToClipboard(x, y, w, h, logicalScreenW, logicalScreenH) {
        const code = "import sys,io,subprocess\nfrom PIL import Image\nimg=Image.open(sys.argv[1])\nimg_w,img_h=img.size\nsx=img_w/float(sys.argv[6])\nsy=img_h/float(sys.argv[7])\nx=float(sys.argv[2]);y=float(sys.argv[3]);w=float(sys.argv[4]);h=float(sys.argv[5])\nbox=(int(x*sx),int(y*sy),int((x+w)*sx),int((y+h)*sy))\ncrop=img.crop(box)\ncrop.save('/tmp/qs_cts_clip.png')\nbuf=io.BytesIO()\ncrop.save(buf,format='PNG')\np=subprocess.Popen(['wl-copy','--type','image/png'],stdin=subprocess.PIPE)\np.communicate(buf.getvalue())\n";
        Quickshell.execDetached(["python3", "-c", code, root.rawCapturePath,
            String(x), String(y), String(w), String(h),
            String(logicalScreenW), String(logicalScreenH)]);
        Quickshell.execDetached(["notify-send", "Screenshot copied to clipboard"]);
        close();
    }

    Process {
        id: captureProc
        property string targetOutput: ""
        command: [
            "sh", "-c",
            "if [ -n \"$1\" ] && grim -o \"$1\" \"$2\" 2>/dev/null; then " +
            "  exit 0; " +
            "else " +
            "  grim \"$2\"; " +
            "fi",
            "sh", captureProc.targetOutput, root.rawCapturePath
        ]
        onExited: (exitCode) => {
            if (exitCode === 0) {
                root.fullScreenshotUrl = "file://" + root.rawCapturePath + "?t=" + Date.now();
            }
            root.active = true;
        }
    }

    Process {
        id: searchProc
        stdout: StdioCollector {
            onStreamFinished: {
                root.searching = false;
                try {
                    const parsed = JSON.parse(this.text || "{}");
                    if (parsed.cropUrl) {
                        root.croppedImageUrl = parsed.cropUrl + "?t=" + Date.now();
                    }
                    if (parsed.lensUrl) {
                        root.fallbackLensUrl = parsed.lensUrl;
                    }
                    root.aiOverview = parsed.aiOverview || "";
                    root.methodLabel = parsed.methodLabel || (root.preferredEngine === "yandex" ? "Yandex" : "Google");
                    root.results = Array.isArray(parsed.results) ? parsed.results : [];
                    root.errorMessage = parsed.error || "";
                } catch (e) {
                    root.errorMessage = "Failed to parse visual matches";
                    root.results = [];
                }
            }
        }
    }
}
