// M3/M3SegmentedList.qml
import QtQuick
import ".."
import "../config"

Flickable {
    id: flickable

    property alias model: repeater.model
    property alias delegate: repeater.delegate
    readonly property alias count: repeater.count
    property int maxVisibleItems: Properties.popupListMaxVisible
    property bool swipeable: false
    property bool flexibleHeight: false
    property real maxExplicitHeight: 0

    // Optional overrides (defaults preserve existing M3SegmentedList behavior)
    property real customRowSpacing: -1
    property real outerRadius: Properties.popupItemOuterRadius
    property real innerRadius: Properties.popupItemInnerRadius
    property bool nonInteractive: false

    // Shared 2-stage drag state
    property int activeDragIndex: -1
    property real activeDragOffset: 0
    property real activePreDetentProgress: 0.0
    property bool activeDragDetached: false

    readonly property real rowHeight: Properties.popupItemHeight
    readonly property real rowSpacing: customRowSpacing >= 0 ? customRowSpacing : Properties.popupListSpacing
    readonly property real maxHeight: maxExplicitHeight > 0
        ? maxExplicitHeight
        : ((maxVisibleItems * rowHeight) + ((maxVisibleItems - 1) * rowSpacing))

    function topRadiusFor(idx, total) {
        return idx === 0 ? outerRadius : innerRadius;
    }

    function bottomRadiusFor(idx, total) {
        return idx === total - 1 ? outerRadius : innerRadius;
    }

    width: parent ? parent.width : Properties.popupWidth - (Properties.popupPadding * 2)
    height: flexibleHeight
        ? Math.min(contentColumn.implicitHeight, maxHeight > 0 ? maxHeight : contentColumn.implicitHeight)
        : Math.min(contentColumn.implicitHeight, maxHeight)
    implicitHeight: height
    clip: true

    contentWidth: width
    contentHeight: contentColumn.implicitHeight
    interactive: !nonInteractive && contentHeight > height && activeDragIndex === -1

    boundsBehavior: Flickable.StopAtBounds
    pressDelay: 0

    Column {
        id: contentColumn
        width: flickable.width
        spacing: flickable.rowSpacing

        Repeater {
            id: repeater
        }
    }
}
