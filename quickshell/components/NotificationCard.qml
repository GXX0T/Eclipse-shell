// components/NotificationCard.qml

import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import ".."
import "../config"
import "../services"
Item {
    id: notificationCard

    required property var modelData

    // Emitted when the card begins its exit animation.
    signal closeStarted()
    // Emitted when the exit animation finishes: (id, dismissFromShade)
    signal closeFinished(string id, bool dismissFromShade)

    FontLoader {
        id: googleSansFlex
        source: "../fonts/GoogleSansFlex.ttf"
    }

    property bool shown: false
    property bool dismissing: false
    property real dragX: 0
    property real dragY: 0
    property bool dragging: false
    property string dragAxis: ""
    property bool dismissShade: false

    readonly property real swipeThreshold: width * 0.35
    readonly property real swipeUpThreshold: Math.max(Math.round(40 * Properties.displayScale), height * 0.35)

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

    width: parent.width
    height: card.height

    Image {
        id: probeImg
        visible: false
        source: notificationCard.resolvedImage
        asynchronous: false
    }

    Component.onCompleted: {
        shown = true;
    }

    function markReadAndClose(flingDir, dismissShadeFlag) {
        if (dismissing) return;
        dismissing = true;
        dismissShade = dismissShadeFlag;
        closeStarted();
        if (flingDir !== 0) {
            dragX = flingDir * (width + Math.round(40 * Properties.displayScale));
        }
        shown = false;
        cleanupTimer.restart();
    }

    function dismissUp() {
        if (dismissing) return;
        dismissing = true;
        dismissShade = false;
        closeStarted();
        dragY = -(height + Math.round(40 * Properties.displayScale));
        shown = false;
        cleanupTimer.restart();
    }

    Timer {
        id: cleanupTimer
        interval: Animations.expressiveFastEffectsDuration
        onTriggered: {
            closeFinished(modelData.id, dismissShade);
        }
    }

    Timer {
        interval: 5000
        running: notificationCard.shown && !notificationCard.dismissing && !toastMouse.containsMouse && !notificationCard.dragging && !replyInput.activeFocus
        onTriggered: notificationCard.markReadAndClose(0, false)
    }

    Behavior on dragX {
        enabled: !notificationCard.dragging

        NumberAnimation {
            duration: Animations.expressiveFastSpatialDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.expressiveFastSpatialCurve
        }
    }

    Behavior on dragY {
        enabled: !notificationCard.dragging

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
        opacity: notificationCard.shown
            ? Math.max(0.15, 1.0 - Math.max(Math.abs(notificationCard.dragX) / (width * 0.9), Math.abs(notificationCard.dragY) / (height * 0.9)))
            : 0.0
        scale: notificationCard.shown ? (toastMouse.pressed && !notificationCard.dragging ? 0.985 : 1.0) : 0.82

        transform: Translate {
            x: notificationCard.dragX
            y: notificationCard.dragY
        }

        Behavior on opacity {
            NumberAnimation {
                duration: Animations.expressiveFastEffectsDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveFastEffectsCurve
            }
        }

        Behavior on scale {
            NumberAnimation {
                duration: notificationCard.shown
                    ? Animations.expressiveFastSpatialDuration
                    : Animations.expressiveFastEffectsDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: notificationCard.shown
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
                notificationCard.dragging = false;
                notificationCard.dragAxis = "";
                ripple.burst(mouse.x, mouse.y);
            }
            onPositionChanged: (mouse) => {
                if (!pressed) return;
                const totalDx = mouse.x - pressX;
                const totalDy = mouse.y - pressY;
                if (!notificationCard.dragging && (Math.abs(totalDx) > Math.round(8 * Properties.displayScale) || Math.abs(totalDy) > Math.round(8 * Properties.displayScale))) {
                    notificationCard.dragging = true;
                    notificationCard.dragAxis = Math.abs(totalDx) >= Math.abs(totalDy) ? "h" : "v";
                }
                if (notificationCard.dragging) {
                    if (notificationCard.dragAxis === "h") {
                        notificationCard.dragX += mouse.x - lastX;
                    } else {
                        notificationCard.dragY += mouse.y - lastY;
                    }
                }
                lastX = mouse.x;
                lastY = mouse.y;
            }
            onReleased: {
                if (notificationCard.dragging) {
                    notificationCard.dragging = false;
                    if (notificationCard.dragAxis === "h") {
                        if (Math.abs(notificationCard.dragX) >= notificationCard.swipeThreshold) {
                            notificationCard.markReadAndClose(notificationCard.dragX > 0 ? 1 : -1, true);
                        } else {
                            notificationCard.dragX = 0;
                        }
                    } else {
                        if (notificationCard.dragY <= -notificationCard.swipeUpThreshold) {
                            notificationCard.dismissUp();
                        } else {
                            notificationCard.dragY = 0;
                        }
                    }
                } else {
                    if (notificationCard.modelData.defaultAction) {
                        notificationCard.modelData.defaultAction.invoke();
                    }
                    notificationCard.markReadAndClose(0, true);
                }
            }
            onCanceled: {
                notificationCard.dragging = false;
                notificationCard.dragX = 0;
                notificationCard.dragY = 0;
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
                    Layout.preferredWidth: Properties.popupItemBadgeSize + Math.round(6 * Properties.displayScale)
                    Layout.preferredHeight: Properties.popupItemBadgeSize + Math.round(6 * Properties.displayScale)
                    Layout.alignment: Qt.AlignTop
                    radius: width / 2
                    color: Qt.alpha(Colors.primary, 0.18)

                    Image {
                        id: appIconImg
                        anchors.fill: parent
                        visible: status === Image.Ready
                        source: notificationCard.effectiveBadgeSource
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
                    spacing: Math.round(3 * Properties.displayScale)

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Properties.unionSpacing

                        Text {
                            text: notificationCard.modelData.appName
                            font.family: googleSansFlex.name
                            font.pixelSize: Properties.fontLabelSmall
                            font.weight: Font.Bold
                            color: Colors.primary
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }

                        Text {
                            text: TimeService.formatClockTime(new Date(notificationCard.modelData.timestamp))
                            font.family: googleSansFlex.name
                            font.pixelSize: Properties.fontLabelSmall
                            color: Colors.surfaceVariantOn
                        }
                    }

                    Text {
                        visible: notificationCard.modelData.summary.length > 0
                        text: notificationCard.modelData.summary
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
                        visible: notificationCard.modelData.body.length > 0
                        text: notificationCard.modelData.body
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
                visible: notificationCard.showWideBanner
                Layout.fillWidth: true
                Layout.preferredHeight: visible ? Math.min(Math.round(180 * Properties.displayScale), Math.max(Math.round(96 * Properties.displayScale), width * (probeImg.implicitHeight / Math.max(1, probeImg.implicitWidth)))) : 0
                radius: Properties.popupItemRadius
                color: Colors.surfaceContainerHighest

                Image {
                    id: bannerImg
                    anchors.fill: parent
                    source: notificationCard.showWideBanner ? notificationCard.resolvedImage : ""
                    sourceSize.width: parent.width * 2
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: false
                    smooth: true
                }
            }

            RowLayout {
                visible: notificationCard.modelData.actions && notificationCard.modelData.actions.length > 0
                Layout.fillWidth: true
                spacing: Properties.unionSpacing

                Repeater {
                    model: notificationCard.modelData.actions ?? []

                    Rectangle {
                        required property var modelData
                        Layout.fillWidth: true
                        height: Properties.pillHeight - Math.round(4 * Properties.displayScale)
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
                            width: parent.width - Math.round(16 * Properties.displayScale)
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
                                modelData.invoke();
                                notificationCard.markReadAndClose(0, true);
                            }
                        }
                    }
                }
            }

            Rectangle {
                visible: notificationCard.modelData.hasInlineReply
                Layout.fillWidth: true
                height: Properties.pillHeight + Math.round(2 * Properties.displayScale)
                radius: height / 2
                color: Colors.surfaceContainerLowest
                border.width: Math.round(1 * Properties.displayScale)
                border.color: replyInput.activeFocus ? Colors.primary : Colors.outlineVariant

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Math.round(14 * Properties.displayScale)
                    anchors.rightMargin: Math.round(6 * Properties.displayScale)
                    spacing: Properties.unionPadding

                    TextInput {
                        id: replyInput
                        Layout.fillWidth: true
                        font.family: googleSansFlex.name
                        font.pixelSize: Properties.fontBodySmall
                        color: Colors.surfaceOn
                        clip: true
                        selectByMouse: true
                        Keys.onReturnPressed: sendBtn.submitReply()
                        Keys.onEnterPressed: sendBtn.submitReply()

                        Text {
                            anchors.fill: parent
                            verticalAlignment: Text.AlignVCenter
                            text: notificationCard.modelData.inlineReplyPlaceholder
                            font: replyInput.font
                            color: Colors.surfaceVariantOn
                            visible: replyInput.text.length === 0
                        }
                    }

                    Rectangle {
                        id: sendBtn
                        Layout.preferredWidth: parent.height - Math.round(10 * Properties.displayScale)
                        Layout.preferredHeight: parent.height - Math.round(10 * Properties.displayScale)
                        radius: width / 2
                        color: replyInput.text.trim().length > 0 ? Colors.primary : Qt.alpha(Colors.surfaceOn, 0.08)
                        function submitReply() {
                            const msg = replyInput.text.trim();
                            if (msg.length === 0) return;
                            if (notificationCard.modelData.raw) {
                                notificationCard.modelData.raw.sendInlineReply(msg);
                            }
                            notificationCard.markReadAndClose(0, true);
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
