// layers/launcher/LauncherSearchResults.qml
import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Widgets
import "../.."
import "../../config"
import "../../services"
import "../../M3"
import "../../components"

Item {
    id: root

    component LauncherResultRow: Rectangle {
        id: rowRoot
        required property string title
        property string subtitle: ""
        property string iconSource: ""
        property string iconFallback: ""
        signal clicked()

        width: parent.width
        height: Math.round(56 * Properties.displayScale)
        radius: Math.round(16 * Properties.displayScale)
        color: rowMouse.containsMouse ? Colors.surfaceContainerHigh : "transparent"

        Behavior on color {
            ColorAnimation {
                duration: Animations.expressiveFastEffectsDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveFastEffectsCurve
            }
        }

            Row {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                spacing: Math.round(12 * Properties.displayScale)

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: Math.round(36 * Properties.displayScale)
                height: Math.round(36 * Properties.displayScale)
                radius: Math.round(18 * Properties.displayScale)
                color: Colors.surfaceContainerHighest

                IconImage {
                    id: rowIcon
                    anchors.centerIn: parent
                    width: Math.round(20 * Properties.displayScale)
                    height: Math.round(20 * Properties.displayScale)
                    source: rowRoot.iconSource
                    visible: status === Image.Ready
                }

                Text {
                    anchors.centerIn: parent
                    visible: !rowIcon.visible
                    text: rowRoot.iconFallback
                    color: Colors.primary
                    font.pixelSize: 16
                    font.weight: Font.DemiBold
                }
            }

                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 36 - 12 - 24
                    spacing: Math.round(2 * Properties.displayScale)

                Text {
                    width: parent.width
                    text: rowRoot.title
                    color: Colors.surfaceOn
                    font.pixelSize: Properties.fontBodyMedium
                    font.weight: Font.Medium
                    elide: Text.ElideRight
                }

                Text {
                    visible: rowRoot.subtitle !== ""
                    width: parent.width
                    text: rowRoot.subtitle
                    color: Qt.alpha(Colors.surfaceOn, 0.6)
                    font.pixelSize: Properties.fontBodySmall
                    elide: Text.ElideRight
                }
            }
        }

        MouseArea {
            id: rowMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: rowRoot.clicked()
        }
    }

    Flickable {
        id: resultsFlickable
        anchors.fill: parent
        contentWidth: width
        contentHeight: resultsColumn.implicitHeight + 20
        clip: true
        boundsBehavior: Flickable.DragOverBounds

        ScrollBar.vertical: ScrollBar {
            policy: ScrollBar.AsNeeded
        }

            Column {
                id: resultsColumn
                width: parent.width
                spacing: Math.round(20 * Properties.displayScale)

            // 1. Top Apps Matches
                Row {
                    id: topAppsRow
                    width: parent.width
                    spacing: Math.round(8 * Properties.displayScale)
                visible: (LauncherService.activeCommand === "steam" || LauncherService.activeCommand === "play" || LauncherService.activeCommand === "force" || LauncherService.activeCommand === "") && LauncherService.filteredApps.length > 0

                readonly property int maxCards: Math.max(4, Math.min(5, Math.floor(width / 104)))
                readonly property var visibleApps: LauncherService.filteredApps.slice(0, maxCards)

                Repeater {
                    model: topAppsRow.visibleApps

                    Rectangle {
                        id: appCard
                        required property var modelData
                        required property int index

                        readonly property bool isPrimary: !LauncherService.primaryIsWeb && (index === LauncherService.selectedIndex)

                        width: Math.min(108, Math.floor((topAppsRow.width - (topAppsRow.maxCards - 1) * topAppsRow.spacing) / topAppsRow.maxCards))
                        height: Math.round(108 * Properties.displayScale)
                        radius: Properties.sys.shape.extraLarge
                        border.width: 0
                        color: isPrimary
                            ? Colors.surfaceContainerHighest
                            : (cardMouse.containsMouse ? Colors.surfaceContainerHigh : "transparent")

                        Behavior on color {
                            ColorAnimation {
                                duration: Animations.expressiveFastEffectsDuration
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Animations.expressiveFastEffectsCurve
                            }
                        }

                        Ripple {
                            id: cardRipple
                            anchors.fill: parent
                            rippleColor: Qt.alpha(Colors.primary, 0.24)
                        }

                            Column {
                                anchors.centerIn: parent
                                width: parent.width - 12
                                spacing: Math.round(8 * Properties.displayScale)

                            Rectangle {
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: Math.round(52 * Properties.displayScale)
                                height: Math.round(52 * Properties.displayScale)
                                radius: Math.round(26 * Properties.displayScale)
                                color: isPrimary ? Colors.surfaceContainerLowest : Colors.surfaceContainerHigh

                                IconImage {
                                    id: matchIcon
                                    anchors.centerIn: parent
                                    width: Math.round(34 * Properties.displayScale)
                                    height: Math.round(34 * Properties.displayScale)
                                    source: appCard.modelData.icon
                                        ? Quickshell.iconPath(appCard.modelData.icon, true)
                                        : ""
                                    visible: status === Image.Ready
                                }

                                Text {
                                    anchors.centerIn: parent
                                    visible: !matchIcon.visible
                                    text: appCard.modelData.name.charAt(0).toUpperCase()
                                    color: Colors.primary
                                    font.pixelSize: 20
                                    font.weight: Font.DemiBold
                                }
                            }

                            Text {
                                width: parent.width
                                horizontalAlignment: Text.AlignHCenter
                                text: appCard.modelData.name
                                color: Colors.surfaceOn
                                font.pixelSize: Properties.fontBodySmall
                                font.weight: isPrimary ? Font.DemiBold : Font.Medium
                                elide: Text.ElideRight
                                maximumLineCount: 1
                            }
                        }

                        MouseArea {
                            id: cardMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onPressed: mouse => cardRipple.burst(mouse.x, mouse.y)
                            onClicked: mouse => {
                                const forceNew = (LauncherService.activeCommand === "force") || ((mouse.modifiers & Qt.ShiftModifier) !== 0);
                                LauncherService.launchApp(appCard.modelData, forceNew);
                            }
                            onPressAndHold: mouse => {
                                LauncherService.launchApp(appCard.modelData, true);
                            }
                        }
                    }
                }
            }

            // Settings search results.
            Column {
                width: parent.width
                spacing: 2
                visible: LauncherService.filteredSettings.length > 0 && (LauncherService.activeCommand === "settings" || LauncherService.activeCommand === "")

                Text {
                    text: "Settings"
                    color: Colors.surfaceOn
                    font.pixelSize: Properties.fontLabelLarge
                    font.weight: Font.DemiBold
                    leftPadding: 4
                }

                Repeater {
                    model: LauncherService.filteredSettings

                    M3SegmentedItem {
                        required property var modelData
                        required property int index
                        width: parent.width
                        rowIndex: index
                        count: LauncherService.filteredSettings.length
                        title: modelData.title
                        subtitle: (modelData.group || "Settings") + (modelData.subtitle ? " — " + modelData.subtitle : "")
                        hideIcon: true
                        showChevron: true
                        onClicked: LauncherService.openSetting(modelData)
                    }
                }
            }

            // 3. Web Command Search (when /search)
            Column {
                width: parent.width
                spacing: Properties.unionPadding
                visible: LauncherService.activeCommand === "web" && LauncherService.commandQuery.trim().length > 0

                Text {
                    text: "Web Search"
                    color: Colors.surfaceOn
                    font.pixelSize: Properties.fontLabelLarge
                    font.weight: Font.DemiBold
                    leftPadding: 4
                }

                LauncherResultRow {
                    title: "Search \"" + LauncherService.commandQuery + "\" on Google"
                    subtitle: "Open in browser"
                    iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("search_24dp.svg"))
                    iconFallback: "G"
                    onClicked: BrowserService.search(LauncherService.commandQuery)
                }
            }

            // 4. Files Search Results (when /files)
            Column {
                width: parent.width
                spacing: 2
                visible: LauncherService.activeCommand === "files" && LauncherService.filteredFiles.length > 0

                Text {
                    text: "Files & Directories"
                    color: Colors.surfaceOn
                    font.pixelSize: Properties.fontLabelLarge
                    font.weight: Font.DemiBold
                    leftPadding: 4
                }

                Repeater {
                    model: LauncherService.filteredFiles

                    LauncherResultRow {
                        required property var modelData
                        title: modelData.name
                        subtitle: modelData.path
                        iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("folder_24dp.svg"))
                        iconFallback: "📁"
                        onClicked: LauncherService.openFile(modelData.path)
                    }
                }
            }

            // 5. Lock PC Command (when /lock)
            Column {
                width: parent.width
                spacing: Properties.unionPadding
                visible: LauncherService.activeCommand === "lock"

                Text {
                    text: "Lock Session"
                    color: Colors.surfaceOn
                    font.pixelSize: Properties.fontLabelLarge
                    font.weight: Font.DemiBold
                    leftPadding: 4
                }

                LauncherResultRow {
                    title: "Lock PC Session"
                    subtitle: "Press Enter or click to lock your session immediately"
                    iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("lock_fill_24dp.svg"))
                    iconFallback: "🔒"
                    onClicked: {
                        LauncherService.close();
                        LockService.lock();
                    }
                }
            }

            // Command help suggestions.
            Column {
                width: parent.width
                spacing: 8
                visible: LauncherService.query.trim().startsWith("/") && LauncherService.activeCommand === ""

                Text {
                    text: "Available Commands"
                    color: Colors.surfaceOn
                    font.pixelSize: Properties.fontLabelLarge
                    font.weight: Font.DemiBold
                    leftPadding: 4
                }

                Repeater {
                    model: [
                        { cmd: "/play", desc: "Show games", icon: "gamepad_24dp.svg" },
                        { cmd: "/settings", desc: "Search settings and open routes", icon: "settings_24dp.svg" },
                        { cmd: "/search", desc: "Search instantly with Google", icon: "search_24dp.svg" },
                        { cmd: "/files", desc: "Search files and directories", icon: "folder_24dp.svg" },
                        { cmd: "/force", desc: "Force open a new app instance", icon: "terminal_24dp.svg" },
                        { cmd: "/lock", desc: "Lock PC session", icon: "lock_fill_24dp.svg" }
                    ]

                    LauncherResultRow {
                        required property var modelData
                        title: modelData.cmd
                        subtitle: modelData.desc
                        iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + (modelData.icon))
                        iconFallback: "/"
                        onClicked: {
                            LauncherService.query = modelData.cmd + " ";
                        }
                    }
                }
            }

            // Empty state for games commands (/play)
            Column {
                width: parent.width
                spacing: Properties.unionPadding
                visible: (LauncherService.activeCommand === "steam" || LauncherService.activeCommand === "play") && LauncherService.filteredApps.length === 0

                Text {
                    text: LauncherService.activeCommand === "steam" ? "Steam Games" : "Games"
                    color: Colors.surfaceOn
                    font.pixelSize: Properties.fontLabelLarge
                    font.weight: Font.DemiBold
                    leftPadding: 4
                }

                Text {
                    text: "No games found" + (LauncherService.commandQuery ? " for \"" + LauncherService.commandQuery + "\"" : "")
                    color: Qt.alpha(Colors.surfaceOn, 0.6)
                    font.pixelSize: Properties.fontBodyMedium
                    leftPadding: 4
                }
            }

            // 7. Google Search Option (when normal unified search)
            Column {
                width: parent.width
                spacing: Properties.unionPadding
                visible: LauncherService.activeCommand === "" && !LauncherService.query.trim().startsWith("/") && LauncherService.query.trim().length > 0

                Text {
                    text: "Web"
                    color: Colors.surfaceOn
                    font.pixelSize: Properties.fontLabelLarge
                    font.weight: Font.DemiBold
                    leftPadding: 4
                }

                LauncherResultRow {
                    title: "Search \"" + LauncherService.query.trim() + "\" on Google"
                    subtitle: "Open in browser"
                    iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("search_24dp.svg"))
                    iconFallback: "G"
                    onClicked: LauncherService.searchWeb(LauncherService.query)
                }
            }
        }
    }
}
