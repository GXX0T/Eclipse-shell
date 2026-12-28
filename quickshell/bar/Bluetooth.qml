// bar/Bluetooth.qml

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Bluetooth
import ".."
import "../config"
import "../components"
import "../M3"
import "../services"
Rectangle {
    id: pill

    required property var parentWindow
    property bool inButtonGroup: false
    readonly property bool expanded: popup.open

    implicitWidth: Properties.pillHeight
    implicitHeight: Properties.pillHeight
    radius: Properties.radius
    clip: true

    color: Qt.alpha(Colors.surfaceContainer, Properties.transparency)

    Behavior on color {
        ColorAnimation {
            duration: Animations.expressiveDefaultEffectsDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.expressiveDefaultEffectsCurve
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: pill.radius
        color: {
            if (pill.expanded) return Qt.alpha(Colors.secondary, 0.16);
            if (iconMouse.containsMouse) return Qt.alpha(Colors.surfaceOn, 0.10);
            return "transparent";
        }

        Behavior on color {
            ColorAnimation {
                duration: Animations.expressiveFastEffectsDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveFastEffectsCurve
            }
        }
    }

    Ripple {
        id: ripple
        rippleColor: Qt.alpha(Colors.surfaceOn, 0.12)
    }

    // Bar Pill Icon

    Item {
        width: Properties.pillHeight
        height: Properties.pillHeight
        anchors.centerIn: parent

        Item {
            anchors.centerIn: parent
            width: Properties.logoIconSize
            height: Properties.logoIconSize

            Image {
                id: btIcon
                anchors.fill: parent
                visible: false
                sourceSize: Qt.size(width * 2, height * 2)
                smooth: true
                source: BluetoothService.statusIcon(BluetoothService.enabled, BluetoothService.hasConnected)
            }

            MultiEffect {
                anchors.fill: btIcon
                source: btIcon
                visible: btIcon.status === Image.Ready
                autoPaddingEnabled: false
                colorization: 1.0
                colorizationColor: !BluetoothService.enabled ? Colors.outline : Colors.secondary
            }

            Text {
                anchors.fill: parent
                visible: btIcon.status !== Image.Ready
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: !BluetoothService.enabled ? "\udb80\udcb2" : (BluetoothService.hasConnected ? "\udb80\udcb1" : "\udb80\udcaf")
                color: !BluetoothService.enabled ? Colors.outline : Colors.secondary
                font.pixelSize: Properties.logoIconSize
            }
        }

        MouseArea {
            id: iconMouse
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor

            onPressed: (mouse) => {
                ripple.burst(mouse.x, mouse.y);
                if (pill.inButtonGroup && pill.parent && pill.parent.pills) {
                    pill.parent.activeIndex = pill.parent.pills.indexOf(pill);
                }
            }
            onReleased: {
                if (pill.inButtonGroup && pill.parent) pill.parent.activeIndex = -1;
            }
            onCanceled: {
                if (pill.inButtonGroup && pill.parent) pill.parent.activeIndex = -1;
            }
            onClicked: (mouse) => {
                if (mouse.button === Qt.RightButton) BluetoothService.toggle();
                else popup.toggle();
            }
        }
    }

    // Popup Content

    BarPopup {
        id: popup
        parentWindow: pill.parentWindow
        anchorItem: pill
        popupWidth: Properties.popupWidth

        Column {
            width: parent.width
            spacing: Properties.popupSpacing

            // Header + M3Switch

            Item {
                width: parent.width
                height: Math.max(Math.round(28 * Properties.displayScale), Properties.switchHeight)

                Text {
                    text: "Bluetooth"
                    color: Colors.surfaceOn
                    font.pixelSize: Properties.fontTitleMedium
                    font.weight: Font.DemiBold
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                }

                M3Switch {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    checked: BluetoothService.enabled
                    enabled: BluetoothService.adapter !== null
                    onToggled: BluetoothService.toggle()
                }
            }

            // Bluetooth Off Empty State

            Text {
                visible: !BluetoothService.enabled
                text: "Bluetooth is off"
                color: Colors.outline
                font.pixelSize: Properties.fontBodySmall
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                topPadding: Properties.popupItemPadding
                bottomPadding: Properties.popupItemPadding
            }

            // Main Connected + Saved View

            Column {
                visible: BluetoothService.enabled
                width: parent.width
                spacing: Properties.popupSpacing

                Text {
                    visible: BluetoothService.connectedDevices.length > 0
                    text: "Connected"
                    color: Colors.primary
                    font.pixelSize: Properties.fontLabelSmall
                    font.weight: Font.DemiBold
                    topPadding: Math.round(2 * Properties.displayScale)
                }

                M3SegmentedList {
                    id: connectedList
                    visible: BluetoothService.connectedDevices.length > 0
                    model: BluetoothService.connectedDevices
                    maxVisibleItems: 4
                    delegate: M3SegmentedItem {
                        id: connectedItem
                        required property var modelData
                        required property int index
                        property bool held: false

                        title: modelData?.name || modelData?.deviceName || "Unknown Device"
                        subtitle: (modelData?.batteryAvailable ?? false)
                        ? Math.round((modelData?.battery ?? 0) * 100) + "% battery"
                        : "Connected"
                        iconSource: BluetoothService.deviceIcon(modelData)
                        iconFallback: BluetoothService.deviceFallback(modelData)
                        active: true
                        rowIndex: connectedItem.index
                        count: connectedList.count

                        onClicked: {
                            if (!held) BluetoothService.setConnected(modelData, false);
                            held = false;
                        }

                        Timer {
                            id: connHoldTimer
                            interval: 500
                            onTriggered: {
                                connectedItem.held = true;
                                popup.open = false;
                                Properties.openSettingsRoute("bluetooth", "detail", connectedItem.modelData);
                            }
                        }

                        TapHandler {
                            onPressedChanged: {
                                if (pressed) {
                                    connectedItem.held = false;
                                    connHoldTimer.restart();
                                } else {
                                    connHoldTimer.stop();
                                }
                            }
                        }
                    }
                }

                Text {
                    visible: BluetoothService.savedDevices.length > 0
                    text: "Saved devices"
                    color: Colors.outline
                    font.pixelSize: Properties.fontLabelSmall
                    font.weight: Font.DemiBold
                    topPadding: BluetoothService.connectedDevices.length > 0 ? Math.round(4 * Properties.displayScale) : Math.round(2 * Properties.displayScale)
                }

                M3SegmentedList {
                    id: mainSavedList
                    visible: BluetoothService.savedDevices.length > 0
                    model: BluetoothService.savedDevices.slice(0, 3)
                    maxVisibleItems: 3
                    swipeable: true
                    delegate: M3SegmentedItem {
                        id: mainSavedItem
                        required property var modelData
                        required property int index
                        property bool pendingConnect: false
                        property bool held: false
                        readonly property bool isConnecting: modelData?.state === BluetoothDeviceState.Connecting
                        readonly property bool isBusy: pendingConnect || isConnecting

                        Connections {
                            target: mainSavedItem.modelData
                            ignoreUnknownSignals: true
                            function onStateChanged() {
                                if (mainSavedItem.modelData?.state !== BluetoothDeviceState.Connecting) {
                                    mainSavedItem.pendingConnect = false;
                                }
                            }
                        }

                        rowIndex: mainSavedItem.index
                        count: mainSavedList.count
                        title: modelData?.name || modelData?.deviceName || "Unknown Device"
                        subtitle: isBusy
                        ? "Connecting..."
                        : ((modelData?.batteryAvailable ?? false)
                            ? "Saved • " + Math.round((modelData?.battery ?? 0) * 100) + "% battery"
                            : "Saved")
                        iconSource: BluetoothService.deviceIcon(modelData)
                        iconFallback: BluetoothService.deviceFallback(modelData)
                        active: false
                        busy: isBusy
                        swipeable: true
                        onClicked: {
                            if (!held && !isBusy) {
                                mainSavedItem.pendingConnect = true;
                                BluetoothService.setConnected(modelData, true);
                            }
                            held = false;
                        }
                        onSwiped: BluetoothService.forget(modelData)

                        Timer {
                            id: savedHoldTimer
                            interval: 500
                            onTriggered: {
                                mainSavedItem.held = true;
                                popup.open = false;
                                Properties.openSettingsRoute("bluetooth", "detail", mainSavedItem.modelData);
                            }
                        }

                        TapHandler {
                            onPressedChanged: {
                                if (pressed) {
                                    mainSavedItem.held = false;
                                    savedHoldTimer.restart();
                                } else {
                                    savedHoldTimer.stop();
                                }
                            }
                        }
                    }
                }
                // "> See all" -> Opens SettingsWindow on Connected devices -> Saved devices

                Item {
                    id: seeAllRow
                    visible: BluetoothService.allKnownDevices.length > 0
                    width: parent.width
                    height: Math.round(24 * Properties.displayScale)

                    Row {
                        anchors.left: parent.left
                        anchors.leftMargin: Math.round(12 * Properties.displayScale)
                        anchors.right: parent.right
                        anchors.rightMargin: Math.round(12 * Properties.displayScale)
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: Math.round(14 * Properties.displayScale)

                        Item {
                            width: Math.round(18 * Properties.displayScale)
                            height: Math.round(18 * Properties.displayScale)
                            anchors.verticalCenter: parent.verticalCenter

                            Image {
                                id: seeAllImg
                                anchors.fill: parent
                                visible: false
                                smooth: true
                                sourceSize: Qt.size(width * 2, height * 2)
                                source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("chevron_right_24dp.svg"))
                            }

                            MultiEffect {
                                anchors.fill: seeAllImg
                                source: seeAllImg
                                visible: seeAllImg.status === Image.Ready
                                autoPaddingEnabled: false
                                colorization: 1.0
                                colorizationColor: Colors.surfaceOn
                            }

                            Text {
                                anchors.fill: parent
                                visible: seeAllImg.status !== Image.Ready
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                                text: "\u203A"
                                color: Colors.surfaceOn
                                font.pixelSize: Math.round(18 * Properties.fontScale)
                            }
                        }

                        Text {
                            text: "See all"
                            color: Colors.surfaceOn
                            font.pixelSize: Properties.fontBodySmall
                            font.weight: Font.Medium
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            popup.open = false;
                            Properties.openSettingsRoute("bluetooth", "saved", null);
                        }
                    }
                }
                // "+ Pair new device" -> Opens SettingsWindow on Connected devices -> Pair new device

                Item {
                    id: pairNewRow
                    width: parent.width
                    height: Math.round(24 * Properties.displayScale)

                    Row {
                        anchors.left: parent.left
                        anchors.leftMargin: Math.round(12 * Properties.displayScale)
                        anchors.right: parent.right
                        anchors.rightMargin: Math.round(12 * Properties.displayScale)
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: Math.round(14 * Properties.displayScale)

                        Item {
                            width: Math.round(18 * Properties.displayScale)
                            height: Math.round(18 * Properties.displayScale)
                            anchors.verticalCenter: parent.verticalCenter

                            Image {
                                id: pairNewImg
                                anchors.fill: parent
                                visible: false
                                smooth: true
                                sourceSize: Qt.size(width * 2, height * 2)
                                source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("add_24dp.svg"))
                            }

                            MultiEffect {
                                anchors.fill: pairNewImg
                                source: pairNewImg
                                visible: pairNewImg.status === Image.Ready
                                autoPaddingEnabled: false
                                colorization: 1.0
                                colorizationColor: Colors.surfaceOn
                            }

                            Text {
                                anchors.fill: parent
                                visible: pairNewImg.status !== Image.Ready
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                                text: "+"
                                color: Colors.surfaceOn
                                font.pixelSize: Math.round(18 * Properties.fontScale)
                            }
                        }

                        Text {
                            text: "Pair new device"
                            color: Colors.surfaceOn
                            font.pixelSize: Properties.fontBodySmall
                            font.weight: Font.Medium
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            popup.open = false;
                            Properties.openSettingsRoute("bluetooth", "pair", null);
                        }
                    }
                }
            }
        }
    }
}
