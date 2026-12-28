import QtQuick
import Quickshell
import "../../.."
import "../../../config"
import "../../../M3"
import "../../../services"
Column {
    id: pageRoot
    property var settingsRoot: null
    width: parent ? parent.width : 540
    spacing: Properties.sys.grid.xl

    property string subPage: "main"

    function applyRoute(targetSubPage, payload) {
        subPage = "main";
        subNav.resetImmediate("main");
    }

    onVisibleChanged: {
        if (!visible) {
            subPage = "main";
            subNav.resetImmediate("main");
        }
    }

    M3SubPageContainer {
        id: subNav
        width: parent.width
        currentPage: pageRoot.subPage
        headerTitle: ""
        onBackRequested: pageRoot.subPage = "main"

        Column {
            visible: pageRoot.subPage === "main"
            width: parent.width
            spacing: Properties.sys.grid.xl

            Text {
                width: parent.width
                text: "Protect your personal details and hide sensitive identifiers across the shell and settings by default."
                color: Colors.surfaceVariantOn
                font.pixelSize: Properties.fontBodyMedium
                wrapMode: Text.WordWrap
                leftPadding: Properties.sys.grid.xs
                rightPadding: Properties.sys.grid.xs
            }

            Column {
                width: parent.width
                spacing: Properties.unionPadding

                Text {
                    text: "Privacy controls"
                    color: Colors.primary
                    font.pixelSize: Properties.fontLabelSmall
                    font.weight: Font.DemiBold
                    leftPadding: Properties.sys.grid.xs
                }

                M3SegmentedItem {
                    width: parent.width
                    rowIndex: 0
                    count: 1
                    title: "Hide sensitive content"
                    subtitle: "Mask Wi-Fi network names, IP addresses, and MAC addresses by default"
                    iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("visibility_off_24dp.svg"))
                    iconFallback: "  "
                    plainIcon: true
                    badgeIconColor: Colors.surfaceVariantOn
                    showSwitch: true
                    checked: Config.appearance.privacyMode
                    onToggled: {
                        Config.appearance.privacyMode = !Config.appearance.privacyMode;
                        Config.save();
                    }
                    onClicked: {
                        Config.appearance.privacyMode = !Config.appearance.privacyMode;
                        Config.save();
                    }
                }
            }
        }
    }
}
