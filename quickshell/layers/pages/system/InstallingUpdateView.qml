// layers/pages/system/InstallingUpdateView.qml
import QtQuick
import Quickshell
import QtQuick.Layouts
import QtQuick.Effects
import "../../.."
import "../../../config"
import "../../../components"
import "../../../M3"
import "../../../services"
Item {
    id: instRoot
    width: parent ? parent.width : 540

    readonly property real viewportHeight: {
        let p = parent;
        while (p) {
            if (p.hasOwnProperty("contentY") && p.height > 200) {
                return Math.max(460, p.height - 164);
            }
            p = p.parent;
        }
        return 520;
    }

    implicitHeight: Math.max(viewportHeight, mainLayout.implicitHeight)
    height: implicitHeight

    signal finishedAndClosed()

    FontLoader {
        id: googleSansFlex
        source: "../../../fonts/GoogleSansFlex.ttf"
    }

    // Centered top icon aligned on the same Y level as the header bar
    Item {
        anchors.horizontalCenter: parent.horizontalCenter
        y: -48
        width: Math.round(32 * Properties.displayScale)
        height: Math.round(32 * Properties.displayScale)

        Image {
            id: topIconSvg
            anchors.fill: parent
            visible: false
            sourceSize: Qt.size(Math.round(64 * Properties.displayScale), Math.round(64 * Properties.displayScale))
            source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("system_update_24dp.svg"))
        }

        MultiEffect {
            anchors.fill: topIconSvg
            source: topIconSvg
            autoPaddingEnabled: false
            colorization: 1.0
            colorizationColor: Colors.primary
        }
    }

    ColumnLayout {
        id: mainLayout
        anchors.fill: parent
        spacing: Properties.sys.grid.xxl

        // Installing state
        ColumnLayout {
            visible: !UpdateService.restartRequired
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 28

            Text {
                Layout.fillWidth: true
                text: "Installing system\nupdate..."
                font.family: googleSansFlex.name
                font.pixelSize: 34
                font.weight: Font.Normal
                lineHeight: 1.15
                color: Colors.surfaceOn
            }

            Column {
                Layout.fillWidth: true
                spacing: Properties.unionMargin

                M3LinearProgress {
                    width: parent.width
                    running: UpdateService.updating
                    indeterminate: UpdateService.updateIndeterminate
                    value: UpdateService.updateProgress
                    barHeight: 6
                }

                Text {
                    width: parent.width
                    text: UpdateService.updateStepText
                    font.family: googleSansFlex.name
                    font.pixelSize: Properties.fontBodySmall
                    color: Colors.surfaceVariantOn
                    elide: Text.ElideRight
                }
            }

            Text {
                Layout.fillWidth: true
                text: "Your PC may use more system resources while updating. You can keep using your desktop while updates install in the background."
                font.family: googleSansFlex.name
                font.pixelSize: Properties.fontBodySmall
                color: Colors.surfaceVariantOn
                wrapMode: Text.WordWrap
            }

            Item { Layout.fillHeight: true }
        }

        // Completed / restart required state
        ColumnLayout {
            visible: UpdateService.restartRequired
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: Properties.sys.grid.xxl

            Text {
                Layout.fillWidth: true
                text: "Restart to finish\nupdating"
                font.family: googleSansFlex.name
                font.pixelSize: 34
                font.weight: Font.Normal
                lineHeight: 1.15
                color: Colors.surfaceOn
            }

            Text {
                Layout.fillWidth: true
                text: "Your system update finished installing. Restart your device to apply kernel and system changes."
                font.family: googleSansFlex.name
                font.pixelSize: Properties.fontBodySmall
                color: Colors.surfaceVariantOn
                wrapMode: Text.WordWrap
            }

            Item {
                Layout.fillHeight: true
                Layout.minimumHeight: 24
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: 48
                Layout.bottomMargin: 6
                spacing: Properties.unionMargin

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 48
                    height: 48
                    radius: height / 2
                    clip: true
                    color: doneBtnMouse.containsMouse
                        ? Qt.alpha(Colors.secondary, 0.22)
                        : Qt.alpha(Colors.secondary, 0.14)

                    Ripple {
                        id: doneBtnRipple
                        anchors.fill: parent
                        rippleColor: Qt.alpha(Colors.surfaceOn, 0.16)
                    }

                    Text {
                        anchors.centerIn: parent
                        text: "Done"
                        font.family: googleSansFlex.name
                        font.pixelSize: Properties.fontLabelLarge
                        font.weight: Font.DemiBold
                        color: Colors.surfaceOn
                    }

                    MouseArea {
                        id: doneBtnMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onPressed: (m) => doneBtnRipple.burst(m.x, m.y)
                        onClicked: {
                            UpdateService.state = "idle";
                            instRoot.finishedAndClosed();
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 48
                    height: 48
                    radius: height / 2
                    clip: true
                    color: restartBtnMouse.containsMouse
                        ? Qt.tint(Colors.primary, Qt.alpha(Colors.primaryOn, 0.10))
                        : Colors.primary

                    Ripple {
                        id: restartBtnRipple
                        anchors.fill: parent
                        rippleColor: Qt.alpha(Colors.primaryOn, 0.18)
                    }

                    Text {
                        anchors.centerIn: parent
                        text: "Restart now"
                        font.family: googleSansFlex.name
                        font.pixelSize: Properties.fontLabelLarge
                        font.weight: Font.DemiBold
                        color: Colors.primaryOn
                    }

                    MouseArea {
                        id: restartBtnMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onPressed: (m) => restartBtnRipple.burst(m.x, m.y)
                        onClicked: UpdateService.restartDevice()
                    }
                }
            }
        }
    }
}
