// services/DialogService.qml
pragma Singleton
import QtQuick
import Quickshell
import "../config"

// Single entry point for system dialogs (time picker, text input, image
// crop, keybind editor). Dialogs are hosted by SystemDialogHost on
// WlrLayer.Top — deliberately *under* the Overlay layer (Shade, PowerMenu,
// CircleToSearch, OSK, notifications). Opening a dialog is refused while an
// overlay is up, and an already-open dialog is cancelled (never accepted)
// when an overlay preempts it.
Singleton {
    id: root

    // "" | "time" | "text" | "crop" | "keybind"
    property string activeKind: ""
    property string targetScreenName: ""

    readonly property bool isActive: activeKind.length > 0
    // Text entry and key capture need the physical keyboard; cropping doesn't.
    readonly property bool wantsKeyboardFocus: activeKind === "time" || activeKind === "text" || activeKind === "keybind"
    readonly property bool overlayPreempting: Properties.powerMenuOpen || Properties.commandCenterOpen || LockService.locked || CircleSearchService.active

    property var _hosts: ({})
    property var _acceptedCallback: null
    property var _appliedCallback: null
    property var _cancelledCallback: null
    property var _savedCallback: null
    property var _removedCallback: null

    // --- Host registry (one SystemDialogHost per screen, see shell.qml) ---

    function registerHost(screenName, host) {
        const key = (screenName && screenName.length > 0) ? screenName : root.resolveScreenName("");
        const next = Object.assign({}, root._hosts);
        next[key] = host;
        root._hosts = next;
    }

    function unregisterHost(screenName, host) {
        if (root._hosts[screenName] === host) {
            const next = Object.assign({}, root._hosts);
            delete next[screenName];
            root._hosts = next;
        }
    }

    function hostFor(screenName) {
        if (root._hosts[screenName]) return root._hosts[screenName];
        const keys = Object.keys(root._hosts);
        return keys.length > 0 ? root._hosts[keys[0]] : null;
    }

    function resolveScreenName(explicit) {
        if (explicit && explicit.length > 0 && root._hosts[explicit]) return explicit;
        const target = DisplayService.primaryMonitor;
        if (target && target.length > 0) {
            for (let i = 0; i < Quickshell.screens.length; ++i) {
                if (Quickshell.screens[i] && Quickshell.screens[i].name === target) return target;
            }
        }
        if (explicit && explicit.length > 0) return explicit;
        return Quickshell.screens.length > 0 ? Quickshell.screens[0].name : "";
    }

    // --- Public API (opts mirrors the old SettingsWindow helpers) ---

    function openTimePicker(opts) {
        opts = opts || {};
        const host = root._begin("time", opts);
        if (!host) return false;
        host.openTime(opts.title || "Select time", opts.hour24 ?? 23, opts.minute ?? 0);
        return true;
    }

    function openTextInput(opts) {
        opts = opts || {};
        const host = root._begin("text", opts);
        if (!host) return false;
        host.openText(opts.title || "Enter text", opts.text ?? opts.initialValue ?? "", opts.placeholder || "");
        return true;
    }

    function openImageCrop(opts) {
        opts = opts || {};
        const host = root._begin("crop", opts);
        if (!host) return false;
        host.openCrop(opts);
        return true;
    }

    function openKeybindEditor(opts) {
        opts = opts || {};
        const host = root._begin("keybind", opts);
        if (!host) return false;
        host.openKeybind(opts.index !== undefined ? opts.index : -1, opts.item || null);
        return true;
    }

    function cancelActive() {
        if (!root.isActive) return;
        const host = root.hostFor(root.targetScreenName);
        if (host && typeof host.cancelKind === "function") {
            host.cancelKind(root.activeKind);
        } else {
            root.completeCancelled(root.activeKind);
        }
    }

    // --- Completion handlers (called by SystemDialogHost popup signals) ---

    function completeTime(hour24, minute) {
        const cbs = root._takeCallbacks("time");
        if (cbs && cbs.accepted) cbs.accepted(hour24, minute);
    }

    function completeText(text) {
        const cbs = root._takeCallbacks("text");
        if (cbs && cbs.accepted) cbs.accepted(text);
    }

    function completeCropApplied() {
        const cbs = root._takeCallbacks("crop");
        const cb = cbs ? (cbs.applied || cbs.accepted) : null;
        if (cb) cb();
    }

    function completeKeybindSaved(index, entry) {
        const cbs = root._takeCallbacks("keybind");
        if (!cbs) return;
        if (cbs.saved) cbs.saved(index, entry);
        else KeybindService.upsertBind(index, entry);
    }

    function completeKeybindRemoved(index) {
        const cbs = root._takeCallbacks("keybind");
        if (!cbs) return;
        if (cbs.removed) cbs.removed(index);
        else KeybindService.removeBind(index);
    }

    function completeCancelled(kind) {
        const cbs = root._takeCallbacks(kind);
        if (cbs && cbs.cancelled) cbs.cancelled();
    }

    // --- Internals ---

    function _begin(kind, opts) {
        if (root.overlayPreempting) return null;
        const screenName = root.resolveScreenName(opts.screenName || "");
        const host = root.hostFor(screenName);
        if (!host) return null;
        if (root.isActive) root.cancelActive();
        root.targetScreenName = screenName;
        root.activeKind = kind;
        root._acceptedCallback = opts.onAccepted || null;
        root._appliedCallback = opts.onApplied || null;
        root._cancelledCallback = opts.onCancelled || null;
        root._savedCallback = opts.onSaved || null;
        root._removedCallback = opts.onRemoved || null;
        return host;
    }

    // Clears active dialog state and returns its callbacks, or null when the
    // completion doesn't belong to the currently active dialog.
    function _takeCallbacks(kind) {
        if (root.activeKind !== kind) return null;
        const cbs = {
            accepted: root._acceptedCallback,
            applied: root._appliedCallback,
            cancelled: root._cancelledCallback,
            saved: root._savedCallback,
            removed: root._removedCallback
        };
        root.activeKind = "";
        root._acceptedCallback = null;
        root._appliedCallback = null;
        root._cancelledCallback = null;
        root._savedCallback = null;
        root._removedCallback = null;
        return cbs;
    }

    // Layers preempt dialogs: cancel (never accept) the active dialog.
    Connections {
        target: Properties
        function onPowerMenuOpenChanged() {
            if (Properties.powerMenuOpen) root.cancelActive();
        }
        function onCommandCenterOpenChanged() {
            if (Properties.commandCenterOpen) root.cancelActive();
        }
        function onCommandCenterDraggingChanged() {
            if (Properties.commandCenterDragging) root.cancelActive();
        }
    }

    Connections {
        target: LockService
        function onLockedChanged() {
            if (LockService.locked) root.cancelActive();
        }
    }

    Connections {
        target: CircleSearchService
        function onActiveChanged() {
            if (CircleSearchService.active) root.cancelActive();
        }
    }
}
