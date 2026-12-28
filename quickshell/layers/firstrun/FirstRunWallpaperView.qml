import QtQuick
import "components"
import "../../config"
import "../../M3"
import "../../services"

Item {
    id: root
    signal backRequested()
    signal nextRequested()

    Item {
        anchors.fill: parent
        Column {
            id: topCol
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            spacing: 10
            Text { width: parent.width; text: "Wallpaper & style"; color: "#E3E3E3"; font.pixelSize: 32; wrapMode: Text.WordWrap }
            Text { width: parent.width; text: "Tap a wallpaper to generate your Material 3 color palette."; color: "#C4C7C5"; font.pixelSize: 15; wrapMode: Text.WordWrap }
        }
        Column {
            anchors.top: topCol.bottom
            anchors.topMargin: 20
            anchors.left: parent.left
            anchors.right: parent.right
            spacing: 16
            M3Carousel {
                width: parent.width
                itemHeight: Math.max(124, Math.min(184, height * 0.25))
                model: WallpaperService.wallpapers.filter(p => !WallpaperService.isVideo(p))
                onItemClicked: (idx, item) => WallpaperService.setWallpaper(item, Qt.point(0.5, 0.5))
            }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 8
                Repeater {
                    model: ["neutral", "soft", "bright", "bold"]
                    FirstRunButton {
                        required property string modelData
                        width: Math.floor((parent.width - 24) / 4)
                        implicitHeight: 42
                        text: modelData.charAt(0).toUpperCase() + modelData.slice(1)
                        variant: (ColorService.colorSourceMode === "wallpaper" && ColorService.paletteStyle === modelData)
                            ? "filled" : "tonal"
                        onClicked: ColorService.setPaletteStyle(modelData)
                    }
                }
            }
            FirstRunToggleRow {
                width: parent.width
                rowIndex: 0
                count: 1
                showSwitch: true
                checked: DisplayService.darkTheme
                title: "Dark theme"
                subtitle: "Generates dark surface and accent tokens"
                onToggled: DisplayService.darkTheme = !DisplayService.darkTheme
            }
        }
        Row {
            width: parent.width
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            spacing: 12
            FirstRunButton {
                width: Math.floor((parent.width - 12) / 2)
                text: "Back"
                variant: "outlined"
                onClicked: root.backRequested()
            }

            FirstRunButton {
                width: Math.floor((parent.width - 12) / 2)
                text: "Next"
                variant: "filled"
                onClicked: root.nextRequested()
            }
        }
    }
}
