import QtQuick
import "components"
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import "../../config"
import "../../M3"
import "../../services"
Item {
    id: root

    signal backRequested()
    signal nextRequested()

    property string promptSsid: ""
    property string passwordText: ""
    property string errorText: ""

    Component.onCompleted: {
        if (WifiService.enabled) WifiService.rescan();
    }

    Connections {
        target: WifiService
        function onPasswordRequired(ssid, security) {
            root.promptSsid = ssid;
            root.passwordText = "";
            root.errorText = "Password required for " + ssid;
        }
    }

    Item {
        anchors.fill: parent

        Column {
            id: headerCol
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            spacing: 10

            Item {
                width: 32
                height: 32

                Image {
                    id: wifiHdrSvg
                    anchors.fill: parent
                    source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("wifi_24dp.svg"))
                    sourceSize: Qt.size(32, 32)
                    visible: false
                }

                MultiEffect {
                    anchors.fill: wifiHdrSvg
                    source: wifiHdrSvg
                    colorization: 1.0
                    colorizationColor: "#4B83F2"
                }
            }

            Text {
                text: "Connect to Wi-Fi"
                color: "#E3E8F8"
                font.pixelSize: 32
            }

            Text {
                text: WifiService.hasConnected
                    ? ("Connected to " + WifiService.activeSsid)
                    : "Select a network"
                color: "#A6B0CC"
                font.pixelSize: 14
            }

            M3LinearProgress {
                width: parent.width
                visible: WifiService.enabled
                running: WifiService.scanning || WifiService.connectingSsid.length > 0
                activeColor: "#4B83F2"
                trackColor: "#1D2B4D"
                barHeight: 4
            }
        }

        // Inline Wi-Fi password card when required
        Rectangle {
            id: pwdCard
            visible: root.promptSsid.length > 0
            anchors.top: headerCol.bottom
            anchors.topMargin: 14
            anchors.left: parent.left
            anchors.right: parent.right
            height: 156
            radius: 18
            color: "#1B2030"

            Column {
                anchors.fill: parent
                anchors.margins: 14
                spacing: 10

                Text {
                    text: "Password for " + root.promptSsid
                    color: "#E3E8F8"
                    font.pixelSize: 14
                    font.weight: Font.Medium
                }

                Rectangle {
                    width: parent.width
                    height: 44
                    radius: 12
                    color: "#0E1019"
                    border.width: 1
                    border.color: "#4B83F2"

                    TextInput {
                        id: pwdInput
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        verticalAlignment: TextInput.AlignVCenter
                        color: "#E3E8F8"
                        font.pixelSize: 14
                        echoMode: TextInput.Password
                        text: root.passwordText
                        onTextChanged: root.passwordText = text
                        onAccepted: {
                            if (text.length > 0) {
                                Quickshell.execDetached(["nmcli", "device", "wifi", "connect", root.promptSsid, "password", text]);
                                root.promptSsid = "";
                                WifiService.refresh();
                            }
                        }
                    }
                }

                Row {
                    anchors.right: parent.right
                    spacing: 10

                    FirstRunButton {
                        width: 110
                        implicitHeight: 38
                        text: "Cancel"
                        variant: "outlined"
                        onClicked: root.promptSsid = ""
                    }

                    FirstRunButton {
                        width: 120
                        implicitHeight: 38
                        text: "Connect"
                        variant: "filled"
                        enabled: root.passwordText.length > 0
                        onClicked: {
                            Quickshell.execDetached(["nmcli", "device", "wifi", "connect", root.promptSsid, "password", root.passwordText]);
                            root.promptSsid = "";
                            WifiService.refresh();
                        }
                    }
                }
            }
        }

        Flickable {
            anchors.top: pwdCard.visible ? pwdCard.bottom : headerCol.bottom
            anchors.topMargin: 14
            anchors.bottom: bottomBar.top
            anchors.bottomMargin: 12
            anchors.left: parent.left
            anchors.right: parent.right
            contentHeight: netCol.implicitHeight
            clip: true

            Column {
                id: netCol
                width: parent.width
                spacing: 4

                Repeater {
                    model: WifiService.availableNetworks

                    Rectangle {
                        required property var modelData
                        readonly property bool secured: modelData.security && modelData.security.length > 0 && modelData.security !== "--"

                        width: netCol.width
                        height: 54
                        radius: 14
                        color: netMouse.containsMouse ? "#1B2030" : "transparent"

                        Row {
                            anchors.fill: parent
                            anchors.leftMargin: 8
                            anchors.rightMargin: 8
                            spacing: 14

                            Item {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 22
                                height: 22

                                Image {
                                    id: sigSvg
                                    anchors.fill: parent
                                    source: WifiService.signalIcon(modelData.signal)
                                    sourceSize: Qt.size(22, 22)
                                    visible: false
                                }

                                MultiEffect {
                                    anchors.fill: sigSvg
                                    source: sigSvg
                                    colorization: 1.0
                                    colorizationColor: "#A6B0CC"
                                }
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width - 68
                                text: modelData.ssid
                                color: "#E3E8F8"
                                font.pixelSize: 15
                                elide: Text.ElideRight
                            }

                            Item {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 16
                                height: 16
                                visible: secured

                                Image {
                                    id: lockSvg
                                    anchors.fill: parent
                                    source: WifiService.lockIcon()
                                    sourceSize: Qt.size(16, 16)
                                    visible: false
                                }

                                MultiEffect {
                                    anchors.fill: lockSvg
                                    source: lockSvg
                                    colorization: 1.0
                                    colorizationColor: "#A6B0CC"
                                }
                            }
                        }

                        MouseArea {
                            id: netMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (secured && !WifiService.isSaved(modelData.ssid)) {
                                    root.promptSsid = modelData.ssid;
                                    root.passwordText = "";
                                } else {
                                    WifiService.connect(modelData.ssid);
                                }
                            }
                        }
                    }
                }
            }
        }

        Item {
            id: bottomBar
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: 52

            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "Set up offline"
                color: "#8AB4F8"
                font.pixelSize: 14
                font.weight: Font.Medium

                MouseArea {
                    anchors.fill: parent
cursorShape: Qt.PointingHandCursor
onClicked: root.nextRequested()
}
}
FirstRunButton {
anchors.right: parent.right
anchors.verticalCenter: parent.verticalCenter
width: 160
visible: WifiService.hasConnected
text: "Next"
variant: "filled"
onClicked: root.nextRequested()
}
}
}
}
