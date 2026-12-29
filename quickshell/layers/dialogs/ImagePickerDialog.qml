// layers/dialogs/ImagePickerDialog.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Qt.labs.folderlistmodel
import Quickshell
import "../.."
import "../../config"
import "../../M3"

Item {
    id: root
    anchors.fill: parent
    visible: isOpen || opacity > 0.005
    opacity: isOpen ? 1.0 : 0.0
    z: 55

    property bool isOpen: false
    property string title: "Choose photo"
    property string currentFolder: "file://" + (Quickshell.env("HOME") || "") + "/Pictures"

    signal fileSelected(string filePath)
    signal cancelled()

    readonly property string homeUrl: "file://" + (Quickshell.env("HOME") || "")
    readonly property bool isCompact: width < 520

    function iconUrl(name) {
        return Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + name);
    }

    function openPicker(dialogTitle, startFolder) {
        title = dialogTitle || "Choose photo";
        if (startFolder && startFolder.length > 0) {
            currentFolder = startFolder.startsWith("file://") ? startFolder : ("file://" + startFolder);
        } else {
            currentFolder = homeUrl + "/Pictures";
        }
        isOpen = true;
    }

    function close() {
        isOpen = false;
    }

    Behavior on opacity {
        NumberAnimation {
            duration: Animations.expressiveFastEffectsDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.expressiveFastEffectsCurve
        }
    }

    // Scrim
    Rectangle {
        anchors.fill: parent
        color: Qt.alpha("#000000", 0.56)

        MouseArea {
            anchors.fill: parent
            onClicked: {
                root.cancelled();
                root.close();
            }
        }
    }

    // Responsive Google Photos–Style M3 Dialog
    Rectangle {
        id: card
        width: Math.min(Math.round(700 * Properties.displayScale), parent.width - (root.isCompact ? 16 : 32))
        height: Math.min(Math.round(600 * Properties.displayScale), parent.height - (root.isCompact ? 24 : 36))
        anchors.centerIn: parent
        radius: root.isCompact ? 24 : 28
        color: Colors.surfaceContainerHigh
        clip: true
        scale: root.isOpen ? 1.0 : 0.94

        Behavior on scale {
            NumberAnimation {
                duration: Animations.expressiveFastSpatialDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveFastSpatialCurve
            }
        }

        MouseArea { anchors.fill: parent }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: root.isCompact ? 14 : 20
            spacing: root.isCompact ? 10 : 14

            // Top Header
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Rectangle {
                    Layout.preferredWidth: 36
                    Layout.preferredHeight: 36
                    radius: 18
                    color: upMouse.containsMouse ? Qt.alpha(Colors.surfaceOn, 0.12) : Qt.alpha(Colors.secondary, 0.14)

                    Item {
                        anchors.centerIn: parent
                        width: 20
                        height: 20

                        Image {
                            id: upSvg
                            anchors.fill: parent
                            visible: false
                            sourceSize: Qt.size(40, 40)
                            source: root.iconUrl("arrow_upward_24dp.svg")
                        }

                        MultiEffect {
                            anchors.fill: upSvg
                            source: upSvg
                            visible: upSvg.status === Image.Ready
                            autoPaddingEnabled: false
                            colorization: 1.0
                            colorizationColor: Colors.surfaceOn
                        }
                    }

                    MouseArea {
                        id: upMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (folderModel.parentFolder.toString().length > 0) {
                                root.currentFolder = folderModel.parentFolder.toString();
                            }
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1

                    Text {
                        Layout.fillWidth: true
                        text: root.title
                        font.pixelSize: root.isCompact ? Properties.fontTitleMedium : Properties.fontTitleLarge
                        font.weight: Font.DemiBold
                        color: Colors.surfaceOn
                        elide: Text.ElideRight
                    }

                    Text {
                        Layout.fillWidth: true
                        text: decodeURIComponent(root.currentFolder.replace(/^file:\/\//, ""))
                        font.pixelSize: Properties.fontLabelSmall
                        color: Colors.outline
                        elide: Text.ElideMiddle
                    }
                }

                Rectangle {
                    Layout.preferredWidth: 36
                    Layout.preferredHeight: 36
                    radius: 18
                    color: closeMouse.containsMouse ? Qt.alpha(Colors.surfaceOn, 0.12) : "transparent"

                    Item {
                        anchors.centerIn: parent
                        width: 20
                        height: 20

                        Image {
                            id: closeSvg
                            anchors.fill: parent
                            visible: false
                            sourceSize: Qt.size(40, 40)
                            source: root.iconUrl("close_24dp.svg")
                        }

                        MultiEffect {
                            anchors.fill: closeSvg
                            source: closeSvg
                            visible: closeSvg.status === Image.Ready
                            autoPaddingEnabled: false
                            colorization: 1.0
                            colorizationColor: Colors.surfaceVariantOn
                        }
                    }

                    MouseArea {
                        id: closeMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.cancelled();
                            root.close();
                        }
                    }
                }
            }

            // Horizontally Scrollable Location Chips (Never clips on narrow screens)
            Flickable {
                Layout.fillWidth: true
                Layout.preferredHeight: locRow.implicitHeight
                contentWidth: locRow.implicitWidth
                contentHeight: locRow.implicitHeight
                flickableDirection: Flickable.HorizontalFlick
                boundsBehavior: Flickable.StopAtBounds
                clip: true

                Row {
                    id: locRow
                    spacing: 8

                    Repeater {
                        model: [
                            { label: "Pictures", path: root.homeUrl + "/Pictures" },
                            { label: "Wallpapers", path: root.homeUrl + "/Pictures/wallpapers" },
                            { label: "Downloads", path: root.homeUrl + "/Downloads" },
                            { label: "Home", path: root.homeUrl }
                        ]

                        M3PillButton {
                            required property var modelData
                            text: modelData.label
                            variant: root.currentFolder === modelData.path ? "filled" : "tonal"
                            onClicked: root.currentFolder = modelData.path
                        }
                    }
                }
            }
            // Google Photos–Style Tight Photo Mosaic
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 20
                color: Colors.surfaceContainerLowest
                clip: true

                FolderListModel {
                    id: folderModel
                    folder: root.currentFolder
                    nameFilters: ["*.png", "*.jpg", "*.jpeg", "*.webp", "*.PNG", "*.JPG", "*.JPEG", "*.WEBP"]
                    showDirsFirst: true
                    showDotAndDotDot: false
                    sortField: FolderListModel.Time
                }

                GridView {
                    id: photoGrid
                    anchors.fill: parent
                    anchors.margins: 4
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    readonly property int cols: Math.max(3, Math.floor(width / Math.round(124 * Properties.displayScale)))
                    readonly property real gap: 3
                    cellWidth: Math.floor(width / cols)
                    cellHeight: cellWidth

                    model: folderModel

                    delegate: Item {
                        required property string fileName
                        required property url fileUrl
                        required property bool fileIsDir

                        width: photoGrid.cellWidth
                        height: photoGrid.cellHeight

                        Rectangle {
                            id: tileFrame
                            anchors.fill: parent
                            anchors.margins: photoGrid.gap / 2
                            // Sharp 2px inner corners on photos just like Google Photos; rounded 14px on folder albums
                            radius: fileIsDir ? 14 : 2
                            color: fileIsDir
                                ? (tileMouse.containsMouse ? Colors.secondaryContainer : Colors.surfaceContainer)
                                : Colors.surfaceContainer
                            clip: true

                            // Folder Album Tile
                            ColumnLayout {
                                visible: fileIsDir
                                anchors.centerIn: parent
                                width: parent.width - 12
                                spacing: 6

                                Item {
                                    Layout.alignment: Qt.AlignHCenter
                                    width: root.isCompact ? 24 : 30
                                    height: width

                                    Image {
                                        id: folderSvg
                                        anchors.fill: parent
                                        visible: false
                                        sourceSize: Qt.size(60, 60)
                                        source: root.iconUrl("folder_fill_24dp.svg")
                                    }

                                    MultiEffect {
                                        anchors.fill: folderSvg
                                        source: folderSvg
                                        visible: folderSvg.status === Image.Ready
                                        autoPaddingEnabled: false
                                        colorization: 1.0
                                        colorizationColor: tileMouse.containsMouse ? Colors.secondaryContainerOn : Colors.primary
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: fileName
                                    font.pixelSize: root.isCompact ? 11 : 12
                                    font.weight: Font.DemiBold
                                    color: tileMouse.containsMouse ? Colors.secondaryContainerOn : Colors.surfaceOn
                                    horizontalAlignment: Text.AlignHCenter
                                    elide: Text.ElideRight
                                }
                            }

                            // Edge-to-Edge Google Photos Photo Tile
                            Image {
                                id: thumbImg
                                visible: !fileIsDir
                                anchors.fill: parent
                                asynchronous: true
                                cache: true
                                fillMode: Image.PreserveAspectCrop
                                sourceSize: Qt.size(300, 300)
                                source: fileIsDir ? "" : fileUrl
                                scale: tileMouse.containsMouse ? 1.03 : 1.0

                                Behavior on scale {
                                    NumberAnimation {
                                        duration: Animations.expressiveFastSpatialDuration
                                        easing.type: Easing.BezierSpline
                                        easing.bezierCurve: Animations.expressiveFastSpatialCurve
                                    }
                                }
                            }

                            // Google Photos top-left circular check badge on hover
                            Rectangle {
                                visible: !fileIsDir && tileMouse.containsMouse
                                width: 22
                                height: 22
                                radius: 11
                                anchors.left: parent.left
                                anchors.top: parent.top
                                anchors.margins: 6
                                color: Colors.primary

                                Item {
                                    anchors.centerIn: parent
                                    width: 14
                                    height: 14

                                    Image {
                                        id: checkSvg
                                        anchors.fill: parent
                                        visible: false
                                        sourceSize: Qt.size(28, 28)
                                        source: root.iconUrl("check_24dp.svg")
                                    }

                                    MultiEffect {
                                        anchors.fill: checkSvg
                                        source: checkSvg
                                        visible: checkSvg.status === Image.Ready
                                        autoPaddingEnabled: false
                                        colorization: 1.0
                                        colorizationColor: Colors.primaryOn
                                    }
                                }
                            }

                            MouseArea {
                                id: tileMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (fileIsDir) {
                                        root.currentFolder = fileUrl.toString();
                                    } else {
                                        const raw = fileUrl.toString();
                                        const clean = raw.startsWith("file://") ? decodeURIComponent(raw.slice(7)) : raw;
                                        root.fileSelected(clean);
                                        root.close();
                                    }
                                }
                            }
                        }
                    }
                }

                Text {
                    visible: folderModel.count === 0
                    anchors.centerIn: parent
                    text: "No photos in this folder"
                    font.pixelSize: Properties.fontBodyMedium
                    color: Colors.outline
                }
            }
        }
    }
}
