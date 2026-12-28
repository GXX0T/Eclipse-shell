// layers/shell/NotificationPopups.qml

import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import "../.."
import "../../config"
import "../../components"
import "../../M3"
import "../../services"
PanelWindow {
    id: popupRoot

    readonly property real overshootPad: 10
    property bool replyFocused: false
    property real stableContentHeight: 0

    anchors {
        top: true
        right: true
    }

    margins {
        top: Properties.barHeight + Properties.unionMargin - overshootPad
        right: Properties.unionMargin - overshootPad
    }

    implicitWidth: Properties.popupWidth + (overshootPad * 2)
    implicitHeight: Math.max(10, Math.max(toastCol.implicitHeight, popupRoot.stableContentHeight) + (overshootPad * 2))
    visible: NotificationService.activeToasts.length > 0 || closingCount > 0
    color: "transparent"

    property int closingCount: 0

    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "quickshell:notifications"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: popupRoot.replyFocused ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    mask: Region {
        item: toastCol
    }

    FontLoader {
        id: googleSansFlex
        source: "../../fonts/GoogleSansFlex.ttf"
    }

    Connections {
        target: toastCol
        function onImplicitHeightChanged() {
            if (toastCol.implicitHeight > popupRoot.stableContentHeight) {
                popupRoot.stableContentHeight = toastCol.implicitHeight;
            }
        }
    }

    onVisibleChanged: {
        if (!visible) {
            popupRoot.stableContentHeight = 0;
        }
    }

    Column {
        id: toastCol
        x: popupRoot.overshootPad
        y: popupRoot.overshootPad
        width: Properties.popupWidth
        spacing: Properties.popupSpacing

        move: Transition {
            NumberAnimation {
                properties: "y"
                duration: Animations.standardFastSpatialDuration
                easing.type: Easing.OutCubic
            }
        }

        Repeater {
            model: ScriptModel {
                values: NotificationService.activeToasts
                objectProp: "id"
            }

            delegate: Item {
                id: toastWrapper
                required property var modelData

                property bool shown: false
                property bool dismissing: false
                property string pendingAction: "toastOnly"
                property real dragX: 0
                property real dragY: 0
                property bool dragging: false
                property string dragAxis: ""
                readonly property var win: popupRoot

                readonly property real swipeThreshold: width * 0.35
                readonly property real swipeUpThreshold: Math.max(40, height * 0.35)

                function beginClose(actionType) {
                    if (dismissing) return;
                    pendingAction = actionType;
                    dismissing = true;
                    shown = false;
                    toastWrapper.win.closingCount++;
                    toastWrapper.win.replyFocused = false;
                }

                readonly property string resolvedImage: {
                    const bodyText = modelData.body || "";
                    const pathMatch = bodyText.match(/(\/[^\s"'<>]+\.(?:png|jpg|jpeg|webp))/i);
 if (pathMatch && pathMatch.length > 1) {
                        return "file://" + pathMatch[1];
                        }

                        const img = modelData.image || "";
                        if (!img) return "";
                        if (img.startsWith("file://") || img.startsWith("image://") || img.startsWith("/")) {
                            return img.startsWith("/") ? ("file://" + img) : img;
                        }
                        return Quickshell.iconPath(img, true);
                        }

                        readonly property string resolvedAppIcon: {
                            const ico = modelData.appIcon || "";
                            if (!ico) return "";
                            if (ico.startsWith("file://") || ico.startsWith("image://") || ico.startsWith("/")) {
                                return ico.startsWith("/") ? ("file://" + ico) : ico;
                            }
                            return Quickshell.iconPath(ico, true);
                        }

                        readonly property bool isKdeConnectAppIcon: (modelData.appName || "").toLowerCase() === "kde connect" && resolvedImage.startsWith("image://qsimage/")

                        readonly property bool isBadgeIcon: {
                            if (probeImg.status !== Image.Ready) return false;
                            if (isKdeConnectAppIcon) return true;
                            if (resolvedAppIcon !== "") return false;
                            const w = probeImg.implicitWidth;
                            const h = probeImg.implicitHeight;
                            if (w <= 0 || h <= 0) return false;
                            return w <= 144 && h <= 144;
                        }

                        readonly property string effectiveBadgeSource: isBadgeIcon ? resolvedImage : resolvedAppIcon
                        readonly property bool showWideBanner: resolvedImage !== "" && probeImg.status === Image.Ready && !isBadgeIcon

                        width: toastCol.width
                        height: card.height

                        Image {
                            id: probeImg
                            visible: false
                            source: toastWrapper.resolvedImage
                            asynchronous: false
                        }

                        Component.onCompleted: {
                            shown = true;
                        }

                        Connections {
                            target: toastCloseAnim
                            function onRunningChanged() {
                                if (!toastCloseAnim.running && toastWrapper.dismissing) {
                                    const id = toastWrapper.modelData.id;
                                    if (toastWrapper.pendingAction === "markRead") {
                                        NotificationService.dismissFromShade(id);
                                    } else {
                                        NotificationService.dismissToast(id);
                                    }
                                    if (toastWrapper.win) {
                                        toastWrapper.win.closingCount = Math.max(0, toastWrapper.win.closingCount - 1);
                                    }
                                }
                            }
                        }

                        // Auto-hide after 3.5s into shade unless hovered, dragged, or typing

                        Timer {
                            interval: Config.notifications.toastTimeoutMs ?? 3500
                            running: toastWrapper.shown && !toastWrapper.dismissing && !toastMouse.containsMouse && !toastWrapper.dragging && !replyInput.activeFocus
                            onTriggered: {
                                toastWrapper.beginClose("toastOnly");
                            }
                        }

                        Behavior on dragX {
                            enabled: !toastWrapper.dragging

                            NumberAnimation {
                                duration: Animations.expressiveFastSpatialDuration
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Animations.expressiveFastSpatialCurve
                            }
                        }

                        Behavior on dragY {
                            enabled: !toastWrapper.dragging

                            NumberAnimation {
                                duration: Animations.expressiveFastSpatialDuration
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Animations.expressiveFastSpatialCurve
                            }
                        }

                        Rectangle {
                            id: card
                            width: parent.width
                            height: mainCol.implicitHeight + (Properties.popupPadding * 2)
                            visible: mainCol.implicitHeight > 0
                            radius: Properties.popupRadius
                            color: Qt.alpha(Colors.surfaceContainer, Properties.transparency)
                            clip: true

                            transformOrigin: Item.Center
                            opacity: toastWrapper.shown
                            ? Math.max(0.15, 1.0 - Math.max(Math.abs(toastWrapper.dragX) / (width * 0.9), Math.abs(toastWrapper.dragY) / (height * 0.9)))
                            : 0.0
                            scale: toastWrapper.shown ? (toastMouse.pressed && !toastWrapper.dragging ? 0.985 : 1.0) : 0.82

                            transform: Translate {
                                x: toastWrapper.dragX
                                y: toastWrapper.dragY
                            }

                            Behavior on opacity {
                                NumberAnimation {
                                    id: toastCloseAnim
                                    duration: Animations.expressiveFastEffectsDuration
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: Animations.expressiveFastEffectsCurve
                                }
                            }

                            Behavior on scale {
                                NumberAnimation {
                                    duration: toastWrapper.shown
                                    ? Animations.expressiveFastSpatialDuration
                                    : Animations.expressiveFastEffectsDuration
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: toastWrapper.shown
                                    ? Animations.expressiveFastSpatialCurve
                                    : Animations.standardFastEffectsCurve
                                }
                            }

                            Rectangle {
                                anchors.fill: parent
                                radius: card.radius
                                color: toastMouse.containsMouse ? Qt.alpha(Colors.surfaceOn, 0.06) : "transparent"

                                Behavior on color {
                                    ColorAnimation {
                                        duration: Animations.expressiveFastEffectsDuration
                                        easing.type: Easing.BezierSpline
                                        easing.bezierCurve: Animations.expressiveFastEffectsCurve
                                    }
                                }
                            }

                            Ripple {
                                id: ripple
                                rippleColor: Qt.alpha(Colors.surfaceOn, 0.12)
                            }

                            MouseArea {
                                id: toastMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                property real pressX: 0
                                property real pressY: 0
                                property real lastX: 0
                                property real lastY: 0
                                onPressed: (mouse) => {
                                    pressX = mouse.x;
                                    pressY = mouse.y;
                                    lastX = mouse.x;
                                    lastY = mouse.y;
                                    toastWrapper.dragging = false;
                                    toastWrapper.dragAxis = "";
                                    ripple.burst(mouse.x, mouse.y);
                                }
                                onPositionChanged: (mouse) => {
                                    if (!pressed) return;
                                    const totalDx = mouse.x - pressX;
                                    const totalDy = mouse.y - pressY;
                                    if (!toastWrapper.dragging && (Math.abs(totalDx) > 8 || Math.abs(totalDy) > 8)) {
                                        toastWrapper.dragging = true;
                                        toastWrapper.dragAxis = Math.abs(totalDx) >= Math.abs(totalDy) ? "h" : "v";
                                    }
                                    if (toastWrapper.dragging) {
                                        if (toastWrapper.dragAxis === "h") {
                                            toastWrapper.dragX += mouse.x - lastX;
                                        } else {
                                            toastWrapper.dragY += mouse.y - lastY;
                                        }
                                    }
                                    lastX = mouse.x;
                                    lastY = mouse.y;
                                }
                                onReleased: {
                                    if (toastWrapper.dragging) {
                                        toastWrapper.dragging = false;
                                        if (toastWrapper.dragAxis === "h") {
                                            // Swipe left or right -> mark as read & dismiss from both popup and shade

                                            if (Math.abs(toastWrapper.dragX) >= toastWrapper.swipeThreshold) {
                                                toastWrapper.dragX = toastWrapper.dragX > 0 ? (width + 40) : -(width + 40);
                                                toastWrapper.beginClose("markRead");
                                            } else {
                                                toastWrapper.dragX = 0;
                                            }
                                        } else {
                                            // Swipe up -> dismiss popup only, keeping notification in shade

                                            if (toastWrapper.dragY <= -toastWrapper.swipeUpThreshold) {
                                                toastWrapper.dragY = -(height + 40);
                                                toastWrapper.beginClose("toastOnly");
                                            } else {
                                                toastWrapper.dragY = 0;
                                            }
                                        }
                                    } else {
                                        // Click popup -> open related app/action & dismiss

                                        const defAct = toastWrapper.modelData.defaultAction;
                                        const acts = toastWrapper.modelData.actions || [];
                                        if (defAct && typeof defAct.invoke === "function") {
                                            defAct.invoke();
                                        } else if (acts.length > 0 && typeof acts[0].invoke === "function") {
                                            acts[0].invoke();
                                        } else {
                                            const bodyText = toastWrapper.modelData.body || "";
                                            const fileMatch = bodyText.match(/(\/[^\s"'<>]+\.(?:png|jpg|jpeg|webp|mp4|mkv))/i);
                                            if (fileMatch && fileMatch.length > 1) {
                                                Quickshell.execDetached(["xdg-open", fileMatch[1]]);
                                            } else {
                                                TrayFocusService.focusByAppName(toastWrapper.modelData.appName);
                                            }
                                        }
                                        toastWrapper.beginClose("markRead");
                                    }
                                            }
                                            onCanceled: {
                                                toastWrapper.dragging = false;
                                                toastWrapper.dragX = 0;
                                                toastWrapper.dragY = 0;
                                            }
                                        }

                                        ColumnLayout {
                                            id: mainCol
                                            anchors {
                                                top: parent.top
                                                left: parent.left
                                                right: parent.right
                                                margins: Properties.popupPadding
                                            }
                                            spacing: Properties.unionMargin

                                            RowLayout {
                                                Layout.fillWidth: true
                                                spacing: Properties.unionMargin

                                                ClippingRectangle {
                                                    Layout.preferredWidth: Properties.popupItemBadgeSize + 6
                                                    Layout.preferredHeight: Properties.popupItemBadgeSize + 6
                                                    Layout.alignment: Qt.AlignTop
                                                    radius: width / 2
                                                    color: Qt.alpha(Colors.primary, 0.18)

                                                    Image {
                                                        id: appIconImg
                                                        anchors.fill: parent
                                                        visible: status === Image.Ready
                                                        source: toastWrapper.effectiveBadgeSource
                                                        sourceSize: Qt.size(width * 2, height * 2)
                                                        fillMode: Image.PreserveAspectCrop
                                                        smooth: true
                                                    }

                                                    Item {
                                                        anchors.centerIn: parent
                                                        width: Properties.popupIconSize + 2
                                                        height: Properties.popupIconSize + 2
                                                        visible: appIconImg.status !== Image.Ready

                                                        Image {
                                                            id: bellImg
                                                            anchors.fill: parent
                                                            visible: false
                                                            sourceSize: Qt.size(width * 2, height * 2)
                                                            source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("notifications_fill_24dp.svg"))
                                                        }

                                                        MultiEffect {
                                                            anchors.fill: bellImg
                                                            source: bellImg
                                                            autoPaddingEnabled: false
                                                            colorization: 1.0
                                                            colorizationColor: Colors.primary
                                                        }
                                                    }
                                                }

                                                ColumnLayout {
                                                    Layout.fillWidth: true
                                                    spacing: 3

                                                    RowLayout {
                                                        Layout.fillWidth: true
                                                        spacing: Properties.unionSpacing

                                                        Text {
                                                            text: toastWrapper.modelData.appName
                                                            font.family: googleSansFlex.name
                                                            font.pixelSize: Properties.fontLabelSmall
                                                            font.weight: Font.Bold
                                                            color: Colors.primary
                                                            elide: Text.ElideRight
                                                            Layout.fillWidth: true
                                                        }

                                                        Text {
                                                            text: TimeService.formatClockTime(new Date(toastWrapper.modelData.timestamp))
                                                            font.family: googleSansFlex.name
                                                            font.pixelSize: Properties.fontLabelSmall
                                                            color: Colors.surfaceVariantOn
                                                        }
                                                    }

                                                    Text {
                                                        visible: toastWrapper.modelData.summary.length > 0
                                                        text: toastWrapper.modelData.summary
                                                        font.family: googleSansFlex.name
                                                        font.pixelSize: Properties.fontTitleSmall
                                                        font.weight: Font.Bold
                                                        color: Colors.surfaceOn
                                                        wrapMode: Text.WordWrap
                                                        maximumLineCount: 2
                                                        elide: Text.ElideRight
                                                        Layout.fillWidth: true
                                                    }

                                                    Text {
                                                        visible: toastWrapper.modelData.body.length > 0
                                                        text: toastWrapper.modelData.body
                                                        font.family: googleSansFlex.name
                                                        font.pixelSize: Properties.fontBodySmall
                                                        color: Colors.surfaceVariantOn
                                                        wrapMode: Text.WordWrap
                                                        maximumLineCount: 3
                                                        elide: Text.ElideRight
                                                        Layout.fillWidth: true
                                                    }
                                                }
                                            }

                                            ClippingRectangle {
                                                id: imageBanner
                                                visible: toastWrapper.showWideBanner
                                                Layout.fillWidth: true
                                                Layout.preferredHeight: visible ? Math.min(180, Math.max(96, width * (probeImg.implicitHeight / Math.max(1, probeImg.implicitWidth)))) : 0
                                                radius: Properties.popupItemRadius
                                                color: Colors.surfaceContainerHighest

                                                Image {
                                                    id: bannerImg
                                                    anchors.fill: parent
                                                    source: toastWrapper.showWideBanner ? toastWrapper.resolvedImage : ""
                                                    sourceSize.width: toastCol.width * 2
                                                    fillMode: Image.PreserveAspectCrop
                                                    asynchronous: false
                                                    smooth: true
                                                }
                                            }

                                            RowLayout {
                                                visible: toastWrapper.modelData.actions && toastWrapper.modelData.actions.length > 0
                                                Layout.fillWidth: true
                                                spacing: Properties.unionSpacing

                                                Repeater {
                                                    model: toastWrapper.modelData.actions ?? []

                                                    Rectangle {
                                                        required property var modelData
                                                        Layout.fillWidth: true
                                                        height: Properties.pillHeight - 4
                                                        radius: height / 2
                                                        clip: true
                                                        color: actMouse.containsMouse
                                                        ? Qt.alpha(Colors.primary, 0.26)
                                                        : Qt.alpha(Colors.primary, 0.16)

                                                        Behavior on color {
                                                            ColorAnimation {
                                                                duration: Animations.expressiveFastEffectsDuration
                                                                easing.type: Easing.BezierSpline
                                                                easing.bezierCurve: Animations.expressiveFastEffectsCurve
                                                            }
                                                        }

                                                        Ripple {
                                                            id: actRipple
                                                            rippleColor: Qt.alpha(Colors.primary, 0.2)
                                                        }

                                                        Text {
                                                            anchors.centerIn: parent
                                                            width: parent.width - 16
                                                            horizontalAlignment: Text.AlignHCenter
                                                            elide: Text.ElideRight
                                                            text: modelData.text || "Open"
                                                            font.family: googleSansFlex.name
                                                            font.pixelSize: Properties.fontLabelMedium
                                                            font.weight: Font.DemiBold
                                                            color: Colors.primary
                                                        }

                                                        MouseArea {
                                                            id: actMouse
                                                            anchors.fill: parent
                                                            hoverEnabled: true
                                                            cursorShape: Qt.PointingHandCursor
                                                            onPressed: (m) => actRipple.burst(m.x, m.y)
                                                            onClicked: {
                                                                if (modelData && typeof modelData.invoke === "function") {
                                                                    modelData.invoke();
                                                                }
                                                                toastWrapper.beginClose("markRead");
                                                            }
                                                        }
                                                    }
                                                }
                                            }

                                            Rectangle {
                                                visible: toastWrapper.modelData.hasInlineReply
                                                Layout.fillWidth: true
                                                height: Properties.pillHeight + 2
                                                radius: height / 2
                                                color: Colors.surfaceContainerLowest
                                                border.width: 1
                                                border.color: replyInput.activeFocus ? Colors.primary : Colors.outlineVariant

                                                RowLayout {
                                                    anchors.fill: parent
                                                    anchors.leftMargin: 14
                                                    anchors.rightMargin: 6
                                                    spacing: Properties.unionPadding

                                                    TextInput {
                                                        id: replyInput
                                                        Layout.fillWidth: true
                                                        font.family: googleSansFlex.name
                                                        font.pixelSize: Properties.fontBodySmall
                                                        color: Colors.surfaceOn
                                                        clip: true
                                                        selectByMouse: true
                                                        onActiveFocusChanged: toastWrapper.win.replyFocused = activeFocus
                                                        Keys.onReturnPressed: sendBtn.submitReply()
                                                        Keys.onEnterPressed: sendBtn.submitReply()

                                                        Text {
                                                            anchors.fill: parent
                                                            verticalAlignment: Text.AlignVCenter
                                                            text: toastWrapper.modelData.inlineReplyPlaceholder
                                                            font: replyInput.font
                                                            color: Colors.surfaceVariantOn
                                                            visible: replyInput.text.length === 0
                                                        }
                                                    }

                                                    Rectangle {
                                                        id: sendBtn
                                                        Layout.preferredWidth: parent.height - 10
                                                        Layout.preferredHeight: parent.height - 10
                                                        radius: width / 2
                                                        color: replyInput.text.trim().length > 0 ? Colors.primary : Qt.alpha(Colors.surfaceOn, 0.08)
                                                        function submitReply() {
                                                            const msg = replyInput.text.trim();
                                                            if (msg.length === 0) return;
                                                            if (toastWrapper.modelData.raw) {
                                                                toastWrapper.modelData.raw.sendInlineReply(msg);
                                                            }
                                                            toastWrapper.beginClose("markRead");
                                                        }

                                                        Text {
                                                            anchors.centerIn: parent
                                                            text: "➤"
                                                            font.pixelSize: Properties.fontLabelSmall
                                                            color: replyInput.text.trim().length > 0 ? Colors.primaryOn : Colors.surfaceVariantOn
                                                        }

                                                        MouseArea {
                                                            anchors.fill: parent
                                                            cursorShape: Qt.PointingHandCursor
                                                            onClicked: sendBtn.submitReply()
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                        }
