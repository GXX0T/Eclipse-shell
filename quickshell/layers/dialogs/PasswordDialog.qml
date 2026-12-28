// layers/dialogs/PasswordDialog.qml
import QtQuick
import "../.."
import "../../config"
import "../../components"
import "../../M3"

Item {
    id: root
    anchors.fill: parent

    property bool isOpen: false
    property string title: "Hotspot password"
    property string helperText: "Must be at least 8 characters"
    property int minLength: 8
    property string submitLabel: "Save"

    signal accepted(string password)
    signal cancelled()

    property real animProgress: isOpen ? 1.0 : 0.0
    visible: isOpen || closeTimer.running

    Behavior on animProgress {
        NumberAnimation {
            duration: root.isOpen
                ? Animations.expressiveFastSpatialDuration
                : Animations.expressiveFastEffectsDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root.isOpen
                ? Animations.expressiveFastSpatialCurve
                : Animations.expressiveFastEffectsCurve
        }
    }

    Timer {
        id: closeTimer
        interval: Animations.expressiveFastEffectsDuration
        repeat: false
    }

    Timer {
        id: focusTimer
        interval: 60
        repeat: false
        onTriggered: passwordField.forceInputFocus()
    }

    function openWithPassword(dialogTitle, currentPassword, opts) {
        const o = opts || {};
        title = dialogTitle || "Hotspot password";
        minLength = o.minLength !== undefined ? o.minLength : 8;
        helperText = o.helperText !== undefined ? o.helperText : (minLength > 0 ? ("Must be at least " + minLength + " characters") : "Enter your password (leave empty if none)");
        submitLabel = o.submitLabel || "Save";
        passwordField.passwordVisible = false;
        passwordField.text = currentPassword || "";
        closeTimer.stop();
        isOpen = true;
        focusTimer.restart();
    }

    function close() {
        if (!isOpen) return;
        isOpen = false;
        closeTimer.restart();
    }

    function cancel() {
        close();
        cancelled();
    }

    function submit() {
        if (passwordField.text.length < minLength) return;
        const val = passwordField.text;
        close();
        accepted(val);
    }

    FontLoader {
        id: googleSansFlex
        source: "../../fonts/GoogleSansFlex.ttf"
    }

    Rectangle {
        anchors.fill: parent
        color: Qt.alpha(Colors.scrim, 0.56 * Math.max(0.0, Math.min(1.0, root.animProgress)))

        MouseArea {
            anchors.fill: parent
            enabled: root.isOpen
            onClicked: root.cancel()
        }
    }

    Rectangle {
        anchors.centerIn: parent
        width: Math.min(Math.round(360 * Properties.displayScale), Math.max(260, parent.width - 32))
        implicitHeight: dialogCol.implicitHeight + Math.round(48 * Properties.displayScale)
        radius: Properties.sys.shape.extraLarge
        color: Colors.surfaceContainerHigh
        opacity: Math.max(0.0, Math.min(1.0, root.animProgress))
        scale: 0.90 + (0.10 * root.animProgress)

        MouseArea {
            anchors.fill: parent
        }

        Column {
            id: dialogCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: Math.round(24 * Properties.displayScale)
            spacing: Properties.sys.grid.lg

            Text {
                width: parent.width
                text: root.title
                font.family: googleSansFlex.name
                font.pixelSize: Properties.fontHeadlineSmall
                font.weight: Font.Normal
                color: Colors.surfaceOn
            }

            M3TextField {
                id: passwordField
                width: parent.width
                label: "Password"
                helperText: root.helperText
                passwordMode: true
                onAccepted: root.submit()
            }

            Row {
                anchors.right: parent.right
                spacing: Properties.sys.grid.sm
                topPadding: Properties.sys.grid.xs

                M3PillButton {
                    text: "Cancel"
                    variant: "outlined"
                    onClicked: root.cancel()
                }

                M3PillButton {
                    text: root.submitLabel
                    variant: "filled"
                    enabled: passwordField.text.length >= root.minLength
                    opacity: enabled ? 1.0 : 0.45
                    onClicked: root.submit()
                }
            }
        }
    }
}
