// layers/desktop/components/WidgetActionMenuComponent.qml
import QtQuick
import Quickshell
import QtQuick.Effects
import "../../.."
import "../../../config"
import "../../../services"
import "../../../components"

Rectangle {
    id: root

    required property string instanceId
    required property var widgetDef
    property bool pointUp: false
    property real pointerOffsetX: Math.round(34 * Properties.displayScale)

    width: Math.round(212 * Properties.displayScale)
    height: menuCol.implicitHeight + Math.round(16 * Properties.displayScale)
    radius: Math.round(24 * Properties.displayScale)
    color: Colors.surfaceContainerHighest

    scale: visible ? 1.0 : 0.88
    opacity: visible ? 1.0 : 0.0
    transformOrigin: pointUp ? Item.TopLeft : Item.BottomLeft

    Behavior on scale {
        NumberAnimation {
            duration: Animations.standardFastSpatialDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.standardFastSpatialCurve
        }
    }

    Behavior on opacity {
        NumberAnimation {
            duration: Animations.standardFastEffectsDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.standardFastEffectsCurve
        }
    }

    // Small pointer caret pointing directly toward the top/bottom resize dot
    Rectangle {
        id: pointerCaret
        width: Math.round(14 * Properties.displayScale)
        height: Math.round(14 * Properties.displayScale)
        radius: Math.round(3 * Properties.displayScale)
        rotation: 45
        color: root.color
        x: Math.max(Math.round(22 * Properties.displayScale), Math.min(root.width - Math.round(36 * Properties.displayScale), root.pointerOffsetX - width * 0.5))
        y: root.pointUp ? Math.round(-5 * Properties.displayScale) : (root.height - Math.round(9 * Properties.displayScale))
        z: -1
    }

    // Absorb taps inside menu so backdrop doesn't dismiss prematurely
    TapHandler {}

    Column {
        id: menuCol
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: Math.round(8 * Properties.displayScale)
        spacing: Math.round(4 * Properties.displayScale)

        readonly property bool hasConfig: Boolean(root.widgetDef && root.widgetDef.configView && root.widgetDef.configView.length > 0)
        readonly property var items: hasConfig
            ? [
                { id: "remove", title: "Remove", icon: "close_24dp.svg" },
                { id: "settings", title: "Settings", icon: "settings_fill_24dp.svg" }
            ]
            : [
                { id: "remove", title: "Remove", icon: "close_24dp.svg" }
            ]

        Repeater {
            model: menuCol.items

            Rectangle {
                id: rowItem
                required property var modelData

                width: parent.width
                height: Math.round(46 * Properties.displayScale)
                radius: Math.round(16 * Properties.displayScale)
                color: rowMouse.containsMouse
                    ? Qt.alpha(Colors.surfaceOn, 0.08)
                    : "transparent"

                Behavior on color {
                    ColorAnimation {
                        duration: Animations.standardFastEffectsDuration
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Animations.standardFastEffectsCurve
                    }
                }

                Ripple {
                    id: rowRipple
                    anchors.fill: parent
                    rippleColor: Qt.alpha(Colors.surfaceOn, 0.16)
                }

                Row {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.leftMargin: Math.round(14 * Properties.displayScale)
                    anchors.rightMargin: Math.round(14 * Properties.displayScale)
                    spacing: Math.round(14 * Properties.displayScale)

                    Item {
                        width: Math.round(20 * Properties.displayScale)
                        height: Math.round(20 * Properties.displayScale)
                        anchors.verticalCenter: parent.verticalCenter

                        Image {
                            id: icoImg
                            anchors.centerIn: parent
                            width: Math.round(20 * Properties.displayScale)
                            height: Math.round(20 * Properties.displayScale)
                            source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + (rowItem.modelData.icon))
                            sourceSize: Qt.size(Math.round(20 * Properties.displayScale), Math.round(20 * Properties.displayScale))
                            visible: false
                        }

                        MultiEffect {
                            anchors.fill: icoImg
                            source: icoImg
                            visible: icoImg.status === Image.Ready
                            colorization: 1.0
                            colorizationColor: Colors.surfaceOn
                        }
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: rowItem.modelData.title
                        color: Colors.surfaceOn
                        font.pixelSize: Properties.fontBodyMedium
                        font.weight: Font.Medium
                    }
                }

                MouseArea {
                    id: rowMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onPressed: mouse => rowRipple.burst(mouse.x, mouse.y)
                    onClicked: {
                        const act = rowItem.modelData.id;
                        if (act === "remove") {
                            WidgetService.removeWidget(root.instanceId);
                        } else if (act === "settings") {
                            WidgetService.openWidgetConfig(root.instanceId);
                        }
                    }
                }
            }
        }
    }
}
