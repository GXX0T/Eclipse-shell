// layers/keyboard/DesktopKeyboardLayer.qml
import QtQuick
import Quickshell
import "./components"
import QtQuick.Layouts
import "../.."
import "../../config"
import "../../M3"
ColumnLayout {
    id: desktopRoot
    required property var layouts
    required property string langCode
    property string langTitle: "English (US)"
    required property bool isShifted
    required property int ctrlState
    required property int altState
    required property real fontScale
    required property bool lightweight
    required property string enterIconName

    signal keyTriggered(var item)
    signal spacePressed()
    signal cursorMoved(int delta)

    spacing: Math.max(3, Math.round(5 * fontScale))

    // PC Row 0: Esc, F1..F12, PrtSc, Del
    RowLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.preferredHeight: 34
        spacing: Properties.sys.grid.xs

        Repeater {
            model: desktopRoot.layouts.pcRow0

            KeyButtonComponent {
                required property var modelData
                lightweight: desktopRoot.lightweight
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: (modelData.w || 1.0) * 40
                variant: "action"
                fontSize: Math.max(10, Math.round(12 * desktopRoot.fontScale))
                label: modelData.k
                onClicked: desktopRoot.keyTriggered(modelData)
            }
        }
    }

    // PC Row 1: ` 1..0 - = Backspace
    RowLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.preferredHeight: 42
        spacing: Properties.sys.grid.xs

        Repeater {
            model: desktopRoot.layouts.pcRow(desktopRoot.langCode, 0)

            KeyButtonComponent {
                required property var modelData
                lightweight: desktopRoot.lightweight
                readonly property bool isBs: modelData.code === "bs"
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: (modelData.w || 1.0) * 40
                variant: isBs ? "action" : "normal"
                autoRepeat: isBs
                iconSource: isBs ? Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("backspace_24dp.svg")) : ""
                iconSize: Math.max(15, Math.round(19 * desktopRoot.fontScale))
                fontSize: Math.max(12, Math.round(15 * desktopRoot.fontScale))
                hintLabel: !isBs && modelData.s ? modelData.s : ""
                label: isBs ? "" : (desktopRoot.isShifted && modelData.s ? modelData.s : modelData.k)
                onClicked: desktopRoot.keyTriggered(modelData)
            }
        }
    }

    // PC Row 2: Tab, QWERTYUIOP, [ ] \
    RowLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.preferredHeight: 42
        spacing: Properties.sys.grid.xs

        Repeater {
            model: desktopRoot.layouts.pcRow(desktopRoot.langCode, 1)

            KeyButtonComponent {
                required property var modelData
                lightweight: desktopRoot.lightweight
                readonly property bool isTab: modelData.code === "tab"
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: (modelData.w || 1.0) * 40
                variant: isTab ? "action" : "normal"
                fontSize: isTab ? Math.max(11, Math.round(13 * desktopRoot.fontScale)) : Math.max(13, Math.round(16 * desktopRoot.fontScale))
                hintLabel: !isTab && modelData.s ? modelData.s : ""
                label: isTab
                    ? "Tab"
                    : (desktopRoot.isShifted ? (modelData.s || modelData.k.toUpperCase()) : modelData.k)
                onClicked: desktopRoot.keyTriggered(modelData)
            }
        }
    }

    // PC Row 3: Staggered ASDFGHJKL, ; ' Enter
    RowLayout {
        Layout.fillWidth: true
        Layout.leftMargin: Math.round(28 * desktopRoot.fontScale)
        Layout.fillHeight: true
        Layout.preferredHeight: 42
        spacing: Properties.sys.grid.xs

        Repeater {
            model: desktopRoot.layouts.pcRow(desktopRoot.langCode, 2)

            KeyButtonComponent {
                required property var modelData
                lightweight: desktopRoot.lightweight
                readonly property bool isRet: modelData.code === "ret"
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: (modelData.w || 1.0) * 40
                variant: isRet ? "action" : "normal"
                iconSource: isRet ? Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + (desktopRoot.enterIconName)) : ""
                iconSize: Math.max(16, Math.round(20 * desktopRoot.fontScale))
                fontSize: Math.max(13, Math.round(16 * desktopRoot.fontScale))
                hintLabel: !isRet && modelData.s ? modelData.s : ""
                label: isRet
                    ? ""
                    : (desktopRoot.isShifted ? (modelData.s || modelData.k.toUpperCase()) : modelData.k)
                onClicked: desktopRoot.keyTriggered(modelData)
            }
        }
    }

    // PC Row 4: Shift, ZXCVBNM, , . / Shift
    RowLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.preferredHeight: 42
        spacing: Properties.sys.grid.xs

        Repeater {
            model: desktopRoot.layouts.pcRow(desktopRoot.langCode, 3)

            KeyButtonComponent {
                required property var modelData
                lightweight: desktopRoot.lightweight
                readonly property bool isShiftKey: modelData.code === "shift"
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: (modelData.w || 1.0) * 40
                variant: isShiftKey ? "action" : "normal"
                active: isShiftKey && desktopRoot.isShifted
                fontSize: isShiftKey ? Math.max(11, Math.round(13 * desktopRoot.fontScale)) : Math.max(13, Math.round(16 * desktopRoot.fontScale))
                hintLabel: !isShiftKey && modelData.s ? modelData.s : ""
                label: isShiftKey
                    ? "Shift"
                    : (desktopRoot.isShifted ? (modelData.s || modelData.k.toUpperCase()) : modelData.k)
                onClicked: desktopRoot.keyTriggered(modelData)
            }
        }
    }

    // PC Row 5: Ctrl, Alt, Spacebar, Alt, Menu, Ctrl
    RowLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.preferredHeight: 42
        spacing: Properties.sys.grid.xs

        KeyButtonComponent {
            Layout.preferredWidth: 58
            Layout.fillHeight: true
            variant: "action"
            lightweight: desktopRoot.lightweight
            active: desktopRoot.ctrlState > 0
            fontSize: Math.max(11, Math.round(13 * desktopRoot.fontScale))
            label: "Ctrl"
            onClicked: desktopRoot.keyTriggered({ code: "ctrl" })
        }

        KeyButtonComponent {
            Layout.preferredWidth: 52
            Layout.fillHeight: true
            variant: "action"
            lightweight: desktopRoot.lightweight
            active: desktopRoot.altState > 0
            fontSize: Math.max(11, Math.round(13 * desktopRoot.fontScale))
            label: "Alt"
            onClicked: desktopRoot.keyTriggered({ code: "alt" })
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            readonly property string langLabel: desktopRoot.langTitle

            KeyButtonComponent {
                anchors.fill: parent
                variant: "space"
                lightweight: desktopRoot.lightweight
                fontSize: Math.round(13 * desktopRoot.fontScale)
                label: pcScrubber.scrubbing ? "◀   " + parent.langLabel + "   ▶" : parent.langLabel
            }

            MouseArea {
                id: pcScrubber
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                property real anchorX: 0
                property bool scrubbing: false
                readonly property real stepPx: 18
                onPressed: (mouse) => { anchorX = mouse.x; scrubbing = false; }
                onPositionChanged: (mouse) => {
                    if (!pressed) return;
                    const dx = mouse.x - anchorX;
                    if (!scrubbing && Math.abs(dx) >= 16) scrubbing = true;
                    if (scrubbing) {
                        const steps = Math.trunc(dx / stepPx);
                        if (steps !== 0) {
                            desktopRoot.cursorMoved(steps);
                            anchorX += steps * stepPx;
                        }
                    }
                }
                onReleased: {
                    if (!scrubbing) desktopRoot.spacePressed();
                    scrubbing = false;
                }
            }
        }

        KeyButtonComponent {
            Layout.preferredWidth: 52
            Layout.fillHeight: true
            variant: "action"
            active: desktopRoot.altState > 0
            fontSize: Math.max(11, Math.round(13 * desktopRoot.fontScale))
            label: "Alt"
            onClicked: desktopRoot.keyTriggered({ code: "alt" })
        }

        KeyButtonComponent {
            Layout.preferredWidth: 58
            Layout.fillHeight: true
            variant: "action"
            fontSize: Math.max(11, Math.round(13 * desktopRoot.fontScale))
            label: "Menu"
            onClicked: desktopRoot.keyTriggered({ code: "menu" })
        }

        KeyButtonComponent {
            Layout.preferredWidth: 58
            Layout.fillHeight: true
            variant: "action"
            active: desktopRoot.ctrlState > 0
fontSize: Math.max(11, Math.round(13 * desktopRoot.fontScale))
label: "Ctrl"
onClicked: desktopRoot.keyTriggered({ code: "ctrl" })
}
}
}
