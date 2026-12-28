// layers/launcher/LauncherSearchBar.qml
import QtQuick
import Quickshell
import QtQuick.Effects
import "../.."
import "../../config"
import "../../services"
import "../../M3"

M3Searchbar {
    id: root

    property real unfoldProgress: 0.0

    signal submitRequested()
    signal escapeRequested()
    signal moveSelection(int delta)
    signal tabCompleteRequested()

    function focusInput() { forceInputFocus(); }
    function clearInput() {
        LauncherService.query = "";
        forceInputFocus();
    }

    barHeight: 56
    fontPixelSize: Properties.fontBodyLarge
    color: Qt.alpha(Colors.surfaceContainerLowest, Math.max(0.0, Math.min(1.0, 0.92 * (1.0 - unfoldProgress))))
    focusedBorder: false
    border.width: 0
    showClearButton: false
    text: LauncherService.query
    ghostSuffix: LauncherService.ghostSuffix
    placeholderText: "Search apps..."

    leadingIconSource: {
        switch (LauncherService.activeCommand) {
            case "play":
            case "st":
            case "steam": return Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("gamepad_24dp.svg"));
            case "settings":
            case "set":
            case "shell":
            case "eclipse": return Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("settings_24dp.svg"));
            case "web":
            case "g":
            case "google":
            case "search": return Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("search_24dp.svg"));
            case "files":
            case "file":
            case "cd": return Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("folder_24dp.svg"));
            case "force": return Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("terminal_24dp.svg"));
            case "lock": return Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("lock_fill_24dp.svg"));
            default: return Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("search_24dp.svg"));
        }
    }
    leadingIconColor: Colors.primary

    onTextChanged: {
        if (LauncherService.query !== text) LauncherService.query = text;
    }

    Connections {
        target: LauncherService
        function onQueryChanged() {
            if (root.text !== LauncherService.query) {
                root.text = LauncherService.query;
            }
        }
    }

    onAccepted: submitRequested()
    onEscapePressed: escapeRequested()
    onUpPressed: moveSelection(-1)
    onDownPressed: moveSelection(1)
    onTabPressed: tabCompleteRequested()

    Row {
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        spacing: Math.round(6 * Properties.displayScale)

        Rectangle {
            width: Math.round(36 * Properties.displayScale)
            height: Math.round(36 * Properties.displayScale)
            radius: Math.round(18 * Properties.displayScale)
            anchors.verticalCenter: parent.verticalCenter
            visible: LauncherService.query.length > 0
            color: clearHover.hovered ? Qt.alpha(Colors.surfaceOn, 0.08) : "transparent"

            Behavior on color {
                ColorAnimation {
                    duration: Animations.expressiveFastEffectsDuration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Animations.expressiveFastEffectsCurve
                }
            }

            Image {
                id: clearIcon
                anchors.centerIn: parent
                width: Math.round(20 * Properties.displayScale)
                height: Math.round(20 * Properties.displayScale)
                source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("close_24dp.svg"))
                sourceSize: Qt.size(20, 20)
                visible: false
            }

            MultiEffect {
                anchors.fill: clearIcon
                source: clearIcon
                visible: clearIcon.status === Image.Ready
                colorization: 1.0
                colorizationColor: Colors.surfaceVariantOn
            }

            HoverHandler { id: clearHover; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: root.clearInput() }
        }
    }
}
