// layers/dialogs/ConfirmDialog.qml

import QtQuick
import "../.."
import "../../config"
import "../../components"
import "../../M3"

Item {
    id: root
    anchors.fill: parent

    property bool isOpen: false
    property string title: "Confirm"
    property string message: ""
    property string confirmText: "OK"
    property string cancelText: "Cancel"

    signal accepted()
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

    function openDialog(opts) {
        title = (opts && opts.title) ? opts.title : "Confirm";
        message = (opts && opts.message) ? opts.message : "";
        confirmText = (opts && opts.confirmText) ? opts.confirmText : "OK";
        cancelText = (opts && opts.cancelText) ? opts.cancelText : "Cancel";
        closeTimer.stop();
        isOpen = true;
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

    FontLoader {
        id: googleSansFlex
        source: "../../fonts/GoogleSansFlex.ttf"
    }

    // Full-window scrim
    Rectangle {
        anchors.fill: parent
        color: Qt.alpha(Colors.scrim, 0.56 * Math.max(0.0, Math.min(1.0, root.animProgress)))

        MouseArea {
            anchors.fill: parent
            enabled: root.isOpen
            onClicked: root.cancel()
        }
    }

    // Centered M3 dialog card
    Rectangle {
        anchors.centerIn: parent
        width: Math.min(Math.round(340 * Properties.displayScale), Math.max(260, parent.width - 32))
        implicitHeight: dialogCol.implicitHeight + Math.round(48 * Properties.displayScale)
        radius: Properties.sys.shape.extraLarge
        color: Colors.surfaceContainerHigh
        opacity: Math.max(0.0, Math.min(1.0, root.animProgress))
        scale: 0.90 + (0.10 * root.animProgress)

        // Block clicks from falling through to the scrim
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

            Text {
                width: parent.width
                visible: text.length > 0
                text: root.message
                font.family: googleSansFlex.name
                font.pixelSize: Properties.fontBodyMedium
                color: Colors.surfaceVariantOn
                wrapMode: Text.WordWrap
            }

            Row {
                anchors.right: parent.right
                spacing: Properties.sys.grid.sm
                topPadding: Properties.sys.grid.xs

                M3PillButton {
                    text: root.cancelText
                    variant: "outlined"
                    onClicked: root.cancel()
                }

                M3PillButton {
                    text: root.confirmText
                    variant: "filled"
                    onClicked: {
                        root.close();
                        root.accepted();
                    }
                }
            }
        }
    }
}
