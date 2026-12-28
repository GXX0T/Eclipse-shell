// layers/pages/system/SoftwareUpdatesView.qml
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
    id: updRoot
    width: parent ? parent.width : 540
    spacing: Properties.sys.grid.xl

    signal openSystemUpdateRequested()
    signal openEclipseUpdateRequested()

    FontLoader {
        id: googleSansFlex
        source: "../../../fonts/GoogleSansFlex.ttf"
    }

    // Hero status banner
    Rectangle {
        width: parent.width
        height: 92
        radius: 26
        color: Qt.alpha(Colors.secondary, 0.12)

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 20
            anchors.rightMargin: 20
            spacing: 18

            Rectangle {
                Layout.preferredWidth: 56
                Layout.preferredHeight: 56
                radius: Properties.sys.shape.extraLarge
                color: UpdateService.hasUpdates ? "#4E3400" : "#0F5223"

                Item {
                    anchors.centerIn: parent
                    width: Math.round(28 * Properties.displayScale)
                    height: Math.round(28 * Properties.displayScale)

                    Image {
                        id: heroDeviceSvg
                        anchors.fill: parent
                        visible: false
                        sourceSize: Qt.size(Math.round(56 * Properties.displayScale), Math.round(56 * Properties.displayScale))
                        source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("system_update_24dp.svg"))
                    }

                    MultiEffect {
                        anchors.fill: heroDeviceSvg
                        source: heroDeviceSvg
                        autoPaddingEnabled: false
                        colorization: 1.0
                        colorizationColor: UpdateService.hasUpdates ? "#FFB74D" : "#6DD58C"
                    }
                }
            }

            Text {
                Layout.fillWidth: true
                text: UpdateService.statusHeadline
                font.family: googleSansFlex.name
                font.pixelSize: Properties.fontTitleMedium
                font.weight: Font.Normal
                color: Colors.surfaceOn
                wrapMode: Text.WordWrap
            }
        }
    }

    // Segmented update rows
    Column {
        width: parent.width
        spacing: Properties.popupListSpacing

        M3SegmentedItem {
            width: parent.width
            rowIndex: 0
            count: 2
            title: "System update"
            subtitle: UpdateService.hasUpdates
                ? UpdateService.statusHeadline
                : ("Updated to " + UpdateService.lastUpdateDateText)
            iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("check_circle_fill_24dp.svg"))
            plainIcon: true
            onClicked: updRoot.openSystemUpdateRequested()
        }

        M3SegmentedItem {
            width: parent.width
            rowIndex: 1
            count: 2
            title: "Eclipse update"
            subtitle: UpdateService.eclipseStatusSubtitle
            iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("logo.svg"))
            plainIcon: true
            onClicked: updRoot.openEclipseUpdateRequested()
        }
    }
}
