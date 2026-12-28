// layers/pages/system/DateTimeView.qml
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../../.."
import "../../../config"
import "../../../components"
import "../../../M3"
import "../../../services"
import "../../../utils"

Column {
    id: dtRoot
    property var settingsRoot: null
    width: parent ? parent.width : 540
    spacing: Properties.sys.grid.xl

    signal openTimeFormatRequested()

    property bool autoTimeZone: Config.system?.autoTimeZone ?? true

    readonly property var timeZoneOptions: [
        { label: "GMT+02:00 Kaliningrad",        value: "Europe/Kaliningrad" },
        { label: "GMT+03:00 Moscow",             value: "Europe/Moscow" },
        { label: "GMT+04:00 Samara",             value: "Europe/Samara" },
        { label: "GMT+05:00 Yekaterinburg",      value: "Asia/Yekaterinburg" },
        { label: "GMT+07:00 Novosibirsk",        value: "Asia/Novosibirsk" },
        { label: "GMT+10:00 Vladivostok",        value: "Asia/Vladivostok" },
        { label: "GMT+00:00 UTC",                value: "UTC" },
        { label: "GMT+00:00 London",             value: "Europe/London" },
        { label: "GMT+01:00 Berlin",             value: "Europe/Berlin" },
        { label: "GMT+02:00 Kyiv",               value: "Europe/Kyiv" },
        { label: "GMT+04:00 Dubai",              value: "Asia/Dubai" },
        { label: "GMT+09:00 Tokyo",              value: "Asia/Tokyo" },
        { label: "GMT-05:00 New York",           value: "America/New_York" },
        { label: "GMT-08:00 Los Angeles",        value: "America/Los_Angeles" }
    ]

    readonly property int activeTzIndex: {
        const tz = TimeService.timeZone.replace(/[}{]/g, "");
        for (let i = 0; i < timeZoneOptions.length; ++i) {
            if (timeZoneOptions[i].value === tz) return i;
        }
        return 1;
    }

    onAutoTimeZoneChanged: {
        if (Config.system && Config.system.autoTimeZone !== autoTimeZone) {
            Config.system.autoTimeZone = autoTimeZone;
            Config.save();
        }
        if (autoTimeZone) {
            syncAutoTzProc.running = false;
            syncAutoTzProc.running = true;
        }
    }

    Process {
        id: syncAutoTzProc
        command: [
            "sh", "-c",
            "TZ_VAL=$(curl -fsSL --max-time 4 'http://ip-api.com' 2>/dev/null || true); " +
            "[ -z \"$TZ_VAL\" ] && TZ_VAL=$(curl -fsSL --max-time 4 'https://ipwho.is' 2>/dev/null | python3 -c 'import sys,json; print(json.load(sys.stdin).get(\"timezone\",{}).get(\"id\",\"\"))' 2>/dev/null || true); " +
            "[ -z \"$TZ_VAL\" ] && TZ_VAL=$(timedatectl show -p Timezone --value 2>/dev/null || true); " +
            "if [ -n \"$TZ_VAL\" ]; then echo \"$TZ_VAL\"; fi"
        ]
            stdout: SplitParser {
                onRead: (line) => {
                    const detected = line.trim().replace(/[}{]/g, "");
                    if (detected.length > 0) {
                        TimeService.timeZone = detected;
                    }
                }
            }
    }

    Component.onCompleted: {
        if (autoTimeZone) {
            syncAutoTzProc.running = true;
        }
    }

    FontLoader {
        id: googleSansFlex
        source: "../../../fonts/GoogleSansFlex.ttf"
    }

    // Section 1: Time zone
    Column {
        width: parent.width
        spacing: Properties.unionPadding

        Text {
            text: "Time zone"
            color: Colors.primary
            font.family: googleSansFlex.name
            font.pixelSize: Properties.fontLabelSmall
            font.weight: Font.DemiBold
            leftPadding: Properties.sys.grid.xs
        }

        Column {
            width: parent.width
            spacing: Properties.popupListSpacing

            // Row 0: Automatic time zone
            M3SegmentedItem {
                width: parent.width
                rowIndex: 0
                count: 2
                title: "Automatic time zone"
                subtitle: "Set automatically using your network"
                hideIcon: true
                showSwitch: true
                checked: dtRoot.autoTimeZone
                onToggled: dtRoot.autoTimeZone = !dtRoot.autoTimeZone
                onClicked: dtRoot.autoTimeZone = !dtRoot.autoTimeZone
            }

            // Row 1: Time zone dropdown
            Rectangle {
                width: parent.width
                height: Properties.popupItemHeight + 10
                topLeftRadius: Properties.popupItemInnerRadius
                topRightRadius: Properties.popupItemInnerRadius
                bottomLeftRadius: Properties.popupItemOuterRadius
                bottomRightRadius: Properties.popupItemOuterRadius
                color: Qt.alpha(Colors.secondary, 0.10)
                opacity: dtRoot.autoTimeZone ? 0.45 : 1.0
                enabled: !dtRoot.autoTimeZone

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Properties.popupItemPadding + 6
                    anchors.rightMargin: Properties.popupItemPadding
                    spacing: Properties.unionMargin

                    Column {
                        Layout.fillWidth: true
                        spacing: Properties.sys.grid.micro

                        Text {
                            text: "Time zone"
                            color: Colors.surfaceOn
                            font.family: googleSansFlex.name
                            font.pixelSize: Properties.fontBodyMedium
                            font.weight: Font.Medium
                        }

                        Text {
                            text: TimeService.timeZone.replace(/[}{]/g, "")
                            color: Colors.outline
                            font.family: googleSansFlex.name
                            font.pixelSize: Properties.fontLabelSmall
                            elide: Text.ElideRight
                            width: parent.width
                        }
                    }

                    M3Dropdown {
                        options: dtRoot.timeZoneOptions
                        currentIndex: dtRoot.activeTzIndex
                        minTriggerWidth: 164
                        onActivated: (idx, val) => { TimeService.timeZone = val; }
                    }
                }
            }
        }
    }

    // Section 2: More settings
    Column {
        width: parent.width
        spacing: Properties.unionPadding

        Text {
            text: "More settings"
            color: Colors.primary
            font.family: googleSansFlex.name
            font.pixelSize: Properties.fontLabelSmall
            font.weight: Font.DemiBold
            leftPadding: Properties.sys.grid.xs
        }

        Column {
            width: parent.width
            spacing: Properties.popupListSpacing

            // Time format.
            M3SegmentedItem {
                width: parent.width
                rowIndex: 0
                count: 2
                title: "12-hour / 24-hour format"
                subtitle: TimeService.use24Hour ? "24-hour format" : "12-hour format"
                hideIcon: true
                showChevron: true
                onClicked: dtRoot.openTimeFormatRequested()
            }

            // Notification settings link.
            M3SegmentedItem {
                width: parent.width
                rowIndex: 1
                count: 2
                title: "Notifications"
                subtitle: "Get notified when your time changes automatically"
                hideIcon: true
                showChevron: true
                onClicked: {
                    if (dtRoot.settingsRoot && dtRoot.settingsRoot.navigateToSetting) {
                        dtRoot.settingsRoot.navigateToSetting("notifications", "main", null);
                    }
                }
            }
        }
    }
}
