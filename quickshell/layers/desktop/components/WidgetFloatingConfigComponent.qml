// layers/desktop/components/WidgetFloatingConfigComponent.qml
import QtQuick
import "../../.."
import "../../../config"
import "../../../services"

Item {
    id: root

    property var widgetData: null
    property var widgetDef: null
    property real windowOffsetX: 0
    property real windowOffsetY: 0
    property rect anchorRect: Qt.rect(0, 0, 0, 0)
    property real boundsW: 1280
    property real boundsH: 720
    property real gap: Properties.sys.grid.lg
    property real edgeMargin: Properties.sys.grid.md

    readonly property bool active: widgetData !== null
        && widgetDef !== null
        && Boolean(widgetDef.configView && widgetDef.configView.length > 0)

    property var _cachedWidgetData: null
    property var _cachedWidgetDef: null
    property rect _cachedAnchorRect: Qt.rect(0, 0, 0, 0)
    property string _cachedViewSource: ""

    onActiveChanged: {
        if (active) {
            _cachedWidgetData = widgetData;
            _cachedWidgetDef = widgetDef;
            _cachedAnchorRect = anchorRect;
            _cachedViewSource = "file://" + WidgetService.widgetsDir + "/" + widgetDef.configView;
        }
    }

    onWidgetDataChanged: {
        if (active && widgetData) _cachedWidgetData = widgetData;
    }

    onWidgetDefChanged: {
        if (active && widgetDef) {
            _cachedWidgetDef = widgetDef;
            if (widgetDef.configView && widgetDef.configView.length > 0) {
                _cachedViewSource = "file://" + WidgetService.widgetsDir + "/" + widgetDef.configView;
            }
        }
    }

    onAnchorRectChanged: {
        if (active && anchorRect.width > 0 && anchorRect.height > 0) {
            _cachedAnchorRect = anchorRect;
        }
    }

    onOpacityChanged: {
        if (!active && opacity <= 0.01) {
            _cachedViewSource = "";
            _cachedWidgetData = null;
            _cachedWidgetDef = null;
        }
    }

    readonly property real desiredWidth: Math.round(boundsW * 0.22)
    readonly property real maxPanelHeight: Math.round(boundsH * 0.74)
    readonly property real innerPad: Properties.sys.grid.lg
    readonly property real desiredHeight: Math.min(
        maxPanelHeight,
        headerLbl.implicitHeight + (innerPad * 3) + (viewLoader.item ? viewLoader.item.implicitHeight : Math.round(boundsH * 0.42))
    )
    readonly property real panelRadius: Properties.sys.shape.extraLarge

    readonly property point placement: {
        const w = width;
        const h = height;
        const rect = active ? anchorRect : _cachedAnchorRect;
        const ax = rect.x;
        const ay = rect.y;
        const aw = rect.width;
        const ah = rect.height;

        const rightX = ax + aw + gap;
        const leftX = ax - gap - w;
        const belowY = ay + ah + gap;
        const aboveY = ay - gap - h;

        const clampX = val => Math.max(edgeMargin, Math.min(boundsW - w - edgeMargin, val));
        const clampY = val => Math.max(edgeMargin, Math.min(boundsH - h - edgeMargin, val));

        if (rightX + w <= boundsW - edgeMargin) {
            return Qt.point(rightX, clampY(ay + (ah - h) * 0.5));
        }
        if (leftX >= edgeMargin) {
            return Qt.point(leftX, clampY(ay + (ah - h) * 0.5));
        }
        if (belowY + h <= boundsH - edgeMargin) {
            return Qt.point(clampX(ax + (aw - w) * 0.5), belowY);
        }
        if (aboveY >= edgeMargin) {
            return Qt.point(clampX(ax + (aw - w) * 0.5), aboveY);
        }
        return Qt.point(clampX(rightX), clampY(ay));
    }

    opacity: active ? 1.0 : 0.0
    scale: active ? 1.0 : 0.88
    visible: opacity > 0.01
    transformOrigin: Item.Center

    Behavior on opacity {
        NumberAnimation {
            duration: root.active
                ? Animations.expressiveFastSpatialDuration
                : Animations.expressiveFastEffectsDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root.active
                ? Animations.expressiveFastSpatialCurve
                : Animations.expressiveFastEffectsCurve
        }
    }

    Behavior on scale {
        NumberAnimation {
            duration: root.active
                ? Animations.expressiveFastSpatialDuration
                : Animations.expressiveFastEffectsDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root.active
                ? Animations.expressiveFastSpatialCurve
                : Animations.expressiveFastEffectsCurve
        }
    }

    width: desiredWidth
    height: desiredHeight
    x: placement.x
    y: placement.y

    Rectangle {
        anchors.fill: parent
        radius: root.panelRadius
        color: Qt.alpha(Colors.surface, Properties.transparency)
        border.width: 0
    }

    TapHandler {}

    Column {
        anchors.fill: parent
        anchors.margins: root.innerPad
        spacing: root.innerPad

        Text {
            id: headerLbl
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: {
                const def = root.active ? root.widgetDef : root._cachedWidgetDef;
                return (def && def.configTitle) ? def.configTitle : "Configure";
            }
            color: Colors.surfaceOn
            font.pixelSize: Properties.fontTitleMedium
            font.weight: Font.Normal
            elide: Text.ElideRight
        }

        Flickable {
            width: parent.width
            height: Math.max(40, parent.height - headerLbl.implicitHeight - root.innerPad)
            contentWidth: width
            contentHeight: viewLoader.item ? viewLoader.item.implicitHeight : 0
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            Loader {
                id: viewLoader
                width: parent.width
                source: root._cachedViewSource
                onLoaded: {
                    if (!item) return;
                    if ("widgetService" in item) item.widgetService = WidgetService;
                    if ("instanceId" in item) item.instanceId = Qt.binding(() => {
                        const d = root.active ? root.widgetData : root._cachedWidgetData;
                        return d ? d.instanceId : "";
                    });
                    if ("widgetData" in item) item.widgetData = Qt.binding(() => root.active ? root.widgetData : root._cachedWidgetData);
                    if ("widgetDef" in item) item.widgetDef = Qt.binding(() => root.active ? root.widgetDef : root._cachedWidgetDef);
                    if ("widgetConfig" in item) item.widgetConfig = Qt.binding(() => {
                        const d = root.active ? root.widgetData : root._cachedWidgetData;
                        return (d && d.config) ? d.config : ({});
                    });
                    if (item.closeRequested && typeof item.closeRequested.connect === "function") {
                        item.closeRequested.connect(WidgetService.closeWidgetConfig);
                    }
                }
            }
        }
    }
}
