// services/AudioService.qml
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import "../config"

Singleton {
    id: root

    readonly property PwNode sink: Pipewire.defaultAudioSink

    readonly property var outputDevices: {
        const nodes = Pipewire.nodes?.values ?? [];
        const len = nodes.length;
        const out = [];
        for (let i = 0; i < len; ++i) {
            const n = nodes[i];
            if (n && n.isSink && !n.isStream) {
                out.push(n);
            }
        }
        return out;
    }

    PwObjectTracker {
        objects: {
            const list = root.outputDevices.slice();
            if (root.sink && list.indexOf(root.sink) === -1) {
                list.push(root.sink);
            }
            return list;
        }
    }

    // Live PipeWire Media Volume
    readonly property bool mediaMuted: sink?.audio?.muted ?? false
    readonly property real mediaVolume: sink?.audio?.volume ?? 0.0

    // Persisted Sound & Media Settings (with ?? defaults for existing shell.json)
    property real notificationVolume: Config.sound.notificationVolume ?? 0.85
    property bool notificationMuted: Config.sound.notificationMuted ?? false
    property string notificationSoundName: Config.sound.notificationSoundName ?? "Default"
    property string notificationSoundFile: Config.sound.notificationSoundFile ?? "notification.mp3"
    property bool pinMediaPlayer: Config.sound.pinMediaPlayer ?? true
    property bool showMediaOnLockScreen: Config.sound.showMediaOnLockScreen ?? true
    property bool screenLockingSounds: Config.sound.screenLockingSounds ?? true

    readonly property string resolvedNotificationSoundPath: {
        const f = notificationSoundFile || "notification.mp3";
        if (f.startsWith("/")) return f;
        return Quickshell.shellDir + "/sounds/" + f;
    }

    onNotificationVolumeChanged: {
        if (Math.abs((Config.sound.notificationVolume ?? 0.85) - notificationVolume) > 0.001) {
            Config.sound.notificationVolume = notificationVolume;
            Config.save();
        }
    }
    onNotificationMutedChanged: {
        if (Config.sound.notificationMuted !== notificationMuted) {
            Config.sound.notificationMuted = notificationMuted;
            Config.save();
        }
    }
    onNotificationSoundNameChanged: {
        if (Config.sound.notificationSoundName !== notificationSoundName) {
            Config.sound.notificationSoundName = notificationSoundName;
            Config.save();
        }
    }
    onNotificationSoundFileChanged: {
        if (Config.sound.notificationSoundFile !== notificationSoundFile) {
            Config.sound.notificationSoundFile = notificationSoundFile;
            Config.save();
        }
    }
    onPinMediaPlayerChanged: {
        if (Config.sound.pinMediaPlayer !== pinMediaPlayer) {
            Config.sound.pinMediaPlayer = pinMediaPlayer;
            Config.save();
        }
    }
    onShowMediaOnLockScreenChanged: {
        if (Config.sound.showMediaOnLockScreen !== showMediaOnLockScreen) {
            Config.sound.showMediaOnLockScreen = showMediaOnLockScreen;
            Config.save();
        }
    }
    onScreenLockingSoundsChanged: {
        if (Config.sound.screenLockingSounds !== screenLockingSounds) {
            Config.sound.screenLockingSounds = screenLockingSounds;
            Config.save();
        }
    }

    Connections {
        target: Config.sound
        function onNotificationVolumeChanged() { root.notificationVolume = Config.sound.notificationVolume ?? 0.85; }
        function onNotificationMutedChanged() { root.notificationMuted = Config.sound.notificationMuted ?? false; }
        function onNotificationSoundNameChanged() { root.notificationSoundName = Config.sound.notificationSoundName ?? "Default"; }
        function onNotificationSoundFileChanged() { root.notificationSoundFile = Config.sound.notificationSoundFile ?? "notification.mp3"; }
        function onPinMediaPlayerChanged() { root.pinMediaPlayer = Config.sound.pinMediaPlayer ?? true; }
        function onShowMediaOnLockScreenChanged() { root.showMediaOnLockScreen = Config.sound.showMediaOnLockScreen ?? true; }
        function onScreenLockingSoundsChanged() { root.screenLockingSounds = Config.sound.screenLockingSounds ?? true; }
    }

    function deviceLabel(node) {
        if (!node) return "Default output";
        return node.description || node.nickname || node.name || "Audio output";
    }

    function deviceIcon(node) {
        if (!node) return "speaker_24dp.svg";
        const raw = ((node.name || "") + " " + (node.description || "")).toLowerCase();
        if (raw.includes("bluez") || raw.includes("bluetooth")) return "bluetooth_24dp.svg";
        if (raw.includes("headphone") || raw.includes("headset") || raw.includes("earbud")) return "headphones_24dp.svg";
        if (raw.includes("hdmi") || raw.includes("displayport") || raw.includes("monitor") || raw.includes("tv")) return "devices_24dp.svg";
        return "speaker_24dp.svg";
    }

    function setDefaultOutput(node) {
        if (node) {
            Pipewire.preferredDefaultAudioSink = node;
        }
    }

    function setMediaVolume(val) {
        if (sink?.ready && sink?.audio) {
            sink.audio.muted = false;
            sink.audio.volume = Math.max(0.0, Math.min(1.0, val));
        }
    }

    function toggleMediaMute() {
        if (sink?.ready && sink?.audio) {
            sink.audio.muted = !sink.audio.muted;
        }
    }

    function setNotificationVolume(val) {
        notificationMuted = false;
        notificationVolume = Math.max(0.0, Math.min(1.0, val));
    }

    function toggleNotificationMute() {
        notificationMuted = !notificationMuted;
    }

    function playNotificationChime() {
        if (notificationMuted || notificationVolume <= 0.001) return;
        const path = resolvedNotificationSoundPath;
        if (!path) return;
        Quickshell.execDetached(["pw-play", "--volume", notificationVolume.toFixed(2), path]);
    }
}
