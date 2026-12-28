// layers/dialogs/KeybindEditorDialog.qml

import QtQuick
import QtQuick.Layouts
import Quickshell
import "../.."
import "../../config"
import "../../components"
import "../../M3"
import "../../utils"

Item {
    id: popupRoot
    anchors.fill: parent
    visible: isOpen || closeTimer.running
    opacity: isOpen ? 1.0 : 0.0
    z: 50

    property bool isOpen: false
    property bool captureActive: false
    property int editingIndex: -1
    property string editMods: "SUPER"
    property string editKey: ""
    property string editDispatcher: "exec"
    property string editArg: ""
    property string editDescription: ""
    property string editOptions: ""

    signal saved(int index, var entry)
    signal removed(int index)

    readonly property var actionPresets: [
        {
            label: "Run app or command", value: "exec"
        },
        {
            label: "Close active window", value: "killactive"
        },
        {
            label: "Toggle floating", value: "togglefloating"
        },
        {
            label: "Toggle fullscreen", value: "fullscreen"
        },
        {
            label: "Switch workspace", value: "workspace"
        },
        {
            label: "Move window to workspace", value: "movetoworkspace"
        },
        {
            label: "Toggle scratchpad", value: "togglespecialworkspace"
        },
        {
            label: "Move focus", value: "movefocus"
        }
    ]

    Behavior on opacity {
        NumberAnimation {
            duration: Animations.expressiveFastEffectsDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.expressiveFastEffectsCurve
        }
    }

    function setCaptureMode(active) {
        if (captureActive === active) return;
        captureActive = active;
        if (active) {
            keyListener.forceActiveFocus();
            Quickshell.execDetached(["hyprctl", "dispatch", "submap", "quickshell_capture"]);
        } else {
            Quickshell.execDetached(["hyprctl", "dispatch", "submap", "reset"]);
        }
    }

    function openNew() {
        closeTimer.stop();
        editingIndex = -1;
        editMods = "SUPER";
        editKey = "";
        editDispatcher = "exec";
        editArg = "";
        editDescription = "";
        editOptions = "";
        isOpen = true;
        focusTimer.restart();
    }

    function openEdit(index, item) {
        closeTimer.stop();
        editingIndex = index;
        editMods = item.mods || "SUPER";
        editKey = item.key || "";
        editDispatcher = item.dispatcher || "exec";
        editArg = item.arg || "";
        editDescription = item.title || item.description || "";
        editOptions = item.options || "";
        isOpen = true;
        focusTimer.restart();
    }

    function close() {
        setCaptureMode(false);
        isOpen = false;
        closeTimer.restart();
    }

    onVisibleChanged: {
        if (!visible) setCaptureMode(false);
    }

    function qtKeyToHyprKey(event) {
        if (event.key === Qt.Key_Super_L || event.key === Qt.Key_Super_R ||
            event.key === Qt.Key_Meta || event.key === Qt.Key_Control ||
            event.key === Qt.Key_Alt || event.key === Qt.Key_Shift) {
            return "";
        }
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) return "Return";
        if (event.key === Qt.Key_Space) return "SPACE";
        if (event.key === Qt.Key_Escape) return "Escape";
        if (event.key === Qt.Key_Tab) return "Tab";
        if (event.key === Qt.Key_Backspace) return "BackSpace";
        if (event.key === Qt.Key_Delete) return "Delete";
        if (event.key === Qt.Key_Left) return "left";
        if (event.key === Qt.Key_Right) return "right";
        if (event.key === Qt.Key_Up) return "up";
        if (event.key === Qt.Key_Down) return "down";
        if (event.key === Qt.Key_Equal) return "equal";
        if (event.key === Qt.Key_Plus) return "plus";
        if (event.key === Qt.Key_Minus) return "minus";
        if (event.key >= Qt.Key_F1 && event.key <= Qt.Key_F12) {
            return "F" + (event.key - Qt.Key_F1 + 1);
        }
        if (event.text && event.text.trim().length === 1) {
            return event.text.trim().toUpperCase();
        }
        return "";
    }

    function buildKeyTokens(modsStr, keyStr) {
        const tokens = [];
        const rawMods = (modsStr || "").split(/[\s_+]+/).filter(Boolean);
        for (let i = 0; i < rawMods.length; ++i) {
            const up = rawMods[i].toUpperCase();
            if (up === "SUPER" || up === "MOD4") {
                tokens.push( {
                    icon: "\udb81\ude33", label: "Meta", isMod: true
                });
            } else if (up === "CTRL" || up === "CONTROL") {
                tokens.push( {
                    icon: "\udb81\ude34", label: "Ctrl", isMod: true
                });
            } else if (up === "ALT" || up === "MOD1") {
                tokens.push( {
                    icon: "\udb81\ude35", label: "Alt", isMod: true
                });
            } else if (up === "SHIFT") {
                tokens.push( {
                    icon: "\udb81\ude36", label: "Shift", isMod: true
                });
            } else {
                tokens.push( {
                    icon: "", label: rawMods[i], isMod: true
                });
            }
        }

        const k = (keyStr || "").trim();
        if (k !== "") {
            const low = k.toLowerCase();
            const keyMap = {
                "return": {
                    icon: "\udb80\udf11", label: "Enter"
                },
                "enter": {
                    icon: "\udb80\udf11", label: "Enter"
                },
                "space": {
                    icon: "\udb84\udc50", label: "Space"
                },
                "backspace": {
                    icon: "\udb80\udc6e", label: "Backspace"
                },
                "tab": {
                    icon: "\udb81\udcb2", label: "Tab"
                },
                "escape": {
                    icon: "", label: "Esc"
                },
                "left": {
                    icon: "", label: "←"
                },
                "right": {
                    icon: "", label: "→"
                },
                "up": {
                    icon: "", label: "↑"
                },
                "down": {
                    icon: "", label: "↓"
                },
                "mouse:272": {
                    icon: "\udb80\udf7d", label: "Left Click"
                },
                "mouse:273": {
                    icon: "\udb80\udf7d", label: "Right Click"
                },
                "mouse_up": {
                    icon: "\udb80\udf7d", label: "Scroll Up"
                },
                "mouse_down": {
                    icon: "\udb80\udf7d", label: "Scroll Down"
                },
                "equal": {
                    icon: "", label: "="
                },
                "minus": {
                    icon: "", label: "-"
                },
                "plus": {
                    icon: "", label: "+"
                }
            };
            if (keyMap[low]) {
                tokens.push( {
                    icon: keyMap[low].icon, label: keyMap[low].label, isMod: false
                });
            } else {
                tokens.push( {
                    icon: "", label: k.length === 1 ? k.toUpperCase() : k, isMod: false
                });
            }
        }
        return tokens;
    }

    Timer {
        id: closeTimer
        interval: Animations.expressiveFastEffectsDuration
    }

    Timer {
        id: focusTimer
        interval: 60
        onTriggered: popupRoot.setCaptureMode(true)
    }

    FontLoader {
        id: googleSansFlex
        source: "../../fonts/GoogleSansFlex.ttf"
    }

    // Dimmed Scrim

    Rectangle {
        anchors.fill: parent
        color: Colors.scrim ?? "#000000"
        opacity: 0.55

        MouseArea {
            anchors.fill: parent
            onClicked: popupRoot.close()
        }
    }

    // Centered Material 3 Expressive Dialog Card

    Rectangle {
        id: dialogCard
        width: Math.min(440, parent.width - 48)
        height: dialogCol.implicitHeight + 48
        anchors.centerIn: parent
        radius: Properties.sys.shape.extraLarge
        color: Colors.surfaceContainerHigh
        clip: true
        scale: popupRoot.isOpen ? 1.0 : 0.90

        Behavior on scale {
            NumberAnimation {
                duration: Animations.expressiveDefaultSpatialDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveDefaultSpatialCurve
            }
        }

        MouseArea {
            anchors.fill: parent
            onClicked: popupRoot.setCaptureMode(true)
        }

        // Capture keys before child items handle them.

        FocusScope {
            id: keyListener
            focus: popupRoot.isOpen && !titleField.inputFocused && !argField.inputFocused
            Keys.priority: Keys.BeforeItem

            onActiveFocusChanged: {
                if (!activeFocus && popupRoot.captureActive) {
                    popupRoot.setCaptureMode(false);
                }
            }

            Keys.onPressed: (event) => {
                if (!popupRoot.isOpen) return;
                const hyprKey = popupRoot.qtKeyToHyprKey(event);
                if (!hyprKey) {
                    event.accepted = true;
                    return;
                }
                const mods = [];
                if (event.modifiers & Qt.MetaModifier) mods.push("SUPER");
                if (event.modifiers & Qt.ControlModifier) mods.push("CTRL");
                if (event.modifiers & Qt.AltModifier) mods.push("ALT");
                if (event.modifiers & Qt.ShiftModifier) mods.push("SHIFT");
                popupRoot.editMods = mods.join(" ");
                popupRoot.editKey = hyprKey;
                popupRoot.setCaptureMode(false);
                event.accepted = true;
            }
        }

        ColumnLayout {
            id: dialogCol
            anchors.fill: parent
            anchors.margins: 24
            spacing: Math.round(16 * Properties.displayScale)

            Text {
                text: popupRoot.editingIndex >= 0 ? "Edit shortcut" : "New shortcut"
                font.family: googleSansFlex.name
                font.pixelSize: Properties.fontTitleMedium
                font.weight: Font.DemiBold
                color: Colors.surfaceOn
                Layout.fillWidth: true
            }

            // Borderless Material 3 Keycap Capture Well

            Rectangle {
                Layout.fillWidth: true
                height: Math.round(84 * Properties.displayScale)
                radius: Math.round(20 * Properties.displayScale)
                color: popupRoot.captureActive
                ? Colors.surfaceContainerHighest
                : Colors.surfaceContainer

                Behavior on color {
                    ColorAnimation {
                        duration: Animations.expressiveFastEffectsDuration
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Animations.expressiveFastEffectsCurve
                    }
                }

                Column {
                    anchors.centerIn: parent
                    spacing: Math.round(8 * Properties.displayScale)

                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        visible: popupRoot.editKey.trim().length > 0
                        spacing: Math.round(6 * Properties.displayScale)

                        Repeater {
                            model: popupRoot.buildKeyTokens(popupRoot.editMods, popupRoot.editKey)

                            Row {
                                required property var modelData
                                required property int index
                                spacing: Math.round(6 * Properties.displayScale)

                                Text {
                                    visible: index > 0
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "+"
                                    font.family: googleSansFlex.name
                                    font.pixelSize: 13
                                    font.weight: Font.Bold
                                    color: Colors.outline
                                }

                                Rectangle {
                                    anchors.verticalCenter: parent.verticalCenter
                                    height: Math.round(32 * Properties.displayScale)
                                    implicitWidth: capRow.implicitWidth + 20
                                    radius: Math.round(10 * Properties.displayScale)
                                    color: modelData.isMod ? Colors.primary : Colors.secondaryContainer

                                    Row {
                                        id: capRow
                                        anchors.centerIn: parent
                                        spacing: Math.round(5 * Properties.displayScale)

                                        Text {
                                            visible: modelData.icon !== ""
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: modelData.icon
                                            font.pixelSize: 15
                                            color: modelData.isMod ? Colors.primaryOn : Colors.secondaryContainerOn
                                        }

                                        Text {
                                            visible: modelData.label !== ""
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: modelData.label
                                            font.family: googleSansFlex.name
                                            font.pixelSize: 13
                                            font.weight: Font.DemiBold
                                            color: modelData.isMod ? Colors.primaryOn : Colors.secondaryContainerOn
                                        }
                                    }
                                }
                            }
                        }
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: popupRoot.captureActive
                        ? "Listening — press your new key combination..."
                        : "Tap here to record a new key combination"
                        font.family: googleSansFlex.name
                        font.pixelSize: Properties.fontLabelSmall
                        font.weight: popupRoot.captureActive ? Font.Medium : Font.Normal
                        color: popupRoot.captureActive ? Colors.primary : Colors.surfaceVariantOn
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: popupRoot.setCaptureMode(true)
                }
            }
            // Action Selector Dropdown

            M3Dropdown {
                Layout.fillWidth: true
                label: "Action"
                options: popupRoot.actionPresets
                currentIndex: {
                    for (let i = 0; i < popupRoot.actionPresets.length; ++i) {
                        if (popupRoot.actionPresets[i].value === popupRoot.editDispatcher) return i;
                    }
                    return 0;
                }
                onActivated: (idx, val) => {
                    popupRoot.editDispatcher = val;
                    popupRoot.setCaptureMode(false);
                }
            }
            // Target / Command Field

            M3TextField {
                id: argField
                visible: {
                    const d = popupRoot.editDispatcher;
                    return d !== "killactive" && d !== "togglefloating" && d !== "pseudo" && d !== "togglesplit" && d !== "movewindow" && d !== "resizewindow";
                }
                Layout.fillWidth: true
                label: popupRoot.editDispatcher === "exec" ? "Command" : "Target"
                placeholderText: "e.g. kitty, 1, left"
                text: popupRoot.editArg
                onTextChanged: popupRoot.editArg = text
            }
            // Friendly Shortcut Name Field

            M3TextField {
                id: titleField
                Layout.fillWidth: true
                label: "Shortcut name"
                placeholderText: "e.g. Open terminal"
                text: popupRoot.editDescription
                onTextChanged: popupRoot.editDescription = text
            }
            // Bottom Action Buttons

            RowLayout {
                Layout.fillWidth: true
                spacing: Properties.unionPadding
                // Remove button (only when editing existing)

                Rectangle {
                    visible: popupRoot.editingIndex >= 0
                    implicitWidth: removeLbl.implicitWidth + 24
                    implicitHeight: 36
                    radius: Math.round(18 * Properties.displayScale)
                    clip: true
                    color: removeMouse.containsMouse ? Qt.alpha(Colors.error, 0.12) : "transparent"

                    Ripple {
                        id: removeRipple
                        anchors.fill: parent
                        rippleColor: Qt.alpha(Colors.error, 0.18)
                    }

                    Text {
                        id: removeLbl
                        anchors.centerIn: parent
                        text: "Remove"
                        font.pixelSize: Properties.fontLabelMedium
                        font.weight: Font.DemiBold
                        color: Colors.error
                    }

                    MouseArea {
                        id: removeMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onPressed: (m) => removeRipple.burst(m.x, m.y)
                        onClicked: {
                            const idx = popupRoot.editingIndex;
                            popupRoot.close();
                            popupRoot.removed(idx);
                        }
                    }
                }

                Item {
                    Layout.fillWidth: true
                }
                // Cancel text button

                Rectangle {
                    implicitWidth: cancelLbl.implicitWidth + 24
                    implicitHeight: 36
                    radius: Math.round(18 * Properties.displayScale)
                    clip: true
                    color: cancelMouse.containsMouse ? Qt.alpha(Colors.primary, 0.10) : "transparent"

                    Ripple {
                        id: cancelRipple
                        anchors.fill: parent
                        rippleColor: Qt.alpha(Colors.primary, 0.18)
                    }

                    Text {
                        id: cancelLbl
                        anchors.centerIn: parent
                        text: "Cancel"
                        font.pixelSize: Properties.fontLabelMedium
                        font.weight: Font.DemiBold
                        color: Colors.primary
                    }

                    MouseArea {
                        id: cancelMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onPressed: (m) => cancelRipple.burst(m.x, m.y)
                        onClicked: popupRoot.close()
                    }
                }
                // Save filled pill button

                M3PillButton {
                    text: "Save"
                    variant: "filled"
                    implicitHeight: 36
                    enabled: popupRoot.editKey.trim().length > 0 && popupRoot.editDispatcher.trim().length > 0
                    onClicked: {
                        popupRoot.saved(popupRoot.editingIndex, {
                            mods: popupRoot.editMods,
                            key: popupRoot.editKey,
                            dispatcher: popupRoot.editDispatcher,
                            arg: popupRoot.editArg,
                            options: popupRoot.editOptions,
                            description: popupRoot.editDescription
                        });
                        popupRoot.close();
                    }
                }
            }
        }
    }
}
