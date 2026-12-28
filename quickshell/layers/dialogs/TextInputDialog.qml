// layers/dialogs/TextInputDialog.qml
import QtQuick
import QtQuick.Layouts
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

    property bool isOpen: false
    property string title: "Enter text"
    property string placeholder: ""
    property string initialValue: ""

    signal accepted(string text)

    Behavior on opacity {
        NumberAnimation {
            duration: Animations.expressiveFastEffectsDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.expressiveFastEffectsCurve
        }
    }

    function openWithText(dialogTitle, currentText, placeholderText) {
        closeTimer.stop();
        title = dialogTitle || "Enter text";
        initialValue = currentText || "";
        placeholder = placeholderText || "";
        inputField.text = initialValue;
        isOpen = true;
        focusTimer.restart();
    }

    function close() {
        isOpen = false;
        closeTimer.restart();
    }

    Timer {
        id: closeTimer
        interval: Animations.expressiveFastEffectsDuration
    }

    Timer {
        id: focusTimer
        interval: 60
        onTriggered: inputField.forceActiveFocus()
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
        width: Math.min(380, parent.width - 48)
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
            onClicked: {}
        }

        ColumnLayout {
            id: dialogCol
            anchors.fill: parent
            anchors.margins: 24
            spacing: 18

            Text {
                text: popupRoot.title
                font.pixelSize: Properties.fontTitleMedium
                font.weight: Font.DemiBold
                color: Colors.surfaceOn
                Layout.fillWidth: true
            }

            M3TextField {
                id: inputField
                Layout.fillWidth: true
                placeholderText: popupRoot.placeholder
                onAccepted: {
                    popupRoot.accepted(inputField.text.trim());
                    popupRoot.close();
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Properties.unionPadding

                Item { Layout.fillWidth: true }

                // Cancel text button
                Rectangle {
                    implicitWidth: cancelLbl.implicitWidth + 24
                    implicitHeight: 36
                    radius: 18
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

                // Save text button
                Rectangle {
                    implicitWidth: saveLbl.implicitWidth + 24
                    implicitHeight: 36
                    radius: 18
                    clip: true
                    color: saveMouse.containsMouse ? Qt.alpha(Colors.primary, 0.10) : "transparent"

                    Ripple {
                        id: saveRipple
                        anchors.fill: parent
                        rippleColor: Qt.alpha(Colors.primary, 0.18)
                    }

                    Text {
                        id: saveLbl
                        anchors.centerIn: parent
                        text: "Save"
                        font.pixelSize: Properties.fontLabelMedium
                        font.weight: Font.DemiBold
                        color: Colors.primary
                    }

                    MouseArea {
                        id: saveMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onPressed: (m) => saveRipple.burst(m.x, m.y)
                        onClicked: {
                            popupRoot.accepted(inputField.text.trim());
                            popupRoot.close();
                        }
                    }
                }
            }
        }
    }
}
