// services/LockService.qml
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pam

Singleton {
    id: root

    property bool locked: false
    property bool unlockingOut: false
    property bool authenticating: false
    property string errorMessage: ""

    function lock() {
        if (locked) return;
        unlockingOut = false;
        errorMessage = "";
        authenticating = false;
        locked = true;
    }

    function tryUnlock(password) {
        if (!locked || authenticating || password.length === 0) return;
        errorMessage = "";
        authenticating = true;
        pam.pendingPassword = password;
        pam.start();
    }

    PamContext {
        id: pam
        config: "login"

        property string pendingPassword: ""

        onPamMessage: {
            if (responseRequired) {
                respond(pendingPassword);
                pendingPassword = "";
            }
        }

        onCompleted: (result) => {
            root.authenticating = false;
            pendingPassword = "";

            if (result === PamResult.Success) {
                root.errorMessage = "";
                root.unlockingOut = true;
                root.locked = false;
            }
        }
    }

    Timer {
        id: handoffTimer
        interval: 32
        onTriggered: {
            root.locked = false;
        }
    }
}
