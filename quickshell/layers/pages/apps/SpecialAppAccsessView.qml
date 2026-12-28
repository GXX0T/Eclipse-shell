// layers/pages/apps/SpecialAppAccessView.qml

import QtQuick
import Quickshell
import QtQuick.Layouts
import QtQuick.Effects
import "../../.."
import "../../../config"
import "../../../components"
import "../../../M3"
import "../../../services"
Column {
    id: viewRoot
    property var appsPage: null
    width: parent ? parent.width : 540
    spacing: Properties.sys.grid.xl

    FontLoader {
        id: googleSansFlex
        source: "../../../fonts/GoogleSansFlex.ttf"
    }

    // Top bar: [ <- ]
    RowLayout {
        width: parent.width
        spacing: Properties.sys.grid.md

        Rectangle {
            Layout.preferredWidth: Properties.pillHeight
            Layout.preferredHeight: Properties.pillHeight
            radius: Properties.radius
            clip: true
            color: backMouse.containsMouse ? Qt.alpha(Colors.surfaceOn, 0.10) : Colors.surfaceContainerHigh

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
                cursorShape: Qt.PointingHandCursor
                onPressed: (mouse) => backRipple.burst(mouse.x, mouse.y)
                onClicked: {
                    if (viewRoot.appsPage) {
                        viewRoot.appsPage.subPage = "main";
                    }
                }
            }
        }

        Item {
            Layout.fillWidth: true
        }
    }

    // Page title
    Text {
        width: parent.width
        text: "Special app access"
        font.family: googleSansFlex.name
        font.pixelSize: Properties.fontHeadlineLarge
        font.weight: Font.Normal
        color: Colors.surfaceOn
        leftPadding: Properties.sys.grid.xs
    }

    // Category list
    Column {
        width: parent.width
        spacing: Properties.popupListSpacing

        Repeater {
            model: AppService.specialAccessCategories

            M3SegmentedItem {
                required property var modelData
                required property int index

                width: parent.width
                rowIndex: index
                count: AppService.specialAccessCategories.length
                hideIcon: true
                title: modelData.title
                subtitle: AppService.specialAccessSummary(modelData.key)
                onClicked: {
                    if (viewRoot.appsPage) {
                        viewRoot.appsPage.selectedSpecialAccess = modelData;
                        viewRoot.appsPage.subPage = "special_access_apps";
                    }
                }
            }
        }
    }
}
