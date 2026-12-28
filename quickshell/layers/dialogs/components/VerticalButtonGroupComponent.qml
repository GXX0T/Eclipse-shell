// M3/VerticalButtonGroupComponent.qml
import QtQuick
import "../../.."
import "../../../config"
import "../../../components"
import "../../../M3"
import "../../../utils"

Column {
    id: groupRoot

    property var options: []
    property int currentIndex: 0
    property real itemHeight: Properties.m3VerticalButtonGroupItemHeight
    property real spacingValue: Properties.sys.shape.extraSmall
    property real outerRadius: Properties.sys.shape.large
    property real innerRadius: Properties.unionSpacing
    property bool blocked: false

    property color selectedBgColor: Colors.tertiaryContainer
    property color selectedFgColor: Colors.tertiaryContainerOn
    property color unselectedFgColor: Colors.tertiary

    signal selected(int index)

    spacing: spacingValue

    FontLoader {
        id: googleSansFlex
        source: "../../../fonts/GoogleSansFlex.ttf"
    }

    Repeater {
        model: groupRoot.options

            Rectangle {
                id: btnItem
                required property var modelData
                required property int index

                readonly property int totalCount: groupRoot.options.length
                readonly property bool isFirst: index === 0
                readonly property bool isLast: index === totalCount - 1
                readonly property bool isSelected: groupRoot.currentIndex === index
                readonly property bool isBlocked: groupRoot.blocked

                readonly property real targetTopRadius: isSelected ? (height / 2) : (isFirst ? groupRoot.outerRadius : groupRoot.innerRadius)
                readonly property real targetBottomRadius: isSelected ? (height / 2) : (isLast ? groupRoot.outerRadius : groupRoot.innerRadius)

                width: groupRoot.width
                height: groupRoot.itemHeight
                clip: true
                opacity: isBlocked ? 0.5 : 1.0

                topLeftRadius: targetTopRadius
                topRightRadius: targetTopRadius
                bottomLeftRadius: targetBottomRadius
                bottomRightRadius: targetBottomRadius

                color: isSelected
                    ? groupRoot.selectedBgColor
                    : (itemMouse.containsMouse ? Qt.alpha(Colors.surfaceOn, 0.08) : "transparent")
                border.width: Math.round(1 * Properties.displayScale)
                border.color: isBlocked ? Qt.alpha(Colors.outline, 0.5) : Colors.outline

            Behavior on topLeftRadius {
                NumberAnimation {
                    duration: Animations.expressiveFastSpatialDuration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Animations.expressiveFastSpatialCurve
                }
            }
            Behavior on topRightRadius {
                NumberAnimation {
                    duration: Animations.expressiveFastSpatialDuration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Animations.expressiveFastSpatialCurve
                }
            }
            Behavior on bottomLeftRadius {
                NumberAnimation {
                    duration: Animations.expressiveFastSpatialDuration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Animations.expressiveFastSpatialCurve
                }
            }
            Behavior on bottomRightRadius {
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

            Ripple {
                id: itemRipple
                anchors.fill: parent
                rippleColor: btnItem.isSelected
                    ? Qt.alpha(groupRoot.selectedFgColor, 0.18)
                    : Qt.alpha(Colors.surfaceOn, 0.16)
            }

            Text {
                anchors.centerIn: parent
                text: String(btnItem.modelData)
                font.family: googleSansFlex.name
                font.pixelSize: Properties.fontLabelMedium
                font.weight: btnItem.isSelected ? Font.Bold : Font.Medium
                color: btnItem.isBlocked
                    ? Qt.alpha(Colors.surfaceOn, 0.38)
                    : (btnItem.isSelected ? groupRoot.selectedFgColor : groupRoot.unselectedFgColor)
            }

            MouseArea {
                id: itemMouse
                anchors.fill: parent
                hoverEnabled: true
                enabled: !btnItem.isBlocked
                cursorShape: Qt.PointingHandCursor
                onPressed: (m) => itemRipple.burst(m.x, m.y)
                onClicked: {
                    if (!btnItem.isBlocked) {
                        groupRoot.selected(btnItem.index)
                    }
                }
            }
        }
    }
}
