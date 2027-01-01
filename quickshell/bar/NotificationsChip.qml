// bar/NotificationsChip.qml
import QtQuick
import QtQuick.Effects
import Quickshell
import ".."
import "../config"
import "../components"
import "../services"
Item {
    id: root

    readonly property var rawNotifs: (NotificationService.shadeNotifications || []).filter(n => n && !n.isSilent)
    readonly property bool dnd: NotificationService.dndEnabled

    // Stack notifications by sender app (preserving most-recent order)
    readonly property var stackedApps: {
        const seen = ({});
        const list = [];
        for (let i = 0; i < rawNotifs.length; ++i) {
            const n = rawNotifs[i];
            if (!n) continue;
            const key = (n.appName || "app").toLowerCase().trim();
            if (!seen[key]) {
                seen[key] = {
                    appName: n.appName || "App",
                    appIcon: n.appIcon || "",
                    image: n.image || "",
                    count: 1
                };
                list.push(seen[key]);
            } else {
                seen[key].count += 1;
            }
        }
        return list;
    }

    readonly property var visibleApps: stackedApps.slice(0, 3)
    readonly property int overflowAppsCount: Math.max(0, stackedApps.length - 3)
    readonly property int totalUnread: rawNotifs.length
    readonly property bool active: totalUnread > 0 || dnd

    readonly property color tintCol: dnd ? Colors.tertiary : Colors.surfaceOn

    visible: active
    implicitWidth: active ? (contentRow.implicitWidth + Math.round(8 * Properties.displayScale)) : 0
    implicitHeight: Properties.pillHeight

    FontLoader {
        id: googleSansFlex
        source: "../fonts/GoogleSansFlex.ttf"
    }

    function resolveIconUrl(entry) {
        if (!entry) return Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("notifications_fill_24dp.svg"));
        const cand = (entry.appIcon || "").trim();
        if (cand !== "") {
            if (cand.startsWith("file://") || cand.startsWith("image://") || cand.startsWith("/")) {
                return cand.startsWith("/") ? ("file://" + cand) : cand;
            }
            const resolved = Quickshell.iconPath(cand, true);
            if (resolved !== "") return resolved;
        }
        const byName = Quickshell.iconPath((entry.appName || "").toLowerCase(), true);
        if (byName !== "") return byName;
        return Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("notifications_fill_24dp.svg"));
    }

    // Borderless transparent container (subtle hover pill only)
    Rectangle {
        anchors.centerIn: parent
        width: contentRow.implicitWidth + Math.round(8 * Properties.displayScale)
        height: Properties.pillHeight - Math.round(4 * Properties.displayScale)
        radius: height / 2
        clip: true
        color: mouseArea.containsMouse ? Qt.alpha(Colors.surfaceOn, 0.08) : "transparent"

        Behavior on color {
            ColorAnimation {
                duration: Animations.expressiveFastEffectsDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveFastEffectsCurve
            }
        }

        Ripple {
            id: ripple
            anchors.fill: parent
            maskRadius: height / 2
            rippleColor: Qt.alpha(Colors.surfaceOn, 0.14)
        }

        Row {
            id: contentRow
            anchors.centerIn: parent
            spacing: Math.round(5 * Properties.displayScale)

            // DND icon when DND is active and there are 0 notifications
            Item {
                visible: root.dnd && root.visibleApps.length === 0
                anchors.verticalCenter: parent.verticalCenter
                width: Math.round(15 * Properties.displayScale)
                height: Math.round(15 * Properties.displayScale)

                Image {
                    id: dndSvg
                    anchors.fill: parent
                    visible: false
                    sourceSize: Qt.size(Math.round(30 * Properties.displayScale), Math.round(30 * Properties.displayScale))
                    source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("do_not_disturb_on_24dp.svg"))
                }

                MultiEffect {
                    anchors.fill: dndSvg
                    source: dndSvg
                    autoPaddingEnabled: false
                    colorization: 1.0
                    colorizationColor: root.tintCol
                }
            }

            // Up to 3 stacked app icons, uniformly tinted like Android's status bar
            Repeater {
                model: root.visibleApps

                Item {
                    id: appIconSlot
                    required property var modelData
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.round(15 * Properties.displayScale)
                    height: Math.round(15 * Properties.displayScale)

                    Image {
                        id: appRawImg
                        anchors.fill: parent
                        visible: false
                        sourceSize: Qt.size(Math.round(30 * Properties.displayScale), Math.round(30 * Properties.displayScale))
                        source: root.resolveIconUrl(appIconSlot.modelData)
                    }

                    Image {
                        id: fallbackBellImg
                        anchors.fill: parent
                        visible: false
                        sourceSize: Qt.size(Math.round(30 * Properties.displayScale), Math.round(30 * Properties.displayScale))
                        source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("notifications_fill_24dp.svg"))
                    }

                    MultiEffect {
                        anchors.fill: parent
                        source: appRawImg.status === Image.Ready ? appRawImg : fallbackBellImg
                        autoPaddingEnabled: false
                        colorization: 1.0
                        colorizationColor: root.tintCol
                    }
                }
            }

            // "+N" when more than 3 apps have notifications (or total count badge)
            Text {
                visible: root.overflowAppsCount > 0 || root.totalUnread > 1
                anchors.verticalCenter: parent.verticalCenter
                text: root.overflowAppsCount > 0
                    ? ("+" + root.overflowAppsCount)
                    : String(root.totalUnread)
                font.family: googleSansFlex.name
                font.pixelSize: Properties.fontLabelSmall
                font.weight: Font.Bold
                color: root.tintCol
            }
        }

        MouseArea {
            id: mouseArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onPressed: (m) => ripple.burst(m.x, m.y)
            onClicked: {
                if (Properties.commandCenterOpen && Properties.commandCenterDirectNotifications) {
                    Properties.commandCenterExpanded = false;
                    Properties.commandCenterOpen = false;
                } else {
                    Properties.commandCenterDirectNotifications = true;
                    Properties.commandCenterOpen = true;
                    Properties.commandCenterExpanded = true;
                }
            }
        }
    }
}
