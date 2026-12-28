// M3/M3SubPageHeader.qml
import QtQuick
import Quickshell
import QtQuick.Layouts
import QtQuick.Effects
import ".."
import "../config"
import "../components"
RowLayout {
    id: root
    property string title: ""
    property bool blocked: false
    property bool hideBackButton: false
    signal backClicked()

    width: parent ? parent.width : 500
    spacing: Properties.sys.grid.md

    Rectangle {
        visible: !root.hideBackButton
        Layout.preferredWidth: Properties.pillHeight
        Layout.preferredHeight: Properties.pillHeight
        radius: Properties.radius
        clip: true
        color: root.blocked ? Qt.alpha(Colors.surfaceOn, 0.06) : (backMouse.containsMouse ? Qt.alpha(Colors.surfaceOn, 0.10) : Colors.surfaceContainerHigh)
        opacity: root.blocked ? 0.5 : 1.0

        Ripple {
            id: backRipple
            anchors.fill: parent
            rippleColor: Qt.alpha(Colors.surfaceOn, 0.18)
        }

        Item {
            anchors.centerIn: parent
            width: Math.round(Properties.sys.grid.xl * Properties.displayScale)
            height: Math.round(Properties.sys.grid.xl * Properties.displayScale)

            Image {
                id: backIconImg
                anchors.fill: parent
                visible: false
                sourceSize: Qt.size(width * 2, height * 2)
                source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("arrow_back_24dp.svg"))
            }

            MultiEffect {
                anchors.fill: backIconImg
                source: backIconImg
                visible: backIconImg.status === Image.Ready
                autoPaddingEnabled: false
                colorization: 1.0
                colorizationColor: Colors.surfaceOn
            }

            Text {
                anchors.fill: parent
                visible: backIconImg.status !== Image.Ready
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: "\u2190"
                color: Colors.surfaceOn
                font.pixelSize: Math.round(18 * Properties.displayScale)
            }
        }

        MouseArea {
            id: backMouse
            anchors.fill: parent
            hoverEnabled: true
            enabled: !root.blocked
            cursorShape: root.blocked ? Qt.ForbiddenCursor : Qt.PointingHandCursor
            onPressed: (mouse) => backRipple.burst(mouse.x, mouse.y)
            onClicked: {
                if (!root.blocked) {
                    root.backClicked()
                }
            }
        }
    }

    Text {
        Layout.fillWidth: true
        text: root.title
        color: Colors.surfaceOn
        font.pixelSize: Properties.fontTitleMedium
        font.weight: Font.DemiBold
        elide: Text.ElideRight
    }
}
