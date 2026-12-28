// M3/SelectionTileComponent.qml
import QtQuick
import Quickshell
import QtQuick.Effects
import "../../../.."
import "../../../../config"
import "../../../../M3"
Column {
    id: tileRoot

    property string label: ""
    property bool selected: false
    property bool blocked: false
    property real tileSize: Properties.m3SelectionTileSize
    property Component contentDelegate: null

    signal clicked()

    spacing: Properties.sys.grid.sm

    Rectangle {
        id: card
        anchors.horizontalCenter: parent.horizontalCenter
        width: tileRoot.tileSize
        height: tileRoot.tileSize
        radius: Properties.m3ClockDialButtonRadius
        clip: true
        color: tileRoot.blocked ? Qt.alpha(Colors.surfaceOn, 0.12) : Qt.alpha(Colors.secondary, 0.12)
        border.width: tileRoot.blocked ? 0 : (tileRoot.selected ? Properties.sys.grid.micro : 0)
        border.color: Colors.primary
        opacity: tileRoot.blocked ? 0.38 : 1.0

        Loader {
            anchors.centerIn: parent
            sourceComponent: tileRoot.contentDelegate
        }

        // Bottom-right checkmark circle badge
        Rectangle {
            visible: tileRoot.selected
            z: 2
            width: Math.round(18 * Properties.displayScale)
            height: Math.round(18 * Properties.displayScale)
            radius: width / 2
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: Properties.sys.grid.sm
            color: Colors.primary

            Item {
                anchors.centerIn: parent
                width: Properties.sys.grid.md
                height: Properties.sys.grid.md

                Image {
                    id: checkImg
                    anchors.fill: parent
                    visible: false
                    sourceSize: Qt.size(Math.round(24 * Properties.displayScale), Math.round(24 * Properties.displayScale))
                    source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("check_24dp.svg"))
                }

                MultiEffect {
                    anchors.fill: checkImg
                    source: checkImg
                    visible: checkImg.status === Image.Ready
                    autoPaddingEnabled: false
                    colorization: 1.0
                    colorizationColor: Colors.primaryOn
                }
            }
        }

        MouseArea {
            id: tileMouse
            z: 3
            anchors.fill: parent
            cursorShape: tileRoot.blocked ? Qt.ForbiddenCursor : Qt.PointingHandCursor
            enabled: !tileRoot.blocked
            onClicked: {
                if (!tileRoot.blocked) {
                    tileRoot.clicked()
                }
            }
        }
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        text: tileRoot.label
        color: tileRoot.blocked ? Qt.alpha(Colors.surfaceOn, 0.38) : Colors.surfaceOn
        font.pixelSize: Properties.fontBodySmall
        font.weight: tileRoot.selected ? Font.DemiBold : Font.Normal
    }
}
