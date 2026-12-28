// services/WidgetService.qml
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../config"

Singleton {
    id: root

    readonly property string storagePath: Quickshell.shellDir + "/widgets.json"
    readonly property string widgetsDir: Quickshell.shellDir + "/widgets"

    readonly property int gridCols: 12
    readonly property int gridRows: 6
    property bool showDebugGrid: false

    // Active monitor where the picker / drag was initiated
    property var targetScreen: null
    readonly property string resolvedScreenName: {
        if (targetScreen && targetScreen.name) return targetScreen.name;
        if (Properties.desktopMenuScreen && Properties.desktopMenuScreen.name) return Properties.desktopMenuScreen.name;
        if (DisplayService.primaryMonitor && DisplayService.primaryMonitor.length > 0) return DisplayService.primaryMonitor;
        return Quickshell.screens.length > 0 ? Quickshell.screens[0].name : "";
    }

    property bool pickerOpen: false
    property string selectedCatalogId: ""

    // Floating config popup state
    property string configInstanceId: ""

    // Resize / Action selection state
    property string resizingInstanceId: ""
    property bool isResizingHandle: false
    property var resizePreviewRect: ({ col: 0, row: 0, cols: 2, rows: 2 })
    property var resizeRawRect: ({ x: 0, y: 0, width: 0, height: 0 })
    property bool resizePreviewValid: true

    // Move / New-widget drag state
    property bool isDragging: false
    property string draggingWidgetId: ""
    property string movingInstanceId: ""
    property string dragScreenName: ""
    property int dragCols: 2
    property int dragRows: 2
    property real dragScreenX: 0
    property real dragScreenY: 0
    property int hoverCol: -1
    property int hoverRow: -1
    property bool hoverValid: false
    property bool overRemoveZone: false

    // Snapshot of initial layout (for revert) + progressive working layout (for chaining pushes)
    property var dragBaselineWidgets: []
    property var dragWorkingWidgets: []
    property var dragSolvedWidgets: []

    // Anticipation nudge state while convincing a colliding widget to yield
    property int pendingPushCol: -1
    property int pendingPushRow: -1
    property var pendingNudgeMap: ({})
    property real convinceProgress: 0.0

    NumberAnimation {
        id: convinceCreepAnim
        target: root
        property: "convinceProgress"
        from: 0.0
        to: 1.0
        duration: 500
        easing.type: Easing.InOutQuad
    }

    Timer {
        id: pushConvinceTimer
        interval: 500
        repeat: false
        onTriggered: {
            if (!root.isDragging || root.overRemoveZone) return;
            if (root.pendingPushCol < 0 || root.pendingPushRow < 0) return;

            const solved = root.solvePushLayoutFrom(
                root.dragWorkingWidgets,
                root.pendingPushCol,
                root.pendingPushRow,
                root.dragCols,
                root.dragRows,
                root.movingInstanceId,
                root.dragScreenName
            );

            root.pendingNudgeMap = ({});
            root.convinceProgress = 0.0;
            root.hoverValid = solved.valid;
            if (solved.valid) {
                root.dragWorkingWidgets = root.cloneWidgets(solved.widgets);
                root.dragSolvedWidgets = root.cloneWidgets(solved.widgets);
            }
        }
    }

    // Auto-populated from // @widget headers in widgets/*.qml
    property var availableWidgets: []

    Process {
        id: scanWidgetsProc
        command: [
            "bash", "-c",
            'dir="$1"; [ -d "$dir" ] || exit 0; ' +
            'for f in "$dir"/*.qml; do ' +
            '  [ -f "$f" ] || continue; ' +
            '  if grep -q "^[[:space:]]*//[[:space:]]*@widget" "$f"; then ' +
            '    echo "===WIDGET_FILE==="; ' +
            '    echo "path:$f"; ' +
            '    head -n 30 "$f" | grep -E "^[[:space:]]*//[[:space:]]*@widget[[:space:]]+" | sed -E "s/^[[:space:]]*\\/\\/[[:space:]]*@widget[[:space:]]+//"; ' +
            '  fi; ' +
            'done',
            "--", root.widgetsDir
        ]

        property var linesBuffer: []

        stdout: SplitParser {
            onRead: line => {
                const trimmed = line.trim();
                if (trimmed.length > 0) {
                    scanWidgetsProc.linesBuffer.push(trimmed);
                }
            }
        }

        onExited: {
            const parsedList = [];
            let current = null;

            function finalizeCurrent() {
                if (!current || !current.path) return;
                const fileName = current.path.split("/").pop().replace(/\.qml$/i, "");
                const fallbackId = fileName.replace(/([a-z0-9])([A-Z])/g, "$1_$2").toLowerCase();

                parsedList.push({
                    id: current.id || fallbackId,
                    title: current.title || fileName,
                    category: current.category || "General",
                    icon: current.icon || "category_24dp.svg",
                    defaultCols: parseInt(current.defaultCols) || 2,
                    defaultRows: parseInt(current.defaultRows) || 2,
                    minCols: parseInt(current.minCols) || 1,
                    minRows: parseInt(current.minRows) || 1,
                    maxCols: parseInt(current.maxCols) || root.gridCols,
                    maxRows: parseInt(current.maxRows) || root.gridRows,
                    settingsPage: current.settingsPage || "system",
                    settingsSubPage: current.settingsSubPage || "main",
                    configView: current.configView || "",
                    configTitle: current.configTitle || current.title || "Configure",
                    description: current.description || "",
                    hiddenInPicker: current.hiddenInPicker === "true",
                    fileUrl: "file://" + current.path
                });
            }

            for (let i = 0; i < scanWidgetsProc.linesBuffer.length; ++i) {
                const row = scanWidgetsProc.linesBuffer[i];
                if (row === "===WIDGET_FILE===") {
                    finalizeCurrent();
                    current = {};
                    continue;
                }
                if (!current) continue;
                const sepIdx = row.indexOf(":");
                if (sepIdx > 0) {
                    const key = row.substring(0, sepIdx).trim();
                    const val = row.substring(sepIdx + 1).trim();
                    current[key] = val;
                }
            }
            finalizeCurrent();

            scanWidgetsProc.linesBuffer = [];
            root.availableWidgets = parsedList;
        }
    }

    function refreshWidgets() {
        scanWidgetsProc.linesBuffer = [];
        scanWidgetsProc.running = true;
    }

    // [{ instanceId, widgetId, screenName, col, row, cols, rows }]
    property var placedWidgets: []
    property bool _loaded: false

    FileView {
        id: storageFile
        path: root.storagePath
        blockLoading: true
    }

    Timer {
        id: saveDebounce
        interval: 200
        onTriggered: {
            storageFile.setText(JSON.stringify(root.placedWidgets, null, 2));
        }
    }

    function scheduleSave() {
        if (!_loaded) return;
        saveDebounce.restart();
    }

    Component.onCompleted: {
        try {
            const raw = storageFile.text().trim();
            if (raw.length > 0) {
                const parsed = JSON.parse(raw);
                if (Array.isArray(parsed)) {
                    placedWidgets = parsed.filter(w => w && w.instanceId && w.widgetId);
                }
            }
        } catch (e) {}
        _loaded = true;
        refreshWidgets();
    }

    function cloneWidgets(list) {
        return list.map(w => ({
            instanceId: w.instanceId,
            widgetId: w.widgetId,
            screenName: w.screenName,
            col: w.col,
            row: w.row,
            cols: w.cols,
            rows: w.rows,
            config: w.config ? Object.assign({}, w.config) : ({})
        }));
    }

    function openWidgetConfig(instanceId) {
        const target = placedWidgets.find(w => w.instanceId === instanceId);
        if (!target) return;
        const def = getWidgetDef(target.widgetId);
        if (!def || !def.configView || def.configView.length === 0) return;
        cancelDrag();
        resizingInstanceId = "";
        isResizingHandle = false;
        configInstanceId = instanceId;
    }

    function closeWidgetConfig() {
        configInstanceId = "";
    }

    function updateWidgetConfig(instanceId, patch) {
        if (!instanceId || !patch) return;
        let changed = false;
        const next = placedWidgets.map(w => {
            if (w.instanceId !== instanceId) return w;
            changed = true;
            return Object.assign({}, w, { config: Object.assign({}, w.config || {}, patch) });
        });
        if (changed) {
            placedWidgets = next;
            scheduleSave();
        }
    }

    function swapWidgetType(instanceId, nextWidgetId) {
        if (!instanceId || !nextWidgetId) return;
        let changed = false;
        const next = placedWidgets.map(w => {
            if (w.instanceId !== instanceId || w.widgetId === nextWidgetId) return w;
            changed = true;
            return {
                instanceId: w.instanceId,
                widgetId: nextWidgetId,
                screenName: w.screenName,
                col: w.col,
                row: w.row,
                cols: w.cols,
                rows: w.rows,
                config: w.config ? Object.assign({}, w.config) : ({})
            };
        });
        if (changed) {
            placedWidgets = next;
            scheduleSave();
            if (!getWidgetDef(nextWidgetId)) {
                refreshWidgets();
            }
        }
    }

    function widgetsForScreen(screenName) {
        const fallback = resolvedScreenName;
        return placedWidgets.filter(w => (w.screenName || fallback) === screenName);
    }

    function resolvedSlotFor(widgetData) {
        if (!widgetData) return { col: 0, row: 0, cols: 2, rows: 2 };
        if (isResizingHandle && resizingInstanceId === widgetData.instanceId) {
            return resizePreviewRect;
        }
        if ((isDragging || isResizingHandle) && dragSolvedWidgets.length > 0) {
            for (let i = 0; i < dragSolvedWidgets.length; ++i) {
                if (dragSolvedWidgets[i].instanceId === widgetData.instanceId) {
                    return dragSolvedWidgets[i];
                }
            }
        }
        return widgetData;
    }

    function nudgeOffsetFor(instanceId) {
        if (!isDragging || convinceProgress <= 0.001) return Qt.point(0, 0);
        const vec = pendingNudgeMap[instanceId];
        if (!vec) return Qt.point(0, 0);
        return Qt.point(vec.dx * convinceProgress, vec.dy * convinceProgress);
    }

    // --- Picker Controls ---

    function openPicker(screenObj) {
        if (screenObj) {
            targetScreen = screenObj;
        } else if (Properties.desktopMenuScreen) {
            targetScreen = Properties.desktopMenuScreen;
        }
        clearResizeSelection();
        selectedCatalogId = "";
        cancelDrag();
        pickerOpen = true;
    }

    function closePicker() {
        pickerOpen = false;
        selectedCatalogId = "";
    }

    function togglePicker(screenObj) {
        if (pickerOpen) closePicker();
        else openPicker(screenObj);
    }

    // --- Resize / Action Frame Controls ---

    function selectForResize(instanceId) {
        const target = placedWidgets.find(w => w.instanceId === instanceId);
        if (!target) return;
        cancelDrag();
        resizingInstanceId = instanceId;
        isResizingHandle = false;
        resizePreviewRect = {
            col: target.col,
            row: target.row,
            cols: target.cols,
rows: target.rows
};
resizePreviewValid = true;
}
function clearResizeSelection() {
resizingInstanceId = "";
isResizingHandle = false;
dragSolvedWidgets = [];
dragBaselineWidgets = [];
}
function beginHandleResize(instanceId) {
const target = placedWidgets.find(w => w.instanceId === instanceId);
if (!target) return;
resizingInstanceId = instanceId;
isResizingHandle = true;
dragBaselineWidgets = cloneWidgets(placedWidgets);
dragSolvedWidgets = cloneWidgets(placedWidgets);
resizePreviewRect = {
col: target.col,
row: target.row,
cols: target.cols,
rows: target.rows
};
resizePreviewValid = true;
}
function updateHandleResize(instanceId, newCol, newRow, newCols, newRows) {
const target = placedWidgets.find(w => w.instanceId === instanceId);
if (!target) return;
if (resizePreviewRect.col === newCol &&
resizePreviewRect.row === newRow &&
resizePreviewRect.cols === newCols &&
resizePreviewRect.rows === newRows) {
return;
}
const mon = target.screenName || resolvedScreenName;
resizePreviewRect = {
col: newCol,
row: newRow,
cols: newCols,
rows: newRows
};
const solved = solvePushLayoutFrom(
dragBaselineWidgets, newCol, newRow, newCols, newRows, instanceId, mon
);
resizePreviewValid = solved.valid;
if (solved.valid) {
dragSolvedWidgets = solved.widgets;
} else {
dragSolvedWidgets = cloneWidgets(dragBaselineWidgets);
}
}
function commitHandleResize() {
if (!isResizingHandle || resizingInstanceId === "") return;
if (resizePreviewValid) {
const committed = cloneWidgets(dragSolvedWidgets);
for (let i = 0; i < committed.length; ++i) {
if (committed[i].instanceId === resizingInstanceId) {
committed[i].col = resizePreviewRect.col;
committed[i].row = resizePreviewRect.row;
committed[i].cols = resizePreviewRect.cols;
committed[i].rows = resizePreviewRect.rows;
break;
}
}
placedWidgets = committed;
scheduleSave();
}
isResizingHandle = false;
dragBaselineWidgets = [];
dragSolvedWidgets = [];
}
// --- Catalog & Grid Helpers ---
function getWidgetDef(widgetId) {
for (let i = 0; i < availableWidgets.length; ++i) {
if (availableWidgets[i].id === widgetId) {
return availableWidgets[i];
}
}
return null;
}
function rectsOverlap(c1, r1, w1, h1, c2, r2, w2, h2) {
return c1 < (c2 + w2) && (c1 + w1) > c2 && r1 < (r2 + h2) && (r1 + h1) > r2;
}
function isFreeAgainstRects(col, row, cols, rows, occupiedRects) {
if (col < 0 || row < 0) return false;
if (col + cols > gridCols || row + rows > gridRows) return false;
for (let i = 0; i < occupiedRects.length; ++i) {
const o = occupiedRects[i];
if (rectsOverlap(col, row, cols, rows, o.col, o.row, o.cols, o.rows)) {
return false;
}
}
return true;
}
function isAreaFree(col, row, cols, rows, ignoreInstanceId, screenName) {
if (col < 0 || row < 0) return false;
if (col + cols > gridCols || row + rows > gridRows) return false;
const targetMon = screenName || resolvedScreenName;
const list = placedWidgets.filter(w => (w.screenName || resolvedScreenName) === targetMon);
for (let i = 0; i < list.length; ++i) {
const w = list[i];
if (ignoreInstanceId && w.instanceId === ignoreInstanceId) continue;
if (rectsOverlap(col, row, cols, rows, w.col, w.row, w.cols, w.rows)) {
return false;
}
}
return true;
}
function findFirstFreeSlot(cols, rows, screenName) {
const targetMon = screenName || resolvedScreenName;
for (let r = 0; r <= gridRows - rows; ++r) {
for (let c = 0; c <= gridCols - cols; ++c) {
if (isAreaFree(c, r, cols, rows, "", targetMon)) {
return { col: c, row: r, found: true };
}
}
}
return { col: 0, row: 0, found: false };
}
function addWidgetAuto(widgetId) {
const def = getWidgetDef(widgetId);
if (!def) return false;
const targetMon = resolvedScreenName;
const slot = findFirstFreeSlot(def.defaultCols, def.defaultRows, targetMon);
if (!slot.found) return false;
placeWidgetAt(widgetId, slot.col, slot.row, def.defaultCols, def.defaultRows, targetMon);
closePicker();
return true;
}
function placeWidgetAt(widgetId, col, row, cols, rows, screenName) {
const def = getWidgetDef(widgetId);
if (!def) return;
const targetMon = screenName || dragScreenName || resolvedScreenName;
const wCols = cols || def.defaultCols;
const wRows = rows || def.defaultRows;
if (!isAreaFree(col, row, wCols, wRows, "", targetMon)) return;
const instance = {
instanceId: widgetId + "" + Date.now() + "" + Math.floor(Math.random() * 1000),
widgetId: widgetId,
screenName: targetMon,
col: col,
row: row,
cols: wCols,
rows: wRows
};
placedWidgets = placedWidgets.concat([instance]);
scheduleSave();
}
function removeWidget(instanceId) {
if (configInstanceId === instanceId) closeWidgetConfig();
if (resizingInstanceId === instanceId) {
clearResizeSelection();
}
const filtered = placedWidgets.filter(w => w.instanceId !== instanceId);
if (filtered.length !== placedWidgets.length) {
placedWidgets = filtered;
scheduleSave();
}
}
// --- Android/Pixel Chain-Reaction ("Piercing") Push-Aside Solver ---
function solvePushLayoutFrom(sourceState, targetCol, targetRow, cols, rows, ignoreInstanceId, screenName) {
const current = cloneWidgets(sourceState);
const otherScreenItems = [];
const screenItems = [];
let draggedItemCopy = null;
for (let i = 0; i < current.length; ++i) {
const w = current[i];
const mon = w.screenName || resolvedScreenName;
if (mon !== screenName) {
otherScreenItems.push(w);
} else if (ignoreInstanceId && w.instanceId === ignoreInstanceId) {
draggedItemCopy = w;
} else {
screenItems.push(w);
}
}
const lockedRects = [{ col: targetCol, row: targetRow, cols: cols, rows: rows }];
const settled = [];
const queue = [];
const nudges = ({});
const dragCenterC = targetCol + cols * 0.5;
const dragCenterR = targetRow + rows * 0.5;
const remaining = [];
for (let i = 0; i < screenItems.length; ++i) {
const w = screenItems[i];
if (rectsOverlap(targetCol, targetRow, cols, rows, w.col, w.row, w.cols, w.rows)) {
const ic = w.col + w.cols * 0.5;
const ir = w.row + w.rows * 0.5;
queue.push({
item: w,
pushDirC: ic >= dragCenterC ? 1 : -1,
pushDirR: ir >= dragCenterR ? 1 : -1
});
} else {
remaining.push(w);
}
}
if (queue.length === 0) {
return { valid: true, widgets: current, nudgeMap: ({}) };
}
while (queue.length > 0) {
queue.sort((a, b) => (b.item.cols * b.item.rows) - (a.item.cols * a.item.rows));
const entry = queue.shift();
const item = entry.item;
const candidates = [];
for (let r = 0; r <= gridRows - item.rows; ++r) {
for (let c = 0; c <= gridCols - item.cols; ++c) {
if (!isFreeAgainstRects(c, r, item.cols, item.rows, lockedRects)) continue;
const dc = c - item.col;
const dr = r - item.row;
const manhattan = Math.abs(dc) + Math.abs(dr);
let chainHits = 0;
for (let k = 0; k < remaining.length; ++k) {
if (rectsOverlap(c, r, item.cols, item.rows, remaining[k].col, remaining[k].row, remaining[k].cols, remaining[k].rows)) {
chainHits += 1;
}
}
const alignedBonus = ((dc * entry.pushDirC > 0) || (dr * entry.pushDirR > 0)) ? -0.35 : 0.0;
candidates.push({
col: c,
row: r,
cost: manhattan + (chainHits * 1.5) + alignedBonus
});
}
}
if (candidates.length === 0) {
return { valid: false, widgets: current, nudgeMap: ({}) };
}
candidates.sort((a, b) => a.cost - b.cost);
const best = candidates[0];
const rawDx = best.col - item.col;
const rawDy = best.row - item.row;
const len = Math.max(1, Math.hypot(rawDx, rawDy));
nudges[item.instanceId] = {
dx: (rawDx / len) * 18,
dy: (rawDy / len) * 18
};
const movedItem = {
instanceId: item.instanceId,
widgetId: item.widgetId,
screenName: item.screenName,
col: best.col,
row: best.row,
            cols: item.cols,
            rows: item.rows,
            config: item.config ? Object.assign({}, item.config) : ({})
        };
settled.push(movedItem);
lockedRects.push({ col: best.col, row: best.row, cols: item.cols, rows: item.rows });
const nextRemaining = [];
for (let k = 0; k < remaining.length; ++k) {
const rem = remaining[k];
if (rectsOverlap(best.col, best.row, item.cols, item.rows, rem.col, rem.row, rem.cols, rem.rows)) {
queue.push({
item: rem,
pushDirC: rawDx !== 0 ? (rawDx > 0 ? 1 : -1) : entry.pushDirC,
pushDirR: rawDy !== 0 ? (rawDy > 0 ? 1 : -1) : entry.pushDirR
});
} else {
nextRemaining.push(rem);
}
}
remaining.length = 0;
for (let k = 0; k < nextRemaining.length; ++k) {
remaining.push(nextRemaining[k]);
}
}
const finalScreenItems = (draggedItemCopy ? [draggedItemCopy] : [])
.concat(remaining)
.concat(settled);
return {
valid: true,
widgets: otherScreenItems.concat(finalScreenItems),
nudgeMap: nudges
};
}
function hasCollisionInWorking(targetCol, targetRow, cols, rows, ignoreInstanceId, screenName) {
const list = dragWorkingWidgets.filter(w => (w.screenName || resolvedScreenName) === screenName);
for (let i = 0; i < list.length; ++i) {
const w = list[i];
if (ignoreInstanceId && w.instanceId === ignoreInstanceId) continue;
if (rectsOverlap(targetCol, targetRow, cols, rows, w.col, w.row, w.cols, w.rows)) {
return true;
}
}
return false;
}
function resetConvinceState() {
pushConvinceTimer.stop();
convinceCreepAnim.stop();
convinceProgress = 0.0;
pendingPushCol = -1;
pendingPushRow = -1;
pendingNudgeMap = ({});
}
// --- Drag-to-Place Workflow ---
function startNewWidgetDrag(widgetId, screenX, screenY) {
const def = getWidgetDef(widgetId);
if (!def) return;
clearResizeSelection();
pickerOpen = false;
selectedCatalogId = "";
movingInstanceId = "";
draggingWidgetId = widgetId;
dragScreenName = resolvedScreenName;
dragCols = def.defaultCols;
dragRows = def.defaultRows;
dragScreenX = screenX;
dragScreenY = screenY;
dragBaselineWidgets = cloneWidgets(placedWidgets);
dragWorkingWidgets = cloneWidgets(placedWidgets);
dragSolvedWidgets = cloneWidgets(placedWidgets);
resetConvinceState();
hoverCol = -1;
hoverRow = -1;
hoverValid = false;
overRemoveZone = false;
isDragging = true;
}
function startMoveWidgetDrag(instanceId, screenX, screenY) {
const target = placedWidgets.find(w => w.instanceId === instanceId);
if (!target) return;
clearResizeSelection();
draggingWidgetId = target.widgetId;
movingInstanceId = instanceId;
dragScreenName = target.screenName || resolvedScreenName;
dragCols = target.cols;
dragRows = target.rows;
dragScreenX = screenX;
dragScreenY = screenY;
dragBaselineWidgets = cloneWidgets(placedWidgets);
dragWorkingWidgets = cloneWidgets(placedWidgets);
dragSolvedWidgets = cloneWidgets(placedWidgets);
resetConvinceState();
hoverCol = target.col;
hoverRow = target.row;
hoverValid = true;
overRemoveZone = false;
isDragging = true;
}
function updateDragPosition(screenX, screenY, gridX, gridY, gridW, gridH) {
if (!Number.isFinite(screenX) || !Number.isFinite(screenY)) return;

if (!isDragging) return;
dragScreenX = screenX;
dragScreenY = screenY;
const centerX = gridX + gridW * 0.5;
const removeZoneBottom = Properties.barHeight + Properties.barMargins + 64;
if (screenY <= removeZoneBottom && Math.abs(screenX - centerX) <= 130) {
resetConvinceState();
overRemoveZone = true;
hoverCol = -1;
hoverRow = -1;
hoverValid = false;
return;
}
overRemoveZone = false;
if (gridW <= 0 || gridH <= 0) return;
const cellW = gridW / gridCols;
const cellH = gridH / gridRows;
const rawCol = Math.round((screenX - gridX - (dragCols * cellW) * 0.5) / cellW);
const rawRow = Math.round((screenY - gridY - (dragRows * cellH) * 0.5) / cellH);
const clampedCol = Math.max(0, Math.min(gridCols - dragCols, rawCol));
const clampedRow = Math.max(0, Math.min(gridRows - dragRows, rawRow));
const cellChanged = (clampedCol !== hoverCol || clampedRow !== hoverRow);
hoverCol = clampedCol;
hoverRow = clampedRow;
const collides = hasCollisionInWorking(clampedCol, clampedRow, dragCols, dragRows, movingInstanceId, dragScreenName);
if (!collides) {
resetConvinceState();
hoverValid = true;
dragSolvedWidgets = cloneWidgets(dragWorkingWidgets);
} else if (cellChanged) {
hoverValid = false;
pendingPushCol = clampedCol;
pendingPushRow = clampedRow;
const previewSolve = solvePushLayoutFrom(
dragWorkingWidgets, clampedCol, clampedRow,
dragCols, dragRows, movingInstanceId, dragScreenName
);
pendingNudgeMap = previewSolve.valid ? previewSolve.nudgeMap : ({});
convinceProgress = 0.0;
if (previewSolve.valid) {
convinceCreepAnim.restart();
}
pushConvinceTimer.restart();
}
}
function finishDrag() {
if (!isDragging) return;
resetConvinceState();
if (overRemoveZone) {
if (movingInstanceId !== "") {
removeWidget(movingInstanceId);
}
} else if (hoverValid && hoverCol >= 0 && hoverRow >= 0) {
const committed = cloneWidgets(dragSolvedWidgets);
if (movingInstanceId !== "") {
for (let i = 0; i < committed.length; ++i) {
if (committed[i].instanceId === movingInstanceId) {
committed[i].col = hoverCol;
committed[i].row = hoverRow;
break;
}
}
placedWidgets = committed;
scheduleSave();
} else if (draggingWidgetId !== "") {
const newInstance = {
instanceId: draggingWidgetId + "" + Date.now() + "" + Math.floor(Math.random() * 1000),
widgetId: draggingWidgetId,
screenName: dragScreenName || resolvedScreenName,
col: hoverCol,
row: hoverRow,
cols: dragCols,
rows: dragRows
};
placedWidgets = committed.concat([newInstance]);
scheduleSave();
}
}
cancelDrag();
}
function cancelDrag() {
resetConvinceState();
isDragging = false;
draggingWidgetId = "";
movingInstanceId = "";
dragScreenName = "";
dragBaselineWidgets = [];
dragWorkingWidgets = [];
dragSolvedWidgets = [];
hoverCol = -1;
hoverRow = -1;
hoverValid = false;
overRemoveZone = false;
}
IpcHandler {
target: "widgets"
function openPicker(): void {
root.openPicker(null);
}
function closePicker(): void {
root.closePicker();
}
function togglePicker(): void {
root.togglePicker(null);
}
function refresh(): void {
root.refreshWidgets();
}
}
}
