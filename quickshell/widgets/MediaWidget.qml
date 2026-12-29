// widgets/MediaWidget.qml

import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import ".."
import "../config"
import "../components"
import "../M3"

ClippingRectangle {
    id: root

    property int preferredPlayerIndex: 0

    signal audioDeviceClicked()

    implicitWidth: Properties.mediaWidth
    implicitHeight: Properties.mediaHeight
    radius: Properties.popupRadius
    color: Colors.surfaceContainerHigh

    readonly property var playerList: Mpris.players.values ? Mpris.players.values : []

    readonly property var player: {
        const list = Array.from(playerList);
        if (list.length === 0) return null;
        const playing = list.find(p =>
            p.playbackState === MprisPlaybackState.Playing &&
            (p.trackTitle || "").trim() !== ""
        );
        if (playing) return playing;
        const valid = list.filter(p => (p.trackTitle || "").trim() !== "");
        if (valid.length > 0) {
            return valid[preferredPlayerIndex % valid.length];
        }
        const anyPlaying = list.find(p => p.playbackState === MprisPlaybackState.Playing);
        return anyPlaying || null;
    }

    readonly property bool isPlaying: player ? (player.playbackState === MprisPlaybackState.Playing) : false
    readonly property bool hasActiveMedia: player !== null

    readonly property bool isSpotify: {
        if (!root.player) return false;
        const entry = (root.player.desktopEntry ? root.player.desktopEntry : "").toLowerCase();
        const id = (root.player.identity ? root.player.identity : "").toLowerCase();
        const bus = (root.player.dbusName ? root.player.dbusName : "").toLowerCase();
        return entry.includes("spotify") || id.includes("spotify") || bus.includes("spotify");
    }

    property bool spotifyIsLiked: false
    property bool spotifyIsShuffle: false
    property bool spotifyIsDj: false

    function sendSpotifyCmd(actionName) {
        spotifyCmdProc.running = false;
        spotifyCmdProc.actionPayload = JSON.stringify( {
            action: actionName
        });
        spotifyCmdProc.running = true;
    }

    // Auto start local Spicetify bridge from utils folder

    Process {
        id: bridgeServerProc
        running: root.isSpotify
        command: [
            "python3",
            Qt.resolvedUrl("../utils/spotify_bridge.py").toString().replace("file://", "")
        ]
    }

    Process {
        id: spotifyCmdProc
        property string actionPayload: ""
        command: [
            "curl", "-fsS", "-X", "POST",
            "-H", "Content-Type: application/json",
            "-d", spotifyCmdProc.actionPayload,
            "http://localhost:9095/cmd"
        ]
    }

    Process {
        id: spotifyStateProc
        command: ["curl", "-fsS", "http://localhost:9095/state"]
        stdout: SplitParser {
            onRead: (data) => {
                try {
                    const parsed = JSON.parse(data.trim());
                    root.spotifyIsLiked = Boolean(parsed.isLiked);
                    root.spotifyIsShuffle = Boolean(parsed.isShuffle);
                    root.spotifyIsDj = Boolean(parsed.isDj);
                } catch (e) {}
            }
        }
    }

    Timer {
        interval: 800
        running: root.visible && root.isSpotify
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!spotifyStateProc.running) {
                spotifyStateProc.running = true;
            }
        }
    }

    Timer {
        id: artRetryTimer
        interval: 250
        onTriggered: root.updateArtwork()
    }

    readonly property url resolvedPlayerIcon: {
        if (!root.player) return Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("play_arrow_fill_24dp.svg"));

        const entry = (root.player.desktopEntry ? root.player.desktopEntry : "").toLowerCase().trim();
        const id = (root.player.identity ? root.player.identity : "").toLowerCase().trim();
        const bus = (root.player.dbusName ? root.player.dbusName : "").toLowerCase().trim();
        const busParts = bus.replace("org.mpris.mediaplayer2.", "").split(".");
        const busShort = busParts.length > 0 ? busParts[0] : "";

        const candidates = [entry, id, busShort];
        for (const c of candidates) {
            if (!c) continue;
            if (c.includes("spotify")) {
                const p = Quickshell.iconPath("spotify", true) || Quickshell.iconPath("spotify-client", true);
                if (p) return p;
            }
            if (c.includes("firefox")) {
                const p = Quickshell.iconPath("firefox", true);
                if (p) return p;
            }
            if (c.includes("zen")) {
                const p = Quickshell.iconPath("zen-browser", true) || Quickshell.iconPath("zen", true);
                if (p) return p;
            }
            if (c.includes("chrom")) {
                const p = Quickshell.iconPath("chromium", true) || Quickshell.iconPath("google-chrome", true);
                if (p) return p;
            }
            if (c.includes("vesktop") || c.includes("discord")) {
                const p = Quickshell.iconPath("vesktop", true) || Quickshell.iconPath("discord", true);
                if (p) return p;
            }
            const direct = Quickshell.iconPath(c, true);
            if (direct) return direct;
        }

        return Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("play_arrow_fill_24dp.svg"));
    }

    readonly property string outputDeviceName: {
        const sink = Pipewire.defaultAudioSink;
        if (!sink) return "Speaker";
        return sink.description || sink.nickname || sink.name || "Audio";
    }

    readonly property string rawArtUrl: {
        const metaUrl = (root.player && root.player.metadata && root.player.metadata["mpris:artUrl"])
        ? root.player.metadata["mpris:artUrl"]
        : "";
        let raw = (root.player && root.player.trackArtUrl ? root.player.trackArtUrl : metaUrl).toString().trim();
        if (!raw) return "";
        if (raw.startsWith("https://spotify.com")) {
            return raw.replace("https://spotify.com", "https://i.scdn.co/image/");
        }
        if (raw.startsWith("https://scdn.co")) {
            return raw.replace("https://scdn.co", "https://i.scdn.co/image/");
        }
        return raw;
    }

    property string cachedArtSource: ""
    property string pendingArtUrl: ""
    property int artRevision: 0

    // Album-art quantized soft accent colors

    property color quantizedBg: Colors.primary
    property color quantizedFg: Colors.primaryOn
    property bool hasQuantizedColor: false

    readonly property color activeAccentBg: (bgArt.status === Image.Ready && hasQuantizedColor) ? quantizedBg : Colors.primary
    readonly property color activeAccentFg: (bgArt.status === Image.Ready && hasQuantizedColor) ? quantizedFg : Colors.primaryOn

    Behavior on quantizedBg {
        ColorAnimation {
            duration: Animations.expressiveDefaultEffectsDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.expressiveDefaultEffectsCurve
        }
    }

    Behavior on quantizedFg {
        ColorAnimation {
            duration: Animations.expressiveDefaultEffectsDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.expressiveDefaultEffectsCurve
        }
    }

    function applyExtractedHex(hexStr) {
        const clean = (hexStr || "").trim();
        if (!clean.startsWith("#") || clean.length !== 7) {
            hasQuantizedColor = false;
            return;
        }
        const rawCol = Qt.color(clean);
        const softSat = Math.min(0.60, Math.max(0.24, rawCol.hslSaturation * 0.78));
        const softLight = Math.min(0.80, Math.max(0.68, rawCol.hslLightness * 0.4 + 0.46));
        quantizedBg = Qt.hsla(rawCol.hslHue, softSat, softLight, 1.0);
        quantizedFg = Qt.hsla(rawCol.hslHue, Math.min(0.32, softSat * 0.65), 0.14, 1.0);
        hasQuantizedColor = true;
    }

    function extractColorFromFile(localPath) {
        if (!localPath) {
            root.hasQuantizedColor = false;
            return;
        }
        artColorProc.running = false;
        artColorProc.targetPath = localPath;
        artColorProc.running = true;
    }

    function updateArtwork() {
        const url = root.rawArtUrl;
        if (!url) {
            root.cachedArtSource = "";
            root.pendingArtUrl = "";
            root.hasQuantizedColor = false;
            return;
        }
        root.artRevision += 1;

        if (url.startsWith("/")) {
            root.cachedArtSource = "file://" + url + "?v=" + root.artRevision;
            root.extractColorFromFile(url);
            return;
        }
        if (url.startsWith("file://")) {
            const cleanPath = url.replace("file://", "").split("?")[0];
            root.cachedArtSource = url + "?v=" + root.artRevision;
            root.extractColorFromFile(cleanPath);
            return;
        }
        if (url.startsWith("data:")) {
            root.cachedArtSource = url;
            root.hasQuantizedColor = false;
            return;
        }
        if (url === root.pendingArtUrl && root.cachedArtSource !== "") {
            return;
        }

        root.pendingArtUrl = url;
        artFetchProc.running = false;
        artFetchProc.targetUrl = url;
        artFetchProc.running = true;
    }

    onRawArtUrlChanged: updateArtwork()
    Component.onCompleted: updateArtwork()

    Process {
        id: artColorProc
        property string targetPath: ""
        command: [
            "python3",
            "-c",
            "import sys; from PIL import Image; im=Image.open(sys.argv[1]).convert('RGB').resize((32,32)); q=im.quantize(colors=5,method=Image.Quantize.MEDIANCUT); p=q.getpalette(); c=sorted(q.getcolors(),reverse=True); col=next(((p[i*3],p[i*3+1],p[i*3+2]) for _,i in c if max(p[i*3:i*3+3])>35 and min(p[i*3:i*3+3])<235 and max(p[i*3:i*3+3])-min(p[i*3:i*3+3])>18),(p[c[0][1]*3],p[c[0][1]*3+1],p[c[0][1]*3+2])); print('#{:02x}{:02x}{:02x}'.format(*col))",
            artColorProc.targetPath
        ]
        stdout: SplitParser {
            onRead: (data) => root.applyExtractedHex(data)
        }
    }

    Process {
        id: artFetchProc
        property string targetUrl: ""
        command: [
            "bash", "-c",
            "hash=$(printf '%s' \"$1\" | md5sum | cut -d' ' -f1); " +
            "dest=\"/tmp/qs_art_${hash}.img\"; " +
            "if [ ! -s \"$dest\" ]; then " +
            "  px=''; " +
            "  if [ -n \"$https_proxy\" ]; then px=\"$https_proxy\"; " +
            "  elif (echo >/dev/tcp/127.0.0.1/10808) >/dev/null 2>&1; then px='socks5h://127.0.0.1:10808'; " +
            "  elif (echo >/dev/tcp/127.0.0.1/10809) >/dev/null 2>&1; then px='http://127.0.0.1:10809'; " +
            "  elif (echo >/dev/tcp/127.0.0.1/2080) >/dev/null 2>&1; then px='socks5h://127.0.0.1:2080'; " +
            "  elif (echo >/dev/tcp/127.0.0.1/7890) >/dev/null 2>&1; then px='http://127.0.0.1:7890'; fi; " +
            "  if [ -n \"$px\" ]; then " +
            "    curl -fsSL -L -x \"$px\" -A 'Mozilla/5.0' --connect-timeout 2 --max-time 6 -o \"$dest.tmp\" \"$1\" 2>/dev/null " +
            "      || curl -fsSL -L -A 'Mozilla/5.0' --connect-timeout 2 --max-time 5 -o \"$dest.tmp\" \"$1\" 2>/dev/null || exit 1; " +
            "  else " +
            "    curl -fsSL -L -A 'Mozilla/5.0' --connect-timeout 2 --max-time 5 -o \"$dest.tmp\" \"$1\" 2>/dev/null || exit 1; " +
            "  fi; " +
            "  magic=$(head -c 4 \"$dest.tmp\" 2>/dev/null); " +
            "  case \"$magic\" in $'\\377\\330\\377'*|$'\\211PNG'*|GIF8|RIFF) mv \"$dest.tmp\" \"$dest\" ;; *) rm -f \"$dest.tmp\"; exit 1 ;; esac; " +
            "fi; " +
            "printf '%s\\n' \"$dest\"",
            "bash", artFetchProc.targetUrl
        ]
        stdout: SplitParser {
            onRead: (data) => {
                const path = data.trim();
                if (path !== "" && artFetchProc.targetUrl === root.rawArtUrl) {
                    root.cachedArtSource = "file://" + path + "?v=" + root.artRevision;
                    root.extractColorFromFile(path);
                }
            }
        }
    }
    property real trackProgress: 0.0
    function syncProgress() {
        if (root.player && root.player.length > 0) {
            root.trackProgress = Math.max(0.0, Math.min(1.0, root.player.position / root.player.length));
        } else {
            root.trackProgress = 0.0;
        }
    }

    Timer {
        interval: 250
        running: root.visible && root.player !== null && root.isPlaying
        repeat: true
        triggeredOnStart: true
        onTriggered: root.syncProgress()
    }

    Connections {
        target: root.player
        function onPositionChanged() {
            root.syncProgress();
        }
        function onTrackTitleChanged() {
            root.syncProgress();
            root.updateArtwork();
            if (!root.rawArtUrl) {
                artRetryTimer.restart();
            }
            if (root.isSpotify && !spotifyStateProc.running) {
                spotifyStateProc.running = true;
            }
        }
        function onTrackArtUrlChanged() {
            root.updateArtwork();
        }
        function onMetadataChanged() {
            root.updateArtwork();
        }
        function onLengthChanged() {
            root.syncProgress();
        }
    }

    FontLoader {
        id: googleSans
        source: "../fonts/GoogleSans-Regular.ttf"
    }

    FontLoader {
        id: googleSansBold
        source: "../fonts/GoogleSans-Bold.ttf"
    }
    // Shader ripple state triggered from transport buttons

    property real actionRippleProgress: 0.0
    property point actionRippleCenter: Qt.point(0.85, 0.5)
    property bool actionRippleActive: false
    function triggerActionRipple(sourceItem) {
        const target = sourceItem ? sourceItem : playPauseBtn;
        const pt = target.mapToItem(root, target.width * 0.5, target.height * 0.5);
        actionRippleCenter = Qt.point(
            Math.max(0.0, Math.min(1.0, pt.x / Math.max(1, root.width))),
            Math.max(0.0, Math.min(1.0, pt.y / Math.max(1, root.height)))
        );
        actionRippleProgress = 0.0;
        actionRippleActive = true;
        actionRippleAnim.restart();
    }

    NumberAnimation {
        id: actionRippleAnim
        target: root
        property: "actionRippleProgress"
        from: 0.0
        to: 1.15
        duration: Animations.expressiveSlowSpatialDuration
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Animations.expressiveSlowSpatialCurve
        onFinished: {
            root.actionRippleActive = false;
            root.actionRippleProgress = 0.0;
        }
    }
    // Album art backdrop

    Image {
        id: bgArt
        anchors.fill: parent
        source: root.cachedArtSource
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        sourceSize: Qt.size(Math.max(1, root.width), Math.max(1, root.height))
        opacity: status === Image.Ready ? 1.0 : 0.0

        Behavior on opacity {
            NumberAnimation {
                duration: Animations.expressiveDefaultEffectsDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveDefaultEffectsCurve
            }
        }
    }
    // Deep tinted gradient scrim for legibility

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop {
                position: 0.0
                color: Qt.alpha(Colors.scrim, bgArt.status === Image.Ready ? 0.44 : 0.88)
            }

            GradientStop {
                position: 0.55
                color: Qt.alpha(Colors.scrim, bgArt.status === Image.Ready ? 0.58 : 0.92)
            }

            GradientStop {
                position: 1.0
                color: Qt.alpha(Colors.scrim, bgArt.status === Image.Ready ? 0.74 : 0.96)
            }
        }
    }
    // Subtle warm surface tint overlay

    Rectangle {
        anchors.fill: parent
        color: Qt.alpha(Colors.surfaceContainerLowest, bgArt.status === Image.Ready ? 0.24 : 0.65)
    }
    // Two layer shader ripple wave expanding from transport buttons

    Item {
        id: rippleBaseLayer
        anchors.fill: parent
        visible: false

        Rectangle {
            anchors.fill: parent
            color: "transparent"
        }
    }

    Item {
        id: rippleWaveLayer
        anchors.fill: parent
        visible: false

        Rectangle {
            anchors.fill: parent
            color: Qt.alpha(root.activeAccentBg, 0.24)
        }
    }

    ShaderEffectSource {
        id: baseMediaTex
        sourceItem: rippleBaseLayer
        live: false
        visible: false
    }

    ShaderEffectSource {
        id: waveMediaTex
        sourceItem: rippleWaveLayer
        live: false
        visible: false
    }

    ShaderEffect {
        anchors.fill: parent
        visible: root.actionRippleActive
        opacity: 0.45 * (1.0 - Math.max(0.0, (root.actionRippleProgress - 0.60) / 0.55))
        property variant source1: baseMediaTex
        property variant source2: waveMediaTex
        property real progress: root.actionRippleProgress
        property real feather: 0.08
        property real aspectRatio: root.width / Math.max(1, root.height)
        property point center: root.actionRippleCenter
        property size size1: Qt.size(root.width, root.height)
        property size size2: Qt.size(root.width, root.height)
        fragmentShader: Qt.resolvedUrl("../shaders/ripple.frag.qsb")
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: Properties.mediaPadding
        anchors.rightMargin: Properties.mediaPadding
        anchors.topMargin: Properties.popupPadding + Properties.unionPadding / 2
        anchors.bottomMargin: Properties.popupPadding + Properties.unionPadding / 2
        spacing: 0

        RowLayout {
            Layout.fillWidth: true

            Rectangle {
                Layout.preferredWidth: Properties.mediaSourceButtonSize
                Layout.preferredHeight: Properties.mediaSourceButtonSize
                radius: Properties.radius
                color: root.playerList.length > 1 && sourceMouse.containsMouse
                ? Qt.alpha(root.activeAccentBg, 0.22)
                : "transparent"

                Item {
                    anchors.centerIn: parent
                    width: Properties.mediaSourceIconSize
                    height: Properties.mediaSourceIconSize

                    Image {
                        id: sourceIcon
                        anchors.fill: parent
                        visible: false
                        smooth: true
                        source: root.resolvedPlayerIcon
                        sourceSize: Qt.size(width * 2, height * 2)
                    }

                    MultiEffect {
                        anchors.fill: sourceIcon
                        source: sourceIcon
                        autoPaddingEnabled: false
                        visible: sourceIcon.status === Image.Ready
                        colorization: 1.0
                        colorizationColor: root.activeAccentBg
                    }
                }

                MouseArea {
                    id: sourceMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: root.playerList.length > 1 ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: {
                        if (root.playerList.length > 1) {
                            root.preferredPlayerIndex = (root.preferredPlayerIndex + 1) % root.playerList.length;
                            root.syncProgress();
                            root.updateArtwork();
                        }
                    }
                }
            }

            Item {
                Layout.fillWidth: true
            }
            // Output device pill

            Rectangle {
                implicitWidth: deviceRow.implicitWidth + Properties.unionMargin * 1.8
                implicitHeight: Properties.mediaDevicePillHeight
                radius: height / 2
                clip: true
                color: root.activeAccentBg
                scale: deviceMouse.pressed ? 0.94 : 1.0

                Behavior on scale {
                    NumberAnimation {
                        duration: Animations.expressiveFastSpatialDuration
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Animations.expressiveFastSpatialCurve
                    }
                }

                Ripple {
                    id: deviceRipple
                    rippleColor: Qt.alpha(root.activeAccentFg, 0.20)
                }

                RowLayout {
                    id: deviceRow
                    anchors.centerIn: parent
                    spacing: Properties.unionSpacing

                    Item {
                        width: Properties.mediaDeviceIconSize
                        height: Properties.mediaDeviceIconSize

                        Image {
                            id: deviceIcon
                            anchors.fill: parent
                            visible: false
                            smooth: true
                            source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("headphones_24dp.svg"))
                            sourceSize: Qt.size(width * 2, height * 2)
                        }

                        MultiEffect {
                            anchors.fill: deviceIcon
                            source: deviceIcon
                            autoPaddingEnabled: false
                            visible: deviceIcon.status === Image.Ready
                            colorization: 1.0
                            colorizationColor: root.activeAccentFg
                        }
                    }

                    Text {
                        text: root.outputDeviceName
                        font.family: googleSans.name
                        font.pixelSize: Properties.fontLabelMedium
                        font.weight: Font.Medium
                        color: root.activeAccentFg
                        elide: Text.ElideRight
                        Layout.maximumWidth: Math.round(Properties.popupWidth * 0.48)
                    }
                }

                MouseArea {
                    id: deviceMouse
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onPressed: (mouse) => deviceRipple.burst(mouse.x, mouse.y)
                    onClicked: root.audioDeviceClicked()
                }
            }
        }

        Item {
            Layout.fillHeight: true
        }
        // Middle row with track metadata and morphing play/pause button

        RowLayout {
            Layout.fillWidth: true
            spacing: Properties.unionMargin

            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: Properties.popupListSpacing

                Text {
                    Layout.fillWidth: true
                    text: root.player && root.player.trackTitle ? root.player.trackTitle : "Nothing playing"
                    font.family: googleSansBold.name
                    font.pixelSize: Properties.fontTitleMedium + Properties.popupListSpacing
                    font.weight: Font.Bold
                    color: "#FFFFFF"
                    elide: Text.ElideRight
                }

                Text {
                    Layout.fillWidth: true
                    visible: text !== ""
                    text: root.player && root.player.trackArtist ? root.player.trackArtist : (root.player && root.player.identity ? root.player.identity : "")
                    font.family: googleSans.name
                    font.pixelSize: Properties.fontBodyMedium
                    font.weight: Font.Normal
                    color: Qt.rgba(1, 1, 1, 0.82)
                    elide: Text.ElideRight
                }
            }

            M3ToggleButton {
                id: playPauseBtn
                Layout.alignment: Qt.AlignVCenter
                Layout.preferredWidth: Properties.buttonWidth ? Properties.buttonWidth : Properties.mediaPlayButtonWidth
                Layout.preferredHeight: Properties.buttonHeight ? Properties.buttonHeight : Properties.mediaPlayButtonHeight
                checkable: false
                checked: root.isPlaying
                iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("play_arrow_fill_24dp.svg"))
                checkedIconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("pause_fill_24dp.svg"))
                iconSize: Properties.mediaPlayIconSize
                uncheckedRadius: height / 2
                checkedRadius: Properties.mediaPlaySquircleRadius
                containerColor: root.activeAccentBg
                contentColor: root.activeAccentFg
                onClicked: {
                    root.triggerActionRipple(playPauseBtn);
                    if (root.player) {
                        if (root.player.canTogglePlaying) {
                            root.player.togglePlaying();
                        } else if (root.isPlaying && root.player.canPause) {
                            root.player.pause();
                        } else if (!root.isPlaying && root.player.canPlay) {
                            root.player.play();
                        }
                    }
                }
            }
        }

        Item {
            Layout.fillHeight: true
        }
        // Bottom row with previous, wavy seekbar, next, and Spotify side actions

        RowLayout {
            Layout.fillWidth: true
            spacing: Properties.unionMargin

            Item {
                id: prevBtn
                Layout.preferredWidth: Properties.mediaNavButtonSize
                Layout.preferredHeight: Properties.mediaNavButtonSize
                opacity: (root.player && root.player.canGoPrevious) ? 1.0 : 0.45

                Item {
                    anchors.centerIn: parent
                    width: Properties.mediaNavIconSize
                    height: Properties.mediaNavIconSize
                    scale: prevMouse.pressed ? 0.86 : 1.0

                    Behavior on scale {
                        NumberAnimation {
                            duration: Animations.expressiveFastSpatialDuration
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Animations.expressiveFastSpatialCurve
                        }
                    }

                    Image {
                        id: prevIcon
                        anchors.fill: parent
                        visible: false
                        smooth: true
                        source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("skip_previous_24dp.svg"))
                        sourceSize: Qt.size(width * 2, height * 2)
                    }

                    MultiEffect {
                        anchors.fill: prevIcon
                        source: prevIcon
                        autoPaddingEnabled: false
                        visible: prevIcon.status === Image.Ready
                        colorization: 1.0
                        colorizationColor: "#FFFFFF"
                    }
                }

                MouseArea {
                    id: prevMouse
                    anchors.fill: parent
                    enabled: root.player ? root.player.canGoPrevious : false
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: {
                        root.triggerActionRipple(prevBtn);
                        root.player.previous();
                    }
                }
            }

            M3ExpressiveProgressBar {
                Layout.fillWidth: true
                value: root.trackProgress
                playing: root.isPlaying
                interactive: root.player ? root.player.canSeek : false
                activeColor: "#FFFFFF"
                thumbColor: "#FFFFFF"
                trackColor: Qt.rgba(1, 1, 1, 0.30)
                onSeekRequested: (ratio) => {
                    if (root.player && root.player.canSeek && root.player.length > 0) {
                        root.player.position = ratio * root.player.length;
                        root.trackProgress = ratio;
                    }
                }
            }

            Item {
                id: nextBtn
                Layout.preferredWidth: Properties.mediaNavButtonSize
                Layout.preferredHeight: Properties.mediaNavButtonSize
                opacity: (root.player && root.player.canGoNext) ? 1.0 : 0.45

                Item {
                    anchors.centerIn: parent
                    width: Properties.mediaNavIconSize
                    height: Properties.mediaNavIconSize
                    scale: nextMouse.pressed ? 0.86 : 1.0

                    Behavior on scale {
                        NumberAnimation {
                            duration: Animations.expressiveFastSpatialDuration
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Animations.expressiveFastSpatialCurve
                        }
                    }

                    Image {
                        id: nextIcon
                        anchors.fill: parent
                        visible: false
                        smooth: true
                        source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("skip_next_24dp.svg"))
                        sourceSize: Qt.size(width * 2, height * 2)
                    }

                    MultiEffect {
                        anchors.fill: nextIcon
                        source: nextIcon
                        autoPaddingEnabled: false
                        visible: nextIcon.status === Image.Ready
                        colorization: 1.0
                        colorizationColor: "#FFFFFF"
                    }
                }

                MouseArea {
                    id: nextMouse
                    anchors.fill: parent
                    enabled: root.player ? root.player.canGoNext : false
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: {
                        root.triggerActionRipple(nextBtn);
                        root.player.next();
                    }
                }
            }
            // Shuffle and AI DJ button

            Item {
                id: shuffleDjBtn
                visible: root.isSpotify
                Layout.preferredWidth: Properties.mediaNavButtonSize
                Layout.preferredHeight: Properties.mediaNavButtonSize

                Item {
                    anchors.centerIn: parent
                    width: Properties.mediaNavIconSize
                    height: Properties.mediaNavIconSize
                    scale: shuffleDjMouse.pressed ? 0.76 : 0.85

                    Behavior on scale {
                        NumberAnimation {
                            duration: Animations.expressiveFastSpatialDuration
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Animations.expressiveFastSpatialCurve
                        }
                    }

                    Image {
                        id: shuffleDjIcon
                        anchors.fill: parent
                        visible: false
                        smooth: true
                        source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + (root.spotifyIsDj ? "dj_24dp.svg" : "shuffle_24dp.svg"))
                        sourceSize: Qt.size(width * 2, height * 2)
                    }

                    MultiEffect {
                        anchors.fill: shuffleDjIcon
                        source: shuffleDjIcon
                        autoPaddingEnabled: false
                        visible: shuffleDjIcon.status === Image.Ready
                        colorizationColor: "#FFFFFF"
                    }
                }

                MouseArea {
                    id: shuffleDjMouse
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: (mouse) => {
                        root.triggerActionRipple(shuffleDjBtn);
                        if (mouse.button === Qt.RightButton || root.spotifyIsDj) {
                            root.sendSpotifyCmd("dj_action");
                        } else {
                            root.spotifyIsShuffle = !root.spotifyIsShuffle;
                            root.sendSpotifyCmd("toggle_shuffle");
                        }
                    }
                    onPressAndHold: {
                        root.triggerActionRipple(shuffleDjBtn);
                        root.sendSpotifyCmd("dj_action");
                    }
                }
            }
            // Add to favorites button

            Item {
                id: likeBtn
                visible: root.isSpotify
                Layout.preferredWidth: Properties.mediaNavButtonSize
                Layout.preferredHeight: Properties.mediaNavButtonSize

                Item {
                    anchors.centerIn: parent
                    width: Properties.mediaNavIconSize
                    height: Properties.mediaNavIconSize
                    scale: likeMouse.pressed ? 0.86 : 1.0

                    Behavior on scale {
                        NumberAnimation {
                            duration: Animations.expressiveFastSpatialDuration
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Animations.expressiveFastSpatialCurve
                        }
                    }

                    Image {
                        id: likeIcon
                        anchors.fill: parent
                        visible: false
                        smooth: true
                        source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + (root.spotifyIsLiked ? "check_circle_fill_24dp.svg" : "add_circle_24dp.svg"))
                        sourceSize: Qt.size(width * 2, height * 2)
                    }

                    MultiEffect {
                        anchors.fill: likeIcon
                        source: likeIcon
                        autoPaddingEnabled: false
                        visible: likeIcon.status === Image.Ready
                        colorizationColor: "#FFFFFF"
                    }
                }

                MouseArea {
                    id: likeMouse
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.triggerActionRipple(likeBtn);
                        root.spotifyIsLiked = !root.spotifyIsLiked;
                        root.sendSpotifyCmd("toggle_like");
                    }
                }
            }
        }
    }
}
