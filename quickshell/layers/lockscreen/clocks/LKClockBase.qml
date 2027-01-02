import QtQuick
import QtQuick.Layouts
import "../../.."
import "../../../config"

ColumnLayout {
    id: base
    property real clampedReveal: 0.0
    property real aodProgress: 0.0
    property bool isBlackoutAod: false
    property real aodShiftX: 0
    property real aodShiftY: 0
    property string timeString: "09:30"
    property string dateString: "Saturday, Jan 2"
    property color accentColor: Colors.surfaceOn
    property bool compactSize: false
    property bool previewMode: false
    property real previewScale: 1.0
    default property alias clockContent: contentContainer.data
    property Item outlineTarget: null
    property bool showDatePill: !compactSize
    readonly property real effectiveReveal: previewMode ? 0.0 : clampedReveal
    readonly property real effectiveAod: previewMode ? 0.0 : aodProgress
    readonly property real effectiveScale: (compactSize ? 0.56 : 1.0) * previewScale
    spacing: Math.round(Properties.unionPadding * effectiveScale)
    transform: Translate { x: base.previewMode ? 0 : base.aodShiftX * base.effectiveAod; y: base.previewMode ? 0 : base.aodShiftY * base.effectiveAod }
    FontLoader { id: googleSansFlex; source: "../../../fonts/GoogleSansFlex.ttf" }

    Item {
        id: stageWrapper
        Layout.alignment: base.compactSize ? Qt.AlignLeft : Qt.AlignHCenter
        implicitWidth: contentContainer.implicitWidth * base.effectiveScale
        implicitHeight: contentContainer.implicitHeight * base.effectiveScale
        Item {
            id: contentContainer
            anchors.centerIn: parent
            implicitWidth: childrenRect.width
            implicitHeight: childrenRect.height
            opacity: base.isBlackoutAod ? Math.max(0.0, 1.0 - base.effectiveAod) : (1.0 - base.effectiveAod * 0.30)
            visible: opacity > 0.001
            transform: Scale { origin.x: contentContainer.width * 0.5; origin.y: contentContainer.height * 0.5; xScale: base.effectiveScale * (0.92 + base.effectiveReveal * 0.14); yScale: base.effectiveScale * (1.02 - base.effectiveReveal * 0.06) }
        }
        Item {
            id: oledOutlineLayer
            anchors.centerIn: parent
            width: (base.outlineTarget ? base.outlineTarget.width : contentContainer.width) + Math.round(24 * Properties.displayScale)
            height: (base.outlineTarget ? base.outlineTarget.height : contentContainer.height) + Math.round(24 * Properties.displayScale)
            opacity: base.isBlackoutAod && base.outlineTarget !== null ? base.effectiveAod : 0.0
            visible: opacity > 0.001
            readonly property real borderWidth: Math.round(3.0 * Properties.displayScale)
            transform: Scale { origin.x: oledOutlineLayer.width * 0.5; origin.y: oledOutlineLayer.height * 0.5; xScale: base.effectiveScale; yScale: base.effectiveScale }
            Repeater {
                model: [[-1,0],[1,0],[0,-1],[0,1],[-0.71,-0.71],[0.71,-0.71],[-0.71,0.71],[0.71,0.71]]
                ShaderEffectSource {
                    required property var modelData
                    sourceItem: base.outlineTarget
                    width: base.outlineTarget ? base.outlineTarget.width : 0
                    height: base.outlineTarget ? base.outlineTarget.height : 0
                    x: (oledOutlineLayer.width - width) * 0.5 + modelData[0] * oledOutlineLayer.borderWidth
                    y: (oledOutlineLayer.height - height) * 0.5 + modelData[1] * oledOutlineLayer.borderWidth
                }
            }
        }
    }
    Rectangle {
        Layout.alignment: Qt.AlignHCenter
        visible: base.showDatePill && !(base.isBlackoutAod && base.effectiveAod > 0.001) && opacity > 0.001
        implicitWidth: dateText.implicitWidth + Math.round(28 * Properties.displayScale)
        implicitHeight: Math.round(34 * Properties.displayScale)
        radius: Math.round(17 * Properties.displayScale)
        color: Colors.surfaceContainerHigh
        opacity: 1.0 - base.effectiveAod * (base.isBlackoutAod ? 1.0 : 0.45)
        Text { id: dateText; anchors.centerIn: parent; text: base.dateString; font.family: googleSansFlex.name; font.pixelSize: Properties.fontBodyLarge; font.weight: Font.DemiBold; color: Colors.primary }
    }
    Text {
        visible: base.compactSize && opacity > 0.001
        Layout.alignment: Qt.AlignLeft
        text: base.dateString
        font.family: googleSansFlex.name
        font.pixelSize: Math.round(Properties.fontBodyLarge * Math.max(0.75, base.previewScale))
        font.weight: Font.DemiBold
        color: base.accentColor
        opacity: 1.0 - base.effectiveAod * (base.isBlackoutAod ? 1.0 : 0.45)
    }
}
