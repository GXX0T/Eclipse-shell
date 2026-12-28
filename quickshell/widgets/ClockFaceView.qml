import QtQuick
import "./components"
import ".."
import "../config"

Item {
    id: viewRoot

    property string instanceId: ""
    property var widgetData: null
    property var widgetDef: null
    property var widgetConfig: ({})
    property var widgetService: null

    signal closeRequested()

    width: parent ? parent.width : Math.round(244 * Properties.displayScale)
    implicitHeight: facesCol.implicitHeight

    readonly property var faces: [
        { id: "pixel_clock", label: "Scallop", file: "PixelClockWidget.qml" },
        { id: "bold_numerals_clock", label: "Numeral", file: "BoldNumeralsClockWidget.qml" },
        { id: "date_badge_clock", label: "Day", file: "DateBadgeClockWidget.qml" },
        { id: "cookie4_clock", label: "Clover", file: "Cookie4ClockWidget.qml" }
    ]

    Column {
        id: facesCol
        width: parent.width
        spacing: Properties.sys.grid.md
        clip: true

        Repeater {
            model: viewRoot.faces

            WidgetConfigOptionCard {
                required property var modelData
                width: facesCol.width
                label: modelData.label
                selected: Boolean(viewRoot.widgetData && viewRoot.widgetData.widgetId === modelData.id)
                onClicked: {
                    if (viewRoot.widgetService) {
                        viewRoot.widgetService.swapWidgetType(viewRoot.instanceId, modelData.id);
                    }
                    viewRoot.closeRequested();
                }

                Loader {
                    width: parent.width
                    height: parent.height
                    anchors.centerIn: parent
                    clip: true
                    source: viewRoot.widgetService
                        ? ("file://" + viewRoot.widgetService.widgetsDir + "/" + modelData.file)
                        : ""
                    onLoaded: {
                        if (!item) return;
                        item.width = Qt.binding(() => parent ? parent.width : 0);
                        item.height = Qt.binding(() => parent ? parent.height : 0);
                        if ("previewMode" in item) item.previewMode = true;
                        if ("cols" in item) item.cols = 2;
                        if ("rows" in item) item.rows = 2;
                    }
                }
            }
        }
    }
}
