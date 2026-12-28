// layers/dialogs/SystemDialogHost.qml
import QtQuick
import Quickshell
import Quickshell.Wayland
import "."
import "../../config"
import "../../services"

// Hosts system dialogs below overlays. DialogService routes each dialog to
// the host for its screen and cancels it when an overlay opens.
PanelWindow {
    id: hostRoot

    readonly property bool isTargetScreen: {
        if (!screen) return false;
        const target = DialogService.targetScreenName;
        if (target && target.length > 0) return screen.name === target;
        const screens = Quickshell.screens;
        return screens && screens.length > 0 && screen.name === screens[0].name;
    }

    readonly property bool anyDialogVisible: timeDialog.visible || textDialog.visible || cropDialog.visible || keybindDialog.visible

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "quickshell:system-dialog"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: (visible && DialogService.wantsKeyboardFocus) ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    color: "transparent"

    // Stay mapped while a closing dialog finishes its fade-out.
    visible: isTargetScreen && (DialogService.isActive || anyDialogVisible)

    Component.onCompleted: DialogService.registerHost(screen ? screen.name : "", hostRoot)
    Component.onDestruction: DialogService.unregisterHost(screen ? screen.name : "", hostRoot)

    function openTime(title, hour24, minute) {
        timeDialog.openWithTime(title, hour24, minute);
    }

    function openText(title, text, placeholder) {
        textDialog.openWithText(title, text, placeholder);
    }

    function openCrop(opts) {
        cropDialog.title = opts.title || "Adjust image";
        cropDialog.outputPath = opts.outputPath || "";
        cropDialog.secondaryOutputPath = opts.secondaryOutputPath || "";
        cropDialog.outputSize = opts.outputSize || Qt.size(512, 512);
        cropDialog.openWithFile(opts.sourcePath || "");
    }

    function openKeybind(index, item) {
        if (item && index !== undefined && index >= 0) keybindDialog.openEdit(index, item);
        else keybindDialog.openNew();
    }

    function cancelKind(kind) {
        switch (kind) {
        case "time":
            timeDialog.cancel();
            break;
        case "text":
            textDialog.cancel();
            break;
        case "crop":
            if (cropDialog.visible) cropDialog.cancel();
            else DialogService.completeCancelled("crop");
            break;
        case "keybind":
            keybindDialog.cancel();
            break;
        }
    }

    TimePickerDialog {
        id: timeDialog
        onAccepted: (hour24, minute) => DialogService.completeTime(hour24, minute)
        onCancelled: DialogService.completeCancelled("time")
    }

    TextInputDialog {
        id: textDialog
        onAccepted: (value) => DialogService.completeText(value)
        onCancelled: DialogService.completeCancelled("text")
    }

    ImageCropDialog {
        id: cropDialog
        onApplied: DialogService.completeCropApplied()
        onCancelled: DialogService.completeCancelled("crop")
    }

    KeybindEditorDialog {
        id: keybindDialog
        onSaved: (index, entry) => DialogService.completeKeybindSaved(index, entry)
        onRemoved: (index) => DialogService.completeKeybindRemoved(index)
        onCancelled: DialogService.completeCancelled("keybind")
    }
}
