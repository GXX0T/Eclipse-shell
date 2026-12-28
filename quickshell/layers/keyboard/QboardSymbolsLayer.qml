// layers/keyboard/QboardSymbolsLayer.qml
import QtQuick
import Quickshell
import "./components"
import QtQuick.Layouts
import "../.."
import "../../config"
import "../../M3"
ColumnLayout {
    id: symRoot
    property var layouts: KeyboardLayouts {}
    required property bool secondary
    required property string langCode
    required property real fontScale
    required property bool lightweight
    required property string enterIconName

    signal charTyped(string ch)
    signal backspacePressed()
    signal enterPressed()
    signal toggleSecondary()
    signal switchToLetters()
    signal switchToNumpad()
    signal cursorMoved(int delta)
    signal popupStarted(var item, var items)
    signal popupMoved(real sceneX)
    signal popupCommitted()

    spacing: Math.max(4, Math.round(6 * fontScale))

    RowLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.preferredHeight: 48
        spacing: Math.round(5 * Properties.displayScale)

        Repeater {
            model: symRoot.layouts
                ? (symRoot.secondary ? symRoot.layouts.sym2Row0 : symRoot.layouts.symRow0)
                : []

            KeyButtonComponent {
                required property var modelData
                lightweight: symRoot.lightweight
                readonly property string keyChar: typeof modelData === "string" ? modelData : (modelData && modelData.k ? modelData.k : "")
                Layout.fillWidth: true
                Layout.fillHeight: true
                fontSize: Math.round(18 * symRoot.fontScale)
                label: keyChar
                variants: typeof modelData === "object" && modelData && modelData.v ? modelData.v : []
                onClicked: symRoot.charTyped(keyChar)
                onPopupStarted: (item, items) => symRoot.popupStarted(item, items)
                onPopupMoved: (sx) => symRoot.popupMoved(sx)
                onPopupCommitted: symRoot.popupCommitted()
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.preferredHeight: 48
        spacing: Math.round(5 * Properties.displayScale)

        Repeater {
            model: symRoot.layouts
                ? (symRoot.secondary ? symRoot.layouts.sym2Row1 : symRoot.layouts.symRow1)
                : []

            KeyButtonComponent {
                required property var modelData
                lightweight: symRoot.lightweight
                readonly property string keyChar: modelData && modelData.k ? modelData.k : ""
                Layout.fillWidth: true
                Layout.fillHeight: true
                fontSize: Math.round(18 * symRoot.fontScale)
                label: keyChar
                variants: modelData && modelData.v ? modelData.v : []
                onClicked: symRoot.charTyped(keyChar)
                onPopupStarted: (item, items) => symRoot.popupStarted(item, items)
                onPopupMoved: (sx) => symRoot.popupMoved(sx)
                onPopupCommitted: symRoot.popupCommitted()
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.preferredHeight: 48
        spacing: Math.round(5 * Properties.displayScale)

        KeyButtonComponent {
            Layout.preferredWidth: 52
            Layout.fillHeight: true
            variant: "action"
            lightweight: symRoot.lightweight
            fontSize: Math.round(14 * symRoot.fontScale)
            label: symRoot.secondary ? "?123" : "=<"
            onClicked: symRoot.toggleSecondary()
        }

        Repeater {
            model: symRoot.layouts
                ? (symRoot.secondary ? symRoot.layouts.sym2Row2 : symRoot.layouts.symRow2)
                : []

            KeyButtonComponent {
                required property var modelData
                lightweight: symRoot.lightweight
                readonly property string keyChar: modelData && modelData.k ? modelData.k : ""
                Layout.fillWidth: true
                Layout.fillHeight: true
                fontSize: Math.round(18 * symRoot.fontScale)
                label: keyChar
                variants: modelData && modelData.v ? modelData.v : []
                onClicked: symRoot.charTyped(keyChar)
                onPopupStarted: (item, items) => symRoot.popupStarted(item, items)
                onPopupMoved: (sx) => symRoot.popupMoved(sx)
                onPopupCommitted: symRoot.popupCommitted()
            }
        }

        KeyButtonComponent {
            Layout.preferredWidth: 52
            Layout.fillHeight: true
            variant: "action"
            lightweight: symRoot.lightweight
            autoRepeat: true
            iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("backspace_24dp.svg"))
            iconSize: Math.max(16, Math.round(21 * symRoot.fontScale))
            onClicked: symRoot.backspacePressed()
        }
    }

    RowLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.preferredHeight: 48
        spacing: Math.round(5 * Properties.displayScale)

        KeyButtonComponent {
            Layout.preferredWidth: 58
            Layout.fillHeight: true
            variant: "pillAction"
            lightweight: symRoot.lightweight
            fontSize: Math.round(14 * symRoot.fontScale)
            label: "ABC"
            onClicked: symRoot.switchToLetters()
        }

        KeyButtonComponent {
            Layout.preferredWidth: 40
            Layout.fillHeight: true
            variant: "action"
            lightweight: symRoot.lightweight
            fontSize: Math.round(17 * symRoot.fontScale)
            label: symRoot.secondary ? "<" : ","
            onClicked: symRoot.charTyped(symRoot.secondary ? "<" : ",")
        }

        KeyButtonComponent {
            Layout.preferredWidth: 42
            Layout.fillHeight: true
            variant: "action"
            lightweight: symRoot.lightweight
            fontSize: Math.max(10, Math.round(11 * symRoot.fontScale))
            label: "12\n34"
            onClicked: symRoot.switchToNumpad()
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            readonly property string langLabel: symRoot.layouts ? symRoot.layouts.layoutMeta(symRoot.langCode).title : symRoot.langCode.toUpperCase()

            KeyButtonComponent {
                anchors.fill: parent
                variant: "space"
                lightweight: symRoot.lightweight
                fontSize: Math.round(13 * symRoot.fontScale)
                label: symScrubber.scrubbing ? "◀   " + parent.langLabel + "   ▶" : parent.langLabel
            }

            MouseArea {
                id: symScrubber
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
                            symRoot.cursorMoved(steps);
                            anchorX += steps * stepPx;
                        }
                    }
                }
                onReleased: {
                    if (!scrubbing) symRoot.charTyped(" ");
                    scrubbing = false;
                }
            }
        }

        KeyButtonComponent {
            Layout.preferredWidth: 40
            Layout.fillHeight: true
            variant: "action"
            lightweight: symRoot.lightweight
            fontSize: Math.round(17 * symRoot.fontScale)
            label: symRoot.secondary ? ">" : "."
            onClicked: symRoot.charTyped(symRoot.secondary ? ">" : ".")
        }

        KeyButtonComponent {
            Layout.preferredWidth: 52
            Layout.fillHeight: true
            variant: "primaryCircle"
            lightweight: symRoot.lightweight
            iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + (symRoot.enterIconName))
            iconSize: Math.max(16, Math.round(22 * symRoot.fontScale))
            onClicked: symRoot.enterPressed()
        }
    }
}
