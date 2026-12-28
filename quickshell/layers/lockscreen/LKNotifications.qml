// layers/lockscreen/LKNotifications.qml

import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import "../.."
import "../../config"
import "../../components"
import "../../services"
Item {
    id: lockNotifArea

    property bool expanded: false
    signal notificationActivated(var entry)
    signal compactPillClicked()
    signal userInteracted()

    readonly property var allNotifs: NotificationService.lockNotifications
    readonly property bool isCompact: NotificationService.lockScreenStyle === "compact"
    readonly property bool showSensitive: NotificationService.lockScreenShowSensitive

    implicitHeight: isCompact ? compactNotifPill.height : fullNotifCol.implicitHeight

    FontLoader {
        id: googleSansFlex
        source: "../../fonts/GoogleSansFlex.ttf"
    }

    function resolveBadgeSource(entry) {
        if (!entry) return Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("notifications_fill_24dp.svg"));
        const img = entry.image || "";
        const ico = entry.appIcon || "";
        const candidate = img !== "" ? img : ico;
        if (!candidate) return Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("notifications_fill_24dp.svg"));
        if (candidate.startsWith("file://") || candidate.startsWith("image://") || candidate.startsWith("/")) {
            return candidate.startsWith("/") ? ("file://" + candidate) : candidate;
        }
        const resolved = Quickshell.iconPath(candidate, true);
        return resolved !== "" ? resolved : Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("notifications_fill_24dp.svg"));
    }

    // Compact icon pills.

    Rectangle {
        id: compactNotifPill
        visible: lockNotifArea.isCompact
        anchors.horizontalCenter: parent.horizontalCenter
        width: compactIconsRow.implicitWidth + Math.round(24 * Properties.displayScale)
        height: Math.round(34 * Properties.displayScale)
        radius: Math.round(17 * Properties.displayScale)
        color: Colors.surfaceContainerHigh

        readonly property var uniqueCompactApps: {
            const seen = ( {}
            );
            const out = [];
            for (let i = 0; i < lockNotifArea.allNotifs.length; ++i) {
                const item = lockNotifArea.allNotifs[i];
                const key = (item.appName || "").toLowerCase();
                if (!seen[key]) {
                    seen[key] = true;
                    out.push(item);
                }
            }
            return out;
        }

        Row {
            id: compactIconsRow
            anchors.centerIn: parent
            spacing: Properties.unionPadding

            Repeater {
                model: compactNotifPill.uniqueCompactApps.slice(0, 4)

                Item {
                    required property var modelData
                    readonly property string badgeUrl: lockNotifArea.resolveBadgeSource(modelData).toString()
                    readonly property bool isFallbackBell: badgeUrl.endsWith("notifications_fill_24dp.svg")
                                    width: Math.round(18 * Properties.displayScale)
                                    height: Math.round(18 * Properties.displayScale)
                    anchors.verticalCenter: parent.verticalCenter

                    ClippingRectangle {
                        anchors.fill: parent
                        radius: Math.round(9 * Properties.displayScale)
                        color: "transparent"
                        visible: cBadgeImg.status === Image.Ready && !parent.isFallbackBell

                        Image {
                            id: cBadgeImg
                            anchors.fill: parent
                            source: (parent.parent && parent.parent.badgeUrl) ? parent.parent.badgeUrl : ""
                            sourceSize: Qt.size(Math.round(36 * Properties.displayScale), Math.round(36 * Properties.displayScale))
                            fillMode: Image.PreserveAspectCrop
                            smooth: true
                        }
                    }

                    Item {
                        anchors.fill: parent
                        visible: cBadgeImg.status !== Image.Ready || parent.isFallbackBell

                        Image {
                            id: cFallbackBell
                            anchors.fill: parent
                            visible: false
                            sourceSize: Qt.size(Math.round(36 * Properties.displayScale), Math.round(36 * Properties.displayScale))
                            source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("notifications_fill_24dp.svg"))
                        }

                        MultiEffect {
                            anchors.fill: cFallbackBell
                            source: cFallbackBell
                            autoPaddingEnabled: false
                            colorization: 1.0
                            colorizationColor: Colors.primary
                        }
                    }
                }
            }

            Text {
                visible: lockNotifArea.allNotifs.length > compactNotifPill.uniqueCompactApps.slice(0, 4).length
                anchors.verticalCenter: parent.verticalCenter
                text: "+" + (lockNotifArea.allNotifs.length - compactNotifPill.uniqueCompactApps.slice(0, 4).length)
                font.family: googleSansFlex.name
                font.pixelSize: Properties.fontBodySmall
                font.weight: Font.DemiBold
                color: Colors.surfaceVariantOn
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: lockNotifArea.compactPillClicked()
        }
    }

    // Lock screen notification cards.

    Column {
        id: fullNotifCol
        visible: !lockNotifArea.isCompact
        width: parent.width
        spacing: Properties.popupListSpacing

        readonly property var visibleList: lockNotifArea.expanded
        ? lockNotifArea.allNotifs
        : lockNotifArea.allNotifs.slice(0, 3)
        readonly property var overflowList: lockNotifArea.expanded
        ? []
        : lockNotifArea.allNotifs.slice(3)

        Repeater {
            model: fullNotifCol.visibleList

            delegate: Item {
                id: lockCardWrapper
                required property var modelData
                required property int index

                readonly property int totalCount: fullNotifCol.visibleList.length
                readonly property bool isFirst: index === 0
                readonly property bool isLast: index === totalCount - 1 && fullNotifCol.overflowList.length === 0

                property real dragX: 0
                property bool dragging: false
                readonly property real swipeThreshold: width * 0.34

                readonly property string resolvedThumbnail: {
                    if (!lockNotifArea.showSensitive) return "";
                    const img = modelData.image || "";
                    if (img !== "") {
                        if (img.startsWith("file://") || img.startsWith("image://") || img.startsWith("/")) {
                            return img.startsWith("/") ? ("file://" + img) : img;
                        }
                        const p = Quickshell.iconPath(img, true);
                        if (p) return p;
                    }
                    const bodyText = modelData.body || "";
                    const pathMatch = bodyText.match(/(\/[^\s"'<>]+\.(?:png|jpg|jpeg|webp))/i);
 if (pathMatch && pathMatch.length > 1) {
                        return "file://" + pathMatch[1];
                        }
                        return "";
                        }

                        readonly property string resolvedAppIcon: {
                            const ico = modelData.appIcon || "";
                            if (!ico) return "";
                            if (ico.startsWith("file://") || ico.startsWith("image://") || ico.startsWith("/")) {
                                return ico.startsWith("/") ? ("file://" + ico) : ico;
                            }
                            return Quickshell.iconPath(ico, true);
                        }

                        readonly property bool hasValidThumbnail: resolvedThumbnail !== "" && lockThumbProbe.status === Image.Ready
                        readonly property var primaryAction: (lockNotifArea.showSensitive && modelData.actions && modelData.actions.length > 0)
                        ? modelData.actions[0]
                        : null

                        width: fullNotifCol.width
                        height: lockCardRect.implicitHeight

                        Image {
                            id: lockThumbProbe
                            visible: false
                            source: lockCardWrapper.resolvedThumbnail
                        }

                        Behavior on dragX {
                            enabled: !lockCardWrapper.dragging

                            NumberAnimation {
                                duration: Animations.expressiveFastSpatialDuration
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Animations.expressiveFastSpatialCurve
                            }
                        }

                        Rectangle {
                            id: lockCardRect
                            width: parent.width
                            implicitHeight: lockCardCol.implicitHeight + 18
                            height: implicitHeight
                            topLeftRadius: lockCardWrapper.isFirst ? Properties.popupItemOuterRadius : Properties.popupItemInnerRadius
                            topRightRadius: lockCardWrapper.isFirst ? Properties.popupItemOuterRadius : Properties.popupItemInnerRadius
                            bottomLeftRadius: lockCardWrapper.isLast ? Properties.popupItemOuterRadius : Properties.popupItemInnerRadius
                            bottomRightRadius: lockCardWrapper.isLast ? Properties.popupItemOuterRadius : Properties.popupItemInnerRadius
                            clip: true

                            color: lockCardMouse.containsMouse
                            ? Qt.tint(Colors.surfaceContainerHigh, Qt.alpha(Colors.surfaceOn, 0.06))
                            : Colors.surfaceContainerHigh

                            opacity: Math.max(0.2, 1.0 - Math.abs(lockCardWrapper.dragX) / (width * 0.85))
                            scale: lockCardMouse.pressed && !lockCardWrapper.dragging ? 0.985 : 1.0
                            transform: Translate {
                                x: lockCardWrapper.dragX
                            }

                            Behavior on color {
                                ColorAnimation {
                                    duration: Animations.expressiveFastEffectsDuration
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: Animations.expressiveFastEffectsCurve
                                }
                            }

                            Behavior on scale {
                                NumberAnimation {
                                    duration: Animations.expressiveFastSpatialDuration
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: Animations.expressiveFastSpatialCurve
                                }
                            }

                            Ripple {
                                id: lockCardRipple
                                anchors.fill: parent
                                rippleColor: Qt.alpha(Colors.surfaceOn, 0.12)
                            }

                            MouseArea {
                                id: lockCardMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                preventStealing: lockCardWrapper.dragging
                                cursorShape: Qt.PointingHandCursor
                                property real startX: 0
                                property real lastX: 0
                                onPressed: (m) => {
                                    lockNotifArea.userInteracted();
                                    startX = m.x;
                                    lastX = m.x;
                                    lockCardWrapper.dragging = false;
                                    lockCardRipple.burst(m.x, m.y);
                                }
                                onPositionChanged: (m) => {
                                    if (!pressed) return;
                                    const dx = m.x - startX;
                                    if (!lockCardWrapper.dragging && Math.abs(dx) > Math.round(8 * Properties.displayScale)) {
                                        lockCardWrapper.dragging = true;
                                    }
                                    if (lockCardWrapper.dragging) {
                                        lockCardWrapper.dragX += m.x - lastX;
                                    }
                                    lastX = m.x;
                                }
                                onReleased: {
                                    if (lockCardWrapper.dragging) {
                                        lockCardWrapper.dragging = false;
                                        if (Math.abs(lockCardWrapper.dragX) >= lockCardWrapper.swipeThreshold) {
                                            NotificationService.dismissFromShade(lockCardWrapper.modelData.id);
                                        } else {
                                            lockCardWrapper.dragX = 0;
                                        }
                                    } else {
                                        lockNotifArea.notificationActivated(lockCardWrapper.modelData);
                                    }
                                }
                                onCanceled: {
                                    lockCardWrapper.dragging = false;
                                    lockCardWrapper.dragX = 0;
                                }
                            }

                            ColumnLayout {
                                id: lockCardCol
                                anchors {
                                    left: parent.left
                                    right: parent.right
                                    verticalCenter: parent.verticalCenter
                                    leftMargin: Math.round(12 * Properties.displayScale)
                                    rightMargin: Math.round(12 * Properties.displayScale)
                                }
                                spacing: Math.round(8 * Properties.displayScale)

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: Math.round(10 * Properties.displayScale)

                                    ClippingRectangle {
                                        Layout.preferredWidth: 32
                                        Layout.preferredHeight: 32
                                        radius: Math.round(16 * Properties.displayScale)
                                        color: Qt.alpha(Colors.primary, 0.16)

                                        Image {
                                            id: lockAppImg
                                            anchors.fill: parent
                                            visible: status === Image.Ready
                                            source: lockCardWrapper.resolvedAppIcon
                                            sourceSize: Qt.size(64, 64)
                                            fillMode: Image.PreserveAspectCrop
                                            smooth: true
                                        }

                                        Item {
                                            anchors.centerIn: parent
                                            width: Math.round(16 * Properties.displayScale)
                                            height: Math.round(16 * Properties.displayScale)
                                            visible: lockAppImg.status !== Image.Ready

                                            Image {
                                                id: lockFallbackBell
                                                anchors.fill: parent
                                                visible: false
                                                sourceSize: Qt.size(32, 32)
                                                source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("notifications_fill_24dp.svg"))
                                            }

                                            MultiEffect {
                                                anchors.fill: lockFallbackBell
                                                source: lockFallbackBell
                                                autoPaddingEnabled: false
                                                colorization: 1.0
                                                colorizationColor: Colors.primary
                                            }
                                        }
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: Math.round(2 * Properties.displayScale)

                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: Math.round(6 * Properties.displayScale)

                                            Text {
                                                text: lockNotifArea.showSensitive
                                                ? ((lockCardWrapper.modelData.summary || "").length > 0
                                                    ? lockCardWrapper.modelData.summary
                                                    : (lockCardWrapper.modelData.appName || "App"))
                                                : (lockCardWrapper.modelData.appName || "Notification")
                                                font.family: googleSansFlex.name
                                                font.pixelSize: Properties.fontLabelLarge
                                                font.weight: Font.DemiBold
                                                color: Colors.surfaceOn
                                                elide: Text.ElideRight
                                                Layout.fillWidth: true
                                            }

                                            Text {
                                                text: TimeService.formatClockTime(new Date(lockCardWrapper.modelData.timestamp))
                                                font.family: googleSansFlex.name
                                                font.pixelSize: Properties.fontLabelSmall
                                                color: Colors.surfaceVariantOn
                                            }
                                        }

                                        Text {
                                            visible: lockNotifArea.showSensitive && (lockCardWrapper.modelData.body || "").length > 0
                                            text: lockCardWrapper.modelData.body || ""
                                            font.family: googleSansFlex.name
                                            font.pixelSize: Properties.fontBodySmall
                                            color: Colors.surfaceVariantOn
                                            elide: Text.ElideRight
                                            maximumLineCount: 1
                                            Layout.fillWidth: true
                                        }
                                    }

                                    ClippingRectangle {
                                        visible: lockCardWrapper.hasValidThumbnail
                                        Layout.preferredWidth: lockCardWrapper.hasValidThumbnail ? Math.round(44 * Properties.displayScale) : 0
                                        Layout.preferredHeight: lockCardWrapper.hasValidThumbnail ? Math.round(44 * Properties.displayScale) : 0
                                        radius: Math.round(12 * Properties.displayScale)
                                        color: Colors.surfaceContainerHighest

                                        Image {
                                            anchors.fill: parent
                                            source: lockCardWrapper.hasValidThumbnail ? lockCardWrapper.resolvedThumbnail : ""
                                            sourceSize: Qt.size(Math.round(88 * Properties.displayScale), Math.round(88 * Properties.displayScale))
                                            fillMode: Image.PreserveAspectCrop
                                            smooth: true
                                        }
                                    }
                                }

                                RowLayout {
                                    visible: lockCardWrapper.primaryAction !== null
                                    Layout.fillWidth: true
                                    Layout.leftMargin: 42
                                    z: 2

                                        Rectangle {
                                            implicitWidth: lockActLbl.implicitWidth + Math.round(18 * Properties.displayScale)
                                            implicitHeight: Math.round(26 * Properties.displayScale)
                                            radius: Math.round(13 * Properties.displayScale)
                                        clip: true
                                        color: lockActMouse.containsMouse
                                        ? Qt.alpha(Colors.primary, 0.28)
                                        : Qt.alpha(Colors.primary, 0.16)

                                        Text {
                                            id: lockActLbl
                                            anchors.centerIn: parent
                                            text: lockCardWrapper.primaryAction ? (lockCardWrapper.primaryAction.text || "Open") : ""
                                            font.family: googleSansFlex.name
                                            font.pixelSize: Properties.fontLabelSmall
                                            font.weight: Font.DemiBold
                                            color: Colors.primary
                                        }

                                        MouseArea {
                                            id: lockActMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                lockNotifArea.userInteracted();
                                                lockNotifArea.notificationActivated(lockCardWrapper.modelData);
                                            }
                                        }
                                    }
                                }
                            }
                        }
                        }
                    }
                    // Expandable overflow pill.

                    Rectangle {
                        id: overflowPill
                        visible: fullNotifCol.overflowList.length > 0
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: overflowIconsRow.implicitWidth + Math.round(24 * Properties.displayScale)
                        height: Math.round(32 * Properties.displayScale)
                        radius: Math.round(16 * Properties.displayScale)
                        color: Colors.surfaceContainerHigh
                        readonly property var uniqueOverflowApps: {
                            const seen = ( {}
                            );
                            const out = [];
                            for (let i = 0; i < fullNotifCol.overflowList.length; ++i) {
                                const item = fullNotifCol.overflowList[i];
                                const key = (item.appName || "").toLowerCase();
                                if (!seen[key]) {
                                    seen[key] = true;
                                    out.push(item);
                                }
                            }
                            return out;
                        }

                        Row {
                            id: overflowIconsRow
                            anchors.centerIn: parent
                            spacing: Properties.unionPadding

                            Repeater {
                                model: overflowPill.uniqueOverflowApps.slice(0, 3)

                                Item {
                                    required property var modelData
                                    readonly property string badgeUrl: lockNotifArea.resolveBadgeSource(modelData).toString()
                                    readonly property bool isFallbackBell: badgeUrl.endsWith("notifications_fill_24dp.svg")
                                    width: Math.round(18 * Properties.displayScale)
                                    height: Math.round(18 * Properties.displayScale)
                                    anchors.verticalCenter: parent.verticalCenter

                                    ClippingRectangle {
                                        anchors.fill: parent
                                        radius: Math.round(9 * Properties.displayScale)
                                        color: "transparent"
                                        visible: ovImg.status === Image.Ready && !parent.isFallbackBell

                                        Image {
                                            id: ovImg
                                            anchors.fill: parent
                                            source: (parent.parent && parent.parent.badgeUrl) ? parent.parent.badgeUrl : ""
                                            sourceSize: Qt.size(Math.round(36 * Properties.displayScale), Math.round(36 * Properties.displayScale))
                                            fillMode: Image.PreserveAspectCrop
                                            smooth: true
                                        }
                                    }

                                    Item {
                                        anchors.fill: parent
                                        visible: ovImg.status !== Image.Ready || parent.isFallbackBell

                                        Image {
                                            id: ovBell
                                            anchors.fill: parent
                                            visible: false
                                            sourceSize: Qt.size(Math.round(36 * Properties.displayScale), Math.round(36 * Properties.displayScale))
                                            source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("notifications_fill_24dp.svg"))
                                        }

                                        MultiEffect {
                                            anchors.fill: ovBell
                                            source: ovBell
                                            autoPaddingEnabled: false
                                            colorization: 1.0
                                            colorizationColor: Colors.primary
                                        }
                                    }
                                }
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "+" + fullNotifCol.overflowList.length
                                font.family: googleSansFlex.name
                                font.pixelSize: Properties.fontBodySmall
                                font.weight: Font.DemiBold
                                color: Colors.surfaceVariantOn
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                lockNotifArea.userInteracted();
                                lockNotifArea.expanded = !lockNotifArea.expanded;
                            }
                        }
                    }
                }
            }
