// layers/command_center/PagedQuickGrid.qml

import QtQuick
import Quickshell
import "./components"
import QtQuick.Layouts
import "../.."
import "../../config"
import "../../components"
import "../../M3"
ColumnLayout {
    id: pagedGrid

    property real rowHeight: Properties.sys.grid.unit64 + Properties.sys.grid.micro
    property real tileGap: Properties.unionPadding
    property int totalColumns: 6
    property int rowsPerPage: 4
    property int currentPage: 0
    property bool editMode: false

    readonly property alias registry: tileRegistry

    signal closeRequested()

    spacing: tileGap

    onCurrentPageChanged: pageAnimTimer.restart()

    onEditModeChanged: {
        if (editMode) {
            tileRegistry.beginEditSession();
            if (editOverlay.selectedTileId === "" && tileRegistry.tileOrder.length > 0) {
                editOverlay.selectedTileId = tileRegistry.tileOrder[0];
            }
        } else {
            tileRegistry.saveToConfig();
            editOverlay.selectedTileId = "";
            editOverlay.draggedTileId = "";
            editOverlay.hoverTargetIndex = -1;
            editOverlay.pendingEdgeDir = 0;
            editOverlay.outsideDropZone = false;
        }
    }

    FontLoader {
        id: googleSansFlex
        source: "../../fonts/GoogleSansFlex.ttf"
    }

    QuickTileRegistry {
        id: tileRegistry
        totalColumns: pagedGrid.totalColumns
        rowsPerPage: pagedGrid.rowsPerPage
    }

    readonly property var displayOrder: {
        if (editOverlay.draggedTileId === "" || editOverlay.hoverTargetIndex < 0) {
            return tileRegistry.tileOrder;
        }
        const next = tileRegistry.tileOrder.slice();
        const fromIdx = next.indexOf(editOverlay.draggedTileId);
        if (fromIdx === -1) return tileRegistry.tileOrder;
        const clamped = Math.max(0, Math.min(next.length - 1, editOverlay.hoverTargetIndex));
        if (clamped === fromIdx) return tileRegistry.tileOrder;
        next.splice(fromIdx, 1);
        next.splice(clamped, 0, editOverlay.draggedTileId);
        return next;
    }

    readonly property var pages: tileRegistry.buildPages(displayOrder)
    readonly property int pageCount: pages.length

    onPageCountChanged: {
        if (currentPage >= pageCount) currentPage = Math.max(0, pageCount - 1);
    }

    RowLayout {
        Layout.fillWidth: true
        visible: pagedGrid.editMode
        spacing: Properties.unionPadding

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Properties.sys.grid.micro

            Text {
                text: "Edit tiles"
                font.family: googleSansFlex.name
                font.pixelSize: Properties.sys.typescale.headlineSmall
                font.weight: Properties.sys.typescale.weightEmphasized
                color: Colors.surfaceOn
            }

            Text {
                text: "Select tiles to rearrange and resize"
                font.family: googleSansFlex.name
                font.pixelSize: Properties.sys.typescale.bodySmall
                font.weight: Properties.sys.typescale.weightRegular
                color: Colors.surfaceVariantOn
            }
        }

        Rectangle {
            visible: tileRegistry.hasUndo
            width: Properties.sys.grid.unit32 + Properties.sys.grid.xs
            height: Properties.sys.grid.unit32 + Properties.sys.grid.xs
            radius: height / 2
            color: Colors.surfaceContainerHigh

            Text {
                anchors.centerIn: parent
                text: "↶"
                font.family: googleSansFlex.name
                font.pixelSize: Properties.sys.typescale.titleMedium
                color: Colors.surfaceOn
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: tileRegistry.undoEditSession()
            }
        }

        Rectangle {
            visible: editOverlay.selectedTileId !== "" && tileRegistry.tileOrder.length > 1
            implicitWidth: removeLbl.implicitWidth + Properties.sys.grid.xl
            implicitHeight: Properties.sys.grid.unit32 + Properties.sys.grid.xs
            radius: height / 2
            color: Colors.surfaceContainerHigh

            Text {
                id: removeLbl
                anchors.centerIn: parent
                text: "Remove"
                font.family: googleSansFlex.name
                font.pixelSize: Properties.sys.typescale.labelMedium
                font.weight: Properties.sys.typescale.weightEmphasized
                color: Colors.surfaceOn
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    const target = editOverlay.selectedTileId;
                    tileRegistry.removeTile(target);
                    editOverlay.selectedTileId = tileRegistry.tileOrder.length > 0 ? tileRegistry.tileOrder[0] : "";
                }
            }
        }

        Rectangle {
            implicitWidth: doneLbl.implicitWidth + Properties.sys.grid.xl
            implicitHeight: Properties.sys.grid.unit32 + Properties.sys.grid.xs
            radius: height / 2
            color: Colors.primary

            Text {
                id: doneLbl
                anchors.centerIn: parent
                text: "Done"
                font.family: googleSansFlex.name
                font.pixelSize: Properties.sys.typescale.labelMedium
                font.weight: Properties.sys.typescale.weightEmphasized
                color: Colors.primaryOn
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: pagedGrid.editMode = false
            }
        }
    }

    Rectangle {
        id: pagerFrame
        Layout.fillWidth: true
        implicitHeight: (pagedGrid.rowHeight * pagedGrid.rowsPerPage)
        + (pagedGrid.tileGap * (pagedGrid.rowsPerPage - 1))
        + (pagedGrid.editMode ? (Properties.unionMargin * 2) : 0)
        radius: Properties.sys.shape.extraLarge
        color: pagedGrid.editMode ? Qt.alpha(Colors.surfaceContainerLowest, 0.45) : "transparent"
        border.width: Math.round(2 * Properties.displayScale)
        border.color: pagedGrid.editMode ? Colors.primary : "transparent"

        Timer {
            id: wheelCooldown
            interval: 220
        }

        Timer {
            id: pageAnimTimer
            interval: Animations.expressiveDefaultSpatialDuration + 40
        }

        Item {
            id: pagerViewport
            anchors.fill: parent
            anchors.margins: pagedGrid.editMode ? Properties.unionMargin : 0
            clip: true

            property real dragOffsetX: 0

            MouseArea {
                id: pagerGestureOverlay
                anchors.fill: parent
                z: 15
                acceptedButtons: Qt.LeftButton
                preventStealing: swiping

                property real pressSceneX: 0
                property bool swiping: false

                onWheel: (wheel) => {
                    if (wheelCooldown.running || editOverlay.draggedTileId !== "") return;
                    const dy = wheel.angleDelta.y !== 0 ? wheel.angleDelta.y : wheel.pixelDelta.y;
                    const dx = wheel.angleDelta.x !== 0 ? wheel.angleDelta.x : wheel.pixelDelta.x;
                    const delta = Math.abs(dy) >= Math.abs(dx) ? dy : dx;
                    if (delta < 0 && pagedGrid.currentPage < pagedGrid.pageCount - 1) {
                        pagedGrid.currentPage++;
                        wheelCooldown.restart();
                    } else if (delta > 0 && pagedGrid.currentPage > 0) {
                        pagedGrid.currentPage--;
                        wheelCooldown.restart();
                    }
                    wheel.accepted = true;
                }

                onPressed: (m) => {
                    pressSceneX = mapToItem(null, m.x, m.y).x;
                    swiping = false;
                    m.accepted = false;
                }

                onPositionChanged: (m) => {
                    if (!pressed || pagedGrid.editMode) return;
                    const curX = mapToItem(null, m.x, m.y).x;
                    const dx = curX - pressSceneX;
                    if (!swiping && Math.abs(dx) > 14) swiping = true;
                    if (swiping) pagerViewport.dragOffsetX = dx * 0.5;
                }

                onReleased: (m) => {
                    if (swiping) {
                        const curX = mapToItem(null, m.x, m.y).x;
                        const dx = curX - pressSceneX;
                        pageAnimTimer.restart();
                        if (dx < -40 && pagedGrid.currentPage < pagedGrid.pageCount - 1) {
                            pagedGrid.currentPage++;
                        } else if (dx > 40 && pagedGrid.currentPage > 0) {
                            pagedGrid.currentPage--;
                        }
                    }
                    swiping = false;
                    pagerViewport.dragOffsetX = 0;
                }

                onCanceled: {
                    swiping = false;
                    pagerViewport.dragOffsetX = 0;
                }
            }

            Row {
                id: pagesStrip
                height: parent.height
                x: (-pagedGrid.currentPage * pagerViewport.width) + pagerViewport.dragOffsetX

                Behavior on x {
                    enabled: pageAnimTimer.running && pagerViewport.dragOffsetX === 0

                    NumberAnimation {
                        duration: Animations.expressiveDefaultSpatialDuration
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Animations.expressiveDefaultSpatialCurve
                    }
                }

                Repeater {
                    model: pagedGrid.pages

                    ColumnLayout {
                        required property var modelData
                        required property int index
                        width: pagerViewport.width
                        height: pagerViewport.height
                        spacing: pagedGrid.tileGap

                        Repeater {
                            model: modelData

                            QuickTileRow {
                                id: dynRow
                                required property var modelData
                                Layout.fillWidth: true
                                totalColumns: pagedGrid.totalColumns
                                spacing: pagedGrid.tileGap
                                rowHeight: pagedGrid.rowHeight
                                editMode: pagedGrid.editMode

                                Repeater {
                                    model: dynRow.modelData
                                    onCountChanged: Qt.callLater(dynRow.rebuildTileBindings)

                                    Item {
                                        id: tileSlot
                                        required property var modelData
                                        readonly property string tileId: modelData.id
                                        readonly property var meta: tileRegistry.tileMeta(tileId, pagedGrid.closeRequested)
                                        readonly property real tileSpan: modelData.span
                                        readonly property bool isPlaceholder: editOverlay.draggedTileId === tileId
                                        readonly property bool isQuickTileComponent: tileRegistry.usesQuickTileComponent(tileId)
                                        readonly property bool pressed: tileLoader.item ? tileLoader.item.pressed : false
                                        readonly property real dragResizeWidth: (editOverlay.selectedTileId === tileId && editOverlay.liveResizeWidth > 0)
                                         ? editOverlay.displayResizeWidth
                                        : -1

                                        Rectangle {
                                            anchors.fill: parent
                                            visible: tileSlot.isPlaceholder
                                            radius: tileSlot.isQuickTileComponent ? Properties.sys.shape.largeIncreased : (Math.min(width, height) / 2)
                                            color: Qt.alpha(Colors.primary, 0.14)
                                            border.width: 2
                                            border.color: Qt.alpha(Colors.primary, 0.6)
                                        }

                                        Loader {
                                            id: tileLoader
                                            anchors.fill: parent
                                            visible: !tileSlot.isPlaceholder
                                            sourceComponent: tileSlot.isQuickTileComponent ? wideTileComp : iconTileComp

                                            Component {
                                                id: wideTileComp

                                                QuickTileComponent {
                                                    title: meta.title
                                                    subtitle: meta.subtitle
                                                    iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + (meta.icon))
                                                    checked: meta.checked
                                                    filledWhenActive: meta.solid
                                                    onToggled: {
                                                        if (!pagedGrid.editMode && !pagerGestureOverlay.swiping) meta.toggle();
                                                    }
                                                    onClicked: {
                                                        if (!pagedGrid.editMode && !pagerGestureOverlay.swiping) meta.click();
                                                    }
                                                    onPressAndHold: {
                                                        if (!pagedGrid.editMode && !pagerGestureOverlay.swiping) meta.hold();
                                                    }
                                                }
                                            }

                                            Component {
                                                id: iconTileComp

                                                QuickIconTileComponent {
                                                    iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + (meta.icon))
                                                    checked: meta.checked
                                                    onClicked: {
                                                        if (!pagedGrid.editMode && !pagerGestureOverlay.swiping) meta.click();
                                                    }
                                                    onPressAndHold: {
                                                        if (!pagedGrid.editMode && !pagerGestureOverlay.swiping) meta.hold();
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        Item {
                            Layout.fillHeight: true
                        }
                    }
                }
            }
        }

        QuickTileEditOverlay {
            id: editOverlay
            anchors.fill: parent
            anchors.margins: pagedGrid.editMode ? Properties.unionMargin : 0
            z: 25
            active: pagedGrid.editMode
            registry: tileRegistry
            pageRows: pagedGrid.pages[pagedGrid.currentPage] || []
            rowHeight: pagedGrid.rowHeight
            tileGap: pagedGrid.tileGap
            totalColumns: pagedGrid.totalColumns
            onPageStepRequested: (delta) => {
                const next = pagedGrid.currentPage + delta;
                if (next >= 0 && next < pagedGrid.pageCount) {
                    pagedGrid.currentPage = next;
                }
            }
            onDropCommitted: (fromIndex, toIndex) => {
                const next = tileRegistry.tileOrder.slice();
                const moved = next.splice(fromIndex, 1)[0];
                next.splice(toIndex, 0, moved);
                tileRegistry.tileOrder = next;
            }
            onRemoveRequested: (tileId) => {
                tileRegistry.removeTile(tileId);
                if (editOverlay.selectedTileId === tileId) {
                    editOverlay.selectedTileId = tileRegistry.tileOrder.length > 0 ? tileRegistry.tileOrder[0] : "";
                }
            }
            onResizeCommitted: (tileId, makeWide) => {
                tileRegistry.setTileWide(tileId, makeWide);
            }
        }
    }

    Item {
        Layout.fillWidth: true
        Layout.topMargin: Properties.sys.grid.micro
        implicitHeight: Properties.sys.grid.unit32

        Text {
            anchors.left: parent.left
            anchors.right: pageDotsRow.visible ? pageDotsRow.left : editPenBtn.left
            anchors.rightMargin: Properties.unionPadding
            anchors.verticalCenter: parent.verticalCenter
            text: EclipseManifest.productName + " (" + EclipseManifest.buildNumber + ")"
            font.family: googleSansFlex.name
            font.pixelSize: Properties.sys.typescale.labelSmall
            font.weight: Properties.sys.typescale.weightRegular
            color: Colors.surfaceVariantOn
            elide: Text.ElideRight
        }

        Row {
            id: pageDotsRow
            anchors.centerIn: parent
            spacing: Properties.sys.grid.xs
            visible: pagedGrid.pageCount > 1

            Repeater {
                model: pagedGrid.pageCount

                Rectangle {
                    required property int index
                    readonly property bool isCurrent: index === pagedGrid.currentPage
                    width: isCurrent ? Properties.sys.grid.lg : (Properties.sys.grid.xs + Properties.sys.grid.micro)
                    height: Properties.sys.grid.xs + Properties.sys.grid.micro
                    radius: height / 2
                    color: isCurrent ? Colors.primary : Qt.alpha(Colors.surfaceOn, 0.30)

                    Behavior on width {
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

                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -4
                        cursorShape: Qt.PointingHandCursor
                        onClicked: pagedGrid.currentPage = index
                    }
                }
            }
        }

        Rectangle {
            id: editPenBtn
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: Properties.sys.grid.unit32
            height: Properties.sys.grid.unit32
            radius: width / 2
            clip: true
            color: pagedGrid.editMode
            ? Colors.primary
            : (editMouse.containsMouse ? Qt.alpha(Colors.surfaceOn, 0.10) : "transparent")

            Behavior on color {
                ColorAnimation {
                    duration: Animations.expressiveFastEffectsDuration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Animations.expressiveFastEffectsCurve
                }
            }

            Ripple {
                id: editRipple
                anchors.fill: parent
                maskRadius: width / 2
                rippleColor: Qt.alpha(pagedGrid.editMode ? Colors.primaryOn : Colors.surfaceOn, 0.18)
            }

            Canvas {
                anchors.centerIn: parent
                width: Properties.popupIconSize + 2
                height: Properties.popupIconSize + 2
                readonly property color iconColor: pagedGrid.editMode ? Colors.primaryOn : Colors.surfaceOn
                onIconColorChanged: requestPaint()
                onPaint: {
                    const ctx = getContext("2d");
                    ctx.reset();
                    ctx.fillStyle = iconColor;
                    ctx.fillRect(2, 2, 6, 5);
                    ctx.fillRect(2, 9, 6, 7);
                    ctx.fillRect(10, 2, 6, 5);
                    ctx.beginPath();
                    ctx.moveTo(10.5, 15.5);
                    ctx.lineTo(15.5, 10.5);
                    ctx.lineTo(17, 12);
                    ctx.lineTo(12, 17);
                    ctx.lineTo(9.5, 17.5);
                    ctx.closePath();
                    ctx.fill();
                }
            }

            MouseArea {
                id: editMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onPressed: (m) => editRipple.burst(m.x, m.y)
                onClicked: pagedGrid.editMode = !pagedGrid.editMode
            }
        }
    }
}
