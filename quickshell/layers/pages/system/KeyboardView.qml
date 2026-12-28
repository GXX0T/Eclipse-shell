// layers/pages/system/KeyboardView.qml
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import "../../.."
import "../../../config"
import "../../../components"
import "../../../M3"
import "../../../services"
Column {
    id: kbRoot
    width: parent ? parent.width : 540
    spacing: Properties.sys.grid.xl

    property bool oskEnabled: Config.system?.onScreenKeyboardEnabled ?? false
    property bool oskLockScreen: Config.system?.oskOnLockScreen ?? true
    property bool oskTouchScreens: Config.system?.oskOnTouchScreens ?? true
    property string keyboardStyle: "gboard" // "gboard" | "desktop"

    readonly property string stateUrl: Qt.resolvedUrl("../../keyboard/osk_state.json").toString()
    readonly property string statePath: stateUrl.indexOf("file://") === 0 ? stateUrl.slice(7) : stateUrl

    FileView {
        id: oskStateFile
        path: kbRoot.statePath
        blockLoading: false
        onLoaded: {
            try {
                const parsed = JSON.parse(oskStateFile.text());
                if (parsed && typeof parsed.keyboardStyle === "string") {
                    kbRoot.keyboardStyle = parsed.keyboardStyle;
                }
            } catch (e) {
            }
        }
    }

    function setKeyboardStyle(nextStyle) {
        keyboardStyle = nextStyle;
        Quickshell.execDetached([
            "sh", "-c",
            "python3 -c 'import json,sys; p=sys.argv; " +
            "d={}\n" +
            "try:\n" +
            "  with open(p) as f: d=json.load(f)\n" +
            "except Exception: pass\n" +
            "d[\"keyboardStyle\"]=sys.argv\n" +
            "with open(p,\"w\") as f: json.dump(d,f,indent=2)' \"$1\" \"$2\"",
            "sh", kbRoot.statePath, nextStyle
        ]);
        Quickshell.execDetached(["qs", "ipc", "call", "osk", "setStyle", nextStyle]);
    }

    onOskEnabledChanged: {
        if (Config.system && "onScreenKeyboardEnabled" in Config.system && Config.system.onScreenKeyboardEnabled !== oskEnabled) {
            Config.system.onScreenKeyboardEnabled = oskEnabled;
            Config.save();
        }
    }

    onOskLockScreenChanged: {
        if (Config.system && "oskOnLockScreen" in Config.system && Config.system.oskOnLockScreen !== oskLockScreen) {
            Config.system.oskOnLockScreen = oskLockScreen;
            Config.save();
        }
    }

    onOskTouchScreensChanged: {
        if (Config.system && "oskOnTouchScreens" in Config.system && Config.system.oskOnTouchScreens !== oskTouchScreens) {
            Config.system.oskOnTouchScreens = oskTouchScreens;
            Config.save();
        }
    }

    FontLoader {
        id: googleSansFlex
        source: "../../../fonts/GoogleSansFlex.ttf"
    }

    // Description
    Text {
        width: parent.width
        text: "Use an on-screen virtual keyboard for typing"
        color: Colors.surfaceVariantOn
        font.family: googleSansFlex.name
        font.pixelSize: Properties.fontBodyMedium
        wrapMode: Text.WordWrap
        leftPadding: Properties.sys.grid.xs
        rightPadding: Properties.sys.grid.xs
    }

    // Hero Switch ("Use on-screen keyboard")
    M3HeroSwitch {
        width: parent.width
        text: "Use on-screen keyboard"
        checked: kbRoot.oskEnabled
        onToggled: kbRoot.oskEnabled = !kbRoot.oskEnabled
    }

    // Options Segmented List
    Column {
        width: parent.width
        spacing: Properties.popupListSpacing

        M3SegmentedItem {
            width: parent.width
            rowIndex: 0
            count: 2
            title: "Show on lock screen"
            subtitle: "When entering password"
            hideIcon: true
            showSwitch: true
            blocked: !kbRoot.oskEnabled
            checked: kbRoot.oskLockScreen
            onToggled: kbRoot.oskLockScreen = !kbRoot.oskLockScreen
            onClicked: kbRoot.oskLockScreen = !kbRoot.oskLockScreen
        }

        M3SegmentedItem {
            width: parent.width
            rowIndex: 1
            count: 2
            title: "Use keyboard on touch screens"
            subtitle: "When entering input field text"
            hideIcon: true
            showSwitch: true
            blocked: !kbRoot.oskEnabled
            checked: kbRoot.oskTouchScreens
            onToggled: kbRoot.oskTouchScreens = !kbRoot.oskTouchScreens
            onClicked: kbRoot.oskTouchScreens = !kbRoot.oskTouchScreens
        }
    }

    // Keyboard Layout Radio Selection Group (under the toggle group)
        // Keyboard Layout Radio Selection Group (under the toggle group)
    Column {
        width: parent.width
        spacing: Properties.unionPadding

        Text {
            text: "Keyboard layout"
            color: Colors.primary
            font.family: googleSansFlex.name
            font.pixelSize: Properties.fontLabelSmall
            font.weight: Font.DemiBold
            leftPadding: Properties.sys.grid.xs
        }

        Column {
            width: parent.width
            spacing: Properties.popupListSpacing

            M3SegmentedItem {
                width: parent.width
                rowIndex: 0
                count: 2
                title: "Qboard (Compact)"
                hideIcon: true
                showRadio: true
                blocked: !kbRoot.oskEnabled
                radioSelected: kbRoot.keyboardStyle === "gboard"
                onClicked: kbRoot.setKeyboardStyle("gboard")
            }

            M3SegmentedItem {
                width: parent.width
                rowIndex: 1
                count: 2
                title: "Desktop (Full PC)"
                hideIcon: true
                showRadio: true
                blocked: !kbRoot.oskEnabled
                radioSelected: kbRoot.keyboardStyle === "desktop"
                onClicked: kbRoot.setKeyboardStyle("desktop")
            }
        }
    }


    // Footer Info Note
    Column {
        width: parent.width
        topPadding: Properties.sys.grid.xs
        spacing: 10

        Item {
            width: Math.round(20 * Properties.displayScale)
            height: Math.round(20 * Properties.displayScale)

            Image {
                id: infoSvg
                anchors.fill: parent
                visible: false
                sourceSize: Qt.size(Math.round(40 * Properties.displayScale), Math.round(40 * Properties.displayScale))
                source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("info_24dp.svg"))
            }

            MultiEffect {
                anchors.fill: infoSvg
                source: infoSvg
                autoPaddingEnabled: false
                colorization: 1.0
                colorizationColor: Colors.surfaceVariantOn
            }
        }

        Text {
            width: parent.width
            text: "When enabled, the on-screen keyboard can appear automatically on the lock screen or when focusing a text input field on a touch display."
            font.family: googleSansFlex.name
            font.pixelSize: Properties.fontLabelSmall
            color: Colors.surfaceVariantOn
            wrapMode: Text.WordWrap
        }
    }
}
