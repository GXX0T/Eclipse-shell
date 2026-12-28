// widgets/components/WidgetConfigOptionCard.qml
import QtQuick
import "../.."
import "../../config"
import "../../components"

Rectangle {
    id: card

    property string label: ""
    property bool selected: false
    default property alias previewContent: previewHost.data
    readonly property int cardPad: Properties.sys.grid.md
    readonly property int cardSpacing: Properties.sys.grid.sm

    signal clicked()

    width: parent ? parent.width : Math.round(200 * Properties.displayScale)
    implicitHeight: innerCol.implicitHeight + (cardPad * 2)
    height: implicitHeight
    clip: true
    radius: Properties.sys.shape.innerRadius(Properties.sys.shape.extraLarge, Properties.sys.grid.lg)
    color: card.selected
        ? Qt.alpha(Colors.primary, 0.14)
        : (cardMouse.containsMouse ? Qt.alpha(Colors.surfaceOn, 0.05) : "transparent")

    Ripple {
        id: cardRipple
        anchors.fill: parent
        rippleColor: Qt.alpha(Colors.surfaceOn, 0.14)
    }

    Column {
        id: innerCol
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: card.cardPad
        spacing: card.cardSpacing

        Item {
            id: previewHost
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.round(card.width * 0.62)
            height: width
            clip: true
        }

        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: card.label
            color: card.selected ? Colors.primary : Colors.surfaceOn
            font.pixelSize: Properties.fontBodyMedium
            font.weight: card.selected ? Font.DemiBold : Font.Normal
            elide: Text.ElideRight
        }
    }

    MouseArea {
        id: cardMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPressed: mouse => cardRipple.burst(mouse.x, mouse.y)
        onClicked: card.clicked()
    }
}
