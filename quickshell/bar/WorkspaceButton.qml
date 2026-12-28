// WorkspaceButton.qml

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import Quickshell.Hyprland
import ".."
import "../config"
import "../components"
import "../M3"
import "../services"
import "../utils"

Rectangle {
    id: pill

    required property int wsId

    property bool inButtonGroup: false
    property string contentMode: Properties.workspaceContent
    property real buttonHeight: Properties.pillHeight
    property bool contained: Properties.workspaceContainer
    property int maxIcons: 3

    signal scrollStep(int delta)

    readonly property bool isActive: (Hyprland.focusedWorkspace?.id ?? 1) === wsId

    readonly property var workspaceWindows: {
        const list = [];
        const all = Hyprland.toplevels.values;
        for (let i = 0; i < all.length; i++) {
            const win = all[i];
            if (win.workspace?.id === wsId)
            list.push(win);
        }
        return list;
    }

    readonly property bool isOccupied: {
        if (workspaceWindows.length > 0)
        return true;

        const list = Hyprland.workspaces.values;
        for (let i = 0; i < list.length; i++) {
            if (list[i].id === wsId)
            return true;
        }
        return false;
    }

    readonly property var resolvedItems: {
        const items = [];
        for (let i = 0; i < workspaceWindows.length; i++) {
            const win = workspaceWindows[i];
            const appClass = win.lastIpcObject?.class ?? win.wayland?.appId ?? "";
            let path = "";
            if (appClass) {
                path = Quickshell.iconPath(appClass, true)
                || Quickshell.iconPath(appClass.toLowerCase(), true)
                || "";
            }
            items.push( {
                path: path, focused: win.activated
            });
        }
        return items;
    }

    readonly property int visibleItemCount: Math.min(resolvedItems.length, maxIcons)
    readonly property int overflowCount: Math.max(0, resolvedItems.length - maxIcons)

    readonly property int iconSize: Math.round(buttonHeight * 0.56)
    readonly property int altDotSize: Math.round(buttonHeight * 0.25)
    readonly property int altDotActiveWidth: Math.round(buttonHeight * 0.48)
    readonly property int itemSpacing: Math.round(Properties.unionSpacing * 0.75)

    readonly property real normalWidth: buttonHeight

    readonly property real targetContentWidth: {
        const minActiveW = isActive ? Math.round(buttonHeight * 1.45) : normalWidth;

        if (contentMode === "icons" && visibleItemCount > 0) {
            const rowW = visibleItemCount * iconSize + Math.max(0, visibleItemCount - 1) * itemSpacing;
            const overflowW = overflowCount > 0 ? itemSpacing + Math.round(buttonHeight * 0.55) : 0;
            const horizontalPad = buttonHeight - iconSize;
            return Math.max(minActiveW, rowW + overflowW + horizontalPad);
        }

        if (contentMode === "dotsAlt" && visibleItemCount > 0) {
            const activeDots = isActive ? 1 : 0;
            const normalDots = visibleItemCount - activeDots;
            const rowW = (activeDots * altDotActiveWidth)
            + (normalDots * altDotSize)
            + Math.max(0, visibleItemCount - 1) * itemSpacing;
            const overflowW = overflowCount > 0 ? itemSpacing + Math.round(buttonHeight * 0.5) : 0;
            const horizontalPad = buttonHeight - altDotSize;
            return Math.max(minActiveW, rowW + overflowW + horizontalPad);
        }

        return isActive ? Math.round(buttonHeight * 1.65) : normalWidth;
    }

    property real animatedWidth: targetContentWidth

    Behavior on animatedWidth {
        NumberAnimation {
            duration: Animations.standardFastSpatialDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.standardFastSpatialCurve
        }
    }

    readonly property real collapsedWidth: normalWidth
    readonly property real baseWidth: animatedWidth

    implicitWidth: baseWidth
    implicitHeight: buttonHeight
    radius: buttonHeight / 2
    clip: true

    color: {
        if (isActive)
        return Colors.primary;
        if (isOccupied)
        return Qt.alpha(Colors.secondary, 0.25);
        return contained
        ? Qt.alpha(Colors.surfaceOn, 0.04)
        : Qt.alpha(Colors.surfaceContainer, Properties.transparency * 0.75);
    }

    Behavior on color {
        ColorAnimation {
            duration: Animations.expressiveDefaultEffectsDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.expressiveDefaultEffectsCurve
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: pill.radius
        color: mouseArea.containsMouse && !pill.isActive
        ? Qt.alpha(Colors.surfaceOn, 0.10)
        : "transparent"

        Behavior on color {
            ColorAnimation {
                duration: Animations.expressiveFastEffectsDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveFastEffectsCurve
            }
        }
    }

    property real blurProgress: 0.0

    Rectangle {
        id: pillMask
        anchors.fill: parent
        radius: pill.radius
        visible: false
        layer.enabled: true
    }

    layer.enabled: blurProgress > 0.01
    layer.smooth: true
    layer.effect: MultiEffect {
        blurEnabled: true
        blurMax: 32
        blur: 0.70 * pill.blurProgress
        maskEnabled: true
        maskSource: pillMask
        maskThresholdMin: 0.5
        maskSpreadAtMin: 0.5
    }

    Ripple {
        id: ripple
        rippleColor: pill.isActive
        ? Qt.alpha(Colors.primaryOn, 0.18)
        : Qt.alpha(Colors.surfaceOn, 0.12)
    }

    FontLoader {
        id: googleSansFlex
        source: "../fonts/GoogleSansFlex.ttf"
    }

    Row {
        id: iconsRow
        visible: pill.contentMode === "icons" && pill.visibleItemCount > 0
        anchors.centerIn: parent
        spacing: pill.itemSpacing

        Repeater {
            model: pill.visibleItemCount

            Item {
                required property int index
                readonly property var itemData: pill.resolvedItems[index]

                width: pill.iconSize
                height: pill.iconSize
                anchors.verticalCenter: parent.verticalCenter
                opacity: pill.isActive && pill.visibleItemCount > 1 && !itemData.focused ? 0.55 : 1.0

                Behavior on opacity {
                    NumberAnimation {
                        duration: Animations.expressiveFastEffectsDuration
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Animations.expressiveFastEffectsCurve
                    }
                }

                IconImage {
                    id: rawAppIcon
                    anchors.fill: parent
                    visible: false
                    source: itemData.path
                }

                MultiEffect {
                    anchors.fill: rawAppIcon
                    source: rawAppIcon
                    visible: itemData.path !== ""
                    saturation: -1.0
                    brightness: pill.isActive ? -0.15 : 0.15
                    colorization: 0.85
                    colorizationColor: pill.isActive ? Colors.primaryOn : Colors.secondary
                }

                Rectangle {
                    anchors.centerIn: parent
                    visible: itemData.path === ""
                    width: Math.round(pill.iconSize * 0.45)
                    height: width
                    radius: width / 2
                    color: pill.isActive ? Colors.primaryOn : Colors.secondary
                }
            }
        }

        Text {
            visible: pill.overflowCount > 0
            anchors.verticalCenter: parent.verticalCenter
            text: "+" + pill.overflowCount
            font.family: googleSansFlex.name
            font.pixelSize: Properties.fontLabelSmall
            font.weight: Font.Bold
            color: pill.isActive ? Colors.primaryOn : Colors.surfaceOn
        }
    }

    Row {
        id: dotsAltRow
        visible: pill.contentMode === "dotsAlt" && pill.visibleItemCount > 0
        anchors.centerIn: parent
        spacing: pill.itemSpacing

        Repeater {
            model: pill.visibleItemCount

            Rectangle {
                required property int index
                readonly property var itemData: pill.resolvedItems[index]
                readonly property bool isFocusedDot: pill.isActive && itemData.focused

                width: isFocusedDot ? pill.altDotActiveWidth : pill.altDotSize
                height: pill.altDotSize
                radius: height / 2
                anchors.verticalCenter: parent.verticalCenter
                color: pill.isActive
                ? (isFocusedDot ? Colors.primaryOn : Qt.alpha(Colors.primaryOn, 0.55))
                : Colors.secondary

                Behavior on width {
                    NumberAnimation {
                        duration: Animations.standardDefaultEffectsDuration
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Animations.standardDefaultEffectsCurve
                    }
                }

                Behavior on color {
                    ColorAnimation {
                        duration: Animations.expressiveFastEffectsDuration
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Animations.expressiveFastEffectsCurve
                    }
                }
            }
        }

        Text {
            visible: pill.overflowCount > 0
            anchors.verticalCenter: parent.verticalCenter
            text: "+" + pill.overflowCount
            font.family: googleSansFlex.name
            font.pixelSize: Properties.fontLabelSmall
            font.weight: Font.Bold
            color: pill.isActive ? Colors.primaryOn : Colors.surfaceOn
        }
    }

    Rectangle {
        visible: pill.contentMode === "dots" || ((pill.contentMode === "icons" || pill.contentMode === "dotsAlt") && pill.visibleItemCount === 0)
        anchors.centerIn: parent
        width: pill.isActive ? pill.altDotActiveWidth : pill.altDotSize
        height: pill.altDotSize
        radius: height / 2
        color: pill.isActive
        ? Colors.primaryOn
        : (pill.isOccupied ? Colors.secondary : Qt.alpha(Colors.surfaceOn, 0.35))

        Behavior on width {
            NumberAnimation {
                duration: Animations.standardDefaultEffectsDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.standardDefaultEffectsCurve
            }
        }

        Behavior on color {
            ColorAnimation {
                duration: Animations.expressiveFastEffectsDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveFastEffectsCurve
            }
        }
    }

    Text {
        visible: pill.contentMode === "numbers"
        anchors.centerIn: parent
        text: pill.wsId
        font.family: googleSansFlex.name
        font.pixelSize: Properties.fontLabelMedium
        font.weight: pill.isActive ? Font.Bold : Font.Medium
        color: pill.isActive
        ? Colors.primaryOn
        : (pill.isOccupied ? Colors.secondary : Qt.alpha(Colors.surfaceOn, 0.55))

        Behavior on color {
            ColorAnimation {
                duration: Animations.expressiveFastEffectsDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveFastEffectsCurve
            }
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPressed: (mouse) => {
            ripple.burst(mouse.x, mouse.y);
            if (pill.inButtonGroup && pill.parent && pill.parent.pills) {
                pill.parent.activeIndex = pill.parent.pills.indexOf(pill);
            }
        }
        onReleased: {
            if (pill.inButtonGroup && pill.parent) pill.parent.activeIndex = -1;
        }
        onCanceled: {
            if (pill.inButtonGroup && pill.parent) pill.parent.activeIndex = -1;
        }
        onClicked: {
            if (!pill.isActive) {
                Hyprland.dispatch("hl.dsp.focus({ workspace = " + pill.wsId + " })");
            }
        }

        onWheel: (wheel) => {
            pill.scrollStep(wheel.angleDelta.y > 0 ? -1 : 1);
        }
    }
}
