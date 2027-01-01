// layers/command_center/ShadeNotifications.qml

import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import "../.."
import "../../config"
import "../../components"
import "../../M3"
import "../../services"
import "components"
Item {
    id: shadeNotifRoot

    signal closeRequested()

    property var expandedBundleKeys: ({})
    property var seenNotifIds: ({})

    function markNotifSeen(id) {
        if (id === undefined || id === null) return false;
        const k = String(id);
        if (seenNotifIds[k]) return true;
        const next = Object.assign({}, seenNotifIds);
        next[k] = true;
        seenNotifIds = next;
        return false;
    }

    function isBundleExpanded(key) {
        return Boolean(key && expandedBundleKeys[key]);
    }

    function setBundleExpanded(key, expanded) {
        if (!key) return;
        const next = Object.assign({}, expandedBundleKeys);
        if (expanded) next[key] = true;
        else delete next[key];
        expandedBundleKeys = next;
    }

    onCloseRequested: {
        expandedBundleKeys = ({});
        NotificationService.flushSnoozedFromShade();
    }
    onVisibleChanged: {
        if (visible) NotificationService.refreshClock();
        else {
            expandedBundleKeys = ({});
            NotificationService.flushSnoozedFromShade();
        }
    }

    readonly property var items: NotificationService.shadeNotifications
    readonly property bool isEmpty: items.length === 0
    readonly property real cardOuterRadius: Math.max(16, Math.round(20 * Properties.displayScale))
    readonly property real cardInnerRadius: Math.max(4, Math.round(6 * Properties.displayScale))
    readonly property real groupRowSpacing: Math.round(3 * Properties.displayScale)

    function isInteractiveNotif(item) {
        if (!item) return false;
        if (item.hasInlineReply) return true;
        return Boolean(item.actions && item.actions.length > 0);
    }

    readonly property var alertItems: items.filter(n => n && !n.isSilent)
    readonly property var silentItems: items.filter(n => n && n.isSilent)

    function groupNotificationsByApp(list) {
        const map = ({});
        const bundles = [];
        for (let i = 0; i < list.length; ++i) {
            const n = list[i];
            if (!n) continue;
            const key = normalizeBundleKey(n);
            if (!map[key]) {
                map[key] = {
                    key: key,
                    appName: n.appName || "App",
                    leadItem: n,
                    items: [n]
                };
                bundles.push(map[key]);
            } else {
                map[key].items.push(n);
            }
        }
        for (let i = 0; i < bundles.length; ++i) {
            bundles[i].count = bundles[i].items.length;
        }
        return bundles;
    }

    function normalizeBundleKey(n) {
        const app = String(n.appName || "").trim().toLowerCase();
        if (app !== "" && app !== "app" && app !== "notify-send") return app;
        const entry = String(n.desktopEntry || "").replace(/\.desktop$/i, "").trim().toLowerCase();
        if (entry !== "") {
            const parts = entry.split(".");
            return parts[parts.length - 1];
        }
        return "app";
    }

    readonly property var allAlertBundles: groupNotificationsByApp(alertItems)
    readonly property var priorityBundles: allAlertBundles.filter(bundle => bundle.items.some(n => isInteractiveNotif(n)))
    readonly property var regularBundles: allAlertBundles.filter(bundle => !bundle.items.some(n => isInteractiveNotif(n)))
    readonly property var silentBundles: groupNotificationsByApp(silentItems)

    function extractMediaPath(text, includeVideo) {
        if (!text) return "";
        const parts = text.split(/\s+/);
        for (let i = 0; i < parts.length; i++) {
            const w = parts[i].replace(/["'<>]/g, "");
 const lower = w.toLowerCase();
                if (w.startsWith("/") && (
                    lower.endsWith(".png") || lower.endsWith(".jpg") ||
                    lower.endsWith(".jpeg") || lower.endsWith(".webp") ||
                    (includeVideo && (lower.endsWith(".mp4") || lower.endsWith(".mkv")))
                )) {
                    return w;
                }
                }
                return "";
            }

            FontLoader {
                id: googleSansFlex
                source: "../../fonts/GoogleSansFlex.ttf"
            }

            // Empty state ("You're all caught up")

            Column {
                anchors.centerIn: parent
                spacing: Properties.unionMargin
                visible: shadeNotifRoot.isEmpty

                Item {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: Math.round(30 * Properties.displayScale)
                    height: width

                    Image {
                        id: emptyIconImg
                        anchors.fill: parent
                        visible: false
                        source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("trophy_fill_24dp.svg"))
                        sourceSize: Qt.size(60, 60)
                    }

                    MultiEffect {
                        anchors.fill: emptyIconImg
                        source: emptyIconImg
                        visible: emptyIconImg.status === Image.Ready
                        autoPaddingEnabled: false
                        colorization: 1.0
                        colorizationColor: Colors.surfaceOn
                    }
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "You're all caught up"
                    font.family: googleSansFlex.name
                    font.pixelSize: Properties.fontTitleSmall
                    font.weight: Font.Medium
                    color: Colors.surfaceOn
                }
            }

            // Shared Notification Card Delegate

            Component {
                id: notifCardDelegate

                Item {
                    id: shadeItemWrapper
                    property var modelData: ({})
                    property int index: 0
                    property var groupColOverride: null

                    // Parent is either the priority or regular group.

                    readonly property var groupCol: groupColOverride || parent
                    readonly property int rowIndex: index
                    readonly property int count: (groupCol && groupCol.groupCount !== undefined) ? groupCol.groupCount : 1
                    readonly property bool isSnoozed: Boolean(modelData && modelData.snoozed)
                    readonly property int snoozeDurationMs: (modelData && modelData.snoozeDurationMs) || (60 * 60 * 1000)
                    readonly property var snoozeOptions: [
                        { label: "15 minutes", ms: 15 * 60 * 1000 },
                        { label: "30 minutes", ms: 30 * 60 * 1000 },
                        { label: "1 hour", ms: 60 * 60 * 1000 },
                        { label: "2 hours", ms: 2 * 60 * 60 * 1000 }
                    ]
                    readonly property string activeSnoozeLabel: {
                        for (let i = 0; i < snoozeOptions.length; ++i) {
                            if (snoozeOptions[i].ms === snoozeDurationMs) return snoozeOptions[i].label;
                        }
                        return "1 hour";
                    }
                    readonly property var otherSnoozeOptions: snoozeOptions.filter(o => o.ms !== snoozeDurationMs)
                    // Provide access to root for delegates inside this Component

                    readonly property var shadeRoot: shadeNotifRoot

                    property bool expanded: groupCol ? Boolean(groupCol.defaultExpanded) : false
                    property bool replying: false
                    property bool snoozePickerOpen: false
                    property real snoozePickerAnim: snoozePickerOpen ? 1.0 : 0.0
                    property real expandAnim: expanded ? 1.0 : 0.0
                    property bool isDragging: false
                    property bool isDetached: false
                    property bool dismissing: false
                    property int dismissingId: -1
                    property real dismissSlideX: 0
                    property real dismissHeightScale: 1.0
                    property real enterProgress: 1.0
                    property real rawDragX: 0
                    property real selfDragX: 0
                    visible: !(dismissing && dismissHeightScale <= 0.001)

                    onModelDataChanged: {
                        if (!modelData || modelData.id !== dismissingId) {
                            if (dismissOutAnim.running) dismissOutAnim.stop();
                            dismissing = false;
                            dismissingId = -1;
                            dismissSlideX = 0;
                            dismissHeightScale = 1.0;
                            isDragging = false;
                            isDetached = false;
                            rawDragX = 0;
                            selfDragX = 0;
                        }
                    }
                    readonly property real detentThreshold: width * 0.20
                    readonly property real swipeThreshold: width * 0.36
                    readonly property real preDetentProgress: isDragging
                        ? Math.min(1.0, Math.abs(rawDragX) / Math.max(1, detentThreshold))
                        : 0.0

                    // Progress bridge that fires once at the detent.
                    property real detachBridge: isDetached ? 1.0 : 0.0
                    Behavior on detachBridge {
                        NumberAnimation {
                            duration: Animations.expressiveFastSpatialDuration
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Animations.expressiveFastSpatialCurve
                        }
                    }

                    // Spring back on release, not during dragging.
                    Behavior on selfDragX {
                        enabled: !shadeItemWrapper.isDragging
                        NumberAnimation {
                            duration: Animations.expressiveFastSpatialDuration
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Animations.expressiveFastSpatialCurve
                        }
                    }

                    // Blend from resisted movement to direct pointer tracking.
                    readonly property real effectiveDragScale: 0.35 + (0.65 * detachBridge)

                    onRawDragXChanged: {
                        if (isDragging) {
                            selfDragX = rawDragX * effectiveDragScale;
                        }
                    }

                    onDetachBridgeChanged: {
                        if (isDragging) {
                            selfDragX = rawDragX * effectiveDragScale;
                        }
                    }

                    // Neighbors follow during the pull, then return on release.
                    readonly property real targetNeighborPullX: {
                        if (!groupCol) return 0;
                        const active = groupCol.activeDragIndex;
                        if (active === -1 || active === rowIndex || groupCol.activeDragDetached) return 0;
                        const dist = Math.abs(active - rowIndex);
                        if (dist > 2) return 0;
                        const limit = Properties.unionMargin * 1.4;
                        return Math.max(-limit, Math.min(limit, groupCol.activeDragOffset * (dist === 1 ? 0.16 : 0.06)));
                    }

                    property real animatedNeighborX: targetNeighborPullX
                    Behavior on animatedNeighborX {
                        NumberAnimation {
                            duration: Animations.expressiveFastSpatialDuration
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Animations.expressiveFastSpatialCurve
                        }
                    }

                    readonly property real selfCornerMorph: isDetached ? 1.0 : (preDetentProgress * 0.35)
                    readonly property real neighborCornerMorph: {
                        if (!groupCol || groupCol.activeDragIndex === -1 || groupCol.activeDragIndex === rowIndex) return 0.0;
                        if (Math.abs(groupCol.activeDragIndex - rowIndex) === 1) {
                            return groupCol.activeDragDetached ? 1.0 : (groupCol.activePreDetentProgress * 0.35);
                        }
                        return 0.0;
                    }

                    readonly property real topEdgeMorph: {
                        if (rowIndex === 0 && !cardRect.isInsideBundle) return 1.0;
                        if (groupCol && groupCol.activeDragIndex === rowIndex - 1) {
                            return Math.max(selfCornerMorph, neighborCornerMorph);
                        }
                        return selfCornerMorph;
                    }

                    readonly property real bottomEdgeMorph: {
                        if (rowIndex === count - 1) return 1.0;
                        if (groupCol && groupCol.activeDragIndex === rowIndex + 1) {
                            return Math.max(selfCornerMorph, neighborCornerMorph);
                        }
                        return selfCornerMorph;
                    }

                    NumberAnimation {
                        id: enterAnim
                        target: shadeItemWrapper
                        property: "enterProgress"
                        from: 0.0
                        to: 1.0
                        duration: Animations.expressiveDefaultSpatialDuration
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Animations.expressiveDefaultSpatialCurve
                    }

                    SequentialAnimation {
                        id: dismissOutAnim
                        ParallelAnimation {
                            NumberAnimation {
                                target: shadeItemWrapper
                                property: "dismissSlideX"
                                duration: Animations.expressiveFastEffectsDuration
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Animations.expressiveFastEffectsCurve
                            }
                            NumberAnimation {
                                target: shadeItemWrapper
                                property: "dismissHeightScale"
                                to: 0.0
                                duration: Animations.expressiveDefaultSpatialDuration
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Animations.expressiveDefaultSpatialCurve
                            }
                        }
                        ScriptAction {
                            script: {
                                if (shadeItemWrapper.isSnoozed) {
                                    NotificationService.flushSnoozedFromShade();
                                } else if (shadeItemWrapper.dismissingId !== -1) {
                                    NotificationService.dismissFromShade(shadeItemWrapper.dismissingId);
                                }
                            }
                        }
                    }

                    Component.onCompleted: {
                        if (groupCol && groupCol.defaultExpanded && !isSnoozed) {
                            expanded = true;
                            expandAnim = 1.0;
                        }
                        if (modelData && modelData.id !== undefined && !shadeNotifRoot.markNotifSeen(modelData.id)) {
                            enterProgress = 0.0;
                            enterAnim.restart();
                        }
                    }

                    onIsSnoozedChanged: {
                        snoozePickerOpen = false;
                        if (isSnoozed) {
                            expanded = false;
                            replying = false;
                        } else if (groupCol && groupCol.defaultExpanded) {
                            expanded = true;
                        }
                    }

                    Behavior on snoozePickerAnim {
                        NumberAnimation {
                            duration: Animations.expressiveFastSpatialDuration
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Animations.expressiveFastSpatialCurve
                        }
                    }

                    Behavior on expandAnim {
                        NumberAnimation {
                            duration: Animations.expressiveFastSpatialDuration
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Animations.expressiveFastSpatialCurve
                        }
                    }



                    function finishDrag(triggerDismiss) {
                        const finalX = selfDragX;
                        const wasDragging = isDragging;
                        const wasDetached = isDetached;

                        isDragging = false;
                        isDetached = false;
                        rawDragX = 0;
                        selfDragX = 0;

                        if (groupCol && groupCol.activeDragIndex === rowIndex) {
                            groupCol.activeDragIndex = -1;
                            groupCol.activeDragOffset = 0;
                            groupCol.activePreDetentProgress = 0;
                            groupCol.activeDragDetached = false;
                        }

                        if (wasDragging && wasDetached && triggerDismiss && Math.abs(finalX) >= swipeThreshold && !dismissing) {
                            dismissing = true;
                            dismissingId = (modelData && modelData.id !== undefined) ? modelData.id : -1;
                            dismissSlideX = finalX;
                            dismissOutAnim.animations[0].animations[0].to = (finalX >= 0 ? width : -width);
                            dismissOutAnim.restart();
                        }
                    }

                    Component.onDestruction: {
                        if (groupCol && groupCol.activeDragIndex === rowIndex) {
                            groupCol.activeDragIndex = -1;
                            groupCol.activeDragOffset = 0;
                            groupCol.activePreDetentProgress = 0;
                            groupCol.activeDragDetached = false;
                        }
                    }

                    readonly property string resolvedThumbnail: {
                        const img = modelData.image || "";
                        if (img !== "") {
                            if (img.startsWith("file://") || img.startsWith("image://") || img.startsWith("/")) {
                                return img.startsWith("/") ? ("file://" + img) : img;
                            }
                            const p = Quickshell.iconPath(img, true);
                            if (p) return p;
                        }
                        const path = shadeNotifRoot.extractMediaPath(modelData.body || "", false);
                        return path !== "" ? ("file://" + path) : "";
                    }

                    readonly property string resolvedAppIcon: NotificationService.resolveAppIconSource(modelData)
                    readonly property bool hasValidThumbnail: resolvedThumbnail !== "" && thumbProbe.status === Image.Ready
                    readonly property bool hasAppIcon: resolvedAppIcon.length > 0 && shadeAppImg.status === Image.Ready
                    readonly property bool isConversationAvatar: hasValidThumbnail && hasAppIcon && (
                        (modelData && modelData.hasInlineReply) || /telegram|discord|signal|whatsapp|slack|messages/i.test((modelData && modelData.appName) || "")
                    )
                    readonly property bool hasLargeAttachment: hasValidThumbnail && !isConversationAvatar
                    readonly property bool showSnoozeBtn: NotificationService.allowSnoozing

                    readonly property string relativeTimeLabel: {
                        if (!modelData.timestamp) return "";
                        const diffMin = Math.max(0, Math.floor((NotificationService.nowMs - new Date(modelData.timestamp).getTime()) / 60000));
                        if (diffMin < 1) return "now";
                        if (diffMin < 60) return diffMin + "m";
                        const diffHr = Math.floor(diffMin / 60);
                        return diffHr < 24 ? (diffHr + "h") : TimeService.formatClockTime(new Date(modelData.timestamp));
                    }

                    readonly property real contentLeftMargin: cardRect.isInsideBundle
                        ? Math.round(66 * Properties.displayScale)
                        : (appBadgeContainer.x + appBadgeContainer.width + Math.round(12 * Properties.displayScale))

                    readonly property real snoozedHeight: Math.round(54 * Properties.displayScale)
                    readonly property real snoozeOptionRowHeight: Math.round(44 * Properties.displayScale)
                    readonly property real snoozedExpandedHeight: snoozedHeight + 1 + otherSnoozeOptions.length * snoozeOptionRowHeight + Math.round(8 * Properties.displayScale)
                    readonly property real collapsedHeight: Math.round(68 * Properties.displayScale)
                    readonly property real expandedHeight: Math.max(
                        collapsedHeight,
                        expandedBodyCol.implicitHeight + Math.round(28 * Properties.displayScale)
                    )

                    readonly property real baseItemHeight: isSnoozed
                    ? (snoozedHeight + (snoozedExpandedHeight - snoozedHeight) * snoozePickerAnim)
                    : (collapsedHeight + (expandedHeight - collapsedHeight) * expandAnim)
                    readonly property real rawAnimatedHeight: baseItemHeight * enterProgress * dismissHeightScale
                    height: dismissing
                        ? Math.max(0, rawAnimatedHeight - shadeNotifRoot.groupRowSpacing * (1.0 - dismissHeightScale))
                        : rawAnimatedHeight
                    width: (groupCol && groupCol.width > 0) ? groupCol.width : shadeNotifRoot.width

                    Behavior on height {
                        enabled: !shadeItemWrapper.dismissing && (shadeItemWrapper.enterProgress < 1.0
                            || (shadeItemWrapper.isSnoozed && !shadeItemWrapper.snoozePickerOpen && shadeItemWrapper.snoozePickerAnim === 0))

                        NumberAnimation {
                            duration: Animations.expressiveFastSpatialDuration
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Animations.standardFastSpatialCurve
                        }
                    }

                    Image {
                        id: thumbProbe
                        width: 1
                        height: 1
                        opacity: 0.001
                        asynchronous: true
                        source: shadeItemWrapper.resolvedThumbnail
                    }

                    Rectangle {
                        id: cardRect
                        anchors.fill: parent
                        topLeftRadius: Properties.popupItemInnerRadius
                            + (Properties.popupItemOuterRadius - Properties.popupItemInnerRadius) * shadeItemWrapper.topEdgeMorph
                        topRightRadius: topLeftRadius
                        bottomLeftRadius: Properties.popupItemInnerRadius
                            + (Properties.popupItemOuterRadius - Properties.popupItemInnerRadius) * shadeItemWrapper.bottomEdgeMorph
                        bottomRightRadius: bottomLeftRadius
                        clip: true
                        readonly property bool isInsideBundle: Boolean(shadeItemWrapper.groupCol && shadeItemWrapper.groupCol.isBundleSubItem)
                        readonly property color baseCardColor: Qt.alpha(Colors.surfaceContainerHigh, Properties.transparency)
                        color: {
                            return (cardMouse.containsMouse && !shadeItemWrapper.isSnoozed)
                                ? Qt.tint(baseCardColor, Qt.alpha(Colors.surfaceOn, 0.06))
                                : baseCardColor;
                        }
                        readonly property real totalTranslateX: shadeItemWrapper.dismissing ? shadeItemWrapper.dismissSlideX : (shadeItemWrapper.selfDragX + shadeItemWrapper.animatedNeighborX)
                        opacity: Math.max(0.0, 1.0 - Math.abs(totalTranslateX) / Math.max(1, width * 0.85)) * shadeItemWrapper.dismissHeightScale * shadeItemWrapper.enterProgress
                        scale: (0.94 + 0.06 * shadeItemWrapper.enterProgress) * ((cardMouse.pressed && !isDragging && !shadeItemWrapper.isSnoozed) ? 0.985 : 1.0)
                        z: shadeItemWrapper.isDragging || Math.abs(selfDragX) > 0 ? 10 : 1
                        transform: Translate {
                            x: cardRect.totalTranslateX
                        }

                        Behavior on topLeftRadius {
                            NumberAnimation {
                                duration: Animations.expressiveFastSpatialDuration
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Animations.expressiveFastSpatialCurve
                            }
                        }

                        Behavior on bottomLeftRadius {
                            NumberAnimation {
                                duration: Animations.expressiveFastSpatialDuration
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Animations.expressiveFastSpatialCurve
                            }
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
                            id: cardRipple
                            anchors.fill: parent
                            rippleColor: Qt.alpha(Colors.surfaceOn, 0.12)
                        }

                        MouseArea {
                            id: cardMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            preventStealing: shadeItemWrapper.isDragging
                            cursorShape: shadeItemWrapper.isDragging
                            ? Qt.ClosedHandCursor
                            : (shadeItemWrapper.isSnoozed ? Qt.ArrowCursor : Qt.PointingHandCursor)
                            property real pressX: 0
                            property real pressY: 0
                            onPressed: (m) => {
                                if (!shadeItemWrapper.isSnoozed) {
                                    NotificationService.flushSnoozedFromShade();
                                    cardRipple.burst(m.x, m.y);
                                }
                                const targetSpace = groupCol || shadeNotifRoot;
                                const pos = mapToItem(targetSpace, m.x, m.y);
                                pressX = pos.x;
                                pressY = pos.y;
                                shadeItemWrapper.isDragging = false;
                            }
                            onPositionChanged: (m) => {
                                if (!pressed) return;
                                const targetSpace = groupCol || shadeNotifRoot;
                                const pos = mapToItem(targetSpace, m.x, m.y);
                                const dx = pos.x - pressX;
                                if (!shadeItemWrapper.isDragging) {
                                    if (Math.abs(dx) > Properties.unionSpacing && Math.abs(dx) >= Math.abs(pos.y - pressY)) {
                                        shadeItemWrapper.isDragging = true;
                                        if (groupCol) groupCol.activeDragIndex = shadeItemWrapper.rowIndex;
                                    } else {
                                        return;
                                    }
                                }
                                const maxPull = shadeItemWrapper.width * 0.55;
                                const clamped = Math.max(-maxPull, Math.min(maxPull, dx));
                                shadeItemWrapper.rawDragX = clamped;

                                if (!shadeItemWrapper.isDetached && Math.abs(clamped) >= shadeItemWrapper.detentThreshold) {
                                    shadeItemWrapper.isDetached = true;
                                } else if (shadeItemWrapper.isDetached && Math.abs(clamped) < shadeItemWrapper.detentThreshold * 0.65) {
                                    shadeItemWrapper.isDetached = false;
                                }

                                if (groupCol) {
                                    groupCol.activeDragOffset = shadeItemWrapper.selfDragX;
                                    groupCol.activePreDetentProgress = shadeItemWrapper.preDetentProgress;
                                    groupCol.activeDragDetached = shadeItemWrapper.isDetached;
                                }
                            }
                            onReleased: {
                                const wasDragging = shadeItemWrapper.isDragging;
                                shadeItemWrapper.finishDrag(true);
                                if (wasDragging || shadeItemWrapper.isSnoozed) return;
                                const md = shadeItemWrapper.modelData;
                                const acts = (md.actions && md.actions.length !== undefined) ? md.actions : new Array();
                                const firstAct = acts.length > 0 ? acts[0] : null;
                                const targetAct = (md.defaultAction && typeof md.defaultAction.invoke === "function")
                                ? md.defaultAction
                                : (firstAct && typeof firstAct.invoke === "function" ? firstAct : null);
                                if (targetAct) {
                                    targetAct.invoke();
                                } else {
                                    const filePath = shadeNotifRoot.extractMediaPath(md.body || "", true);
                                    if (filePath !== "") Quickshell.execDetached(new Array("xdg-open", filePath));
                                    else TrayFocusService.focusByAppName(md.appName);
                                }
                                NotificationService.dismissFromShade(md.id);
                                shadeItemWrapper.shadeRoot.closeRequested();
                            }
                            onCanceled: shadeItemWrapper.finishDrag(false)
                        }
                        // Inline snoozed banner with duration dropdown
                        Column {
                            anchors.top: parent.top
                            anchors.left: parent.left
                            anchors.right: parent.right
                            visible: shadeItemWrapper.isSnoozed
                            z: 5

                            RowLayout {
                                width: parent.width
                                height: shadeItemWrapper.snoozedHeight
                                spacing: 0

                                Item {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true

                                    Row {
                                        anchors.left: parent.left
                                        anchors.leftMargin: Math.round(18 * Properties.displayScale)
                                        anchors.verticalCenter: parent.verticalCenter
                                        spacing: Math.round(8 * Properties.displayScale)

                                        Text {
                                            id: snoozedHeaderLbl
                                            text: "Snoozed for <b>" + shadeItemWrapper.activeSnoozeLabel + "</b>"
                                            textFormat: Text.RichText
                                            font.family: googleSansFlex.name
                                            font.pixelSize: Properties.fontBodyMedium
                                            color: Colors.surfaceOn
                                        }

                                        Item {
                                            width: Math.round(18 * Properties.displayScale)
                                            height: width
                                            anchors.verticalCenter: snoozedHeaderLbl.verticalCenter

                                            Image {
                                                id: snoozeChevronImg
                                                anchors.fill: parent
                                                source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("keyboard_arrow_down_24dp.svg"))
                                                sourceSize: Qt.size(36, 36)
                                                visible: false
                                            }

                                            MultiEffect {
                                                anchors.fill: snoozeChevronImg
                                                source: snoozeChevronImg
                                                visible: snoozeChevronImg.status === Image.Ready
                                                autoPaddingEnabled: false
                                                colorization: 1.0
                                                colorizationColor: Colors.surfaceOn
                                                rotation: shadeItemWrapper.snoozePickerAnim * 180
                                            }
                                        }
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: shadeItemWrapper.snoozePickerOpen = !shadeItemWrapper.snoozePickerOpen
                                    }
                                }

                                Item {
                                    Layout.rightMargin: Math.round(18 * Properties.displayScale)
                                    Layout.preferredWidth: undoLbl.implicitWidth + Math.round(12 * Properties.displayScale)
                                    Layout.preferredHeight: Math.round(32 * Properties.displayScale)

                                    Text {
                                        id: undoLbl
                                        anchors.centerIn: parent
                                        text: "Undo"
                                        font.family: googleSansFlex.name
                                        font.pixelSize: Properties.fontLabelLarge
                                        font.weight: Font.DemiBold
                                        color: undoMouse.containsMouse ? Qt.lighter(Colors.primary, 1.15) : Colors.primary
                                    }

                                    MouseArea {
                                        id: undoMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: NotificationService.undoSnooze(shadeItemWrapper.modelData.id)
                                    }
                                }
                            }

                            Rectangle {
                                width: parent.width
                                height: 1
                                color: Qt.alpha(Colors.surfaceOn, 0.14)
                                opacity: shadeItemWrapper.snoozePickerAnim
                                visible: shadeItemWrapper.snoozePickerAnim > 0.01
                            }

                            Column {
                                id: snoozeOptionsCol
                                width: parent.width
                                readonly property var cardWrapper: shadeItemWrapper
                                opacity: Math.max(0.0, (cardWrapper.snoozePickerAnim - 0.15) / 0.85)
                                visible: cardWrapper.snoozePickerAnim > 0.01

                                Repeater {
                                    model: snoozeOptionsCol.cardWrapper.otherSnoozeOptions

                                    Rectangle {
                                        required property var modelData
                                        width: parent.width
                                        height: snoozeOptionsCol.cardWrapper.snoozeOptionRowHeight
                                        color: optMouse.containsMouse ? Qt.alpha(Colors.surfaceOn, 0.06) : "transparent"

                                        Text {
                                            anchors.left: parent.left
                                            anchors.leftMargin: Math.round(18 * Properties.displayScale)
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: modelData.label
                                            font.family: googleSansFlex.name
                                            font.pixelSize: Properties.fontBodyMedium
                                            color: Colors.surfaceVariantOn
                                        }

                                        MouseArea {
                                            id: optMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                const wrapper = snoozeOptionsCol.cardWrapper;
                                                if (!wrapper) return;
                                                NotificationService.updateSnoozeDuration(wrapper.modelData.id, modelData.ms);
                                                wrapper.snoozePickerOpen = false;
                                            }
                                        }
                                    }
                                }
                            }
                        }
                        // Leading 40x40 Circular App Icon / Avatar Badge

                        Item {
                            id: appBadgeContainer
                            visible: !shadeItemWrapper.isSnoozed && !cardRect.isInsideBundle
                            x: Math.round(14 * Properties.displayScale)
                            y: x
                            width: Math.round(40 * Properties.displayScale)
                            height: width

                            ClippingRectangle {
                                id: appBadge
                                anchors.fill: parent
                                radius: width / 2
                                color: (shadeItemWrapper.isConversationAvatar || shadeAppImg.visible)
                                ? "transparent"
                                : Qt.alpha(Colors.primary, 0.16)

                                Image {
                                    id: avatarImg
                                    anchors.fill: parent
                                    visible: shadeItemWrapper.isConversationAvatar
                                    source: visible ? shadeItemWrapper.resolvedThumbnail : ""
                                    sourceSize: Qt.size(80, 80)
                                    fillMode: Image.PreserveAspectCrop
                                    smooth: true
                                }

                                Image {
                                    id: shadeAppImg
                                    anchors.fill: parent
                                    visible: !shadeItemWrapper.isConversationAvatar && shadeItemWrapper.resolvedAppIcon.length > 0 && status === Image.Ready
                                    source: shadeItemWrapper.resolvedAppIcon
                                    sourceSize: Qt.size(80, 80)
                                    fillMode: Image.PreserveAspectCrop
                                    smooth: true
                                }

                                Item {
                                    anchors.centerIn: parent
                                    width: Math.round(20 * Properties.displayScale)
                                    height: width
                                    visible: !avatarImg.visible && !shadeAppImg.visible

                                    Image {
                                        id: shadeFallbackBell
                                        anchors.fill: parent
                                        visible: false
                                        sourceSize: Qt.size(40, 40)
                                        source: NotificationService.resolveCategorySvg(shadeItemWrapper.modelData)
                                    }

                                    MultiEffect {
                                        anchors.fill: shadeFallbackBell
                                        source: shadeFallbackBell
                                        autoPaddingEnabled: false
                                        colorization: 1.0
                                        colorizationColor: Colors.primary
                                    }
                                }
                            }
                            // Bottom-Right App Sub-Badge

                            Rectangle {
                                visible: shadeItemWrapper.isConversationAvatar && shadeItemWrapper.hasAppIcon
                                width: Math.round(18 * Properties.displayScale)
                                height: width
                                radius: width / 2
                                anchors.right: parent.right
                                anchors.bottom: parent.bottom
                                anchors.margins: -2
                                color: Colors.surfaceContainerHigh

                                ClippingRectangle {
                                    anchors.fill: parent
                                    anchors.margins: 1.5
                                    radius: width / 2
                                    color: Colors.primary

                                    Image {
                                        anchors.fill: parent
                                        source: shadeItemWrapper.resolvedAppIcon
                                        sourceSize: Qt.size(36, 36)
                                        fillMode: Image.PreserveAspectCrop
                                        smooth: true
                                    }
                                }
                            }
                        }
                        // Trailing Expand/Collapse Pill Button

                        Rectangle {
                            id: expandBtn
                            visible: !shadeItemWrapper.isSnoozed
                            anchors.right: parent.right
                            anchors.rightMargin: Math.round(14 * Properties.displayScale)
                            y: Math.round(22 * Properties.displayScale)
                            width: Math.round(30 * Properties.displayScale)
                            height: Math.round(24 * Properties.displayScale)
                            radius: height / 2
                            z: 3
                            color: expandBtnMouse.containsMouse ? Colors.surfaceContainerHighest : Qt.alpha(Colors.surfaceOn, 0.10)

                            Image {
                                id: chevronImg
                                anchors.centerIn: parent
                                width: Math.round(18 * Properties.displayScale)
                                height: width
                                source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("keyboard_arrow_down_24dp.svg"))
                                sourceSize: Qt.size(36, 36)
                                visible: false
                            }

                            MultiEffect {
                                anchors.fill: chevronImg
                                source: chevronImg
                                autoPaddingEnabled: false
                                visible: chevronImg.status === Image.Ready
                                colorization: 1.0
                                colorizationColor: Colors.surfaceOn
                                rotation: shadeItemWrapper.expandAnim * 180
                            }

                            MouseArea {
                                id: expandBtnMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    NotificationService.flushSnoozedFromShade();
                                    shadeItemWrapper.expanded = !shadeItemWrapper.expanded;
                                }
                            }
                        }
                        // Circular Photo Thumbnail

                        ClippingRectangle {
                            id: collapsedThumb
                            visible: !shadeItemWrapper.isSnoozed && shadeItemWrapper.hasLargeAttachment && collapsedThumbImg.status === Image.Ready
                            anchors.right: expandBtn.left
                            anchors.rightMargin: Math.round(10 * Properties.displayScale)
                            y: Math.round(14 * Properties.displayScale)
                            width: Math.round(40 * Properties.displayScale)
                            height: width
                            radius: width / 2
                            color: Colors.surfaceContainerHighest

                            Image {
                                id: collapsedThumbImg
                                anchors.fill: parent
                                source: (!shadeItemWrapper.isSnoozed && shadeItemWrapper.hasLargeAttachment) ? shadeItemWrapper.resolvedThumbnail : ""
                                sourceSize: Qt.size(80, 80)
                                fillMode: Image.PreserveAspectCrop
                                smooth: true
                                asynchronous: false
                            }
                        }
                        // STATE A: Collapsed Notification Row

                        Item {
                            anchors.left: parent.left
                            anchors.leftMargin: shadeItemWrapper.contentLeftMargin
                            anchors.right: collapsedThumb.visible ? collapsedThumb.left : expandBtn.left
                            anchors.rightMargin: Math.round(10 * Properties.displayScale)
                            y: Math.round(14 * Properties.displayScale)
                            height: cardRect.isInsideBundle
                                ? Math.round(50 * Properties.displayScale)
                                : Math.round(40 * Properties.displayScale)
                            opacity: Math.max(0.0, 1.0 - shadeItemWrapper.expandAnim * 2.2)
                            visible: !shadeItemWrapper.isSnoozed && opacity > 0.01

                            Column {
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width
                                spacing: 2

                                Row {
                                    width: parent.width
                                    spacing: 6

                                    Text {
                                        id: collapsedTitleText
                                        width: Math.min(implicitWidth, Math.max(40, parent.width - collapsedTimeText.implicitWidth - 8))
                                        text: (shadeItemWrapper.modelData.summary || "").length > 0
                                            ? shadeItemWrapper.modelData.summary
                                            : (shadeItemWrapper.modelData.appName || "App")
                                        font.family: googleSansFlex.name
                                        font.pixelSize: Properties.fontBodyMedium
                                        font.weight: Font.DemiBold
                                        color: Colors.surfaceOn
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        id: collapsedTimeText
                                        visible: shadeItemWrapper.relativeTimeLabel.length > 0
                                        text: "• " + shadeItemWrapper.relativeTimeLabel
                                        font.family: googleSansFlex.name
                                        font.pixelSize: Properties.fontLabelMedium
                                        color: Colors.surfaceVariantOn
                                        anchors.verticalCenter: collapsedTitleText.verticalCenter
                                    }
                                }

                                Text {
                                    visible: cardRect.isInsideBundle && (shadeItemWrapper.modelData.body || "").length > 0
                                    width: parent.width
                                    text: (shadeItemWrapper.modelData.body || "").replace(/\s+/g, " ")
                                    font.family: googleSansFlex.name
                                    font.pixelSize: Properties.fontBodySmall
                                    color: Colors.surfaceVariantOn
                                    elide: Text.ElideRight
                                }
                            }
                        }
                        // STATE B: Expanded Full Content

                        Column {
                            id: expandedBodyCol
                            anchors.left: parent.left
                            anchors.leftMargin: shadeItemWrapper.contentLeftMargin
                            anchors.right: expandBtn.left
                            anchors.rightMargin: Math.round(10 * Properties.displayScale)
                            y: Math.round(14 * Properties.displayScale)
                            spacing: Math.round(4 * Properties.displayScale)
                            opacity: Math.max(0.0, (shadeItemWrapper.expandAnim - 0.25) / 0.75)
                            visible: !shadeItemWrapper.isSnoozed && opacity > 0.01
                            readonly property real headerWidth: collapsedThumb.visible
                            ? Math.max(60, width - collapsedThumb.width - Math.round(10 * Properties.displayScale))
                            : width

                            Text {
                                width: expandedBodyCol.headerWidth
                                text: (shadeItemWrapper.modelData.appName || "Notification")
                                + (shadeItemWrapper.relativeTimeLabel ? (" • " + shadeItemWrapper.relativeTimeLabel) : "")
                                font.family: googleSansFlex.name
                                font.pixelSize: Properties.fontLabelMedium
                                color: Colors.surfaceVariantOn
                                elide: Text.ElideRight
                            }

                            Text {
                                width: expandedBodyCol.headerWidth
                                visible: text.length > 0
                                text: shadeItemWrapper.modelData.summary || ""
                                font.family: googleSansFlex.name
                                font.pixelSize: Properties.fontBodyMedium
                                font.weight: Font.Bold
                                color: Colors.surfaceOn
                                wrapMode: Text.WordWrap
                            }

                            Text {
                                width: parent.width
                                visible: text.length > 0
                                text: shadeItemWrapper.modelData.body || ""
                                font.family: googleSansFlex.name
                                font.pixelSize: Properties.fontBodySmall
                                color: Colors.surfaceVariantOn
                                wrapMode: Text.WordWrap
                                maximumLineCount: 8
                                elide: Text.ElideRight
                            }
                            // Large Wide Rounded Preview Image

                            Item {
                                width: parent.width
                                height: shadeItemWrapper.hasLargeAttachment ? Math.round(156 * Properties.displayScale) : 0
                                visible: shadeItemWrapper.hasLargeAttachment

                                ClippingRectangle {
                                    id: widePreviewBox
                                    anchors.top: parent.top
                                    anchors.topMargin: Math.round(8 * Properties.displayScale)
                                    width: parent.width
                                    height: Math.round(148 * Properties.displayScale)
                                    radius: Math.round(18 * Properties.displayScale)
                                    color: "transparent"

                                    Image {
                                        anchors.fill: parent
                                        source: shadeItemWrapper.hasLargeAttachment ? shadeItemWrapper.resolvedThumbnail : ""
                                        sourceSize: Qt.size(Math.max(320, Math.round(widePreviewBox.width * 2)), Math.max(160, Math.round(widePreviewBox.height * 2)))
                                        fillMode: Image.PreserveAspectCrop
                                        smooth: true
                                        asynchronous: true
                                    }
                                }
                            }
                            // Spacer for Snooze Icon when there are no action buttons

                            Item {
                                width: parent.width
                                height: Math.round(24 * Properties.displayScale)
                                visible: shadeItemWrapper.showSnoozeBtn
                                && !shadeItemWrapper.replying
                                && !((shadeItemWrapper.modelData && shadeItemWrapper.modelData.actions) && shadeItemWrapper.modelData.actions.length > 0)
                                && !(shadeItemWrapper.modelData && shadeItemWrapper.modelData.hasInlineReply)
                            }
                            // Inline Action Text Buttons

                            Flow {
                                width: parent.width
                                visible: !shadeItemWrapper.replying && (
                                    ((shadeItemWrapper.modelData && shadeItemWrapper.modelData.actions) && shadeItemWrapper.modelData.actions.length > 0)
                                    || (shadeItemWrapper.modelData && shadeItemWrapper.modelData.hasInlineReply)
                                )
                                spacing: Math.round(20 * Properties.displayScale)
                                topPadding: Math.round(8 * Properties.displayScale)
                                z: 3

                                Item {
                                    visible: shadeItemWrapper.modelData && shadeItemWrapper.modelData.hasInlineReply
                                    width: visible ? replyLbl.implicitWidth + 4 : 0
                                    height: visible ? Math.round(26 * Properties.displayScale) : 0

                                    Text {
                                        id: replyLbl
                                        anchors.centerIn: parent
                                        text: "Reply"
                                        font.family: googleSansFlex.name
                                        font.pixelSize: Properties.fontLabelLarge
                                        font.weight: Font.DemiBold
                                        color: replyHover.containsMouse ? Qt.lighter(Colors.primary, 1.15) : Colors.primary
                                    }

                                    MouseArea {
                                        id: replyHover
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            shadeItemWrapper.replying = true;
                                            inlineReplyField.forceInputFocus();
                                        }
                                    }
                                }

                                Repeater {
                                    model: (shadeItemWrapper.modelData && shadeItemWrapper.modelData.actions) ? shadeItemWrapper.modelData.actions : []

                                    Item {
                                        required property var modelData
                                        visible: modelData && !((modelData.text || "").toLowerCase() === "reply" && shadeItemWrapper.modelData && shadeItemWrapper.modelData.hasInlineReply)
                                        width: visible ? actionLbl.implicitWidth + 4 : 0
                                        height: visible ? Math.round(26 * Properties.displayScale) : 0

                                        Text {
                                            id: actionLbl
                                            anchors.centerIn: parent
                                            text: (modelData && modelData.text) ? modelData.text : "Open"
                                            font.family: googleSansFlex.name
                                            font.pixelSize: Properties.fontLabelLarge
                                            font.weight: Font.DemiBold
                                            color: actHover.containsMouse ? Qt.lighter(Colors.primary, 1.15) : Colors.primary
                                        }

                                        MouseArea {
                                            id: actHover
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                if (modelData && typeof modelData.invoke === "function") {
                                                    modelData.invoke();
                                                }
                                                NotificationService.dismissFromShade(shadeItemWrapper.modelData.id);
                                                shadeItemWrapper.shadeRoot.closeRequested();
                                            }
                                        }
                                    }
                                }
                            }
                            // Native M3TextField Inline Reply

                            RowLayout {
                                visible: shadeItemWrapper.replying
                                width: parent.width
                                spacing: 8
                                z: 4

                                M3TextField {
                                    id: inlineReplyField
                                    Layout.fillWidth: true
                                    placeholderText: (shadeItemWrapper.modelData && shadeItemWrapper.modelData.inlineReplyPlaceholder) || "Reply..."
                                    Keys.onEscapePressed: shadeItemWrapper.replying = false
                                    onAccepted: sendBtn.clicked()
                                }

                                M3PillButton {
                                    id: sendBtn
                                    variant: "filled"
                                    implicitWidth: Math.round(36 * Properties.displayScale)
                                    implicitHeight: implicitWidth
                                    iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("arrow_forward_24dp.svg"))
                                    onClicked: {
                                        const txt = inlineReplyField.text.trim();
                                        const rawNotif = shadeItemWrapper.modelData.raw;
                                        if (txt.length > 0 && rawNotif && typeof rawNotif.sendInlineReply === "function") {
                                            rawNotif.sendInlineReply(txt);
                                        }
                                        inlineReplyField.clear();
                                        shadeItemWrapper.replying = false;
                                        NotificationService.dismissFromShade(shadeItemWrapper.modelData.id);
                                    }
                                }
                            }
                        }
                        // Bottom-Right Snooze Circle Icon

                        Rectangle {
                            id: snoozeBtn
                            visible: !shadeItemWrapper.isSnoozed && shadeItemWrapper.showSnoozeBtn && shadeItemWrapper.expandAnim > 0.4
                            opacity: Math.max(0.0, (shadeItemWrapper.expandAnim - 0.4) / 0.6)
                            anchors.right: parent.right
                            anchors.rightMargin: Math.round(14 * Properties.displayScale)
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: Math.round(12 * Properties.displayScale)
                            width: Math.round(28 * Properties.displayScale)
                            height: width
                            radius: width / 2
                            z: 4
                            color: snoozeMouse.containsMouse ? Qt.alpha(Colors.primary, 0.16) : "transparent"

                            Image {
                                id: snoozeIconImg
                                anchors.centerIn: parent
                                width: Math.round(20 * Properties.displayScale)
                                height: width
                                source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("snooze_24dp.svg"))
                                sourceSize: Qt.size(40, 40)
                                visible: false
                            }

                            MultiEffect {
                                anchors.fill: snoozeIconImg
                                source: snoozeIconImg
                                visible: snoozeIconImg.status === Image.Ready
                                autoPaddingEnabled: false
                                colorization: 1.0
                                colorizationColor: Colors.primary
                            }

                            MouseArea {
                                id: snoozeMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: NotificationService.snoozeNotification(shadeItemWrapper.modelData.id, 60 * 60 * 1000)
                            }
                        }
                    }
                }
            }

            Component {
                id: notifBundleDelegate

                Item {
                    id: bundleSlot
                    required property var modelData
                    required property int index

                    readonly property var groupCol: parent
                    readonly property bool isMulti: !!(modelData && modelData.items && modelData.items.length > 1)

                    width: (groupCol && groupCol.width > 0) ? groupCol.width : shadeNotifRoot.width
                    implicitHeight: isMulti
                        ? multiCard.height
                        : (singleLoader.item ? singleLoader.item.height : 0)
                    height: implicitHeight

                    Behavior on height {
                        enabled: singleLoader.opacity > 0.01 && multiCard.opacity > 0.01
                        NumberAnimation {
                            duration: Animations.standardFastSpatialDuration
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Animations.standardFastSpatialCurve
                        }
                    }

                    Loader {
                        id: singleLoader
                        active: !bundleSlot.isMulti
                        visible: opacity > 0.01
                        opacity: !bundleSlot.isMulti ? 1.0 : 0.0
                        width: parent.width
                        sourceComponent: notifCardDelegate
                        Behavior on opacity {
                            NumberAnimation {
                                duration: Animations.standardDefaultEffectsDuration
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Animations.standardDefaultEffectsCurve
                            }
                        }
                        Binding {
                            target: singleLoader.item
                            property: "modelData"
                            value: bundleSlot.modelData ? bundleSlot.modelData.leadItem : ({})
                            when: singleLoader.item !== null
                        }
                        Binding {
                            target: singleLoader.item
                            property: "index"
                            value: bundleSlot.index
                            when: singleLoader.item !== null
                        }
                        Binding {
                            target: singleLoader.item
                            property: "groupColOverride"
                            value: bundleSlot.groupCol
                            when: singleLoader.item !== null
                        }
                    }

                    NotificationBundleCard {
                        id: multiCard
                        visible: opacity > 0.01
                        opacity: bundleSlot.isMulti ? 1.0 : 0.0
                        width: parent.width
                        bundleData: bundleSlot.modelData || ({ items: [] })
                        rowIndex: bundleSlot.index
                        groupCount: (bundleSlot.groupCol && bundleSlot.groupCol.groupCount !== undefined) ? bundleSlot.groupCol.groupCount : 1
                        groupCol: bundleSlot.groupCol
                        itemDelegate: notifCardDelegate
                        shadeRoot: shadeNotifRoot
                        Behavior on opacity {
                            NumberAnimation {
                                duration: Animations.standardDefaultEffectsDuration
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Animations.standardDefaultEffectsCurve
                            }
                        }
                    }
                }
            }
            // Notification shade with two groups and a fixed bottom bar.

            Item {
                id: populatedWrap
                anchors.fill: parent
                visible: !shadeNotifRoot.isEmpty
                readonly property real footerHeight: Math.round(44 * Properties.displayScale)
                readonly property real footerTopGap: Properties.unionPadding + 4
                readonly property real availableListHeight: Math.max(68, height - footerHeight - footerTopGap)

                Flickable {
                    id: shadeScroll
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: Math.min(contentHeight, populatedWrap.availableListHeight)
                    contentWidth: width
                    contentHeight: groupsCol.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    Column {
                        id: groupsCol
                        width: shadeScroll.width
                        spacing: Properties.unionMargin
                        // Top group: interactive notifications.

                        Column {
                            id: priorityGroup
                            readonly property bool defaultExpanded: true
                            readonly property int groupCount: shadeNotifRoot.priorityBundles.length
                            property int activeDragIndex: -1
                            property real activeDragOffset: 0
                            property real activePreDetentProgress: 0.0
                            property bool activeDragDetached: false
                            visible: groupCount > 0
                            width: parent.width
                            spacing: shadeNotifRoot.groupRowSpacing

                            Repeater {
                                model: ScriptModel {
                                    values: shadeNotifRoot.priorityBundles
                                    objectProp: "key"
                                }
                                delegate: notifBundleDelegate
                            }
                        }
                        // Bottom group: standard notifications.

                        Column {
                            id: regularGroup
                            readonly property bool defaultExpanded: false
                            readonly property int groupCount: shadeNotifRoot.regularBundles.length
                            property int activeDragIndex: -1
                            property real activeDragOffset: 0
                            property real activePreDetentProgress: 0.0
                            property bool activeDragDetached: false
                            visible: groupCount > 0
                            width: parent.width
                            spacing: shadeNotifRoot.groupRowSpacing

                            Repeater {
                                model: ScriptModel {
                                    values: shadeNotifRoot.regularBundles
                                    objectProp: "key"
                                }
                                delegate: notifBundleDelegate
                            }
                        }

                        // Bottom group: silent notifications (Android-style "Silent" header + "×" clear button)
                        Column {
                            id: silentSection
                            visible: shadeNotifRoot.silentItems.length > 0
                            width: parent.width
                            spacing: Math.round(8 * Properties.displayScale)

                            Item {
                                width: parent.width
                                height: Math.round(28 * Properties.displayScale)

                                Text {
                                    anchors.left: parent.left
                                    anchors.leftMargin: Math.round(6 * Properties.displayScale)
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "Silent"
                                    font.family: googleSansFlex.name
                                    font.pixelSize: Properties.fontLabelLarge
                                    font.weight: Font.DemiBold
                                    color: Colors.surfaceVariantOn
                                }

                                Rectangle {
                                    anchors.right: parent.right
                                    anchors.rightMargin: Math.round(2 * Properties.displayScale)
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: Math.round(28 * Properties.displayScale)
                                    height: width
                                    radius: width / 2
                                    color: clearSilentMouse.containsMouse ? Qt.alpha(Colors.surfaceOn, 0.10) : "transparent"

                                    Image {
                                        id: clearSilentSvg
                                        anchors.centerIn: parent
                                        width: Math.round(16 * Properties.displayScale)
                                        height: width
                                        visible: false
                                        sourceSize: Qt.size(32, 32)
                                        source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("close_24dp.svg"))
                                    }

                                    MultiEffect {
                                        anchors.fill: clearSilentSvg
                                        source: clearSilentSvg
                                        visible: clearSilentSvg.status === Image.Ready
                                        autoPaddingEnabled: false
                                        colorization: 1.0
                                        colorizationColor: Colors.surfaceVariantOn
                                    }

                                    MouseArea {
                                        id: clearSilentMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: NotificationService.clearSilentShade()
                                    }
                                }
                            }

                            Column {
                                id: silentGroup
                                readonly property bool defaultExpanded: false
                                readonly property int groupCount: shadeNotifRoot.silentBundles.length
                                property int activeDragIndex: -1
                                property real activeDragOffset: 0
                                property real activePreDetentProgress: 0.0
                                property bool activeDragDetached: false
                                width: parent.width
                                spacing: shadeNotifRoot.groupRowSpacing

                                Repeater {
                                    model: ScriptModel {
                                        values: shadeNotifRoot.silentBundles
                                        objectProp: "key"
                                    }
                                    delegate: notifBundleDelegate
                                }
                            }
                        }
                    }
                }
                // Fixed Bottom Chin Action Bar

                RowLayout {
                    id: bottomActionRow
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    height: populatedWrap.footerHeight
                    spacing: Properties.unionPadding
                    z: 10
                    // Left Circle: Notification History

                    Rectangle {
                        Layout.preferredWidth: populatedWrap.footerHeight
                        Layout.preferredHeight: populatedWrap.footerHeight
                        radius: height / 2
                        clip: true
                        color: histMouse.containsMouse
                        ? Qt.alpha(Colors.surfaceContainerHighest, Properties.transparency)
                        : Qt.alpha(Colors.surfaceContainerHigh, Properties.transparency)

                        Behavior on color {
                            ColorAnimation {
                                duration: Animations.expressiveFastEffectsDuration
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Animations.expressiveFastEffectsCurve
                            }
                        }

                        Ripple {
                            id: histRipple
                            anchors.fill: parent
                            maskRadius: height / 2
                            rippleColor: Qt.alpha(Colors.surfaceOn, 0.16)
                        }

                        Image {
                            id: histIcon
                            anchors.centerIn: parent
                            width: Math.round(20 * Properties.displayScale)
                            height: width
                            source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("schedule_24dp.svg"))
                            sourceSize: Qt.size(40, 40)
                            visible: false
                        }

                        MultiEffect {
                            anchors.fill: histIcon
                            source: histIcon
                            autoPaddingEnabled: false
                            visible: histIcon.status === Image.Ready
                            colorization: 1.0
                            colorizationColor: Colors.surfaceOn
                        }

                        MouseArea {
                            id: histMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onPressed: (m) => histRipple.burst(m.x, m.y)
                            onClicked: {
                                shadeNotifRoot.closeRequested();
                                Properties.openSettingsRoute("notifications", "main");
                            }
                        }
                    }
                    // Center Stretched Pill: Clear all

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: populatedWrap.footerHeight
                        radius: height / 2
                        clip: true
                        color: clearMouse.containsMouse
                        ? Qt.alpha(Colors.surfaceContainerHighest, Properties.transparency)
                        : Qt.alpha(Colors.surfaceContainerHigh, Properties.transparency)

                        Behavior on color {
                            ColorAnimation {
                                duration: Animations.expressiveFastEffectsDuration
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Animations.expressiveFastEffectsCurve
                            }
                        }

                        Ripple {
                            id: clearRipple
                            anchors.fill: parent
                            maskRadius: height / 2
                            rippleColor: Qt.alpha(Colors.surfaceOn, 0.16)
                        }

                        Text {
                            anchors.centerIn: parent
                            text: "Clear all"
                            font.family: googleSansFlex.name
                            font.pixelSize: Properties.fontBodyMedium
                            font.weight: Font.DemiBold
                            color: Colors.surfaceOn
                        }

                        MouseArea {
                            id: clearMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onPressed: (m) => clearRipple.burst(m.x, m.y)
                            onClicked: NotificationService.clearShade()
                        }
                    }
                    // Right Circle: Notification Settings

                    Rectangle {
                        Layout.preferredWidth: populatedWrap.footerHeight
                        Layout.preferredHeight: populatedWrap.footerHeight
                        radius: height / 2
                        clip: true
                        color: setMouse.containsMouse
                        ? Qt.alpha(Colors.surfaceContainerHighest, Properties.transparency)
                        : Qt.alpha(Colors.surfaceContainerHigh, Properties.transparency)

                        Behavior on color {
                            ColorAnimation {
                                duration: Animations.expressiveFastEffectsDuration
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Animations.expressiveFastEffectsCurve
                            }
                        }

                        Ripple {
                            id: setRipple
                            anchors.fill: parent
                            maskRadius: height / 2
                            rippleColor: Qt.alpha(Colors.surfaceOn, 0.16)
                        }

                        Image {
                            id: setIcon
                            anchors.centerIn: parent
                            width: Math.round(20 * Properties.displayScale)
                            height: width
                            source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("notifications_fill_24dp.svg"))
                            sourceSize: Qt.size(40, 40)
                            visible: false
                        }

                        MultiEffect {
                            anchors.fill: setIcon
                            source: setIcon
                            autoPaddingEnabled: false
                            visible: setIcon.status === Image.Ready
                            colorization: 1.0
                            colorizationColor: Colors.surfaceOn
                        }

                        MouseArea {
                            id: setMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onPressed: (m) => setRipple.burst(m.x, m.y)
                            onClicked: {
                                shadeNotifRoot.closeRequested();
                                Properties.openSettingsRoute("notifications", "main");
                            }
                        }
                    }
                }
            }
        }
