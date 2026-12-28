// layers/pages/network/WifiPasswordView.qml
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../../.."
import "../../../config"
import "../../../M3"
import "../../../services"

Column {
    id: passRoot
    width: parent ? parent.width : 540
    spacing: Properties.sys.grid.xl

    property string targetSsid: ""
    property string targetSecurity: ""
    property bool connecting: false
    property string errorText: ""

    signal cancelled()
    signal connected(string ssid)

    function openFor(ssid, security) {
        targetSsid = ssid || "";
        targetSecurity = security || "";
        errorText = "";
        connecting = false;
        passField.passwordVisible = false;
        passField.clear();
        Qt.callLater(() => passField.forceInputFocus());
    }

    function submit() {
        const pwd = passField.text;
        if (connecting || pwd.length === 0 || targetSsid.length === 0) return;
        errorText = "";
        connecting = true;
        connectProc.ssid = targetSsid;
        connectProc.password = pwd;
        connectProc.running = true;
    }

    Process {
        id: connectProc
        property string ssid: ""
        property string password: ""
        command: [
            "sh", "-c",
            "nmcli connection delete \"$1\" >/dev/null 2>&1; " +
            "nmcli device wifi connect \"$1\" password \"$2\" || { nmcli connection delete \"$1\" >/dev/null 2>&1; exit 1; }",
            "sh", ssid, password
        ]
        onExited: (exitCode) => {
            passRoot.connecting = false;
            if (exitCode === 0) {
                WifiService.rescan();
                passRoot.connected(ssid);
            } else {
                passRoot.errorText = "Failed to connect. Check password and try again.";
            }
        }
    }



    M3TextField {
        id: passField
        width: parent.width
        label: "Password*"
        helperText: passRoot.errorText.length > 0 ? passRoot.errorText : "*required"
        passwordMode: true
        onAccepted: passRoot.submit()
    }

    RowLayout {
        width: parent.width
        spacing: Properties.unionMargin

        Item { Layout.fillWidth: true }

        M3PillButton {
            text: "Cancel"
            variant: "outlined"
            blocked: passRoot.connecting
            onClicked: passRoot.cancelled()
        }

        M3PillButton {
            text: passRoot.connecting ? "Connecting..." : "Connect"
            variant: "filled"
            blocked: passRoot.connecting || passField.text.length === 0
            onClicked: passRoot.submit()
        }
    }
}
