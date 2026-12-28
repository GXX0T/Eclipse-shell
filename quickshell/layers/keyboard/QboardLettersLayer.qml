// layers/keyboard/QboardLettersLayer.qml
import QtQuick
import Quickshell
import "./components"
import QtQuick.Layouts
import "../.."
import "../../config"
import "../../M3"
ColumnLayout {
    id: lettersRoot
    required property var layouts
    required property string langCode
    required property bool isShifted
    required property real fontScale
    required property bool lightweight
    required property string enterIconName
    required property bool emojiSearchActive

    signal charTyped(string ch)
    signal spacePressed()
    signal shiftClicked()
    signal backspacePressed()
    signal enterPressed()
    signal switchToSymbols()
    signal switchToEmoji()
    signal cursorMoved(int delta)
    signal popupStarted(var item, var items)
    signal popupMoved(real sceneX)
    signal popupCommitted()

    property var row0: []
    property var row1: []
    property var row2: []

    function syncRows() {
        if (!layouts) return;
        row0 = layouts.letterRow(langCode, 0);
        row1 = layouts.letterRow(langCode, 1);
        row2 = layouts.letterRow(langCode, 2);
    }

    Component.onCompleted: syncRows()
    onLayoutsChanged: syncRows()
    onLangCodeChanged: syncRows()

    spacing: Math.max(3, Math.round(6 * fontScale))

    // Number row (1..0)
    RowLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.preferredHeight: 42
        spacing: Math.round(5 * Properties.displayScale)

        Repeater {
            model: lettersRoot.layouts.numberRow
            KeyButtonComponent {
                required property var modelData
                lightweight: lettersRoot.lightweight
                Layout.fillWidth: true
                Layout.fillHeight: true
                fontSize: Math.round(17 * lettersRoot.fontScale)
                label: modelData
                onClicked: lettersRoot.charTyped(modelData)
            }
        }
    }

    // Row 1 (QWERTY / ЙЦУКЕН)
    RowLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.preferredHeight: 46
        spacing: Math.round(5 * Properties.displayScale)

        Repeater {
            model: lettersRoot.row0
            KeyButtonComponent {
                required property var modelData
                lightweight: lettersRoot.lightweight
                readonly property string keyChar: modelData.k || ""
                Layout.fillWidth: true
                Layout.fillHeight: true
                fontSize: Math.round(18 * lettersRoot.fontScale)
                label: lettersRoot.isShifted ? keyChar.toUpperCase() : keyChar
                hintLabel: modelData.h || ""
                variants: modelData.v || []
                onClicked: lettersRoot.charTyped(keyChar)
                onPopupStarted: (item, items) => lettersRoot.popupStarted(item, items)
                onPopupMoved: (sx) => lettersRoot.popupMoved(sx)
                onPopupCommitted: lettersRoot.popupCommitted()
            }
        }
    }

    // Row 2 (ASDF / ФЫВА)
    RowLayout {
        Layout.fillWidth: true
        Layout.leftMargin: lettersRoot.row1.length <= 9 ? 14 : 0
        Layout.rightMargin: lettersRoot.row1.length <= 9 ? 14 : 0
        Layout.fillHeight: true
        Layout.preferredHeight: 46
        spacing: Math.round(5 * Properties.displayScale)

        Repeater {
            model: lettersRoot.row1
            KeyButtonComponent {
                required property var modelData
                lightweight: lettersRoot.lightweight
                readonly property string keyChar: modelData.k || ""
                Layout.fillWidth: true
                Layout.fillHeight: true
                fontSize: Math.round(18 * lettersRoot.fontScale)
                label: lettersRoot.isShifted ? keyChar.toUpperCase() : keyChar
                hintLabel: modelData.h || ""
                variants: modelData.v || []
                onClicked: lettersRoot.charTyped(keyChar)
                onPopupStarted: (item, items) => lettersRoot.popupStarted(item, items)
                onPopupMoved: (sx) => lettersRoot.popupMoved(sx)
                onPopupCommitted: lettersRoot.popupCommitted()
            }
        }
    }

    // Row 3 (Shift + ZXCV / ЯЧСМ + Backspace)
    RowLayout {
        readonly property real sideKeyWeight: lettersRoot.row2.length >= 9 ? 1.12 : 1.45
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.preferredHeight: 46
        spacing: Math.round(5 * Properties.displayScale)

        KeyButtonComponent {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            Layout.preferredWidth: 40 * parent.sideKeyWeight
            Layout.fillHeight: true
            variant: "action"
            lightweight: lettersRoot.lightweight
            active: lettersRoot.isShifted
            iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("shift_24dp.svg"))
            iconSize: Math.max(16, Math.round(22 * lettersRoot.fontScale))
            onClicked: lettersRoot.shiftClicked()
        }

        Repeater {
            model: lettersRoot.row2
            KeyButtonComponent {
                required property var modelData
                lightweight: lettersRoot.lightweight
                readonly property string keyChar: modelData.k || ""
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                Layout.preferredWidth: 40
                Layout.fillHeight: true
                fontSize: Math.round(18 * lettersRoot.fontScale)
                label: lettersRoot.isShifted ? keyChar.toUpperCase() : keyChar
                hintLabel: modelData.h || ""
                variants: modelData.v || []
                onClicked: lettersRoot.charTyped(keyChar)
                onPopupStarted: (item, items) => lettersRoot.popupStarted(item, items)
                onPopupMoved: (sx) => lettersRoot.popupMoved(sx)
                onPopupCommitted: lettersRoot.popupCommitted()
            }
        }

        KeyButtonComponent {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            Layout.preferredWidth: 40 * parent.sideKeyWeight
            Layout.fillHeight: true
            variant: "action"
            lightweight: lettersRoot.lightweight
            autoRepeat: true
            iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("backspace_24dp.svg"))
            iconSize: Math.max(16, Math.round(21 * lettersRoot.fontScale))
            onClicked: lettersRoot.backspacePressed()
        }
    }

    // Row 4 (?123, comma, Emoji, Spacebar, period, Enter)
    RowLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.preferredHeight: 46
        spacing: Math.round(5 * Properties.displayScale)

        KeyButtonComponent {
            Layout.preferredWidth: 58
            Layout.fillHeight: true
            variant: "pillAction"
            lightweight: lettersRoot.lightweight
            fontSize: Math.round(14 * lettersRoot.fontScale)
            label: "?123"
            onClicked: lettersRoot.switchToSymbols()
        }

        KeyButtonComponent {
            Layout.preferredWidth: 40
            Layout.fillHeight: true
            variant: "action"
            lightweight: lettersRoot.lightweight
            fontSize: Math.round(17 * lettersRoot.fontScale)
            label: ","
            onClicked: lettersRoot.charTyped(",")
        }

        KeyButtonComponent {
            Layout.preferredWidth: 42
            Layout.fillHeight: true
            variant: "action"
            lightweight: lettersRoot.lightweight
            iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("mood_24dp.svg"))
            iconSize: Math.max(16, Math.round(21 * lettersRoot.fontScale))
            onClicked: lettersRoot.switchToEmoji()
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            readonly property string langLabel: lettersRoot.layouts ? lettersRoot.layouts.layoutMeta(lettersRoot.langCode).title : lettersRoot.langCode.toUpperCase()

            KeyButtonComponent {
                anchors.fill: parent
                variant: "space"
                lightweight: lettersRoot.lightweight
                fontSize: Math.round(13 * lettersRoot.fontScale)
                label: letterScrubber.scrubbing ? "◀   " + parent.langLabel + "   ▶" : parent.langLabel
            }

            MouseArea {
                id: letterScrubber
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
                            lettersRoot.cursorMoved(steps);
                            anchorX += steps * stepPx;
                        }
                    }
                }
                onReleased: {
                    if (!scrubbing) lettersRoot.spacePressed();
                    scrubbing = false;
                }
            }
        }

        KeyButtonComponent {
            Layout.preferredWidth: 40
            Layout.fillHeight: true
            variant: "action"
            lightweight: lettersRoot.lightweight
            fontSize: Math.round(17 * lettersRoot.fontScale)
            label: "."
            onClicked: lettersRoot.charTyped(".")
        }

        KeyButtonComponent {
            Layout.preferredWidth: 52
            Layout.fillHeight: true
            variant: "primaryCircle"
            lightweight: lettersRoot.lightweight
            iconSource: lettersRoot.emojiSearchActive ? Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("search_24dp.svg")) : Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + (lettersRoot.enterIconName))
            iconSize: Math.max(16, Math.round(22 * lettersRoot.fontScale))
            onClicked: lettersRoot.enterPressed()
        }
    }
}
