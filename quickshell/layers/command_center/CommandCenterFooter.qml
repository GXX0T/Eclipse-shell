// layers/command_center/CommandCenterFooter.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import "../.."
import "../../config"
import "../../components"
import "../../services"
RowLayout {
    id: footerRoot

    signal closeRequested()
    signal powerClicked()

    implicitHeight: Math.round(44 * Properties.displayScale)
    spacing: Properties.unionPadding

    FontLoader { id: googleSansFlex; source: "../../fonts/GoogleSansFlex.ttf" }

    // Left status pill
    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: footerRoot.implicitHeight
        radius: height / 2
        clip: true
        color: Qt.alpha(Colors.surfaceContainerHigh, Properties.transparency)

        Ripple {
            id: statusRipple
            anchors.fill: parent
            maskRadius: height / 2
            rippleColor: Qt.alpha(Colors.surfaceOn, 0.14)
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Math.round(14 * Properties.displayScale)
            anchors.rightMargin: Math.round(14 * Properties.displayScale)
            spacing: Math.round(8 * Properties.displayScale)

            Item {
                width: Math.round(18 * Properties.displayScale); height: Math.round(18 * Properties.displayScale)
                Image {
                    id: keyImg; anchors.fill: parent; visible: false
                    source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("vpn_key_24dp.svg"))
                    sourceSize: Qt.size(Math.round(36 * Properties.displayScale), Math.round(36 * Properties.displayScale))
                }
                MultiEffect {
                    anchors.fill: keyImg; source: keyImg
                    visible: keyImg.status === Image.Ready
                    autoPaddingEnabled: false
                    colorization: 1.0; colorizationColor: Colors.primary
                }
            }

            Text {
                Layout.fillWidth: true
                text: WifiService.hasConnected
                    ? ("Connected to " + WifiService.activeSsid)
                    : "System active"
                font.family: googleSansFlex.name
                font.pixelSize: Properties.fontLabelLarge
                font.weight: Font.Medium
                color: Colors.surfaceOn
                elide: Text.ElideRight
            }

            Text {
                text: "›"
                font.family: googleSansFlex.name
                font.pixelSize: Properties.fontTitleMedium
                color: Colors.surfaceVariantOn
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onPressed: (m) => statusRipple.burst(m.x, m.y)
            onClicked: {
                footerRoot.closeRequested();
                Properties.openSettingsRoute("privacy", "main");
            }
        }
    }

    // Settings gear button (filled)
    Rectangle {
        Layout.preferredWidth: footerRoot.implicitHeight
        Layout.preferredHeight: footerRoot.implicitHeight
        radius: height / 2
        clip: true
        color: Qt.alpha(Colors.surfaceContainerHigh, Properties.transparency)

        Ripple {
            id: settingsRipple
            anchors.fill: parent
            maskRadius: height / 2
            rippleColor: Qt.alpha(Colors.surfaceOn, 0.16)
        }

            Item {
                anchors.centerIn: parent
                width: Math.round(20 * Properties.displayScale); height: Math.round(20 * Properties.displayScale)
                Image {
                    id: gearImg; anchors.fill: parent; visible: false
                    source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("settings_fill_24dp.svg"))
                    sourceSize: Qt.size(Math.round(40 * Properties.displayScale), Math.round(40 * Properties.displayScale))
            }
            MultiEffect {
                anchors.fill: gearImg; source: gearImg; autoPaddingEnabled: false
                colorization: 1.0; colorizationColor: Colors.surfaceOn
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onPressed: (m) => settingsRipple.burst(m.x, m.y)
            onClicked: {
                footerRoot.closeRequested();
                Properties.settingsOpen = true;
            }
        }
    }

    // Power button (ready for power menu overlay)
    Rectangle {
        Layout.preferredWidth: footerRoot.implicitHeight
        Layout.preferredHeight: footerRoot.implicitHeight
        radius: height / 2
        clip: true
        color: Colors.primary

        Ripple {
            id: powerRipple
            anchors.fill: parent
            maskRadius: height / 2
            rippleColor: Qt.alpha(Colors.primaryOn, 0.22)
        }

            Item {
                anchors.centerIn: parent
                width: Math.round(20 * Properties.displayScale); height: Math.round(20 * Properties.displayScale)
                Image {
                    id: pwrImg; anchors.fill: parent; visible: false
                    source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("power_settings_new_grade200_24dp.svg"))
                    sourceSize: Qt.size(Math.round(40 * Properties.displayScale), Math.round(40 * Properties.displayScale))
            }
            MultiEffect {
                anchors.fill: pwrImg; source: pwrImg
                visible: pwrImg.status === Image.Ready
                autoPaddingEnabled: false
                colorization: 1.0; colorizationColor: Colors.primaryOn
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onPressed: (m) => powerRipple.burst(m.x, m.y)
            onClicked: {
                footerRoot.closeRequested();
                footerRoot.powerClicked();
            }
        }
    }
}
