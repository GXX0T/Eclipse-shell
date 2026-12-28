// M3/M3SegmentedItem.qml

import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import "../config"
import "../components"
Rectangle {
    id: itemRoot

    property string title: ""
    property string subtitle: ""
    property url iconSource: ""
    property string iconFallback: ""
    property url trailingIconSource: ""
    property url trailingActionIconSource: ""
    property string trailingActionFallback: ""
    property bool showChevron: false
    property bool showSwitch: false
    property bool showCheckbox: false
    property bool checked: false
    property bool showRadio: false
    property bool radioSelected: false
    property bool pressScale: false

    // Optional presentation modes (defaults keep the original look)

    property bool plainIcon: false // no circular badge behind the leading icon

    property bool hideIcon: false // no leading icon; text starts at the left padding

    property Component iconDelegate: null // custom icon item instead of the image/glyph

    property bool active: false
    property bool busy: false
    property bool blocked: false
    property int rowIndex: 0
    property int count: 1

    property color badgeColor: "transparent"
    property color badgeIconColor: "transparent"

    readonly property var parentList: (parent && parent.parent && parent.parent.parent && parent.parent.parent.activeDragIndex !== undefined)
    ? parent.parent.parent
    : null

    property bool swipeable: parentList ? parentList.swipeable : false
    property real swipeThreshold: width * 0.35



    signal clicked()
    signal toggled()
    signal swiped(int direction)
    signal trailingActionClicked()
    signal pressAndHold()

    readonly property real outerRadius: Properties.popupItemOuterRadius
    readonly property real innerRadius: Properties.popupItemInnerRadius

    property bool isDragging: false
    property bool isDetached: false
    property real selfDragX: 0
    property real rawDragX: 0

    // ~20% of width to break free ("click")
    readonly property real detentThreshold: width * 0.20
    readonly property real preDetentProgress: isDragging
        ? Math.min(1.0, Math.abs(rawDragX) / Math.max(1, detentThreshold))
        : 0.0

    // Smooth 0.0 -> 1.0 bridge that fires ONCE when crossing the detent ("click")
    property real detachBridge: isDetached ? 1.0 : 0.0
    Behavior on detachBridge {
        NumberAnimation {
            duration: Animations.expressiveFastSpatialDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.expressiveFastSpatialCurve
        }
    }

    // Separate spring-back animation ONLY for when the finger is released
    NumberAnimation {
        id: releaseReturnAnim
        target: itemRoot
        property: "selfDragX"
        to: 0
        duration: Animations.expressiveFastSpatialDuration
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Animations.expressiveFastSpatialCurve
    }

    // Blends smoothly from 0.35x heavy pull -> 1.0x 1:1 finger tracking via detachBridge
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

    // Neighbors follow slightly during Stage 1 tension, then chill back to 0 once detached!
    readonly property real targetNeighborPullX: {
        if (!parentList || parentList.activeDragIndex === -1 || parentList.activeDragIndex === rowIndex) {
            return 0;
        }
        if (parentList.activeDragDetached) {
            return 0; // Chill back once the pulled card clicks free
        }
        if (Math.abs(parentList.activeDragIndex - rowIndex) === 1) {
            return Math.max(-Properties.unionMargin, Math.min(Properties.unionMargin, parentList.activeDragOffset * 0.14));
        }
        return 0;
    }

    property real animatedNeighborX: targetNeighborPullX
    Behavior on animatedNeighborX {
        NumberAnimation {
            duration: Animations.expressiveFastSpatialDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.expressiveFastSpatialCurve
        }
    }

    // Corner morph factor: 0.0 -> 0.35 during heavy pull, snaps to 1.0 on "click"
    readonly property real selfCornerMorph: isDetached ? 1.0 : (preDetentProgress * 0.35)
    readonly property real neighborCornerMorph: {
        if (!parentList || parentList.activeDragIndex === -1 || parentList.activeDragIndex === rowIndex) {
            return 0.0;
        }
        if (Math.abs(parentList.activeDragIndex - rowIndex) === 1) {
            return parentList.activeDragDetached ? 1.0 : (parentList.activePreDetentProgress * 0.35);
        }
        return 0.0;
    }

    readonly property real topEdgeMorph: {
        if (rowIndex === 0) return 1.0;
        if (parentList && parentList.activeDragIndex === rowIndex - 1) {
            return Math.max(selfCornerMorph, neighborCornerMorph);
        }
        return selfCornerMorph;
    }

    readonly property real bottomEdgeMorph: {
        if (rowIndex === count - 1) return 1.0;
        if (parentList && parentList.activeDragIndex === rowIndex + 1) {
            return Math.max(selfCornerMorph, neighborCornerMorph);
        }
        return selfCornerMorph;
    }

    topLeftRadius: innerRadius + (outerRadius - innerRadius) * topEdgeMorph
    topRightRadius: topLeftRadius
    bottomLeftRadius: innerRadius + (outerRadius - innerRadius) * bottomEdgeMorph
    bottomRightRadius: bottomLeftRadius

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

    function finishDrag(triggerAction) {
        const finalX = itemRoot.selfDragX;
        const wasDragging = itemRoot.isDragging;
        const wasDetached = itemRoot.isDetached;

        itemRoot.isDragging = false;
        itemRoot.isDetached = false;
        itemRoot.rawDragX = 0;

        const dismissed = wasDragging && wasDetached && triggerAction && Math.abs(finalX) >= itemRoot.swipeThreshold;
        if (finalX !== 0 && !dismissed) {
            releaseReturnAnim.restart();
        }

        if (itemRoot.parentList && itemRoot.parentList.activeDragIndex === itemRoot.rowIndex) {
            itemRoot.parentList.activeDragIndex = -1;
            itemRoot.parentList.activeDragOffset = 0;
            itemRoot.parentList.activePreDetentProgress = 0;
            itemRoot.parentList.activeDragDetached = false;
        }

        if (wasDragging && wasDetached && triggerAction && Math.abs(finalX) >= itemRoot.swipeThreshold) {
            itemRoot.swiped(finalX > 0 ? 1 : -1);
        }
    }

    Component.onDestruction: {
        if (parentList && parentList.activeDragIndex === rowIndex) {
            parentList.activeDragIndex = -1;
            parentList.activeDragOffset = 0;
            parentList.activePreDetentProgress = 0;
            parentList.activeDragDetached = false;
        }
    }

    width: parent ? parent.width : Properties.popupWidth - (Properties.popupPadding * 2)
    height: Properties.popupItemHeight



    scale: (itemRoot.pressScale && mouseArea.pressed && !itemRoot.isDragging) ? 0.985 : 1.0
    opacity: (itemRoot.busy || itemRoot.blocked) ? 0.38 : 1.0

    Behavior on scale {
        NumberAnimation {
            duration: Animations.expressiveFastSpatialDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.expressiveFastSpatialCurve
        }
    }

    transform: Translate {
        x: itemRoot.selfDragX + itemRoot.animatedNeighborX
    }

    color: {
        if (itemRoot.busy) {
            return Qt.alpha(Colors.surfaceOn, 0.06);
        }
        if (itemRoot.active) {
            return mouseArea.containsMouse ? Qt.alpha(Colors.primary, 0.28) : Qt.alpha(Colors.primary, 0.18);
        }
        return mouseArea.containsMouse ? Qt.alpha(Colors.secondary, 0.20) : Qt.alpha(Colors.secondary, 0.10);
    }

    Behavior on color {
        ColorAnimation {
            duration: Animations.expressiveFastEffectsDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.expressiveFastEffectsCurve
        }
    }

    Ripple {
        id: ripple
        z: 5
        anchors.fill: parent
        rippleColor: itemRoot.active ? Qt.alpha(Colors.primary, 0.28) : Qt.alpha(Colors.surfaceOn, 0.22)
    }

    // Leading Circular Icon Badge

    Rectangle {
        id: iconBadge
        width: Properties.popupItemBadgeSize
        height: Properties.popupItemBadgeSize
        radius: height / 2
        anchors.left: parent.left
        anchors.leftMargin: Properties.popupItemPadding
        anchors.verticalCenter: parent.verticalCenter
        visible: !itemRoot.hideIcon

        readonly property string srcStr: itemRoot.iconSource.toString().toLowerCase()
        readonly property int qIdx: srcStr.indexOf("?")
        readonly property string basePath: qIdx >= 0 ? srcStr.substring(0, qIdx) : srcStr
        readonly property bool isPhoto: basePath.length > 0 && !basePath.endsWith(".svg")
        readonly property bool showPhoto: isPhoto && photoImg.status === Image.Ready

        color: {
            if (showPhoto || itemRoot.plainIcon) return "transparent";
            if (itemRoot.busy) return Qt.alpha(Colors.surfaceOn, 0.12);
            if (itemRoot.active) return Colors.primary;
            if (itemRoot.badgeColor.a > 0) return itemRoot.badgeColor;
            return Qt.alpha(Colors.secondary, 0.22);
        }

        Behavior on color {
            ColorAnimation {
                duration: Animations.expressiveFastEffectsDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveFastEffectsCurve
            }
        }

        Image {
            id: photoImg
            anchors.fill: parent
            visible: false
            smooth: true
            mipmap: true
            cache: false
            source: iconBadge.isPhoto ? itemRoot.iconSource : ""
        }

        Shape {
            id: photoShape
            anchors.fill: parent
            visible: iconBadge.showPhoto
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                readonly property real imgW: photoImg.implicitWidth
                readonly property real imgH: photoImg.implicitHeight
                readonly property real s: (imgW > 0 && imgH > 0)
                ? Math.max(photoShape.width / imgW, photoShape.height / imgH)
                : 1.0
                readonly property real tx: (photoShape.width - imgW * s) * 0.5
                readonly property real ty: (photoShape.height - imgH * s) * 0.5

                strokeWidth: 0
                strokeColor: "transparent"
                fillItem: photoImg
                fillTransform: Qt.matrix4x4(
                    s, 0, 0, tx,
                    0, s, 0, ty,
                    0, 0, 1, 0,
                    0, 0, 0, 1
                )
                startX: iconBadge.width
                startY: iconBadge.height / 2

                PathAngleArc {
                    centerX: iconBadge.width / 2
                    centerY: iconBadge.height / 2
                    radiusX: iconBadge.width / 2
                    radiusY: iconBadge.height / 2
                    startAngle: 0
                    sweepAngle: 360
                }
            }
        }

        Item {
            anchors.centerIn: parent
            width: Properties.popupIconSize
            height: Properties.popupIconSize
            visible: !iconBadge.showPhoto

            Image {
                id: badgeImg
                anchors.fill: parent
                visible: false
                sourceSize: Qt.size(width * 2, height * 2)
                source: (iconBadge.isPhoto || itemRoot.iconDelegate) ? "" : itemRoot.iconSource
            }

            Loader {
                anchors.fill: parent
                active: itemRoot.iconDelegate !== null
                sourceComponent: itemRoot.iconDelegate
            }

            MultiEffect {
                anchors.fill: badgeImg
                source: badgeImg
                visible: badgeImg.status === Image.Ready
                autoPaddingEnabled: false
                colorization: 1.0
                colorizationColor: {
                    if (itemRoot.busy) return Colors.outline;
                    if (itemRoot.active) return Colors.surface;
                    if (itemRoot.badgeIconColor.a > 0) return itemRoot.badgeIconColor;
                    return Colors.surfaceOn;
                }
            }

            Text {
                anchors.fill: parent
                visible: badgeImg.status !== Image.Ready && !itemRoot.iconDelegate
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: itemRoot.iconFallback
                color: {
                    if (itemRoot.busy) return Colors.outline;
                    if (itemRoot.active) return Colors.surface;
                    if (itemRoot.badgeIconColor.a > 0) return itemRoot.badgeIconColor;
                    return Colors.surfaceOn;
                }
                font.pixelSize: Properties.popupIconSize
            }
        }
    }
    // Optional Trailing Split Action Button

    Item {
        id: trailingActionBtn
        visible: itemRoot.trailingActionIconSource.toString().length > 0 || itemRoot.trailingActionFallback.length > 0
        width: visible ? Properties.popupItemBadgeSize + (Properties.popupItemPadding * 2) : 0
        height: parent.height
        anchors.right: parent.right
        z: 6

        Rectangle {
            width: Math.round(1 * Properties.displayScale)
            height: Math.round(28 * Properties.displayScale)
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            color: Colors.outlineVariant
        }

        Rectangle {
            id: actionCircleBox
            width: Properties.popupItemBadgeSize
            height: Properties.popupItemBadgeSize
            radius: width / 2
            anchors.centerIn: parent
            color: "transparent"

            Item {
                anchors.centerIn: parent
                width: Properties.popupIconSize
                height: Properties.popupIconSize

                Image {
                    id: actionImg
                    anchors.fill: parent
                    visible: false
                    sourceSize: Qt.size(width * 2, height * 2)
                    source: itemRoot.trailingActionIconSource
                }

                MultiEffect {
                    anchors.fill: actionImg
                    source: actionImg
                    visible: actionImg.status === Image.Ready
                    autoPaddingEnabled: false
                    colorization: 1.0
                    colorizationColor: Colors.primary
                }

                Text {
                    anchors.fill: parent
                    visible: actionImg.status !== Image.Ready
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: itemRoot.trailingActionFallback
                    color: Colors.primary
                    font.pixelSize: Properties.popupIconSize
                }
            }

            Ripple {
                id: actionRipple
                rippleColor: Qt.alpha(Colors.primary, 0.30)
            }

            MouseArea {
                id: actionMouse
                anchors.fill: parent
                preventStealing: true
                cursorShape: Qt.PointingHandCursor
                onPressed: (mouse) => actionRipple.burst(mouse.x, mouse.y)
                onClicked: itemRoot.trailingActionClicked()
            }
        }
    }
    // Optional Trailing M3RadioButton

    M3RadioButton {
        id: trailingRadio
        visible: itemRoot.showRadio
        anchors.right: trailingActionBtn.visible ? trailingActionBtn.left : parent.right
        anchors.rightMargin: Properties.popupItemPadding
        anchors.verticalCenter: parent.verticalCenter
        selected: itemRoot.radioSelected
        z: 6
        onClicked: itemRoot.clicked()
    }
    // Optional Trailing M3Checkbox

    M3Checkbox {
        id: trailingCheckbox
        visible: itemRoot.showCheckbox
        anchors.right: trailingRadio.visible
            ? trailingRadio.left
            : (trailingActionBtn.visible ? trailingActionBtn.left : parent.right)
        anchors.rightMargin: Properties.sys.grid.sm
        anchors.verticalCenter: parent.verticalCenter
        checked: itemRoot.checked
        enabled: !itemRoot.blocked && !itemRoot.busy
        z: 6
        onToggled: itemRoot.toggled()
    }

    // Optional Trailing M3Switch

    M3Switch {
        id: trailingSwitch
        visible: itemRoot.showSwitch
        anchors.right: trailingRadio.visible
        ? trailingRadio.left
        : (trailingActionBtn.visible ? trailingActionBtn.left : parent.right)
        anchors.rightMargin: Properties.popupItemPadding
        anchors.verticalCenter: parent.verticalCenter
        checked: itemRoot.checked
        z: 6
        onToggled: itemRoot.toggled()
    }
    // Optional ">" Chevron

    Item {
        id: chevronBadge
        visible: itemRoot.showChevron
        width: visible ? Math.round(18 * Properties.displayScale) : 0
        height: Math.round(18 * Properties.displayScale)
        anchors.right: trailingSwitch.visible
        ? trailingSwitch.left
        : (trailingCheckbox.visible
            ? trailingCheckbox.left
            : (trailingRadio.visible
                ? trailingRadio.left
                : (trailingActionBtn.visible ? trailingActionBtn.left : parent.right)))
        anchors.rightMargin: Properties.sys.grid.md
        anchors.verticalCenter: parent.verticalCenter

        Image {
            id: chevImg
            anchors.fill: parent
            visible: false
            sourceSize: Qt.size(width * 2, height * 2)
            source: Qt.resolvedUrl("../icons/" + ("chevron_right_24dp.svg"))
        }

        MultiEffect {
            anchors.fill: chevImg
            source: chevImg
            visible: chevImg.status === Image.Ready
            autoPaddingEnabled: false
            colorization: 1.0
            colorizationColor: Colors.outline
        }

        Text {
            anchors.fill: parent
            visible: chevImg.status !== Image.Ready
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            text: "\u203A"
            color: Colors.outline
            font.pixelSize: Math.round(18 * Properties.fontScale)
        }
    }
    // Optional Trailing Icon (e.g., Lock icon)

    Item {
        id: trailingBadge
        visible: itemRoot.trailingIconSource.toString().length > 0
        width: visible ? Properties.popupIconSize : 0
        height: Properties.popupIconSize
        anchors.right: chevronBadge.visible
        ? chevronBadge.left
        : (trailingSwitch.visible
            ? trailingSwitch.left
            : (trailingCheckbox.visible
                ? trailingCheckbox.left
                : (trailingRadio.visible
                    ? trailingRadio.left
                    : (trailingActionBtn.visible ? trailingActionBtn.left : parent.right))))
        anchors.rightMargin: trailingCheckbox.visible
            ? Properties.sys.grid.xs
            : (trailingSwitch.visible || trailingRadio.visible || trailingActionBtn.visible ? Properties.sys.grid.sm : 22)
        anchors.verticalCenter: parent.verticalCenter

        Image {
            id: trailingImg
            anchors.fill: parent
            visible: false
            sourceSize: Qt.size(width * 2, height * 2)
            source: itemRoot.trailingIconSource
        }

        MultiEffect {
            anchors.fill: trailingImg
            source: trailingImg
            visible: trailingImg.status === Image.Ready
            autoPaddingEnabled: false
            colorization: 1.0
            colorizationColor: itemRoot.busy ? Colors.outline : (itemRoot.active ? Colors.primary : Colors.outline)
        }
    }
    // Title & Subtitle

    Column {
        anchors.left: itemRoot.hideIcon ? parent.left : iconBadge.right
        anchors.leftMargin: itemRoot.hideIcon ? Properties.popupItemPadding + Properties.unionSpacing : Properties.popupItemPadding
        anchors.right: trailingBadge.visible
        ? trailingBadge.left
        : (chevronBadge.visible
            ? chevronBadge.left
            : (trailingSwitch.visible
                ? trailingSwitch.left
                : (trailingCheckbox.visible
                    ? trailingCheckbox.left
                    : (trailingRadio.visible
                        ? trailingRadio.left
                        : (trailingActionBtn.visible ? trailingActionBtn.left : parent.right)))))
        anchors.rightMargin: Properties.popupItemPadding
        anchors.verticalCenter: parent.verticalCenter
        opacity: itemRoot.busy ? 0.6 : 1.0

        Behavior on opacity {
            NumberAnimation {
                duration: Animations.expressiveFastEffectsDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveFastEffectsCurve
            }
        }

        Text {
            width: parent.width
            text: itemRoot.title
            color: itemRoot.busy ? Colors.outline : Colors.surfaceOn
            font.pixelSize: Properties.fontBodySmall
            font.weight: Font.Medium
            elide: Text.ElideRight
        }

        Text {
            width: parent.width
            visible: text.length > 0
            text: itemRoot.subtitle
            color: itemRoot.active && !itemRoot.busy ? Colors.primary : Colors.outline
            font.pixelSize: Properties.fontLabelSmall
            elide: Text.ElideRight
        }
    }

    MouseArea {
        id: mouseArea
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: trailingActionBtn.visible ? trailingActionBtn.left : parent.right
        enabled: !itemRoot.busy && !itemRoot.blocked
        hoverEnabled: !itemRoot.busy
        preventStealing: itemRoot.isDragging
        cursorShape: itemRoot.isDragging ? Qt.ClosedHandCursor : (itemRoot.busy || itemRoot.blocked ? Qt.ArrowCursor : Qt.PointingHandCursor)
        property real pressX: 0
        property real pressY: 0
        property bool holdTriggered: false

        Timer {
            id: holdTimer
            interval: 500
            onTriggered: {
                if (mouseArea.pressed && !itemRoot.isDragging && !itemRoot.busy) {
                    mouseArea.holdTriggered = true;
                    itemRoot.pressAndHold();
                }
            }
        }
        onPressed: (mouse) => {
            if (itemRoot.busy) return;
            const ref = itemRoot.parentList || itemRoot.parent;
            const pos = mapToItem(ref, mouse.x, mouse.y);
            pressX = pos.x;
            pressY = pos.y;
            itemRoot.isDragging = false;
            releaseReturnAnim.stop();
            holdTriggered = false;
            holdTimer.restart();
            ripple.burst(mouse.x, mouse.y);
        }
        onPositionChanged: (mouse) => {
            if (!pressed || !itemRoot.swipeable || itemRoot.busy) return;
            const ref = itemRoot.parentList || itemRoot.parent;
            const pos = mapToItem(ref, mouse.x, mouse.y);
            const dx = pos.x - pressX;
            const dy = pos.y - pressY;
            if (!itemRoot.isDragging) {
                if (Math.abs(dx) > Properties.unionSpacing && Math.abs(dx) >= Math.abs(dy)) {
                    holdTimer.stop();
                    itemRoot.isDragging = true;
                    if (itemRoot.parentList) {
                        itemRoot.parentList.activeDragIndex = itemRoot.rowIndex;
                    }
                } else {
                    return;
                }
            }
            const maxPull = itemRoot.width * 0.45;
            const clamped = Math.max(-maxPull, Math.min(maxPull, dx));
            itemRoot.rawDragX = clamped;

            if (!itemRoot.isDetached && Math.abs(clamped) >= itemRoot.detentThreshold) {
                itemRoot.isDetached = true;
            } else if (itemRoot.isDetached && Math.abs(clamped) < itemRoot.detentThreshold * 0.65) {
                itemRoot.isDetached = false;
            }

            if (itemRoot.parentList) {
                itemRoot.parentList.activeDragOffset = itemRoot.selfDragX;
                itemRoot.parentList.activePreDetentProgress = itemRoot.preDetentProgress;
                itemRoot.parentList.activeDragDetached = itemRoot.isDetached;
            }
        }
        onReleased: {
            holdTimer.stop();
            const wasDragging = itemRoot.isDragging;
            const wasHeld = holdTriggered;
            holdTriggered = false;
            itemRoot.finishDrag(true);
            if (!wasDragging && !wasHeld && !itemRoot.busy && !itemRoot.blocked && containsMouse) {
                itemRoot.clicked();
            }
        }
        onCanceled: {
            holdTimer.stop();
            holdTriggered = false;
            itemRoot.finishDrag(false);
        }
    }
}
