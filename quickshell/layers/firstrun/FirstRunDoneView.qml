import QtQuick
import "components"
import "../../config"
import "../../M3"

Item {
    id: root
    signal backRequested()
    signal nextRequested()

    Item {
        anchors.fill: parent
        Column {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            spacing: 12
            Text { width: parent.width; text: "You're all set"; color: "#E3E3E3"; font.pixelSize: 34; wrapMode: Text.WordWrap }
            Text { width: parent.width; text: "Everything is saved to shell.json. You can adjust any setting anytime from the Command Center."; color: "#C4C7C5"; font.pixelSize: 15; wrapMode: Text.WordWrap }
        }
        Item {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: 4
            width: 184; height: 184
            M3Shape { anchors.fill: parent; shape: M3Shapes.sunny; color: "#4B83F2" }
            Text { anchors.centerIn: parent; text: "✓"; color: "#091838"; font.pixelSize: 56; font.weight: Font.Medium }
        }
        FirstRunButton {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            width: 320
            text: "Finish"
            variant: "filled"
            onClicked: root.nextRequested()
        }
    }
}
