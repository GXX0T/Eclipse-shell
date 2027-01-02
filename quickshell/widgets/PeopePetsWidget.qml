// @widget id: people_pets
// @widget title: People & pets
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
// @widget description: Material 3 Expressive photo frame widget
import QtQuick
import "./components"
import "../M3"

PhotoFrameWidgetBase {
    frameType: "shape"
    m3Shape: M3Shapes.cookie4
}
