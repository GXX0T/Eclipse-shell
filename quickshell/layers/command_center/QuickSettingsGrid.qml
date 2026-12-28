// layers/command_center/QuickSettingsGrid.qml

import QtQuick
import "./components"
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import "../.."
import "../../config"
import "../../components"
import "../../M3"
import "../../services"
ColumnLayout {
    id: gridRoot

    property bool expanded: false
    property real unfoldFactor: 1.0 // 0.0 -> 1.0 during Stage 1 pull-down

    property real expandFactor: 0.0 // 0.0 -> 1.0 during Stage 2 pull-down

    signal closeRequested()

    readonly property int gap: Properties.unionPadding + 2
    readonly property real fullTileHeight: Math.round(68 * Properties.displayScale)
    // Tiles grow as the shade unfolds.

    readonly property real primaryTileHeight: Math.round(fullTileHeight * (0.5 + 0.5 * Math.max(0.0, Math.min(1.0, unfoldFactor))))
    readonly property real secondaryTileHeight: Math.round(fullTileHeight * (0.5 + 0.5 * Math.max(0.0, Math.min(1.0, expandFactor))))

    readonly property int halfWidth: Math.floor((width - gap) / 2)
    readonly property int compactTileSize: Math.floor((halfWidth - gap) / 2)

    spacing: gap

    FontLoader {
        id: googleSansFlex;
        source: "../../fonts/GoogleSansFlex.ttf"
    }

    // ROW 1: Wi-Fi (Wide) + Bluetooth (Wide)

    RowLayout {
        Layout.fillWidth: true
        spacing: gridRoot.gap

        QuickTileComponent {
            Layout.preferredWidth: gridRoot.halfWidth
            Layout.preferredHeight: gridRoot.primaryTileHeight
            title: "Wi-Fi"
            subtitle: {
                if (!WifiService.enabled) return "Off";
                if (WifiService.connectingSsid !== "") return "Connecting...";
                return WifiService.hasConnected ? WifiService.activeSsid : "Not connected";
            }
            iconSource: WifiService.enabled ? Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("wifi_24dp.svg")) : Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("wifi_off_24dp.svg"))
            checked: WifiService.enabled
            onToggled: WifiService.toggle()
            onClicked: {
                gridRoot.closeRequested();
                Properties.openSettingsRoute("network", "internet");
            }
        }

        QuickTileComponent {
            Layout.preferredWidth: gridRoot.halfWidth
            Layout.preferredHeight: gridRoot.primaryTileHeight
            title: "Bluetooth"
            subtitle: {
                if (!BluetoothService.enabled) return "Off";
                const count = BluetoothService.connectedDevices.length;
                if (count === 0) return "On";
                if (count === 1) {
                    const d = BluetoothService.connectedDevices[0];
                    return d.name || d.deviceName || "1 device";
                }
                return count + " devices";
            }
            iconSource: BluetoothService.hasConnected
            ? Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("bluetooth_connected_24dp.svg"))
            : (BluetoothService.enabled ? Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("bluetooth_24dp.svg")) : Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("bluetooth_disabled_24dp.svg")))
            checked: BluetoothService.enabled
            onToggled: BluetoothService.toggle()
            onClicked: {
                gridRoot.closeRequested();
                Properties.openSettingsRoute("bluetooth", "main");
            }
        }
    }

    // ROW 2: Night Light (Wide) + Do Not Disturb (Compact) + Dark Theme (Compact)

    RowLayout {
        Layout.fillWidth: true
        spacing: gridRoot.gap

        QuickTileComponent {
            Layout.preferredWidth: gridRoot.halfWidth
            Layout.preferredHeight: gridRoot.primaryTileHeight
            title: "Night Light"
            subtitle: DisplayService.nightLightEnabled ? (DisplayService.nightLightTemp + "K") : "Off"
            iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("brightness_6_24dp.svg"))
            checked: DisplayService.nightLightEnabled
            onToggled: DisplayService.nightLightEnabled = !DisplayService.nightLightEnabled
            onClicked: {
                gridRoot.closeRequested();
                Properties.openSettingsRoute("display", "night_light");
            }
        }

        QuickIconTileComponent {
            Layout.preferredWidth: gridRoot.compactTileSize
            Layout.preferredHeight: gridRoot.primaryTileHeight
            iconSource: NotificationService.dndEnabled
            ? Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("do_not_disturb_on_fill_24dp.svg"))
            : Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("do_not_disturb_on_24dp.svg"))
            checked: NotificationService.dndEnabled
            onClicked: {
                NotificationService.dndEnabled = !NotificationService.dndEnabled;
                if (NotificationService.dndEnabled) NotificationService.activeToasts = [];
            }
            onPressAndHold: {
                gridRoot.closeRequested();
                Properties.openSettingsRoute("modes", "dnd");
            }
        }

        QuickIconTileComponent {
            Layout.preferredWidth: gridRoot.compactTileSize
            Layout.preferredHeight: gridRoot.primaryTileHeight
            iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("palette_24dp.svg"))
            checked: DisplayService.darkTheme
            onClicked: DisplayService.darkTheme = !DisplayService.darkTheme
            onPressAndHold: {
                gridRoot.closeRequested();
                Properties.openSettingsRoute("display", "dark_theme");
            }
        }
    }

    // Rows 3 and 4 appear on the second pull.

    ColumnLayout {
        Layout.fillWidth: true
        spacing: gridRoot.gap
        visible: gridRoot.expanded || gridRoot.expandFactor > 0.02
        opacity: Math.min(1.0, gridRoot.expandFactor * 1.4)

        // ROW 3: Battery Saver (Wide) + Always-On Display (Compact) + Screenshot (Compact)

        RowLayout {
            Layout.fillWidth: true
            spacing: gridRoot.gap

            QuickTileComponent {
                Layout.preferredWidth: gridRoot.halfWidth
                Layout.preferredHeight: gridRoot.secondaryTileHeight
                title: "Battery Saver"
                subtitle: BatteryService.batterySaverEnabled ? "On" : (BatteryService.powerProfile === "performance" ? "Performance" : "Balanced")
                iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("battery_full_24dp.svg"))
                checked: BatteryService.batterySaverEnabled
                onToggled: BatteryService.batterySaverEnabled = !BatteryService.batterySaverEnabled
                onClicked: {
                    gridRoot.closeRequested();
                    Properties.openSettingsRoute("battery", "saver");
                }
            }

            QuickIconTileComponent {
                Layout.preferredWidth: gridRoot.compactTileSize
                Layout.preferredHeight: gridRoot.secondaryTileHeight
                iconSource: DisplayService.alwaysOnDisplay
                ? Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("visibility_filled_24dp.svg"))
                : Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("visibility_24dp.svg"))
                checked: DisplayService.alwaysOnDisplay
                onClicked: DisplayService.alwaysOnDisplay = !DisplayService.alwaysOnDisplay
                onPressAndHold: {
                    gridRoot.closeRequested();
                    Properties.openSettingsRoute("display", "aod");
                }
            }

            QuickIconTileComponent {
                Layout.preferredWidth: gridRoot.compactTileSize
                Layout.preferredHeight: gridRoot.secondaryTileHeight
                iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("photo_camera_24dp.svg"))
                checked: false
                onClicked: {
                    gridRoot.closeRequested();
                    Quickshell.execDetached(["sh", "-c", "sleep 0.2 && grim -g \"$(slurp)\" - | wl-copy"]);
                }
            }
        }

        // Row 4: Color Contrast, Circle to Search, and Wallpaper Cycle.

        RowLayout {
            Layout.fillWidth: true
            spacing: gridRoot.gap

            QuickTileComponent {
                Layout.preferredWidth: gridRoot.halfWidth
                Layout.preferredHeight: gridRoot.secondaryTileHeight
                title: "Contrast"
                subtitle: {
                    const c = Config.colors.colorContrast || "default";
                    return c.charAt(0).toUpperCase() + c.slice(1);
                }
                iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("auto_awesome_24dp.svg"))
                filledWhenActive: true
                checked: (Config.colors.colorContrast || "default") !== "default"
                onToggled: {
                    const order = ["default", "medium", "high"];
                    const cur = Config.colors.colorContrast || "default";
                    const next = order[(order.indexOf(cur) + 1) % order.length];
                    Config.colors.colorContrast = next;
                    Config.save();
                }
                onClicked: {
                    gridRoot.closeRequested();
                    Properties.openSettingsRoute("wallpaper", "contrast");
                }
            }

            QuickIconTileComponent {
                Layout.preferredWidth: gridRoot.compactTileSize
                Layout.preferredHeight: gridRoot.secondaryTileHeight
                iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("search_24dp.svg"))
                checked: false
                onClicked: {
                    gridRoot.closeRequested();
                    CircleSearchService.open("");
                }
            }

            QuickIconTileComponent {
                Layout.preferredWidth: gridRoot.compactTileSize
                Layout.preferredHeight: gridRoot.secondaryTileHeight
                iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("wallpaper_24dp.svg"))
                checked: false
                onClicked: WallpaperService.nextWallpaper()
                onPressAndHold: {
                    gridRoot.closeRequested();
                    Properties.openSettingsRoute("wallpaper", "main");
                }
            }
        }

        // Sub-grid build string + page indicator + customize button

        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: 2

            Text {
                text: EclipseManifest.productName + " (" + EclipseManifest.buildNumber + ")"
                font.family: googleSansFlex.name
                font.pixelSize: Properties.fontLabelSmall
                color: Colors.surfaceVariantOn
                Layout.fillWidth: true
            }

            Row {
                spacing: Math.round(4 * Properties.displayScale)

                Rectangle {
                    width: Math.round(14 * Properties.displayScale);
                    height: Math.round(6 * Properties.displayScale);
                    radius: Math.round(3 * Properties.displayScale)
                    color: Colors.primary
                }

                Rectangle {
                    width: Math.round(6 * Properties.displayScale);
                    height: Math.round(6 * Properties.displayScale);
                    radius: Math.round(3 * Properties.displayScale)
                    color: Qt.alpha(Colors.surfaceOn, 0.30)
                }
            }

            Item {
                Layout.fillWidth: true
            }

            Rectangle {
                width: Math.round(28 * Properties.displayScale);
                height: Math.round(28 * Properties.displayScale);
                radius: Math.round(14 * Properties.displayScale)
                clip: true
                color: editMouse.containsMouse ? Qt.alpha(Colors.surfaceOn, 0.10) : "transparent"

                Ripple {
                    id: editRipple
                    anchors.fill: parent
                    maskRadius: 14
                    rippleColor: Qt.alpha(Colors.surfaceOn, 0.16)
                }

                    Item {
                        anchors.centerIn: parent
                        width: Math.round(16 * Properties.displayScale);
                        height: Math.round(16 * Properties.displayScale)

                    Image {
                        id: editImg;
                        anchors.fill: parent;
                        visible: false
                        source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("apps_24dp.svg"))
                        sourceSize: Qt.size(32, 32)
                    }

                    MultiEffect {
                        anchors.fill: editImg;
                        source: editImg;
                        autoPaddingEnabled: false
                        colorization: 1.0;
                        colorizationColor: Colors.surfaceOn
                    }
                }

                MouseArea {
                    id: editMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onPressed: (m) => editRipple.burst(m.x, m.y)
                    onClicked: {
                        gridRoot.closeRequested();
                        Properties.openSettingsRoute("wallpaper", "main");
                    }
                }
            }
        }
    }
}
