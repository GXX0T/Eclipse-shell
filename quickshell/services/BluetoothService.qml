// services/BluetoothService.qml
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Bluetooth
import "../config"

Singleton {
    id: root

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool enabled: adapter?.enabled ?? false
    readonly property bool discovering: adapter?.discovering ?? false

    property bool _bootSyncDone: false

    onAdapterChanged: {
        if (adapter && !_bootSyncDone) {
            _bootSyncDone = true;
            if (adapter.enabled !== Config.bluetooth.bluetoothEnabled) {
                adapter.enabled = Config.bluetooth.bluetoothEnabled;
            }
        }
    }

    onEnabledChanged: {
        if (_bootSyncDone && Config.bluetooth.bluetoothEnabled !== enabled) {
            Config.bluetooth.bluetoothEnabled = enabled;
            Config.save();
        }
    }

    Connections {
        target: Config.bluetooth
        function onBluetoothEnabledChanged() {
            if (root.adapter && root.adapter.enabled !== Config.bluetooth.bluetoothEnabled) {
                root.adapter.enabled = Config.bluetooth.bluetoothEnabled;
            }
        }
    }

    // Touch Bluetooth.devices.values length explicitly so QML tracks every model mutation
    readonly property var _allDevices: {
        const list = Bluetooth.devices?.values ?? [];
        const len = list.length;
        const copy = [];
        for (let i = 0; i < len; ++i) {
            if (list[i]) copy.push(list[i]);
        }
        return copy;
    }

    readonly property var connectedDevices: _allDevices.filter(d => d.connected)
    readonly property var savedDevices: _allDevices.filter(d => !d.connected && (d.paired || d.trusted))
    readonly property var allKnownDevices: _allDevices.filter(d => d.paired || d.trusted || d.connected)
    readonly property var nearbyDevices: _allDevices.filter(d => {
        if (d.connected || d.paired || d.trusted) return false;
        const label = (d.name || d.deviceName || "").trim();
        return label.length > 0 && !/^([0-9A-Fa-f]{2}[:-]){5}[0-9A-Fa-f]{2}$/.test(label);
    })

    readonly property bool hasConnected: connectedDevices.length > 0
    readonly property bool hasAnyDevices: allKnownDevices.length > 0 || nearbyDevices.length > 0

    function statusIcon(enabled: bool, connected: bool): url {
        if (!enabled) return Qt.resolvedUrl(Quickshell.shellDir + "/icons/bluetooth_disabled_24dp.svg");
        if (connected) return Qt.resolvedUrl(Quickshell.shellDir + "/icons/bluetooth_connected_24dp.svg");
        return Qt.resolvedUrl(Quickshell.shellDir + "/icons/bluetooth_24dp.svg");
    }

    function deviceIconName(dev): string {
        const icon = (dev?.icon ?? "").toLowerCase();
        const name = (dev?.name ?? dev?.deviceName ?? "").toLowerCase();

        if (icon.includes("headphone") || icon.includes("headset") || icon.includes("earbud")
            || name.includes("headphone") || name.includes("ear") || name.includes("buds") || name.includes("pod")) {
            return "headphones_24dp.svg";
        }
        if (icon.includes("speaker") || icon.includes("audio-card") || name.includes("speaker")) return "speaker_24dp.svg";
        if (icon.includes("mouse") || name.includes("mouse")) return "mouse_24dp.svg";
        if (icon.includes("keyboard") || name.includes("keyboard")) return "keyboard_24dp.svg";
        if (icon.includes("gaming") || icon.includes("joystick") || name.includes("controller") || name.includes("gamepad")) return "gamepad_24dp.svg";
        if (icon.includes("phone") || name.includes("phone") || name.includes("pixel")) return "smartphone_24dp.svg";
        return "bluetooth_24dp.svg";
    }

    function deviceIcon(dev): url {
        return Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + deviceIconName(dev));
    }

    function deviceFallback(dev): string {
        const file = deviceIconName(dev);
        if (file === "headphones_24dp.svg") return "\udb80\udecb";
        if (file === "speaker_24dp.svg") return "\udb81\udcc3";
        if (file === "mouse_24dp.svg") return "\udb80\udf7d";
        if (file === "keyboard_24dp.svg") return "\udb80\udf0c";
        if (file === "gamepad_24dp.svg") return "\udb80\udeb6";
        if (file === "smartphone_24dp.svg") return "\udb80\udd1c";
        return "\udb80\udcaf";
    }

    function toggle(): void {
        if (adapter) adapter.enabled = !adapter.enabled;
    }

    function startDiscovery(): void {
        if (adapter && adapter.enabled && !adapter.discovering) {
            adapter.discovering = true;
        }
    }

    function stopDiscovery(): void {
        if (adapter && adapter.discovering) {
            adapter.discovering = false;
        }
    }

    function toggleDiscovery(): void {
        if (adapter) adapter.discovering = !adapter.discovering;
    }

    function setConnected(device, connect: bool): void {
        if (device) device.connected = connect;
    }

    function pair(device): void {
        if (!device) return;
        device.trusted = true;
        device.pair();
    }

    function forget(device): void {
        if (device) device.forget();
    }
}
