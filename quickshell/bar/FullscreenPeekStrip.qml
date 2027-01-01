// bar/FullscreenPeekStrip.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import ".."
import "../config"
import "../M3"
import "../services"

Rectangle {
    id: peekRoot

    property real peekProgress: 0.0 // 0.0 (hidden) -> 1.0 (fully visible)
    property real contentOpacity: 1.0
    property string activeAppLabel: ""

    signal pullDownStarted(real startY, bool isRightButton)
    signal pullDownMoved(real dy)
    signal pullDownReleased()
    signal pullDownCanceled()

    readonly property real clampedProgress: Math.max(0.0, Math.min(1.0, peekProgress))
    readonly property real stripHeight: Properties.barHeight

    height: stripHeight
    color: Qt.alpha(Colors.surface, Properties.transparency)
    clip: true

    SystemClock {
        id: sysClock
        precision: SystemClock.Minutes
    }

    FontLoader {
        id: googleSansFlex
        source: "../fonts/GoogleSansFlex.ttf"
    }

    // Background drag handler: lets clicks pass through to NotificationsChip, while downward drags pull CC
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        property real pressY: 0
        property bool draggingCC: false
        property bool rightBtn: false

        onPressed: (mouse) => {
            pressY = mouse.y;
            draggingCC = false;
            rightBtn = (mouse.button === Qt.RightButton);
        }

        onPositionChanged: (mouse) => {
            if (!pressed) return;
            const dy = mouse.y - pressY;
            if (!draggingCC && dy > 6) {
                draggingCC = true;
                peekRoot.pullDownStarted(pressY, rightBtn);
            }
            if (draggingCC) {
                peekRoot.pullDownMoved(Math.max(0, dy));
            }
        }

        onReleased: {
            if (draggingCC) {
                draggingCC = false;
                peekRoot.pullDownReleased();
            }
        }

        onCanceled: {
            if (draggingCC) {
                draggingCC = false;
                peekRoot.pullDownCanceled();
            }
        }
    }

    // Left: Compact Time
    Text {
        id: leftTimeLabel
        anchors.left: parent.left
        anchors.leftMargin: Properties.barMargins + Math.round(6 * Properties.displayScale)
        anchors.verticalCenter: parent.verticalCenter
        opacity: Math.max(0.0, Math.min(1.0, (peekRoot.clampedProgress - 0.1) / 0.9)) * peekRoot.contentOpacity
        text: TimeService.formatLockTime(sysClock.date)
        font.family: googleSansFlex.name
        font.pixelSize: Properties.fontTitleSmall
        font.weight: Font.Bold
        color: Colors.surfaceOn
    }

    // Center: Current Fullscreen App Name
    Text {
        anchors.centerIn: parent
        width: Math.max(80, peekRoot.width - leftTimeLabel.width - rightCluster.width - Math.round(64 * Properties.displayScale))
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        opacity: Math.max(0.0, Math.min(1.0, (peekRoot.clampedProgress - 0.1) / 0.9)) * peekRoot.contentOpacity
        text: peekRoot.activeAppLabel.length > 0 ? peekRoot.activeAppLabel : "Fullscreen"
        font.family: googleSansFlex.name
        font.pixelSize: Properties.fontTitleSmall
        font.weight: Font.Medium
        color: Colors.surfaceOn
    }

    // Right: NotificationsChip + Dynamic Status Icons (VPN, DND, Bluetooth, Wi-Fi, Battery)
    Row {
        id: rightCluster
        anchors.right: parent.right
        anchors.rightMargin: Properties.barMargins + Math.round(6 * Properties.displayScale)
        anchors.verticalCenter: parent.verticalCenter
        opacity: Math.max(0.0, Math.min(1.0, (peekRoot.clampedProgress - 0.1) / 0.9)) * peekRoot.contentOpacity
        spacing: Math.round(6 * Properties.displayScale)

        NotificationsChip {
            anchors.verticalCenter: parent.verticalCenter
        }

        Item {
            visible: VpnService.active
            width: Math.round(15 * Properties.displayScale)
            height: Math.round(15 * Properties.displayScale)
            anchors.verticalCenter: parent.verticalCenter

            Image {
                id: pVpnImg
                anchors.fill: parent
                visible: false
                source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("vpn_key_fill_24dp.svg"))
                sourceSize: Qt.size(30, 30)
            }

            MultiEffect {
                anchors.fill: pVpnImg
                source: pVpnImg
                autoPaddingEnabled: false
                colorization: 1.0
                colorizationColor: Colors.surfaceOn
            }
        }

        Item {
            visible: NotificationService.dndEnabled
            width: Math.round(15 * Properties.displayScale)
            height: Math.round(15 * Properties.displayScale)
            anchors.verticalCenter: parent.verticalCenter

            Image {
                id: pDndImg
                anchors.fill: parent
                visible: false
                source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("do_not_disturb_on_24dp.svg"))
                sourceSize: Qt.size(30, 30)
            }

            MultiEffect {
                anchors.fill: pDndImg
                source: pDndImg
                autoPaddingEnabled: false
                colorization: 1.0
                colorizationColor: Colors.surfaceOn
            }
        }

        Item {
            visible: BluetoothService.enabled
            width: Math.round(15 * Properties.displayScale)
            height: Math.round(15 * Properties.displayScale)
            anchors.verticalCenter: parent.verticalCenter

            Image {
                id: pBtImg
                anchors.fill: parent
                visible: false
                source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("bluetooth_24dp.svg"))
                sourceSize: Qt.size(30, 30)
            }

            MultiEffect {
                anchors.fill: pBtImg
                source: pBtImg
                autoPaddingEnabled: false
                colorization: 1.0
                colorizationColor: Colors.surfaceOn
            }
        }

        Item {
            visible: WifiService.enabled
            width: Math.round(15 * Properties.displayScale)
            height: Math.round(15 * Properties.displayScale)
            anchors.verticalCenter: parent.verticalCenter

            Image {
                id: pWifiImg
                anchors.fill: parent
                visible: false
                source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("wifi_24dp.svg"))
                sourceSize: Qt.size(30, 30)
            }

            MultiEffect {
                anchors.fill: pWifiImg
                source: pWifiImg
                autoPaddingEnabled: false
                colorization: 1.0
                colorizationColor: Colors.surfaceOn
            }
        }

        M3BatteryIcon {
            visible: BatteryService.hasBattery
            anchors.verticalCenter: parent.verticalCenter
            showPercentage: false
            bodyWidth: 20
            bodyHeight: 10
        }
    }
}
