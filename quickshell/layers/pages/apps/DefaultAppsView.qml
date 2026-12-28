// layers/pages/apps/DefaultAppsView.qml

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

    Component.onCompleted: AppService.refreshDefaults()

    FontLoader {
        id: googleSansFlex
        source: "../../../fonts/GoogleSansFlex.ttf"
    }

    // Top bar: [ <- ]  Default apps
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

        Text {
            Layout.fillWidth: true
            text: "Default apps"
            font.family: googleSansFlex.name
            font.pixelSize: Properties.fontTitleLarge
            font.weight: Font.Normal
            color: Colors.surfaceOn
            elide: Text.ElideRight
        }
    }

    // Default app categories
    Column {
        width: parent.width
        spacing: Properties.popupListSpacing

        Repeater {
            model: AppService.defaultAppCategories

            M3SegmentedItem {
                required property var modelData
                required property int index

                readonly property var currentApp: {
                    const _b = AppService.defaultBrowserId;
                    const _mu = AppService.defaultMusicId;
                    const _v = AppService.defaultVideoId;
                    const _f = AppService.defaultFilesId;
                    const _e = AppService.defaultEditorId;
                    const _em = AppService.defaultEmailId;
                    const _all = AppService.allApps;
                    return AppService.currentDefaultAppForRole(modelData.key);
                }

                width: parent.width
                rowIndex: index
                count: AppService.defaultAppCategories.length
                title: modelData.title
                subtitle: currentApp ? currentApp.name : "None"
                iconSource: currentApp ? currentApp.iconUrl : Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + (modelData.fallbackIcon))
                iconFallback: currentApp ? currentApp.name.charAt(0).toUpperCase() : modelData.title.charAt(0).toUpperCase()
                plainIcon: currentApp === null
                onClicked: {
                    if (viewRoot.appsPage) {
                        viewRoot.appsPage.selectedDefaultRole = modelData;
                        viewRoot.appsPage.subPage = "default_app_picker";
                    }
                }
            }
        }
    }
}