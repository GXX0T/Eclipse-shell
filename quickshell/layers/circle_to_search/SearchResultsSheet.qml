// layers/circle_to_search/SearchResultsSheet.qml

import QtQuick
import Quickshell
import QtQuick.Layouts
import QtQuick.Effects
import "../../config"
import "../../M3"
import "../../services"
Item {
    id: sheetRoot
    anchors.fill: parent
    visible: isOpen || sheetHeight > 2

    readonly property bool isOpen: CircleSearchService.active && CircleSearchService.stage === "results"

    // 3 detents: "peek" (72px bar), "half" (54% screen height), "expanded" (88% screen height)

    property string detent: "half"
    property bool draggingSheet: false
    property real dragHeight: 0

    readonly property real peekHeight: 72
    readonly property real halfHeight: Math.max(360, sheetRoot.height * 0.54)
    readonly property real expandedHeight: Math.max(halfHeight + 120, sheetRoot.height * 0.88)

    readonly property real targetHeight: {
        if (!isOpen) return 0;
        if (detent === "peek") return peekHeight;
        if (detent === "expanded") return expandedHeight;
        return halfHeight;
    }

    property real sheetHeight: draggingSheet ? dragHeight : targetHeight

    Behavior on sheetHeight {
        enabled: !sheetRoot.draggingSheet

        NumberAnimation {
            duration: Animations.expressiveDefaultSpatialDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.expressiveDefaultSpatialCurve
        }
    }

    onIsOpenChanged: {
        if (isOpen) {
            detent = "half";
        }
    }

    // Distribute results into 3 balanced masonry columns with variable aspect heights

    readonly property var masonryColumns: {
        const items = CircleSearchService.results || [];
        const cols = [[], [], []];
        const heights = [0, 0, 0];
        for (let i = 0; i < items.length; ++i) {
            let minIdx = 0;
            if (heights[1] < heights[minIdx]) minIdx = 1;
            if (heights[2] < heights[minIdx]) minIdx = 2;

            const aspect = items[i].aspectRatio || 1.0;
            cols[minIdx].push(items[i]);
            heights[minIdx] += aspect + 0.35;
        }
        return cols;
    }

    FontLoader {
        id: googleSansFlex
        source: "../../fonts/GoogleSansFlex.ttf"
    }

    // Borderless bottom sheet container with smooth top-corner mask

    Rectangle {
        id: sheetCard
        readonly property real targetWidth: Math.max(560, Math.min(960, sheetRoot.width * 0.58))

        width: targetWidth
        height: Math.max(0, sheetRoot.sheetHeight)
        anchors.horizontalCenter: parent.horizontalCenter
        y: sheetRoot.height - height

        color: "#131314"
        topLeftRadius: 28
        topRightRadius: 28
        bottomLeftRadius: 0
        bottomRightRadius: 0
        border.width: 0
        clip: false

        layer.enabled: true
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: ShaderEffectSource {
                sourceItem: Rectangle {
                    width: sheetCard.width
                    height: Math.max(1, sheetCard.height)
                    color: "#FFFFFF"
                    topLeftRadius: 28
                    topRightRadius: 28
                    bottomLeftRadius: 0
                    bottomRightRadius: 0
                }
            }
        }

        // Top Drag Pill Handle

        Item {
            id: dragHeaderZone
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: Math.round(20 * Properties.displayScale)

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: parent.top
                anchors.topMargin: 8
                width: Math.round(36 * Properties.displayScale)
                height: Math.round(4 * Properties.displayScale)
                radius: Math.round(2 * Properties.displayScale)
                color: handleDragMouse.pressed || handleDragMouse.containsMouse ? "#8AB4F8" : "#5F6368"
            }

            MouseArea {
                id: handleDragMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.SizeVerCursor
                property real pressRootY: 0
                property real startH: 0
                property bool moved: false

                onPressed: (m) => {
                    pressRootY = handleDragMouse.mapToItem(sheetRoot, m.x, m.y).y;
                    startH = sheetRoot.sheetHeight;
                    sheetRoot.dragHeight = startH;
                    moved = false;
                }

                onPositionChanged: (m) => {
                    if (!pressed) return;
                    const curRootY = handleDragMouse.mapToItem(sheetRoot, m.x, m.y).y;
                    const deltaUp = pressRootY - curRootY;
                    if (!moved && Math.abs(deltaUp) > 4) {
                        moved = true;
                        sheetRoot.draggingSheet = true;
                    }
                    if (moved) {
                        sheetRoot.dragHeight = Math.max(
                            sheetRoot.peekHeight,
                            Math.min(sheetRoot.expandedHeight, startH + deltaUp)
                        );
                    }
                }

                onReleased: {
                    if (!moved) {
                        if (sheetRoot.detent === "peek") sheetRoot.detent = "half";
                        else if (sheetRoot.detent === "half") sheetRoot.detent = "expanded";
                        else sheetRoot.detent = "half";
                        return;
                    }

                    const h = sheetRoot.dragHeight;
                    const dPeek = Math.abs(h - sheetRoot.peekHeight);
                    const dHalf = Math.abs(h - sheetRoot.halfHeight);
                    const dExp = Math.abs(h - sheetRoot.expandedHeight);

                    if (dPeek <= dHalf && dPeek <= dExp) {
                        sheetRoot.detent = "peek";
                    } else if (dExp < dHalf) {
                        sheetRoot.detent = "expanded";
                    } else {
                        sheetRoot.detent = "half";
                    }

                    moved = false;
                    sheetRoot.draggingSheet = false;
                }

                onCanceled: {
                    sheetRoot.draggingSheet = false;
                    moved = false;
                }
            }
        }

        // Compact Search Header Pill

        RowLayout {
            id: headerRow
            anchors.top: dragHeaderZone.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 24
            anchors.rightMargin: 24
            height: Math.round(40 * Properties.displayScale)
            spacing: Math.round(12 * Properties.displayScale)

            Rectangle {
                Layout.preferredWidth: 40
                Layout.preferredHeight: 40
                Layout.alignment: Qt.AlignVCenter
                radius: Math.round(12 * Properties.displayScale)
                color: "#1E1F20"
                clip: true

                Image {
                    anchors.fill: parent
                    source: CircleSearchService.croppedImageUrl
                    fillMode: Image.PreserveAspectCrop
                    smooth: true
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (sheetRoot.detent === "peek") sheetRoot.detent = "half";
                    }
                }
            }

            Text {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                verticalAlignment: Text.AlignVCenter
                text: CircleSearchService.searching ? "Searching..." : "Visual matches"
                font.family: googleSansFlex.name
                font.pixelSize: 15
                font.weight: Font.DemiBold
                color: "#E3E3E3"
            }

            Rectangle {
                Layout.preferredWidth: openBrowserRow.implicitWidth + 24
                Layout.preferredHeight: 36
                Layout.alignment: Qt.AlignVCenter
                radius: Math.round(18 * Properties.displayScale)
                color: browserBtnMouse.pressed
                ? "#8AB4F8"
                : (browserBtnMouse.containsMouse ? "#282A2C" : "#1E1F20")

                Row {
                    id: openBrowserRow
                    anchors.centerIn: parent
                    spacing: Math.round(6 * Properties.displayScale)

                    Item {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.round(15 * Properties.displayScale)
                        height: Math.round(15 * Properties.displayScale)

                        Image {
                            id: openExtSvg
                            anchors.fill: parent
                            visible: false
                            smooth: true
                            sourceSize: Qt.size(30, 30)
                            source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("search_24dp.svg"))
                        }

                        MultiEffect {
                            anchors.fill: openExtSvg
                            source: openExtSvg
                            autoPaddingEnabled: false
                            colorization: 1.0
                            colorizationColor: browserBtnMouse.pressed ? "#062E6F" : "#E3E3E3"
                        }
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Open in browser"
                        font.family: googleSansFlex.name
                        font.pixelSize: 13
                        font.weight: Font.Medium
                        color: browserBtnMouse.pressed ? "#062E6F" : "#E3E3E3"
                    }
                }

                MouseArea {
                    id: browserBtnMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: CircleSearchService.openResultUrl(CircleSearchService.fallbackLensUrl)
                }
            }
        }
        // Fixed-height content area clipped by sheetCard (prevents masonry re-layout lag while dragging)

        Item {
            anchors.top: headerRow.bottom
            anchors.topMargin: 12
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 24
            anchors.rightMargin: 24
            height: Math.max(200, sheetRoot.expandedHeight - 72)
            visible: sheetRoot.sheetHeight > sheetRoot.peekHeight + 12
            // Loading State

            Item {
                visible: CircleSearchService.searching
                width: parent.width
                height: Math.max(200, sheetRoot.halfHeight - 72)

                Column {
                    anchors.centerIn: parent
                    spacing: Math.round(12 * Properties.displayScale)

                    M3LoadingIndicator {
                        anchors.horizontalCenter: parent.horizontalCenter
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "Finding visual matches..."
                        font.family: googleSansFlex.name
                        font.pixelSize: Properties.fontBodyMedium
                        color: "#9AA0A6"
                    }
                }
            }
            // Empty / Error Fallback State

            Item {
                visible: !CircleSearchService.searching && CircleSearchService.results.length === 0
                width: parent.width
                height: Math.max(200, sheetRoot.halfHeight - 72)

                Column {
                    anchors.centerIn: parent
                    spacing: Math.round(12 * Properties.displayScale)

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: CircleSearchService.errorMessage.length > 0
                        ? CircleSearchService.errorMessage
                        : "No inline matches found"
                        font.family: googleSansFlex.name
                        font.pixelSize: Properties.fontBodyLarge
                        font.weight: Font.Medium
                        color: "#E3E3E3"
                    }

                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: fallbackBtnText.implicitWidth + 32
                        height: Math.round(40 * Properties.displayScale)
                        radius: Math.round(20 * Properties.displayScale)
                        color: "#8AB4F8"

                        Text {
                            id: fallbackBtnText
                            anchors.centerIn: parent
                            text: "Search in browser"
                            font.family: googleSansFlex.name
                            font.pixelSize: 14
                            font.weight: Font.Medium
                            color: "#062E6F"
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: CircleSearchService.openResultUrl(CircleSearchService.fallbackLensUrl)
                        }
                    }
                }
            }
            // Scrollable Body: "AI Overview" + 3-Column Variable-Height Masonry Results

            Flickable {
                id: resultsFlick
                visible: !CircleSearchService.searching && CircleSearchService.results.length > 0
                width: parent.width
                height: Math.max(120, sheetRoot.sheetHeight - 72)
                clip: true
                contentWidth: width
                contentHeight: bodyCol.implicitHeight + 24
                boundsBehavior: Flickable.DragAndOvershootBounds

                ColumnLayout {
                    id: bodyCol
                    width: resultsFlick.width
                    spacing: Math.round(16 * Properties.displayScale)
                    // AI Overview Section

                    ColumnLayout {
                        visible: CircleSearchService.aiOverview.length > 0
                        Layout.fillWidth: true
                        spacing: Math.round(8 * Properties.displayScale)

                        Row {
                            spacing: Math.round(8 * Properties.displayScale)

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "✦"
                                font.pixelSize: 16
                                color: "#8AB4F8"
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "AI Overview"
                                font.family: googleSansFlex.name
                                font.pixelSize: 15
                                font.weight: Font.DemiBold
                                color: "#E3E3E3"
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            text: CircleSearchService.aiOverview
                            font.family: googleSansFlex.name
                            font.pixelSize: 14
                            lineHeight: 1.35
                            color: "#E3E3E3"
                            wrapMode: Text.WordWrap
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.topMargin: 4
                            height: Math.round(1 * Properties.displayScale)
                            color: "#2D2F31"
                        }
                    }
                    // 3-Column Variable-Height Masonry Grid

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Math.round(12 * Properties.displayScale)

                        Repeater {
                            model: 3

                            Column {
                                required property int index
                                readonly property var colItems: sheetRoot.masonryColumns[index] || []
                                Layout.fillWidth: true
                                Layout.preferredWidth: (bodyCol.width - 24) / 3
                                Layout.alignment: Qt.AlignTop
                                spacing: Math.round(14 * Properties.displayScale)

                                Repeater {
                                    model: colItems

                                    Item {
                                        id: cardRoot
                                        required property var modelData
                                        readonly property real imgAspect: modelData.aspectRatio || 1.0
                                        readonly property real imgHeight: Math.round(width * imgAspect)
                                        width: parent.width
                                        height: imgHeight + 44

                                        Column {
                                            anchors.fill: parent
                                            spacing: Math.round(6 * Properties.displayScale)

                                            Rectangle {
                                                width: parent.width
                                                height: cardRoot.imgHeight
                                                radius: Math.round(16 * Properties.displayScale)
                                                color: "#1E1F20"
                                                clip: true

                                                Image {
                                                    anchors.fill: parent
                                                    source: modelData.localThumbUrl || ""
                                                    fillMode: Image.PreserveAspectCrop
                                                    asynchronous: true
                                                    smooth: true
                                                }

                                                Rectangle {
                                                    anchors.fill: parent
                                                    color: "#FFFFFF"
                                                    opacity: itemMouse.containsMouse ? 0.08 : 0.0
                                                }
                                            }

                                            Row {
                                                width: parent.width
                                                spacing: Math.round(6 * Properties.displayScale)

                                                Rectangle {
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    width: Math.round(14 * Properties.displayScale)
                                                    height: Math.round(14 * Properties.displayScale)
                                                    radius: Math.round(7 * Properties.displayScale)
                                                    color: "#282A2C"

                                                    Text {
                                                        anchors.centerIn: parent
                                                        text: (modelData.domain || "W").charAt(0).toUpperCase()
                                                        font.family: googleSansFlex.name
                                                        font.pixelSize: 9
                                                        font.weight: Font.Bold
                                                        color: "#E3E3E3"
                                                    }
                                                }

                                                Text {
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    width: parent.width - 20
                                                    text: modelData.domain || ""
                                                    font.family: googleSansFlex.name
                                                    font.pixelSize: 11
                                                    color: "#9AA0A6"
                                                    elide: Text.ElideRight
                                                    maximumLineCount: 1
                                                }
                                            }

                                            Text {
                                                width: parent.width
                                                text: modelData.title || modelData.domain || "Visual match"
                                                font.family: googleSansFlex.name
                                                font.pixelSize: 12
                                                font.weight: Font.DemiBold
                                                color: "#E3E3E3"
                                                elide: Text.ElideRight
                                                maximumLineCount: 1
                                            }
                                        }

                                        MouseArea {
                                            id: itemMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: CircleSearchService.openResultUrl(modelData.link)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
