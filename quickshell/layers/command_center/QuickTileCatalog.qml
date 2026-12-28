// layers/command_center/QuickTileCatalog.qml
import QtQuick
import Quickshell
import QtQuick.Layouts
import QtQuick.Effects
import "../.."
import "../../config"
import "../../components"
Flickable {
    id: catalogFlick

    required property var registry
    property real circleSize: Properties.sys.grid.unit64 + Properties.sys.grid.micro
    property real itemGap: Properties.unionPadding

    clip: true
    contentWidth: width
    contentHeight: catalogColumn.implicitHeight + Properties.unionMargin
    boundsBehavior: Flickable.StopAtBounds

    FontLoader {
        id: googleSansFlex
        source: "../../fonts/GoogleSansFlex.ttf"
    }

    ColumnLayout {
        id: catalogColumn
        width: catalogFlick.width
        spacing: Properties.unionMargin + Properties.sys.grid.xs

        Repeater {
            model: catalogFlick.registry.tileGroups

            ColumnLayout {
                id: groupSection
                required property var modelData
                Layout.fillWidth: true
                spacing: Properties.unionMargin

                // Section Header
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Properties.unionPadding

                    Item {
                        width: Properties.popupIconSize
                        height: Properties.popupIconSize

                        Image {
                            id: catIconImg
                            anchors.fill: parent
                            visible: false
                            source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + (groupSection.modelData.icon))
                            sourceSize: Qt.size(width * 2, height * 2)
                        }

                        MultiEffect {
                            anchors.fill: catIconImg
                            source: catIconImg
                            autoPaddingEnabled: false
                            colorization: 1.0
                            colorizationColor: Colors.surfaceOn
                        }
                    }

                    Text {
                        text: groupSection.modelData.name
                        font.family: googleSansFlex.name
                        font.pixelSize: Properties.sys.typescale.titleSmall
                        font.weight: Properties.sys.typescale.weightEmphasized
                        color: Colors.surfaceOn
                        Layout.fillWidth: true
                    }
                }

                // 4-Column Circular Tile Grid with "+" Add Badges
                GridLayout {
                    Layout.fillWidth: true
                    columns: 4
                    rowSpacing: Properties.unionMargin
                    columnSpacing: catalogFlick.itemGap

                    Repeater {
                        model: groupSection.modelData.ids

                        Item {
                            id: catTileItem
                            required property string modelData
                            readonly property var meta: catalogFlick.registry.tileMeta(modelData, function() {})
                            readonly property bool alreadyAdded: catalogFlick.registry.isActiveTile(modelData)

                            Layout.fillWidth: true
                            implicitHeight: catalogFlick.circleSize + Properties.sys.grid.unit24 + Properties.sys.grid.xs

                            ColumnLayout {
                                anchors.top: parent.top
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: Math.min(parent.width, catalogFlick.circleSize + Properties.sys.grid.md)
                                spacing: Properties.sys.grid.xs

                                Item {
                                    Layout.alignment: Qt.AlignHCenter
                                    width: catalogFlick.circleSize
                                    height: catalogFlick.circleSize

                                    Rectangle {
                                        anchors.fill: parent
                                        radius: width / 2
                                        clip: true
                                        color: catTileItem.alreadyAdded
                                            ? Qt.alpha(Colors.surfaceContainerHigh, Properties.transparency * 0.45)
                                            : Qt.alpha(Colors.surfaceContainerHigh, Properties.transparency)

                                        Ripple {
                                            id: addRipple
                                            anchors.fill: parent
                                            maskRadius: width / 2
                                            rippleColor: Qt.alpha(Colors.surfaceOn, 0.18)
                                        }

                                        Item {
                                            anchors.centerIn: parent
                                            width: Properties.sys.grid.unit24
                                            height: Properties.sys.grid.unit24
                                            opacity: catTileItem.alreadyAdded ? 0.38 : 1.0

                                            Image {
                                                id: itemIconImg
                                                anchors.fill: parent
                                                visible: false
                                                source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + (catTileItem.meta.icon))
                                                sourceSize: Qt.size(width * 2, height * 2)
                                            }

                                            MultiEffect {
                                                anchors.fill: itemIconImg
                                                source: itemIconImg
                                                autoPaddingEnabled: false
                                                colorization: 1.0
                                                colorizationColor: Colors.surfaceOn
                                            }
                                        }

                                        MouseArea {
                                            anchors.fill: parent
                                            enabled: !catTileItem.alreadyAdded
                                            cursorShape: catTileItem.alreadyAdded ? Qt.ArrowCursor : Qt.PointingHandCursor
                                            onPressed: (m) => addRipple.burst(m.x, m.y)
                                            onClicked: catalogFlick.registry.addTile(catTileItem.modelData)
                                        }
                                    }

                                    // Coral "+" Badge in Top-Right
                                    Rectangle {
                                        visible: !catTileItem.alreadyAdded
                                        width: Properties.sys.grid.unit20 + Properties.sys.grid.micro
                                        height: Properties.sys.grid.unit20 + Properties.sys.grid.micro
                                        radius: width / 2
                                        color: Colors.primary
                                        anchors.top: parent.top
                                        anchors.right: parent.right

                                        Text {
                                            anchors.centerIn: parent
                                            text: "+"
                                            font.family: googleSansFlex.name
                                            font.pixelSize: Properties.sys.typescale.labelMedium
                                            font.weight: Properties.sys.typescale.weightEmphasized
                                            color: Colors.primaryOn
                                        }
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    horizontalAlignment: Text.AlignHCenter
                                    text: catTileItem.meta.title
                                    font.family: googleSansFlex.name
                                    font.pixelSize: Properties.sys.typescale.labelSmall
                                    font.weight: Properties.sys.typescale.weightRegular
                                    color: catTileItem.alreadyAdded ? Qt.alpha(Colors.surfaceOn, 0.42) : Colors.surfaceOn
                                    maximumLineCount: 2
                                    wrapMode: Text.WordWrap
                                    elide: Text.ElideRight
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}