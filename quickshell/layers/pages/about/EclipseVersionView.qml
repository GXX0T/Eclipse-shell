// layers/pages/about/EclipseVersionView.qml
import QtQuick
import Quickshell
import Quickshell.Io
import "../../.."
import "../../../config"
import "../../../components"
import "../../../M3"
import "../../../services"
import "../../../utils"

Column {
    id: verRoot
    width: parent ? parent.width : 540
    spacing: Properties.sys.grid.xl

    property string kernelVersion: ""
    property string lastSystemUpdate: "Checking..."
    property string lastEclipseUpdate: "Checking..."

    Component.onCompleted: {
        updateProbeProc.running = true;
    }

    // Probe last system update from /var/log/pacman.log and last Eclipse shell modification date
    Process {
        id: updateProbeProc
        command: [
            "sh", "-c",
            "sysd=$(grep -E 'starting full system upgrade|upgraded ' /var/log/pacman.log 2>/dev/null | tail -n1 | sed -E 's/^\\[([0-9]{4}-[0-9]{2}-[0-9]{2}).*/\\1/'); " +
            "if [ -n \"$sysd\" ]; then sysfmt=$(date -d \"$sysd\" '+%B %d, %Y' 2>/dev/null || printf '%s' \"$sysd\"); else sysfmt='Unknown'; fi; " +
            "ecld=$(stat -c '%Y' \"$1\" 2>/dev/null); " +
            "if [ -n \"$ecld\" ]; then eclfmt=$(date -d \"@$ecld\" '+%B %d, %Y' 2>/dev/null); else eclfmt=''; fi; " +
            "printf 'SYS=%s\\nECL=%s\\n' \"$sysfmt\" \"$eclfmt\"",
            "sh", Quickshell.shellDir + "/config/EclipseManifest.qml"
        ]
        stdout: SplitParser {
            onRead: (line) => {
                const idx = line.indexOf("=");
                if (idx === -1) return;
                const k = line.slice(0, idx);
                const v = line.slice(idx + 1).trim();
                if (!v) return;
                if (k === "SYS") verRoot.lastSystemUpdate = v;
                else if (k === "ECL" && v !== "") verRoot.lastEclipseUpdate = v;
            }
        }
    }

    // Empty-header segmented group (5 clean rows, no icons)
    Column {
        width: parent.width
        spacing: Properties.popupListSpacing
    property int versionTapCount: 0

        Timer {
            id: tapResetTimer
            interval: 1800
            repeat: false
            onTriggered: parent.versionTapCount = 0
        }

        M3SegmentedItem {
            width: parent.width
            rowIndex: 0
            count: 5
            hideIcon: true
            title: "Eclipse version"
            subtitle: EclipseManifest.versionLabel
            onClicked: {
                parent.versionTapCount += 1;
                tapResetTimer.restart();
                if (parent.versionTapCount >= 5) {
                    parent.versionTapCount = 0;
                    EclipseManifest.openEasterEgg();
                }
            }
        }

        M3SegmentedItem {
            width: parent.width
            rowIndex: 1
            count: 5
            hideIcon: true
            title: "Last system update"
            subtitle: verRoot.lastSystemUpdate
            showChevron: true
            onClicked: Properties.openSettingsRoute("system", "system_update", null)
        }

        M3SegmentedItem {
            width: parent.width
            rowIndex: 2
            count: 5
            hideIcon: true
            title: "Last Eclipse update"
            subtitle: verRoot.lastEclipseUpdate
        }

        M3SegmentedItem {
            width: parent.width
            rowIndex: 3
            count: 5
            hideIcon: true
            title: "Kernel version"
            subtitle: verRoot.kernelVersion !== "" ? verRoot.kernelVersion : "Linux"
        }

        M3SegmentedItem {
            width: parent.width
            rowIndex: 4
            count: 5
            hideIcon: true
            title: "Build number"
            subtitle: EclipseManifest.buildNumber
            onClicked: DevOptionsService.registerBuildNumberTap()
        }
    }
}
