// layers/pages/display/MonitorArrangementView.qml
import QtQuick
import QtQuick.Layouts
import "../../.."
import "../../../config"
import "../../../components"
import "../../../M3"
import "../../../services"
import "../../../utils"

Column {
    id: arrRoot
    width: parent ? parent.width : 540
    spacing: Properties.sys.grid.xl

    property var draftMonitors: []
    property int selectedIndex: 0
    property int draggingIndex: -1
    property bool hasUnsavedChanges: false

    readonly property var activeMonitor: (selectedIndex >= 0 && selectedIndex < draftMonitors.length)
        ? draftMonitors[selectedIndex]
        : null

    readonly property bool anyMirrored: {
        for (let i = 0; i < draftMonitors.length; ++i) {
            if (isMirrored(draftMonitors[i])) return true;
        }
        return false;
    }

    readonly property var orientationOptions: [
        { label: "Landscape (0°)", value: 0 },
        { label: "Portrait (90°)", value: 1 },
        { label: "Landscape flipped (180°)", value: 2 },
        { label: "Portrait flipped (270°)", value: 3 }
    ]

    function isMirrored(m) {
        if (!m || !m.mirrorOf) return false;
        const s = String(m.mirrorOf).trim().toLowerCase();
        return s.length > 0 && s !== "none";
    }

    readonly property var activeParsedModes: {
        const list = [];
        if (!activeMonitor) return list;
        const modes = activeMonitor.availableModes || [];
        for (let i = 0; i < modes.length; ++i) {
            const str = String(modes[i]);
            const atIdx = str.indexOf("@");
            const hzIdx = str.indexOf("Hz");
            if (atIdx > 0) {
                const wh = str.substring(0, atIdx).split("x");
                if (wh.length >= 2) {
                    const w = parseInt(wh[0], 10);
                    const h = parseInt(wh[1], 10);
                    const hz = parseFloat(hzIdx > atIdx ? str.substring(atIdx + 1, hzIdx) : str.substring(atIdx + 1));
                    if (!isNaN(w) && !isNaN(h) && !isNaN(hz)) {
                        list.push({ w: w, h: h, hz: hz });
                    }
                }
            }
        }
        if (list.length === 0) {
            list.push({
                w: activeMonitor.width,
                h: activeMonitor.height,
                hz: activeMonitor.refreshRate
            });
        }
        return list;
    }

    readonly property var uniqueResolutions: {
        const out = [];
        const seen = ({});
        for (let i = 0; i < activeParsedModes.length; ++i) {
            const m = activeParsedModes[i];
            const key = m.w + "x" + m.h;
            if (!seen[key]) {
                seen[key] = true;
                out.push({
                    label: m.w + " × " + m.h,
                    value: { w: m.w, h: m.h }
                });
            }
        }
        return out;
    }

    readonly property int currentResolutionIndex: {
        if (!activeMonitor) return 0;
        for (let i = 0; i < uniqueResolutions.length; ++i) {
            const v = uniqueResolutions[i].value;
            if (v.w === activeMonitor.width && v.h === activeMonitor.height) return i;
        }
        return 0;
    }

    readonly property var availableRatesForCurrentRes: {
        const out = [];
        if (!activeMonitor) return out;
        const seen = ({});
        for (let i = 0; i < activeParsedModes.length; ++i) {
            const m = activeParsedModes[i];
            if (Math.abs(m.w - activeMonitor.width) <= 1 && Math.abs(m.h - activeMonitor.height) <= 1) {
                const rounded = Math.round(m.hz * 100) / 100;
                const key = rounded.toFixed(2);
                if (!seen[key]) {
                    seen[key] = true;
                    out.push({
                        label: (Math.abs(m.hz - Math.round(m.hz)) < 0.05 ? Math.round(m.hz) : m.hz.toFixed(2)) + " Hz",
                        value: m.hz
                    });
                }
            }
        }
        out.sort((a, b) => b.value - a.value);
        if (out.length === 0) {
            out.push({
                label: Math.round(activeMonitor.refreshRate) + " Hz",
                value: activeMonitor.refreshRate
            });
        }
        return out;
    }

    readonly property int currentRateIndex: {
        if (!activeMonitor) return 0;
        let bestIdx = 0;
        let bestDiff = 999;
        for (let i = 0; i < availableRatesForCurrentRes.length; ++i) {
            const diff = Math.abs(availableRatesForCurrentRes[i].value - activeMonitor.refreshRate);
            if (diff < bestDiff) {
                bestDiff = diff;
                bestIdx = i;
            }
        }
        return bestIdx;
    }

    function syncFromService() {
        const src = DisplayService.monitors || [];
        const copy = [];
        let maxRight = 0;
        for (let i = 0; i < src.length; ++i) {
            const m = src[i];
            const rawMirror = m.mirrorOf ? String(m.mirrorOf).trim() : "";
            const mirrored = rawMirror.length > 0 && rawMirror.toLowerCase() !== "none";
            const isPrim = (DisplayService.primaryMonitor === m.name) ||
                           (DisplayService.primaryMonitor === "" && i === 0);
            const w = m.width || 1920;
            const s = m.scale || 1.0;
            let px = m.x ?? 0;
            let py = m.y ?? 0;
            if (mirrored && i > 0) {
                px = maxRight;
                py = 0;
            }
            const effW = Math.round(w / (s > 0 ? s : 1.0));
            if (px + effW > maxRight) maxRight = px + effW;

            copy.push({
                id: m.id ?? i,
                name: m.name || ("Monitor-" + (i + 1)),
                description: m.description || m.model || m.name || "Display",
                width: w,
                height: m.height || 1080,
                refreshRate: m.refreshRate || 60.0,
                x: px,
                y: py,
                scale: s,
                transform: m.transform || 0,
                isPrimary: isPrim,
                mirrorOf: mirrored ? rawMirror : "",
                availableModes: m.availableModes || []
            });
        }
        hasUnsavedChanges = false;
        draggingIndex = -1;
        if (selectedIndex >= copy.length) selectedIndex = Math.max(0, copy.length - 1);
        draftMonitors = copy;
    }

    function updateSelectedField(patch) {
        if (!activeMonitor) return;
        const next = [];
        for (let i = 0; i < draftMonitors.length; ++i) {
            if (i === selectedIndex) {
                next.push(Object.assign({}, draftMonitors[i], patch));
            } else {
                next.push(draftMonitors[i]);
            }
        }
        hasUnsavedChanges = true;
        draftMonitors = next;
    }

    function setPrimarySelected() {
        if (!activeMonitor || selectedIndex < 0) return;
        const next = [];
        for (let i = 0; i < draftMonitors.length; ++i) {
            next.push(Object.assign({}, draftMonitors[i], {
                isPrimary: (i === selectedIndex)
            }));
        }
        hasUnsavedChanges = true;
        draftMonitors = next;
    }

    function toggleMirrorAll() {
        if (draftMonitors.length < 2) return;
        const turnOff = anyMirrored;
        const primaryName = draftMonitors[0].name;
        const next = [];
        for (let i = 0; i < draftMonitors.length; ++i) {
            next.push(Object.assign({}, draftMonitors[i], {
                mirrorOf: (!turnOff && i > 0) ? primaryName : ""
            }));
        }
        hasUnsavedChanges = true;
        draftMonitors = next;
    }

    function effectiveSize(m) {
        const rot = m.transform || 0;
        const rotated = (rot % 2 === 1);
        const s = m.scale > 0 ? m.scale : 1.0;
        return {
            w: Math.round((rotated ? m.height : m.width) / s),
            h: Math.round((rotated ? m.width : m.height) / s)
        };
    }

    function resolvePosition(idx, rawX, rawY) {
        const m = draftMonitors[idx];
        const sz = effectiveSize(m);
        const snapDist = 90;
        let x = Math.round(rawX);
        let y = Math.round(rawY);

        if (draftMonitors.length <= 1) {
            return { x: 0, y: 0 };
        }

        let anchor = null;
        let anchorSz = null;
        let bestDist = Infinity;
        const cx = x + sz.w / 2;
        const cy = y + sz.h / 2;

        for (let i = 0; i < draftMonitors.length; ++i) {
            if (i === idx) continue;
            const o = draftMonitors[i];
            const osz = effectiveSize(o);
            const ocx = o.x + osz.w / 2;
            const ocy = o.y + osz.h / 2;
            const d = Math.hypot(cx - ocx, cy - ocy);
            if (d < bestDist) {
                bestDist = d;
                anchor = o;
                anchorSz = osz;
            }
        }

        if (!anchor) return { x: x, y: y };

        const dLeft = Math.abs((x + sz.w) - anchor.x);
        const dRight = Math.abs(x - (anchor.x + anchorSz.w));
        const dTop = Math.abs((y + sz.h) - anchor.y);
        const dBottom = Math.abs(y - (anchor.y + anchorSz.h));
        const minSide = Math.min(dLeft, dRight, dTop, dBottom);

        if (minSide === dLeft || minSide === dRight) {
            x = (minSide === dLeft) ? (anchor.x - sz.w) : (anchor.x + anchorSz.w);
            if (Math.abs(y - anchor.y) < snapDist) y = anchor.y;
            else if (Math.abs((y + sz.h) - (anchor.y + anchorSz.h)) < snapDist) y = (anchor.y + anchorSz.h) - sz.h;
            const minY = anchor.y - sz.h + 40;
            const maxY = anchor.y + anchorSz.h - 40;
            y = Math.max(minY, Math.min(maxY, y));
        } else {
            y = (minSide === dTop) ? (anchor.y - sz.h) : (anchor.y + anchorSz.h);
            if (Math.abs(x - anchor.x) < snapDist) x = anchor.x;
            else if (Math.abs((x + sz.w) - (anchor.x + anchorSz.w)) < snapDist) x = (anchor.x + anchorSz.w) - sz.w;
            const minX = anchor.x - sz.w + 40;
            const maxX = anchor.x + anchorSz.w - 40;
            x = Math.max(minX, Math.min(maxX, x));
        }
        return { x: Math.round(x), y: Math.round(y) };
    }

    Component.onCompleted: syncFromService()
    onVisibleChanged: if (visible) syncFromService()

    Connections {
        target: DisplayService
        enabled: arrRoot.visible
        function onMonitorsChanged() {
            if (!arrRoot.hasUnsavedChanges) {
                arrRoot.syncFromService();
            }
        }
    }

    Text {
        width: parent.width
        text: "Drag displays to arrange their positions. Click a numbered display to adjust its resolution, refresh rate, scale, or orientation."
        color: Colors.surfaceVariantOn
        font.pixelSize: Properties.fontBodySmall
        wrapMode: Text.WordWrap
        leftPadding: Properties.sys.grid.xs
        rightPadding: Properties.sys.grid.xs
    }

    Rectangle {
        id: stageCard
        width: parent.width
        height: Math.round(320 * Properties.displayScale)
        radius: Math.round(22 * Properties.displayScale)
        color: Colors.surfaceContainerLowest
        clip: true

        property real lockedOffsetX: 0
        property real lockedOffsetY: 0

        readonly property real stagePadding: 16
        readonly property real dragRoom: 0.5       // spare room (fraction of largest tile) so tiles can be dragged to any side
        readonly property real maxFitScale: 0.30

        readonly property real fitScale: {
            if (arrRoot.draftMonitors.length === 0) return 0.14;

            let maxTileW = 0;
            let maxTileH = 0;
            for (let i = 0; i < arrRoot.draftMonitors.length; ++i) {
                const sz = arrRoot.effectiveSize(arrRoot.draftMonitors[i]);
                maxTileW = Math.max(maxTileW, sz.w);
                maxTileH = Math.max(maxTileH, sz.h);
            }

            const boxW = Math.max(1, boxBounds.maxX - boxBounds.minX);
            const boxH = Math.max(1, boxBounds.maxY - boxBounds.minY);
            const spanW = boxW + maxTileW * dragRoom;
            const spanH = boxH + maxTileH * dragRoom;

            return Math.min(
                (stageCard.width - stagePadding * 2) / spanW,
                (stageCard.height - stagePadding * 2) / spanH,
                maxFitScale
            );
        }

        readonly property var boxBounds: {
            if (arrRoot.draftMonitors.length === 0) return { minX: 0, minY: 0, maxX: 1920, maxY: 1080 };
            let minX = Infinity, minY = Infinity, maxX = -Infinity, maxY = -Infinity;
            for (let i = 0; i < arrRoot.draftMonitors.length; ++i) {
                const m = arrRoot.draftMonitors[i];
                const sz = arrRoot.effectiveSize(m);
                if (m.x < minX) minX = m.x;
                if (m.y < minY) minY = m.y;
                if (m.x + sz.w > maxX) maxX = m.x + sz.w;
                if (m.y + sz.h > maxY) maxY = m.y + sz.h;
            }
            return { minX: minX, minY: minY, maxX: maxX, maxY: maxY };
        }

        readonly property real offsetX: arrRoot.draggingIndex !== -1
            ? lockedOffsetX
            : (stageCard.width / 2 - ((boxBounds.minX + boxBounds.maxX) / 2) * fitScale)
        readonly property real offsetY: arrRoot.draggingIndex !== -1
            ? lockedOffsetY
            : (stageCard.height / 2 - ((boxBounds.minY + boxBounds.maxY) / 2) * fitScale)

        Text {
            anchors.centerIn: parent
            visible: arrRoot.draftMonitors.length === 0
            text: "No displays detected"
            color: Colors.outline
            font.pixelSize: Properties.fontBodyMedium
        }

        Repeater {
            model: arrRoot.draftMonitors

            Rectangle {
                id: monTile
                required property var modelData
                required property int index

                readonly property bool isSelected: arrRoot.selectedIndex === index
                readonly property var effSize: arrRoot.effectiveSize(modelData)

                width: effSize.w * stageCard.fitScale
                height: effSize.h * stageCard.fitScale
                x: dragArea.pressed ? dragX : (modelData.x * stageCard.fitScale + stageCard.offsetX)
                y: dragArea.pressed ? dragY : (modelData.y * stageCard.fitScale + stageCard.offsetY)
                property real dragX: 0
                property real dragY: 0

                radius: Math.round(14 * Properties.displayScale)
                color: isSelected ? Colors.primaryContainer : Colors.surfaceContainerHigh
                z: isSelected ? 3 : 1

                Behavior on x {
                    enabled: arrRoot.draggingIndex === -1
                    NumberAnimation {
                        duration: Animations.expressiveFastSpatialDuration
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Animations.expressiveFastSpatialCurve
                    }
                }
                Behavior on y {
                    enabled: arrRoot.draggingIndex === -1
                    NumberAnimation {
                        duration: Animations.expressiveFastSpatialDuration
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Animations.expressiveFastSpatialCurve
                    }
                }
                Behavior on color {
                    ColorAnimation { duration: 150; easing.type: Easing.OutCubic }
                }

                Column {
                    anchors.centerIn: parent
                    spacing: Math.round(3 * Properties.displayScale)
                    width: parent.width - 8

                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: Math.round(24 * Properties.displayScale)
                        height: Math.round(24 * Properties.displayScale)
                        radius: Properties.sys.shape.medium
                        color: monTile.isSelected ? Colors.primary : Colors.secondaryContainer

                        Text {
                            anchors.centerIn: parent
                            text: String(monTile.index + 1)
                            font.pixelSize: Properties.fontLabelSmall
                            font.weight: Font.Bold
                            color: monTile.isSelected ? Colors.primaryOn : Colors.secondaryContainerOn
                        }
                    }

                    Text {
                        visible: monTile.height >= 48
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: monTile.modelData.name
                        font.pixelSize: Properties.fontLabelSmall
                        font.weight: Font.DemiBold
                        color: monTile.isSelected ? Colors.primaryContainerOn : Colors.surfaceOn
                        elide: Text.ElideRight
                    }

                    Text {
                        visible: monTile.height >= 72
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: monTile.modelData.width + "×" + monTile.modelData.height
                        font.pixelSize: 10
                        color: monTile.isSelected ? Colors.primaryContainerOn : Colors.outline
                        elide: Text.ElideRight
                    }
                }

                MouseArea {
                    id: dragArea
                    anchors.fill: parent
                    preventStealing: true
                    cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor

                    property real startMouseX: 0
                    property real startMouseY: 0
                    property real startMonX: 0
                    property real startMonY: 0
                    property real startFitScale: 0.1
                    property real resolvedMonX: 0
                    property real resolvedMonY: 0
                    property bool moved: false

                    onPressed: (mouse) => {
                        arrRoot.selectedIndex = monTile.index;
                        stageCard.lockedOffsetX = stageCard.offsetX;
                        stageCard.lockedOffsetY = stageCard.offsetY;
                        arrRoot.draggingIndex = monTile.index;

                        const pt = mapToItem(stageCard, mouse.x, mouse.y);
                        startMouseX = pt.x;
                        startMouseY = pt.y;
                        startMonX = monTile.modelData.x;
                        startMonY = monTile.modelData.y;
                        startFitScale = Math.max(0.01, stageCard.fitScale);
                        resolvedMonX = startMonX;
                        resolvedMonY = startMonY;
                        monTile.dragX = startMonX * startFitScale + stageCard.lockedOffsetX;
                        monTile.dragY = startMonY * startFitScale + stageCard.lockedOffsetY;
                        moved = false;
                    }

                    onPositionChanged: (mouse) => {
                        if (!pressed) return;
                        const pt = mapToItem(stageCard, mouse.x, mouse.y);
                        const dx = pt.x - startMouseX;
                        const dy = pt.y - startMouseY;
                        if (Math.abs(dx) > 3 || Math.abs(dy) > 3) {
                            moved = true;
                        }
                        if (moved && arrRoot.draftMonitors.length > 1) {
                            const rawMonX = startMonX + dx / startFitScale;
                            const rawMonY = startMonY + dy / startFitScale;
                            const resolved = arrRoot.resolvePosition(monTile.index, rawMonX, rawMonY);
                            resolvedMonX = resolved.x;
                            resolvedMonY = resolved.y;
                            monTile.dragX = resolved.x * startFitScale + stageCard.lockedOffsetX;
                            monTile.dragY = resolved.y * startFitScale + stageCard.lockedOffsetY;
                        }
                    }

                    onReleased: {
                        // Local reference: replacing draftMonitors below destroys this delegate,
                        // after which the "arrRoot" id can no longer be resolved from here.
                        const view = arrRoot;
                        view.draggingIndex = -1;
                        if (!moved || view.draftMonitors.length <= 1) return;

                        const idx = monTile.index;
                        const updated = [];
                        for (let i = 0; i < view.draftMonitors.length; ++i) {
                            updated.push(i === idx
                                ? Object.assign({}, view.draftMonitors[i], { x: resolvedMonX, y: resolvedMonY })
                                : view.draftMonitors[i]);
                        }

                        let minX = Infinity, minY = Infinity;
                        for (let j = 0; j < updated.length; ++j) {
                            minX = Math.min(minX, updated[j].x);
                            minY = Math.min(minY, updated[j].y);
                        }

                        const normalized = updated.map(m => Object.assign({}, m, {
                            x: Math.round(m.x - minX),
                            y: Math.round(m.y - minY)
                        }));

                        view.hasUnsavedChanges = true;
                        view.draftMonitors = normalized;   // must stay last
                    }
                }
            }
        }
    }

    RowLayout {
        visible: arrRoot.hasUnsavedChanges
        width: parent.width
        spacing: Math.round(10 * Properties.displayScale)

        Text {
            Layout.fillWidth: true
            text: "Unsaved display changes"
            color: Colors.primary
            font.pixelSize: Properties.fontLabelMedium
            font.weight: Font.Medium
            leftPadding: Properties.sys.grid.xs
        }

        Rectangle {
            implicitWidth: resetLbl.implicitWidth + 28
            implicitHeight: 36
            radius: Math.round(18 * Properties.displayScale)
            clip: true
            color: resetMouse.containsMouse ? Qt.alpha(Colors.surfaceOn, 0.08) : "transparent"
            border.width: Math.round(1 * Properties.displayScale)
            border.color: Colors.outline

            Text {
                id: resetLbl
                anchors.centerIn: parent
                text: "Reset"
                font.pixelSize: Properties.fontLabelMedium
                font.weight: Font.DemiBold
                color: Colors.surfaceOn
            }
            MouseArea {
                id: resetMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: arrRoot.syncFromService()
            }
        }

        Rectangle {
            implicitWidth: applyLbl.implicitWidth + 32
            implicitHeight: 36
            radius: Math.round(18 * Properties.displayScale)
            clip: true
            color: applyMouse.containsMouse ? Qt.darker(Colors.primary, 1.06) : Colors.primary

            Text {
                id: applyLbl
                anchors.centerIn: parent
                text: "Apply"
                font.pixelSize: Properties.fontLabelMedium
                font.weight: Font.DemiBold
                color: Colors.primaryOn
            }
            MouseArea {
                id: applyMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    DisplayService.applyMonitorLayouts(arrRoot.draftMonitors);
                    arrRoot.hasUnsavedChanges = false;
                }
            }
        }
    }

    Column {
        visible: arrRoot.activeMonitor !== null
        width: parent.width
        spacing: Properties.unionPadding

        Text {
            text: arrRoot.activeMonitor
                ? ("Display " + (arrRoot.selectedIndex + 1) + " • " + arrRoot.activeMonitor.name + " (" + arrRoot.activeMonitor.description + ")")
                : "Display settings"
            color: Colors.primary
            font.pixelSize: Properties.fontLabelSmall
            font.weight: Font.DemiBold
            leftPadding: Properties.sys.grid.xs
            elide: Text.ElideRight
            width: parent.width
        }

        Column {
            id: settingsList
            width: parent.width
            spacing: Properties.popupListSpacing

            readonly property bool showMirrorRow: arrRoot.draftMonitors.length > 1 || arrRoot.anyMirrored
            readonly property int rowTotal: showMirrorRow ? 6 : 5

            // One width for every dropdown: ~42% of the list, clamped, so they all scale together
            readonly property real dropdownWidth: Math.max(110, Math.min(240, width * 0.42))

            component DropdownRow: Rectangle {
                id: rowRoot

                property string title: ""
                property string subtitle: ""
                property var options: []
                property int currentIndex: 0
                property real controlWidth: 160
                property real bottomRadius: Properties.popupItemInnerRadius

                signal activated(int index, var value)

                height: Properties.popupItemHeight
                topLeftRadius: Properties.popupItemInnerRadius
                topRightRadius: Properties.popupItemInnerRadius
                bottomLeftRadius: bottomRadius
                bottomRightRadius: bottomRadius
                color: Qt.alpha(Colors.secondary, 0.10)

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Properties.popupItemPadding + 6
                    anchors.rightMargin: Properties.popupItemPadding
                    spacing: Properties.unionMargin

                    Column {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        spacing: Properties.sys.grid.micro

                        Text {
                            width: parent.width
                            text: rowRoot.title
                            color: Colors.surfaceOn
                            font.pixelSize: Properties.fontBodySmall
                            font.weight: Font.Medium
                            elide: Text.ElideRight
                        }
                        Text {
                            width: parent.width
                            text: rowRoot.subtitle
                            color: Colors.outline
                            font.pixelSize: Properties.fontLabelSmall
                            elide: Text.ElideRight
                        }
                    }

                    M3Dropdown {
                        Layout.preferredWidth: rowRoot.controlWidth
                        Layout.minimumWidth: rowRoot.controlWidth
                        Layout.maximumWidth: rowRoot.controlWidth
                        Layout.preferredHeight: 36
                        options: rowRoot.options
                        currentIndex: rowRoot.currentIndex
                        onActivated: (idx, val) => rowRoot.activated(idx, val)
                    }
                }
            }

            M3SegmentedItem {
                width: parent.width
                rowIndex: 0
                count: settingsList.rowTotal
                title: "Primary display"
                subtitle: (arrRoot.activeMonitor && arrRoot.activeMonitor.isPrimary)
                    ? ("Primary • Position (" + arrRoot.activeMonitor.x + ", " + arrRoot.activeMonitor.y + ")")
                    : ("Secondary • Position (" + (arrRoot.activeMonitor?.x ?? 0) + ", " + (arrRoot.activeMonitor?.y ?? 0) + ")")
                hideIcon: true
                showSwitch: true
                checked: arrRoot.activeMonitor ? Boolean(arrRoot.activeMonitor.isPrimary) : false
                onToggled: arrRoot.setPrimarySelected()
                onClicked: arrRoot.setPrimarySelected()
            }

            DropdownRow {
                width: parent.width
                title: "Resolution"
                subtitle: "Display dimensions in pixels"
                controlWidth: settingsList.dropdownWidth
                options: arrRoot.uniqueResolutions
                currentIndex: arrRoot.currentResolutionIndex
                onActivated: (idx, val) => {
                    if (!val) return;
                    let bestHz = 60.0;
                    for (let i = 0; i < arrRoot.activeParsedModes.length; ++i) {
                        const m = arrRoot.activeParsedModes[i];
                        if (m.w === val.w && m.h === val.h && m.hz > bestHz) {
                            bestHz = m.hz;
                        }
                    }
                    arrRoot.updateSelectedField({
                        width: val.w,
                        height: val.h,
                        refreshRate: bestHz
                    });
                }
            }

            DropdownRow {
                width: parent.width
                title: "Refresh rate"
                subtitle: "Frames per second"
                controlWidth: settingsList.dropdownWidth
                options: arrRoot.availableRatesForCurrentRes
                currentIndex: arrRoot.currentRateIndex
                onActivated: (idx, val) => {
                    if (typeof val === "number") {
                        arrRoot.updateSelectedField({ refreshRate: val });
                    }
                }
            }

            Rectangle {
                id: scaleRowCard
                width: parent.width
                height: Math.round(76 * Properties.displayScale)
                radius: Properties.popupItemInnerRadius
                color: Qt.alpha(Colors.secondary, 0.10)

                readonly property real currentScale: arrRoot.activeMonitor ? arrRoot.activeMonitor.scale : 1.0
                readonly property real sliderRatio: Math.max(0.0, Math.min(1.0, (currentScale - 0.50) / 2.00))

                function applySliderRatio(ratio) {
                    const rawScale = 0.50 + Math.max(0.0, Math.min(1.0, ratio)) * 2.00;
                    const stepped = Math.round(rawScale * 20) / 20;
                    arrRoot.updateSelectedField({ scale: stepped });
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Properties.popupItemPadding + 6
                    anchors.rightMargin: Properties.popupItemPadding
                    anchors.topMargin: 10
                    anchors.bottomMargin: 10
                    spacing: Properties.sys.grid.xs

                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            Layout.fillWidth: true
                            text: "Display scale"
                            color: Colors.surfaceOn
                            font.pixelSize: Properties.fontBodySmall
                            font.weight: Font.Medium
                        }
                        Text {
                            text: Math.round(scaleRowCard.currentScale * 100) + "% (" + Number(scaleRowCard.currentScale).toFixed(2) + "×)"
                            color: Colors.primary
                            font.pixelSize: Properties.fontLabelMedium
                            font.weight: Font.DemiBold
                        }
                    }

                    M3Slider {
                        Layout.fillWidth: true
                        value: scaleRowCard.sliderRatio
                        showValue: false
                        onMoved: (newVal) => scaleRowCard.applySliderRatio(newVal)
                        onWheelAdjusted: (delta) => scaleRowCard.applySliderRatio(scaleRowCard.sliderRatio + delta)
                    }
                }
            }

            DropdownRow {
                width: parent.width
                title: "Orientation"
                subtitle: "Screen rotation angle"
                controlWidth: settingsList.dropdownWidth
                bottomRadius: settingsList.showMirrorRow ? Properties.popupItemInnerRadius : Properties.popupItemOuterRadius
                options: arrRoot.orientationOptions
                currentIndex: arrRoot.activeMonitor ? (arrRoot.activeMonitor.transform || 0) : 0
                onActivated: (idx, val) => {
                    if (typeof val === "number") {
                        arrRoot.updateSelectedField({ transform: val });
                    }
                }
            }

            M3SegmentedItem {
                visible: settingsList.showMirrorRow
                width: parent.width
                rowIndex: 5
                count: settingsList.rowTotal
                title: "Mirror display"
                subtitle: arrRoot.anyMirrored
                    ? "Mirroring displays"
                    : "Extend desktop across displays"
                hideIcon: true
                showSwitch: true
                checked: arrRoot.anyMirrored
                onToggled: arrRoot.toggleMirrorAll()
                onClicked: arrRoot.toggleMirrorAll()
            }
        }
    }
}