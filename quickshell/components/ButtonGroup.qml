// ButtonGroup.qml
import QtQuick
import ".."
import "../config"


Item {
    id: group

    property real spacing: Properties.unionSpacing
    property int activeIndex: -1
    property int lastActiveIndex: -1
    property var pills: []

    onActiveIndexChanged: {
        if (activeIndex !== -1) {
            lastActiveIndex = activeIndex;
        }
    }

    // Shared animation progress.
    property real animProgress: activeIndex !== -1 ? 1.0 : 0.0
    Behavior on animProgress {
        NumberAnimation {
            duration: Animations.expressiveFastSpatialDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.expressiveFastSpatialCurve
        }
    }

    // Keep the group width fixed during animation.
    implicitHeight: Properties.pillHeight
    implicitWidth: {
        let total = 0;
        let visibleCount = 0;
        for (let i = 0; i < pills.length; i++) {
            if (pills[i].visible) {
                let base = ("baseWidth" in pills[i]) ? pills[i].baseWidth : pills[i].implicitWidth;
                total += base;
                visibleCount++;
            }
        }
        return total + Math.max(0, visibleCount - 1) * spacing;
    }

    Component.onCompleted: {
        let items = [];
        for (let i = 0; i < children.length; i++) {
            let child = children[i];
            if (child && child.width !== undefined && child.height !== undefined) {
                items.push(child);
            }
        }
        group.pills = items;

        for (let i = 0; i < items.length; i++) {
            let item = items[i];
            let idx = i;

            if ("inButtonGroup" in item) {
                item.inButtonGroup = true;
            }

            item.height = Qt.binding(function() { return group.height; });

            // Preserve sub-pixel widths.
            item.width = Qt.binding(function() {
                if (!item.visible) return 0;
                let base = ("baseWidth" in item) ? item.baseWidth : item.implicitWidth;
                return base + (group.calculateDelta(idx) * group.animProgress);
            });

            // Position each button right after the previous button
            item.x = Qt.binding(function() {
                if (idx === 0) return 0;
                let prev = group.pills[idx - 1];
                return prev.x + (prev.visible ? prev.width + group.spacing : 0);
            });
        }
    }

    function calculateDelta(index) {
        let target = activeIndex !== -1 ? activeIndex : lastActiveIndex;
        let count = pills.length;
        if (target === -1 || target >= count || count <= 1) return 0;

        let activeItem = pills[target];
        // Prefer collapsedWidth when available.
        let activeBase = ("collapsedWidth" in activeItem) ? activeItem.collapsedWidth
                    : (("baseWidth" in activeItem) ? activeItem.baseWidth : activeItem.implicitWidth);
        let expandPx = activeBase * Properties.expandButtonAmount;

        let isEdge = (target === 0 || target === count - 1);
        let neighborCount = isEdge ? 1 : 2;

        // Keep neighboring buttons above 55% of their resting width.
        let maxShrinkPerNeighbor = Infinity;
        for (let i = 0; i < count; i++) {
            if (Math.abs(target - i) === 1 && pills[i].visible) {
                let nBase = ("baseWidth" in pills[i]) ? pills[i].baseWidth : pills[i].implicitWidth;
                maxShrinkPerNeighbor = Math.min(maxShrinkPerNeighbor, nBase * 0.45);
            }
        }
        expandPx = Math.min(expandPx, maxShrinkPerNeighbor * neighborCount);

        if (target === index) return expandPx;

        if (Math.abs(target - index) === 1) {
            return -(expandPx / neighborCount);
        }
        return 0;
    }
}
