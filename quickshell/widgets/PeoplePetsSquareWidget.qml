// @widget id: people_pets_square
// @widget title: People & pets (Square)
// @widget category: Photos
// @widget icon: add_photo_alternate_24dp.svg
// @widget defaultCols: 2
// @widget defaultRows: 2
// @widget minCols: 1
// @widget minRows: 1
// @widget maxCols: 6
// @widget maxRows: 4
// @widget configView: PhotoFrameView.qml
// @widget configTitle: Select a frame style
// @widget description: Material 3 rounded square photo frame
// @widget hiddenInPicker: true
import QtQuick
import "./components"

PhotoFrameWidgetBase {
    frameType: "squircle"
}
