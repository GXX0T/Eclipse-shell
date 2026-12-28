// layers/keyboard/QboardNumpadLayer.qml
import QtQuick
import Quickshell
import "./components"
import QtQuick.Layouts
import "../.."
import "../../config"
import "../../M3"
RowLayout {
    id: numRoot
    required property real fontScale
    required property bool lightweight
    required property string enterIconName

    signal charTyped(string ch)
    signal backspacePressed()
    signal enterPressed()
    signal switchToLetters()
    signal switchToSymbols()

    spacing: Math.round(5 * Properties.displayScale)

    // Left operator column (+, -, *, /, ABC)
    ColumnLayout {
        Layout.preferredWidth: 58
        Layout.fillHeight: true
        spacing: Math.round(5 * Properties.displayScale)

        Repeater {
            model: ["+", "-", "*", "/"]
            KeyButtonComponent {
                required property string modelData
                Layout.fillWidth: true
                Layout.fillHeight: true
                variant: "action"
                lightweight: numRoot.lightweight
                fontSize: Math.round(18 * numRoot.fontScale)
                label: modelData
                onClicked: numRoot.charTyped(modelData)
            }
        }

        KeyButtonComponent {
            Layout.fillWidth: true
            Layout.fillHeight: true
            variant: "pillAction"
            lightweight: numRoot.lightweight
            fontSize: Math.round(14 * numRoot.fontScale)
            label: "ABC"
            onClicked: numRoot.switchToLetters()
        }
    }

    Rectangle {
        Layout.preferredWidth: 1
        Layout.fillHeight: true
        Layout.topMargin: 6
        Layout.bottomMargin: 54
        color: Colors.outlineVariant
    }

    // Center 3x4 Numpad Grid
    ColumnLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        spacing: Math.round(5 * Properties.displayScale)

        Repeater {
            model: [["1", "2", "3"], ["4", "5", "6"], ["7", "8", "9"]]
            RowLayout {
                required property var modelData
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: Math.round(5 * Properties.displayScale)

                Repeater {
                    model: modelData
                    KeyButtonComponent {
                        required property string modelData
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        lightweight: numRoot.lightweight
                        fontSize: Math.round(20 * numRoot.fontScale)
                        label: modelData
                        onClicked: numRoot.charTyped(modelData)
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: Math.round(5 * Properties.displayScale)

            KeyButtonComponent {
                Layout.preferredWidth: 42
                Layout.fillHeight: true
                variant: "action"
                lightweight: numRoot.lightweight
                fontSize: Math.round(17 * numRoot.fontScale)
                label: ","
                onClicked: numRoot.charTyped(",")
            }

            KeyButtonComponent {
                Layout.preferredWidth: 52
                Layout.fillHeight: true
                variant: "action"
                lightweight: numRoot.lightweight
                fontSize: Math.round(13 * numRoot.fontScale)
                label: "!?#"
                onClicked: numRoot.switchToSymbols()
            }

            KeyButtonComponent {
                Layout.fillWidth: true
                Layout.fillHeight: true
                lightweight: numRoot.lightweight
                fontSize: Math.round(20 * numRoot.fontScale)
                label: "0"
                onClicked: numRoot.charTyped("0")
            }

            KeyButtonComponent {
                Layout.preferredWidth: 48
                Layout.fillHeight: true
                variant: "action"
                lightweight: numRoot.lightweight
                fontSize: Math.round(18 * numRoot.fontScale)
                label: "="
                onClicked: numRoot.charTyped("=")
            }

            KeyButtonComponent {
                Layout.preferredWidth: 42
                Layout.fillHeight: true
                variant: "action"
                lightweight: numRoot.lightweight
                fontSize: Math.round(17 * numRoot.fontScale)
                label: "."
                onClicked: numRoot.charTyped(".")
            }
        }
    }

    // Right utility column (%, Space, Backspace, Enter)
    ColumnLayout {
        Layout.preferredWidth: 52
        Layout.fillHeight: true
        spacing: Math.round(5 * Properties.displayScale)

        KeyButtonComponent {
            Layout.fillWidth: true
            Layout.fillHeight: true
            variant: "action"
            lightweight: numRoot.lightweight
            fontSize: Math.round(17 * numRoot.fontScale)
            label: "%"
            onClicked: numRoot.charTyped("%")
        }

        KeyButtonComponent {
            Layout.fillWidth: true
            Layout.fillHeight: true
            variant: "action"
            lightweight: numRoot.lightweight
            fontSize: Math.round(17 * numRoot.fontScale)
            label: "␣"
            onClicked: numRoot.charTyped(" ")
        }

        KeyButtonComponent {
            Layout.fillWidth: true
            Layout.fillHeight: true
            variant: "action"
            lightweight: numRoot.lightweight
            autoRepeat: true
            iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("backspace_24dp.svg"))
            iconSize: Math.max(16, Math.round(21 * numRoot.fontScale))
            onClicked: numRoot.backspacePressed()
        }

        KeyButtonComponent {
            Layout.fillWidth: true
            Layout.fillHeight: true
            variant: "primaryCircle"
            lightweight: numRoot.lightweight
            iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + (numRoot.enterIconName))
            iconSize: Math.max(16, Math.round(22 * numRoot.fontScale))
            onClicked: numRoot.enterPressed()
        }
    }
}
