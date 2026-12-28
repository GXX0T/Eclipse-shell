// bar/Tray.qml
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import ".."
import "../config"
import "../components"
import "../M3"
import "../layers"
import "../services"
Rectangle {
    id: root

    property var parentWindow: null

    readonly property bool hasTray: SystemTray.items.values.length > 0
    readonly property bool hasBat: BatteryService.hasBattery
    readonly property bool active: hasTray || hasBat

    readonly property int pad: hasBat ? Properties.workspaceContainerPadding : 0
    readonly property int innerHeight: Properties.pillHeight - (pad * 2)

    function fallbackTrayIcon(rawIcon) {
        const s = String(rawIcon || "").trim().toLowerCase();
        if (!s || s.indexOf("/") !== -1 || s.indexOf("image://") === 0) return "";
        const aliases = {
            "network-mobile-100-lte": "signal_cellular_alt_24dp.svg",
            "document-open-folder": "folder_open_24dp.svg",
            "klipper": "content_paste_24dp.svg",
            "irc-voice": "record_voice_over_24dp.svg",
            "message-new": "chat_24dp.svg",
            "battery-060-charging": "battery_charging_full_24dp.svg"
        };
        if (aliases[s]) return aliases[s];
        const cleaned = s.replace(/-symbolic$/, "").replace(/[^a-z0-9]+/g, "_").replace(/^_+|_+$/g, "");
        if (cleaned.indexOf("smartphone") !== -1 || cleaned.indexOf("phone") !== -1) return "smartphone_24dp.svg";
        if (cleaned.indexOf("battery") !== -1) return cleaned.indexOf("charging") !== -1 ? "battery_charging_full_24dp.svg" : "battery_full_24dp.svg";
        if (cleaned.indexOf("folder") !== -1) return "folder_24dp.svg";
        return cleaned ? cleaned + "_24dp.svg" : "apps_24dp.svg";
    }

    function usesMaterialFallback(rawIcon) {
        return fallbackTrayIcon(rawIcon) !== "";
    }

    // Give kdeconnect-indicator a chance to re-register if it is running but
    // missing from the tray (common after the shell starts before the item).
    Timer {
        interval: 1500
        running: true
        repeat: false
        onTriggered: {
            const hasKdeConnect = SystemTray.items.values.some(it => {
                const key = String((it.id || "") + " " + (it.title || "")).toLowerCase();
                return key.indexOf("kdeconnect") !== -1 || key.indexOf("kde connect") !== -1;
            });
            if (!hasKdeConnect) {
                Quickshell.execDetached([
                    "sh", "-c",
                    "if pgrep -x kdeconnect-indi >/dev/null 2>&1 || pgrep -f kdeconnect-indicator >/dev/null 2>&1; then " +
                    "  pkill -f kdeconnect-indicator >/dev/null 2>&1; " +
                    "  sleep 0.3; " +
                    "  nohup kdeconnect-indicator >/dev/null 2>&1 & " +
                    "fi"
                ]);
            }
        }
    }

    visible: active
    implicitWidth: active ? (outerRow.implicitWidth + (pad * 2)) : 0
    implicitHeight: Properties.pillHeight
    radius: Properties.radius
    clip: true

    color: active ? Qt.alpha(Colors.surfaceContainer, Properties.transparency) : "transparent"

    Behavior on color {
        ColorAnimation {
            duration: Animations.expressiveDefaultEffectsDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.expressiveDefaultEffectsCurve
        }
    }

    Behavior on implicitWidth {
        NumberAnimation {
            duration: Animations.expressiveFastSpatialDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.expressiveFastSpatialCurve
        }
    }

    Row {
        id: outerRow
        anchors.centerIn: parent
        height: root.innerHeight
        spacing: (root.hasTray && root.hasBat) ? Math.round(Properties.unionSpacing * 0.75) : 0

        // Inner tray surface.
        Rectangle {
            id: innerTrayPill
            visible: root.hasTray
            anchors.verticalCenter: parent.verticalCenter
            implicitWidth: trayRow.implicitWidth + Properties.trayMargins + (root.hasBat ? Math.round(4 * Properties.displayScale) : 0)
            height: root.innerHeight
            radius: height / 2
            clip: true

            color: root.hasBat
                ? Qt.alpha(Colors.surfaceContainerHigh, Properties.transparency)
                : "transparent"

            Behavior on color {
                ColorAnimation {
                    duration: Animations.expressiveDefaultEffectsDuration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Animations.expressiveDefaultEffectsCurve
                }
            }

            Behavior on implicitWidth {
                NumberAnimation {
                    duration: Animations.expressiveFastSpatialDuration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Animations.expressiveFastSpatialCurve
                }
            }

            Row {
                id: trayRow
                anchors.centerIn: parent
                spacing: Properties.traySpacing

                Repeater {
                    model: SystemTray.items.values

                    delegate: Item {
                        id: trayDelegate
                        required property SystemTrayItem modelData

                        readonly property bool menuOpenForThis: trayMenuPopup.open && trayMenuPopup.trayItem === modelData

                        width: root.innerHeight - Properties.trayMargins
                        height: width

                        Rectangle {
                            id: hoverBg
                            anchors.fill: parent
                            radius: height / 2
                            color: {
                                if (trayDelegate.menuOpenForThis) return Qt.alpha(Colors.secondary, 0.20);
                                if (mouseArea.containsMouse) return Qt.alpha(Colors.surfaceOn, 0.10);
                                return "transparent";
                            }

                            Behavior on color {
                                ColorAnimation {
                                    duration: Animations.expressiveFastEffectsDuration
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: Animations.expressiveFastEffectsCurve
                                }
                            }
                        }

                        IconImage {
                            id: rawIcon
                            anchors.centerIn: parent
                            implicitHeight: Properties.trayIconSize
                            implicitWidth: Properties.trayIconSize
                            visible: !root.usesMaterialFallback(modelData.icon)
                            source: visible ? modelData.icon : ""
                        }

                        Image {
                            id: fallbackTrayGlyph
                            anchors.centerIn: parent
                            width: Properties.trayIconSize
                            height: width
                            sourceSize: Qt.size(width * 2, height * 2)
                            readonly property string mappedSvg: root.fallbackTrayIcon(modelData.icon)
                            readonly property url candidateUrl: mappedSvg !== "" ? Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + (mappedSvg)) : ""
                            source: status === Image.Error ? Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("apps_24dp.svg")) : candidateUrl
                        }

                        MultiEffect {
                            anchors.fill: fallbackTrayGlyph
                            source: fallbackTrayGlyph
                            visible: fallbackTrayGlyph.status === Image.Ready
                            autoPaddingEnabled: false
                            colorization: 1.0
                            colorizationColor: Colors.surfaceOn
                        }

                        Ripple {
                            id: ripple
                            maskRadius: hoverBg.radius
                            rippleColor: Qt.alpha(Colors.primary, 0.20)
                        }

                        MouseArea {
                            id: mouseArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton

                            onPressed: (mouse) => {
                                ripple.burst(mouse.x, mouse.y);
                            }

                            onClicked: (mouse) => {
                                if (mouse.button === Qt.LeftButton) {
                                    if (modelData.onlyMenu && modelData.hasMenu) {
                                        trayMenuPopup.openFor(modelData, trayDelegate);
                                    } else {
                                        if (trayMenuPopup.open) trayMenuPopup.open = false;
                                        TrayFocusService.activateOrFocus(modelData);
                                    }
                                } else if (mouse.button === Qt.MiddleButton) {
                                    modelData.secondaryActivate();
                                } else if (mouse.button === Qt.RightButton && modelData.hasMenu) {
                                    trayMenuPopup.openFor(modelData, trayDelegate);
                                }
                            }

                            onWheel: (wheel) => {
                                modelData.scroll(wheel.angleDelta.y, false);
                            }
                        }
                    }
                }
            }
        }

        // Battery Slot on the Right Side of the Outer Container
        Rectangle {
            id: batterySlot
            visible: root.hasBat
            anchors.verticalCenter: parent.verticalCenter
            implicitWidth: batIcon.implicitWidth + Math.round(12 * Properties.displayScale)
            height: root.innerHeight
            radius: height / 2
            clip: true
            color: batMouse.containsMouse ? Qt.alpha(Colors.surfaceOn, 0.08) : "transparent"

            Behavior on color {
                ColorAnimation {
                    duration: Animations.expressiveFastEffectsDuration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Animations.expressiveFastEffectsCurve
                }
            }

            Ripple {
                id: batRipple
                anchors.fill: parent
                maskRadius: height / 2
                rippleColor: Qt.alpha(Colors.surfaceOn, 0.14)
            }

            M3BatteryIcon {
                id: batIcon
                anchors.centerIn: parent
                showPercentage: BatteryService.batteryPercentageInBar
                bodyWidth: Math.round(21 * Properties.displayScale)
                bodyHeight: Math.round(11 * Properties.displayScale)
            }

            MouseArea {
                id: batMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onPressed: (m) => batRipple.burst(m.x, m.y)
                onClicked: Properties.openSettingsRoute("battery", "main")
            }
        }
    }

    TrayMenuPopup {
        id: trayMenuPopup
        parentWindow: root.parentWindow
        anchorItem: innerTrayPill.visible ? innerTrayPill : root
    }
}
