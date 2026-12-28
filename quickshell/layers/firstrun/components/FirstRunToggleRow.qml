import QtQuick
import "../../../config"
import "../../../components"

Rectangle {
    id: rowRoot

    property string title: ""
    property string subtitle: ""
    property bool showSwitch: false
    property bool checked: false
    property int rowIndex: 0
    property int count: 1

    signal clicked()
    signal toggled()

    readonly property bool isFirst: rowIndex === 0
    readonly property bool isLast: rowIndex === count - 1

    height: 64
    topLeftRadius: isFirst ? 20 : 4
    topRightRadius: isFirst ? 20 : 4
    bottomLeftRadius: isLast ? 20 : 4
    bottomRightRadius: isLast ? 20 : 4
    clip: true

    color: rowMouse.containsMouse ? "#232A3E" : "#1B2030"
    Behavior on color {
        ColorAnimation { duration: Animations.expressiveFastEffectsDuration }
    }

    Ripple {
        id: rowRipple
        anchors.fill: parent
        rippleColor: Qt.alpha("#E3E8F8", 0.12)
    }

    MouseArea {
        id: rowMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPressed: (m) => rowRipple.burst(m.x, m.y)
        onClicked: {
            if (rowRoot.showSwitch) rowRoot.toggled();
            else rowRoot.clicked();
        }
    }

    Row {
        anchors.fill: parent
        anchors.leftMargin: 18
        anchors.rightMargin: 16
        spacing: 12

        Column {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - (rowRoot.showSwitch ? 64 : 0)
            spacing: 2

            Text {
                width: parent.width
                text: rowRoot.title
                color: "#E3E8F8"
                font.pixelSize: 15
                font.weight: Font.Medium
                elide: Text.ElideRight
            }

            Text {
                width: parent.width
                visible: text.length > 0
                text: rowRoot.subtitle
                color: "#A6B0CC"
                font.pixelSize: 12
                elide: Text.ElideRight
            }
        }

        FirstRunSwitch {
            visible: rowRoot.showSwitch
            anchors.verticalCenter: parent.verticalCenter
            checked: rowRoot.checked
            onToggled: rowRoot.toggled()
        }
    }
}
