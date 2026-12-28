// Workspaces.qml
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import ".."
import "../config"
import "../components"
import "../M3"
import "../services"
import "../utils"

Rectangle {
    id: root

    property string contentMode: Properties.workspaceContent
    property bool contained: Properties.workspaceContainer
    property int shownCount: 5
    property string specialIconName: "star_filled_24dp.svg"

    property real specialBlurProgress: hasSpecialWorkspace ? 1.0 : 0.0
    Behavior on specialBlurProgress {
        NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
    }

    readonly property int pad: contained ? Properties.workspaceContainerPadding : 0
    readonly property int buttonHeight: Properties.pillHeight - (pad * 2)

    readonly property int activeId: Math.max(1, Hyprland.focusedWorkspace?.id ?? 1)
    readonly property int startId: Math.max(1, activeId - shownCount + 1)

    // Special workspace name from Hyprland events.
    property string specialWorkspaceName: Hyprland.focusedMonitor?.lastIpcObject?.specialWorkspace?.name ?? ""
    readonly property bool hasSpecialWorkspace: specialWorkspaceName !== ""

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "activespecial" || event.name === "activespecialv2") {
                let parts = event.data.split(",");
                root.specialWorkspaceName = parts[0] ?? "";
            }
        }
    }

    implicitWidth: group.implicitWidth + (pad * 2)
    implicitHeight: Properties.pillHeight
    radius: Properties.radius
    clip: root.contained

    color: contained ? Qt.alpha(Colors.surfaceContainer, Properties.transparency) : "transparent"

    function stepWorkspace(delta) {
        let next = Math.max(1, activeId + delta);
        if (next !== activeId) {
            Hyprland.dispatch("hl.dsp.focus({ workspace = " + next + " })");
        }
    }

    function closeSpecialWorkspace() {
        let raw = specialWorkspaceName.replace("special:", "");
        if (raw !== "") {
            Hyprland.dispatch('hl.dsp.focus({ special = "' + raw + '" })');
        }
    }




    // 1. Workspace ButtonGroup (each WorkspaceButton handles its own rounded pill blur)
    ButtonGroup {
        id: group
        anchors.centerIn: parent
        height: root.buttonHeight
        spacing: root.contained ? Math.round(Properties.unionSpacing * 0.75) : Properties.unionSpacing

        opacity: 1.0 - (0.55 * root.specialBlurProgress)

        WorkspaceButton { wsId: root.startId + 0; buttonHeight: root.buttonHeight; contained: root.contained; contentMode: root.contentMode; blurProgress: root.specialBlurProgress; onScrollStep: (d) => root.stepWorkspace(d) }
        WorkspaceButton { wsId: root.startId + 1; buttonHeight: root.buttonHeight; contained: root.contained; contentMode: root.contentMode; blurProgress: root.specialBlurProgress; onScrollStep: (d) => root.stepWorkspace(d) }
        WorkspaceButton { wsId: root.startId + 2; buttonHeight: root.buttonHeight; contained: root.contained; contentMode: root.contentMode; blurProgress: root.specialBlurProgress; onScrollStep: (d) => root.stepWorkspace(d) }
        WorkspaceButton { wsId: root.startId + 3; buttonHeight: root.buttonHeight; contained: root.contained; contentMode: root.contentMode; blurProgress: root.specialBlurProgress; onScrollStep: (d) => root.stepWorkspace(d) }
        WorkspaceButton { wsId: root.startId + 4; buttonHeight: root.buttonHeight; contained: root.contained; contentMode: root.contentMode; blurProgress: root.specialBlurProgress; onScrollStep: (d) => root.stepWorkspace(d) }
    }

    // 2. Caelestia Special Workspace Star Overlay
    Item {
        id: specialOverlay
        anchors.fill: parent
        opacity: root.hasSpecialWorkspace ? 1.0 : 0.0
        visible: opacity > 0.01

        Behavior on opacity {
            NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
        }

        // Tint the container when the workspace is contained.
        Rectangle {
            anchors.fill: parent
            radius: root.radius
            visible: root.contained
            color: Qt.alpha(Colors.primary, 0.12)
        }

        // Centered Star Pill (acts as a crisp circular badge when contained === false)
        Rectangle {
            id: starContainer
            anchors.centerIn: parent
            width: root.contained ? root.buttonHeight : Properties.pillHeight
            height: width
            radius: width / 2
            color: root.contained ? "transparent" : Qt.alpha(Colors.surfaceContainer, Properties.transparency)
            scale: root.hasSpecialWorkspace ? 1.0 : 0.55

            Behavior on scale {
                NumberAnimation {
                    duration: 260
                    easing.type: Easing.OutBack
                    easing.overshoot: 1.35
                }
            }

            Image {
                id: starIcon
                anchors.centerIn: parent
                width: Properties.logoIconSize
                height: Properties.logoIconSize
                visible: false
                sourceSize: Qt.size(width * 2, height * 2)
                smooth: true
                source: Qt.resolvedUrl("../icons/" + root.specialIconName)
            }

            MultiEffect {
                anchors.fill: starIcon
                source: starIcon
                colorization: 1.0
                colorizationColor: Colors.primary
            }
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.closeSpecialWorkspace()
        }
    }

    // Scroll wheel switches normal workspaces cleanly
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        onWheel: (wheel) => {
            root.stepWorkspace(wheel.angleDelta.y > 0 ? -1 : 1);
        }
    }
}
