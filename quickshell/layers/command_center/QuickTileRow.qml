// layers/command_center/QuickTileRow.qml
import QtQuick
import "../.."
import "../../config"

Item {
    id: rowGroup

    property int totalColumns: 6
    property real spacing: Properties.unionPadding
    property real rowHeight: Properties.sys.grid.unit64 + Properties.sys.grid.micro
    property bool editMode: false
    property int activeIndex: -1
    property int lastActiveIndex: -1
    property var tiles: []
    property var connectedItems: []

    implicitHeight: rowHeight

    onActiveIndexChanged: {
        if (activeIndex !== -1) {
            lastActiveIndex = activeIndex;
        }
    }

    property real animProgress: activeIndex !== -1 ? 1.0 : 0.0
    Behavior on animProgress {
        NumberAnimation {
            duration: Animations.expressiveFastSpatialDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.expressiveFastSpatialCurve
        }
    }

    function updatePressedState() {
        let found = -1;
        for (let i = 0; i < tiles.length; ++i) {
            const t = tiles[i];
            const span = (t && t.tileSpan !== undefined) ? t.tileSpan : 1;
            if (t && t.visible && span <= 1 && t.pressed) {
                found = i;
                break;
            }
        }
        activeIndex = found;
    }

    function baseWidthFor(tile) {
        const gaps = Math.max(0, totalColumns - 1) * spacing;
        const unitW = Math.max(0, width - gaps) / totalColumns;
        const span = tile.tileSpan !== undefined ? tile.tileSpan : 1;
        return (unitW * span) + (spacing * Math.max(0, span - 1));
    }

    function calculateDelta(index) {
        if (editMode) return 0;
        const target = activeIndex !== -1 ? activeIndex : lastActiveIndex;
        const count = tiles.length;
        if (target === -1 || target >= count || count <= 1) return 0;

        const activeTile = tiles[target];
        if (!activeTile || !activeTile.visible) return 0;
        const span = activeTile.tileSpan !== undefined ? activeTile.tileSpan : 1;
        if (span > 1) return 0;

        const neighbors = [];
        if (target > 0 && tiles[target - 1] && tiles[target - 1].visible) {
            neighbors.push(target - 1);
        }
        if (target < count - 1 && tiles[target + 1] && tiles[target + 1].visible) {
            neighbors.push(target + 1);
        }
        if (neighbors.length === 0) return 0;

        let expandPx = baseWidthFor(activeTile) * (Properties.expandButtonAmount * 0.75);
        let maxShrinkPerNeighbor = Infinity;
        for (let i = 0; i < neighbors.length; ++i) {
            maxShrinkPerNeighbor = Math.min(maxShrinkPerNeighbor, baseWidthFor(tiles[neighbors[i]]) * 0.32);
        }
        expandPx = Math.min(expandPx, maxShrinkPerNeighbor * neighbors.length);

        if (target === index) return expandPx;
        if (neighbors.indexOf(index) !== -1) return -(expandPx / neighbors.length);
        return 0;
    }

    function rebuildTileBindings() {
        const items = [];
        for (let i = 0; i < children.length; ++i) {
            const child = children[i];
            if (child && child.width !== undefined && child.height !== undefined && ("pressed" in child)) {
                items.push(child);
            }
        }
        rowGroup.tiles = items;

        for (let i = 0; i < items.length; ++i) {
            const item = items[i];
            const idx = i;

            if (rowGroup.connectedItems.indexOf(item) === -1 && item.pressedChanged && typeof item.pressedChanged.connect === "function") {
                rowGroup.connectedItems.push(item);
                item.pressedChanged.connect(rowGroup.updatePressedState);
            }
            item.height = Qt.binding(function() { return rowGroup.height; });

            item.width = Qt.binding(function() {
                if (!item.visible) return 0;
                const liveDragW = (item.dragResizeWidth !== undefined && item.dragResizeWidth > 0)
                    ? item.dragResizeWidth
                    : -1;
                if (liveDragW > 0) return liveDragW;
                return Math.max(0, rowGroup.baseWidthFor(item) + (rowGroup.calculateDelta(idx) * rowGroup.animProgress));
            });

            item.x = Qt.binding(function() {
                if (idx === 0) return 0;
                const prev = rowGroup.tiles[idx - 1];
                if (!prev) return 0;
                return prev.x + (prev.visible ? prev.width + rowGroup.spacing : 0);
            });
        }
    }

    Component.onCompleted: rebuildTileBindings()
}
