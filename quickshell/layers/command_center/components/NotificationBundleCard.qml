// layers/command_center/components/NotificationBundleCard.qml

import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import "../../.."
import "../../../config"
import "../../../components"
import "../../../M3"
import "../../../services"

Item {
    id: bundleRoot

    required property var bundleData
    required property int rowIndex
    required property int groupCount
    required property Component itemDelegate
    required property var shadeRoot

    readonly property string bundleKey: (bundleData && bundleData.key) ? bundleData.key : ""
    readonly property bool bundleExpanded: shadeRoot ? shadeRoot.isBundleExpanded(bundleKey) : false
    property real bundleAnim: bundleExpanded ? 1.0 : 0.0

    readonly property var bundleItems: (bundleData && bundleData.items) ? bundleData.items : []
    readonly property var lead: bundleData ? bundleData.leadItem : null
    readonly property string appName: (bundleData && bundleData.appName) ? bundleData.appName : "App"

    readonly property real outerRadius: Properties.popupItemOuterRadius
    readonly property real innerRadius: Properties.popupItemInnerRadius
    property var groupCol: null

    readonly property real selfCornerMorph: groupCol && groupCol.activeDragIndex === rowIndex
    ? (groupCol.activeDragDetached ? 1.0 : groupCol.activePreDetentProgress * 0.35) : 0.0
    readonly property real neighborCornerMorph: groupCol && groupCol.activeDragIndex !== -1
    && Math.abs(groupCol.activeDragIndex - rowIndex) === 1
    ? (groupCol.activeDragDetached ? 1.0 : groupCol.activePreDetentProgress * 0.35) : 0.0
    readonly property real topEdgeMorph: rowIndex === 0 ? 1.0
    : (groupCol && groupCol.activeDragIndex === rowIndex - 1 ? Math.max(selfCornerMorph, neighborCornerMorph) : selfCornerMorph)
    readonly property real bottomEdgeMorph: rowIndex === groupCount - 1 ? 1.0
    : (groupCol && groupCol.activeDragIndex === rowIndex + 1 ? Math.max(selfCornerMorph, neighborCornerMorph) : selfCornerMorph)

    // Swipe-to-dismiss state for collapsed bundle

    property bool isDragging: false
    property real dragX: 0
    property bool dismissing: false
    property real dismissSlideX: 0
    property real dismissHeightScale: 1.0
    visible: !(dismissing && dismissHeightScale <= 0.001)

    onBundleKeyChanged: {
        if (dismissOutAnim.running) dismissOutAnim.stop();
        dismissing = false;
        dismissSlideX = 0;
        dismissHeightScale = 1.0;
        isDragging = false;
        dragX = 0;
    }
    readonly property real swipeThreshold: width * 0.36

    SequentialAnimation {
        id: dismissOutAnim
        ParallelAnimation {
            NumberAnimation {
                target: bundleRoot
                property: "dismissSlideX"
                duration: Animations.expressiveFastEffectsDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveFastEffectsCurve
            }
            NumberAnimation {
                target: bundleRoot
                property: "dismissHeightScale"
                to: 0.0
                duration: Animations.expressiveFastSpatialDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.standardFastSpatialCurve
            }
        }
        ScriptAction {
            script: {
                if (bundleRoot.dismissing) {
                    NotificationService.dismissGroupFromShade(bundleRoot.bundleItems);
                }
            }
        }
    }

    Behavior on bundleAnim {
        NumberAnimation {
            duration: Animations.expressiveFastSpatialDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.expressiveFastSpatialCurve
        }
    }

    Behavior on dragX {
        enabled: !bundleRoot.isDragging

        NumberAnimation {
            duration: Animations.expressiveFastSpatialDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.expressiveFastSpatialCurve
        }
    }

    FontLoader {
        id: googleSansFlex
        source: "../../../fonts/GoogleSansFlex.ttf"
    }

    readonly property real rowGap: Math.round(3 * Properties.displayScale)
    readonly property real collapsedBodyH: Math.max(0, previewCol.implicitHeight - Math.round(12 * Properties.displayScale))
    readonly property real expandedBodyH: expandedList.implicitHeight + rowGap
    readonly property real interpolatedHeight: headerRow.height
    + (collapsedBodyH * (1.0 - bundleAnim))
    + (expandedBodyH * bundleAnim)

    implicitHeight: Math.max(headerRow.height, interpolatedHeight)
    height: implicitHeight * dismissHeightScale

    Rectangle {
        id: cardContainer
        width: parent.width
        height: bundleRoot.height
        topLeftRadius: bundleRoot.innerRadius + (bundleRoot.outerRadius - bundleRoot.innerRadius) * bundleRoot.topEdgeMorph
        topRightRadius: topLeftRadius
        bottomLeftRadius: bundleRoot.innerRadius + (bundleRoot.outerRadius - bundleRoot.innerRadius) * bundleRoot.bottomEdgeMorph
        bottomRightRadius: bottomLeftRadius
        color: {
            const base = headerMouse.containsMouse && !bundleRoot.bundleExpanded
                ? Qt.tint(Qt.alpha(Colors.surfaceContainerHigh, Properties.transparency), Qt.alpha(Colors.surfaceOn, 0.06))
                : Qt.alpha(Colors.surfaceContainerHigh, Properties.transparency);
            return Qt.rgba(base.r, base.g, base.b, base.a * Math.min(1.0, (1.0 - bundleRoot.bundleAnim) * 2.5));
        }
        readonly property real totalTranslateX: bundleRoot.dismissing ? bundleRoot.dismissSlideX : bundleRoot.dragX
        opacity: Math.max(0.0, 1.0 - Math.abs(totalTranslateX) / Math.max(1, width * 0.85)) * bundleRoot.dismissHeightScale
        clip: !bundleRoot.bundleExpanded || bundleRoot.bundleAnim < 0.999
        transform: Translate {
            x: cardContainer.totalTranslateX
        }

        Item {
            id: headerRow
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: Math.round(62 * Properties.displayScale)
            z: 2

            Rectangle {
                anchors.fill: parent
                topLeftRadius: bundleRoot.innerRadius + (bundleRoot.outerRadius - bundleRoot.innerRadius) * bundleRoot.topEdgeMorph
                topRightRadius: topLeftRadius
                bottomLeftRadius: bundleRoot.innerRadius
                bottomRightRadius: bottomLeftRadius
                color: headerMouse.containsMouse
                    ? Qt.tint(Qt.alpha(Colors.surfaceContainerHigh, Properties.transparency), Qt.alpha(Colors.surfaceOn, 0.06))
                    : Qt.alpha(Colors.surfaceContainerHigh, Properties.transparency)
                opacity: Math.min(1.0, bundleRoot.bundleAnim * 2.5)
            }

            MouseArea {
                id: headerMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: bundleRoot.isDragging ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                property real pressX: 0
                property real pressY: 0

                onPressed: (m) => {
                    const pos = mapToItem(bundleRoot, m.x, m.y);
                    pressX = pos.x;
                    pressY = pos.y;
                    bundleRoot.isDragging = false;
                }
                onPositionChanged: (m) => {
                    if (!pressed || bundleRoot.bundleExpanded) return;
                    const pos = mapToItem(bundleRoot, m.x, m.y);
                    const dx = pos.x - pressX;
                    if (!bundleRoot.isDragging) {
                        if (Math.abs(dx) > Properties.unionSpacing && Math.abs(dx) >= Math.abs(pos.y - pressY)) {
                            bundleRoot.isDragging = true;
                        } else {
                            return;
                        }
                    }
                    const maxPull = bundleRoot.width * 0.55;
                    bundleRoot.dragX = Math.max(-maxPull, Math.min(maxPull, dx));
                }
                onReleased: {
                    const wasDragging = bundleRoot.isDragging;
                    const finalX = bundleRoot.dragX;
                    bundleRoot.isDragging = false;
                    bundleRoot.dragX = 0;
                    if (wasDragging) {
                        if (Math.abs(finalX) >= bundleRoot.swipeThreshold && !bundleRoot.dismissing) {
                            bundleRoot.dismissing = true;
                            bundleRoot.dismissSlideX = finalX;
                            dismissOutAnim.animations[0].animations[0].to = (finalX >= 0 ? bundleRoot.width : -bundleRoot.width);
                            dismissOutAnim.restart();
                        }
                        return;
                    }
                    if (bundleRoot.shadeRoot) bundleRoot.shadeRoot.setBundleExpanded(bundleRoot.bundleKey, !bundleRoot.bundleExpanded);
                }
                onCanceled: {
                    bundleRoot.isDragging = false;
                    bundleRoot.dragX = 0;
                }
            }

            ClippingRectangle {
                id: bundleAppBadge
                x: Math.round(14 * Properties.displayScale)
                anchors.verticalCenter: parent.verticalCenter
                width: Math.round(40 * Properties.displayScale)
                height: width
                radius: width / 2
                color: bundleAppImg.visible ? "transparent" : Qt.alpha(Colors.primary, 0.16)

                readonly property string iconSrc: NotificationService.resolveAppIconSource(bundleRoot.lead)

                Image {
                    id: bundleAppImg
                    anchors.fill: parent
                    visible: bundleAppBadge.iconSrc.length > 0 && status === Image.Ready
                    source: bundleAppBadge.iconSrc
                    sourceSize: Qt.size(80, 80)
                    fillMode: Image.PreserveAspectCrop
                    smooth: true
                }

                Item {
                    anchors.centerIn: parent
                    width: Math.round(20 * Properties.displayScale)
                    height: width
                    visible: !bundleAppImg.visible

                    Image {
                        id: fallbackSvg
                        anchors.fill: parent
                        visible: false
                        sourceSize: Qt.size(40, 40)
                        source: NotificationService.resolveCategorySvg(bundleRoot.lead)
                    }

                    MultiEffect {
                        anchors.fill: fallbackSvg
                        source: fallbackSvg
                        autoPaddingEnabled: false
                        colorization: 1.0
                        colorizationColor: Colors.primary
                    }
                }
            }

            Text {
                anchors.left: bundleAppBadge.right
                anchors.leftMargin: Math.round(12 * Properties.displayScale)
                anchors.right: countPill.left
                anchors.rightMargin: Math.round(8 * Properties.displayScale)
                anchors.verticalCenter: parent.verticalCenter
                text: {
                    let rel = "";
                    if (bundleRoot.lead && bundleRoot.lead.timestamp) {
                        const diffMin = Math.max(0, Math.floor((NotificationService.nowMs - new Date(bundleRoot.lead.timestamp).getTime()) / 60000));
                        if (diffMin < 1) rel = " • now";
                        else if (diffMin < 60) rel = " • " + diffMin + "m";
                        else if (diffMin < 1440) rel = " • " + Math.floor(diffMin / 60) + "h";
                    }
                    return bundleRoot.appName + rel;
                }
                font.family: googleSansFlex.name
                font.pixelSize: Properties.fontLabelLarge
                font.weight: Font.Medium
                color: Colors.surfaceVariantOn
                elide: Text.ElideRight
            }

            Rectangle {
                id: countPill
                anchors.right: parent.right
                anchors.rightMargin: Math.round(14 * Properties.displayScale)
                anchors.verticalCenter: parent.verticalCenter
                height: Math.round(24 * Properties.displayScale)
                width: countPillRow.implicitWidth + Math.round(14 * Properties.displayScale)
                radius: height / 2
                color: headerMouse.containsMouse ? Colors.surfaceContainerHighest : Qt.alpha(Colors.surfaceOn, 0.10)

                Row {
                    id: countPillRow
                    anchors.centerIn: parent
                    spacing: 4

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: String(bundleRoot.bundleItems.length)
                        font.family: googleSansFlex.name
                        font.pixelSize: Properties.fontLabelSmall
                        font.weight: Font.Bold
                        color: Colors.surfaceOn
                    }

                    Item {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.round(14 * Properties.displayScale)
                        height: width

                        Image {
                            id: chevSvg
                            anchors.fill: parent
                            visible: false
                            sourceSize: Qt.size(28, 28)
                            source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("keyboard_arrow_down_24dp.svg"))
                        }

                        MultiEffect {
                            anchors.fill: chevSvg
                            source: chevSvg
                            visible: chevSvg.status === Image.Ready
                            autoPaddingEnabled: false
                            colorization: 1.0
                            colorizationColor: Colors.surfaceOn
                            rotation: bundleRoot.bundleAnim * 180
                        }
                    }
                }
            }
        }
        // Collapsed Preview

        Item {
            id: previewWrap
            anchors.top: headerRow.bottom
            anchors.topMargin: -Math.round(12 * Properties.displayScale)
            anchors.left: parent.left
            anchors.right: parent.right
            height: previewCol.implicitHeight
            opacity: Math.max(0.0, 1.0 - bundleRoot.bundleAnim * 2.4)
            visible: opacity > 0.01
            enabled: !bundleRoot.bundleExpanded

            Column {
                id: previewCol
                width: parent.width
                leftPadding: Math.round(66 * Properties.displayScale)
                rightPadding: Math.round(16 * Properties.displayScale)
                bottomPadding: Math.round(14 * Properties.displayScale)
                spacing: Math.round(3 * Properties.displayScale)

                Repeater {
                    id: previewRepeater
                    model: bundleRoot.bundleItems.slice(0, 2)

                    Row {
                        required property var modelData
                        width: previewCol.width - previewCol.leftPadding - previewCol.rightPadding
                        spacing: 6

                        Text {
                            id: boldSum
                            text: modelData.summary || modelData.appName || ""
                            font.family: googleSansFlex.name
                            font.pixelSize: Properties.fontBodySmall
                            font.weight: Font.Bold
                            color: Colors.surfaceOn
                            elide: Text.ElideRight
                            width: Math.min(implicitWidth, parent.width * 0.55)
                        }

                        Text {
                            visible: (modelData.body || "").length > 0
                            text: (modelData.body || "").replace(/\s+/g, " ")
                            font.family: googleSansFlex.name
                            font.pixelSize: Properties.fontBodySmall
                            color: Colors.surfaceVariantOn
                            elide: Text.ElideRight
                            width: Math.max(16, parent.width - boldSum.width - 6)
                        }
                    }
                }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: if (bundleRoot.shadeRoot) bundleRoot.shadeRoot.setBundleExpanded(bundleRoot.bundleKey, true)
            }
        }
        // Expanded State

        Column {
            id: expandedList
            anchors.top: headerRow.bottom
            anchors.topMargin: bundleRoot.rowGap * bundleRoot.bundleAnim
            anchors.left: parent.left
            anchors.right: parent.right
            spacing: bundleRoot.rowGap
            opacity: Math.max(0.0, (bundleRoot.bundleAnim - 0.15) / 0.85)
            visible: bundleRoot.bundleAnim > 0.01
            enabled: bundleRoot.bundleExpanded
            readonly property bool isBundleSubItem: true
            readonly property bool defaultExpanded: false
            readonly property int groupCount: bundleRoot.bundleItems.length
            property int activeDragIndex: -1
            property real activeDragOffset: 0
            property real activePreDetentProgress: 0
            property bool activeDragDetached: false

            Repeater {
                model: ScriptModel {
                    values: bundleRoot.bundleItems
                    objectProp: "id"
                }

                Item {
                    id: subRow
                    required property var modelData
                    required property int index
                    width: parent.width
                    height: subNotifLoader.item ? subNotifLoader.item.height : 0

                    Loader {
                        id: subNotifLoader
                        anchors.fill: parent
                        sourceComponent: bundleRoot.itemDelegate
                    }

                    Binding {
                        target: subNotifLoader.item
                        property: "modelData"
                        value: subRow.modelData || ({})
                        when: subNotifLoader.item !== null
                    }
                    Binding {
                        target: subNotifLoader.item
                        property: "index"
                        value: subRow.index
                        when: subNotifLoader.item !== null
                    }
                    Binding {
                        target: subNotifLoader.item
                        property: "groupColOverride"
                        value: expandedList
                        when: subNotifLoader.item !== null
                    }
                }
            }
        }
    }
}
