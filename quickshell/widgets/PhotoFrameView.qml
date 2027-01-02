// widgets/PhotoFrameView.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Wayland
import "./components"
import ".."
import "../config"
import "../M3"

Item {
    id: viewRoot

    property string instanceId: ""
    property var widgetData: null
    property var widgetDef: null
    property var widgetConfig: ({})
    property var widgetService: null
    property bool onboardingMode: false

    signal closeRequested()

    width: parent ? parent.width : Math.round(244 * Properties.displayScale)
    implicitHeight: contentCol.implicitHeight

    readonly property var savedPaths: {
        if (!widgetConfig) return [];
        if (Array.isArray(widgetConfig.photoPaths)) return widgetConfig.photoPaths;
        if (typeof widgetConfig.photoPath === "string" && widgetConfig.photoPath.length > 0)
            return [widgetConfig.photoPath];
        return [];
    }

    readonly property var frames: [
        { id: "people_pets", label: "Clover", frameType: "shape", m3Shape: M3Shapes.cookie4 },
        { id: "people_pets_scallop", label: "Scallop", frameType: "shape", m3Shape: M3Shapes.cookie12 },
        { id: "people_pets_circle", label: "Circle", frameType: "circle", m3Shape: "" },
        { id: "people_pets_square", label: "Square", frameType: "squircle", m3Shape: "" },
        { id: "people_pets_pill", label: "Pill", frameType: "pill", m3Shape: "" },
        { id: "people_pets_rect", label: "Rectangle", frameType: "rect", m3Shape: "" }
    ]

    readonly property var allImageFilters: [
        "*.png", "*.PNG", "*.jpg", "*.JPG", "*.jpeg", "*.JPEG", "*.jpe", "*.JPE",
        "*.webp", "*.WEBP", "*.avif", "*.AVIF", "*.jxl", "*.JXL", "*.gif", "*.GIF",
        "*.bmp", "*.BMP", "*.tif", "*.TIF", "*.tiff", "*.TIFF", "*.heic", "*.HEIC",
        "*.heif", "*.HEIF", "*.svg", "*.SVG", "*.svgz", "*.SVGZ", "*.ico", "*.ICO",
        "*.icns", "*.ICNS", "*.tga", "*.TGA", "*.ppm", "*.PPM", "*.pgm", "*.PGM",
        "*.pbm", "*.PBM"
    ]

    function startOnboarding() {
        onboardingMode = true;
        multiPickerDialog.selectedPaths = [];
        multiPickerDialog.currentFolder = multiPickerDialog.homeUrl + "/Pictures/wallpapers";
        overlayWindow.activeStep = "photos";
        overlayWindow.visible = true;
    }

    function launchMultiPhotoPicker() {
        onboardingMode = false;
        multiPickerDialog.selectedPaths = viewRoot.savedPaths.slice();
        if (viewRoot.savedPaths.length > 0) {
            const first = viewRoot.savedPaths[0];
            const dir = first.substring(0, first.lastIndexOf("/"));
            if (dir.length > 0)
                multiPickerDialog.currentFolder = dir.startsWith("file://") ? dir : ("file://" + dir);
        }
        overlayWindow.activeStep = "photos";
        overlayWindow.visible = true;
        multiPickerDialog.isOpen = true;
    }

    function cancelOnboarding() {
        overlayWindow.visible = false;
        if (onboardingMode && widgetService && instanceId.length > 0)
            widgetService.removeWidget(instanceId);
        onboardingMode = false;
        closeRequested();
    }

    function finishOnboardingWithShape(nextWidgetId) {
        if (widgetService && instanceId.length > 0) {
            widgetService.updateWidgetConfig(instanceId, {
                photoPaths: multiPickerDialog.selectedPaths.slice(),
                photoPath: multiPickerDialog.selectedPaths.length > 0 ? multiPickerDialog.selectedPaths[0] : "",
                setupComplete: true
            });
            if (nextWidgetId && nextWidgetId !== "people_pets")
                widgetService.swapWidgetType(instanceId, nextWidgetId);
        }
        onboardingMode = false;
        overlayWindow.visible = false;
        closeRequested();
    }

    PanelWindow {
        id: overlayWindow
        visible: false
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        WlrLayershell.exclusionMode: ExclusionMode.Ignore
        anchors { top: true; bottom: true; left: true; right: true }
        screen: {
            const targetName = viewRoot.widgetService ? viewRoot.widgetService.resolvedScreenName : "";
            for (let i = 0; i < Quickshell.screens.length; ++i)
                if (Quickshell.screens[i].name === targetName) return Quickshell.screens[i];
            return Quickshell.screens.length > 0 ? Quickshell.screens[0] : null;
        }
        property string activeStep: "photos"

        Rectangle {
            anchors.fill: parent
            color: Qt.alpha("#000000", 0.56)
            MouseArea {
                anchors.fill: parent
                onClicked: {
                    if (viewRoot.onboardingMode) viewRoot.cancelOnboarding();
                    else multiPickerDialog.closeDialog();
                }
            }
        }

        Rectangle {
            id: multiPickerDialog
            visible: overlayWindow.activeStep === "photos"
            width: Math.min(Math.round(700 * Properties.displayScale), parent.width - (isCompact ? 16 : 32))
            height: Math.min(Math.round(600 * Properties.displayScale), parent.height - (isCompact ? 24 : 36))
            anchors.centerIn: parent
            radius: isCompact ? 24 : 28
            color: Colors.surfaceContainerHigh
            clip: true

            readonly property string homeUrl: "file://" + (Quickshell.env("HOME") || "")
            property string currentFolder: homeUrl + "/Pictures/wallpapers"
            property var selectedPaths: []
            property bool isOpen: false
            readonly property bool isCompact: parent.width < 520

            function iconUrl(name) { return Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + name); }
            function normalizePath(urlVal) {
                const raw = urlVal.toString();
                return raw.startsWith("file://") ? decodeURIComponent(raw.slice(7)) : raw;
            }
            function isSelected(cleanPath) { return selectedPaths.indexOf(cleanPath) !== -1; }
            function togglePath(cleanPath) {
                const idx = selectedPaths.indexOf(cleanPath);
                const next = selectedPaths.slice();
                if (idx === -1) next.push(cleanPath); else next.splice(idx, 1);
                selectedPaths = next;
            }
            function closeDialog() { isOpen = false; overlayWindow.visible = false; }

            MouseArea { anchors.fill: parent }
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: multiPickerDialog.isCompact ? 14 : 20
                spacing: multiPickerDialog.isCompact ? 10 : 14
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Rectangle {
                        Layout.preferredWidth: 36; Layout.preferredHeight: 36; radius: 18
                        color: upMouse.containsMouse ? Qt.alpha(Colors.surfaceOn, 0.12) : Qt.alpha(Colors.secondary, 0.14)
                        Item {
                            anchors.centerIn: parent; width: 20; height: 20
                            Image { id: upSvg; anchors.fill: parent; visible: false; sourceSize: Qt.size(40, 40); source: multiPickerDialog.iconUrl("arrow_upward_24dp.svg") }
                            MultiEffect { anchors.fill: upSvg; source: upSvg; visible: upSvg.status === Image.Ready; autoPaddingEnabled: false; colorization: 1.0; colorizationColor: Colors.surfaceOn }
                        }
                        MouseArea {
                            id: upMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: if (folderModel.parentFolder.toString().length > 0) multiPickerDialog.currentFolder = folderModel.parentFolder.toString()
                        }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true; spacing: 1
                        Text {
                            Layout.fillWidth: true
                            text: multiPickerDialog.selectedPaths.length > 0 ? (multiPickerDialog.selectedPaths.length + " selected") : "Choose photos"
                            font.pixelSize: multiPickerDialog.isCompact ? Properties.fontTitleMedium : Properties.fontTitleLarge
                            font.weight: Font.DemiBold; color: Colors.surfaceOn; elide: Text.ElideRight
                        }
                        Text {
                            Layout.fillWidth: true
                            text: decodeURIComponent(multiPickerDialog.currentFolder.replace(/^file:\/\//, ""))
                            font.pixelSize: Properties.fontLabelSmall; color: Colors.outline; elide: Text.ElideMiddle
                        }
                    }
                    M3PillButton { visible: multiPickerDialog.selectedPaths.length > 0; text: "Clear"; variant: "outlined"; onClicked: multiPickerDialog.selectedPaths = [] }
                    M3PillButton {
                        text: viewRoot.onboardingMode ? "Next" : "Done"; variant: "filled"
                        enabled: !viewRoot.onboardingMode || multiPickerDialog.selectedPaths.length > 0
                        onClicked: {
                            if (viewRoot.onboardingMode) { overlayWindow.activeStep = "shape"; return; }
                            if (viewRoot.widgetService && viewRoot.instanceId.length > 0)
                                viewRoot.widgetService.updateWidgetConfig(viewRoot.instanceId, {
                                    photoPaths: multiPickerDialog.selectedPaths.slice(),
                                    photoPath: multiPickerDialog.selectedPaths.length > 0 ? multiPickerDialog.selectedPaths[0] : "",
                                    setupComplete: true
                                });
                            multiPickerDialog.closeDialog();
                        }
                    }
                    Rectangle {
                        Layout.preferredWidth: 36; Layout.preferredHeight: 36; radius: 18
                        color: closeMouse.containsMouse ? Qt.alpha(Colors.surfaceOn, 0.12) : "transparent"
                        Item {
                            anchors.centerIn: parent; width: 20; height: 20
                            Image { id: closeSvg; anchors.fill: parent; visible: false; sourceSize: Qt.size(40, 40); source: multiPickerDialog.iconUrl("close_24dp.svg") }
                            MultiEffect { anchors.fill: closeSvg; source: closeSvg; visible: closeSvg.status === Image.Ready; autoPaddingEnabled: false; colorization: 1.0; colorizationColor: Colors.surfaceVariantOn }
                        }
                        MouseArea {
                            id: closeMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: { if (viewRoot.onboardingMode) viewRoot.cancelOnboarding(); else multiPickerDialog.closeDialog(); }
                        }
                    }
                }
                Flickable {
                    Layout.fillWidth: true; Layout.preferredHeight: locRow.implicitHeight
                    contentWidth: locRow.implicitWidth; contentHeight: locRow.implicitHeight
                    flickableDirection: Flickable.HorizontalFlick; boundsBehavior: Flickable.StopAtBounds; clip: true
                    Row {
                        id: locRow; spacing: 8
                        Repeater {
                            model: [
                                { label: "Wallpapers", path: multiPickerDialog.homeUrl + "/Pictures/wallpapers" },
                                { label: "Pictures", path: multiPickerDialog.homeUrl + "/Pictures" },
                                { label: "Downloads", path: multiPickerDialog.homeUrl + "/Downloads" },
                                { label: "Home", path: multiPickerDialog.homeUrl }
                            ]
                            M3PillButton {
                                required property var modelData
                                text: modelData.label
                                variant: multiPickerDialog.currentFolder === modelData.path ? "filled" : "tonal"
                                onClicked: multiPickerDialog.currentFolder = modelData.path
                            }
                        }
                    }
                }
                Rectangle {
                    Layout.fillWidth: true; Layout.fillHeight: true; radius: 20
                    color: Colors.surfaceContainerLowest; clip: true
                    FolderListModel {
                        id: folderModel
                        folder: multiPickerDialog.currentFolder
                        nameFilters: viewRoot.allImageFilters
                        showDirsFirst: true; showDotAndDotDot: false; sortField: FolderListModel.Time
                    }
                    GridView {
                        id: photoGrid
                        anchors.fill: parent; anchors.margins: 4; clip: true; boundsBehavior: Flickable.StopAtBounds
                        readonly property int cols: Math.max(3, Math.floor(width / Math.round(124 * Properties.displayScale)))
                        readonly property real gap: 3
                        cellWidth: Math.floor(width / cols); cellHeight: cellWidth; model: folderModel
                        delegate: Item {
                            required property string fileName
                            required property url fileUrl
                            required property bool fileIsDir
                            readonly property string cleanPath: multiPickerDialog.normalizePath(fileUrl)
                            readonly property bool checked: !fileIsDir && multiPickerDialog.isSelected(cleanPath)
                            width: photoGrid.cellWidth; height: photoGrid.cellHeight
                            Rectangle {
                                anchors.fill: parent; anchors.margins: photoGrid.gap / 2
                                radius: fileIsDir ? 14 : (checked ? 12 : 2)
                                color: fileIsDir ? (tileMouse.containsMouse ? Colors.secondaryContainer : Colors.surfaceContainer) : Colors.surfaceContainer
                                clip: true
                                Behavior on radius {
                                    NumberAnimation { duration: Animations.expressiveFastSpatialDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: Animations.expressiveFastSpatialCurve }
                                }
                                ColumnLayout {
                                    visible: fileIsDir; anchors.centerIn: parent; width: parent.width - 12; spacing: 6
                                    Item {
                                        Layout.alignment: Qt.AlignHCenter; width: multiPickerDialog.isCompact ? 24 : 30; height: width
                                        Image { id: folderSvg; anchors.fill: parent; visible: false; sourceSize: Qt.size(60, 60); source: multiPickerDialog.iconUrl("folder_fill_24dp.svg") }
                                        MultiEffect { anchors.fill: folderSvg; source: folderSvg; visible: folderSvg.status === Image.Ready; autoPaddingEnabled: false; colorization: 1.0; colorizationColor: tileMouse.containsMouse ? Colors.secondaryContainerOn : Colors.primary }
                                    }
                                    Text {
                                        Layout.fillWidth: true; text: fileName; font.pixelSize: multiPickerDialog.isCompact ? 11 : 12
                                        font.weight: Font.DemiBold; color: tileMouse.containsMouse ? Colors.secondaryContainerOn : Colors.surfaceOn
                                        horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                                    }
                                }
                                Image {
                                    visible: !fileIsDir; anchors.fill: parent; anchors.margins: checked ? 6 : 0
                                    asynchronous: true; cache: true; smooth: true; fillMode: Image.PreserveAspectCrop
                                    sourceSize: Qt.size(300, 300); source: fileIsDir ? "" : fileUrl
                                    Behavior on anchors.margins {
                                        NumberAnimation { duration: Animations.expressiveFastSpatialDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: Animations.expressiveFastSpatialCurve }
                                    }
                                }
                                Rectangle {
                                    visible: !fileIsDir && (checked || tileMouse.containsMouse)
                                    width: 24; height: 24; radius: 12; anchors.left: parent.left; anchors.top: parent.top; anchors.margins: 8
                                    color: checked ? Colors.primary : Qt.alpha(Colors.surfaceContainerHighest, 0.72)
                                    border.width: checked ? 0 : 1.5; border.color: Colors.surfaceOn
                                    Item {
                                        anchors.centerIn: parent; width: 14; height: 14; visible: checked
                                        Image { id: checkSvg; anchors.fill: parent; visible: false; sourceSize: Qt.size(28, 28); source: multiPickerDialog.iconUrl("check_24dp.svg") }
                                        MultiEffect { anchors.fill: checkSvg; source: checkSvg; visible: checkSvg.status === Image.Ready; autoPaddingEnabled: false; colorization: 1.0; colorizationColor: Colors.primaryOn }
                                    }
                                }
                                MouseArea {
                                    id: tileMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: { if (fileIsDir) multiPickerDialog.currentFolder = fileUrl.toString(); else multiPickerDialog.togglePath(cleanPath); }
                                }
                            }
                        }
                    }
                    Text { visible: folderModel.count === 0; anchors.centerIn: parent; text: "No photos in this folder"; font.pixelSize: Properties.fontBodyMedium; color: Colors.outline }
                }
            }
        }

        Rectangle {
            id: shapeStepDialog
            visible: overlayWindow.activeStep === "shape"
            width: Math.min(Math.round(360 * Properties.displayScale), parent.width - 32)
            height: Math.min(Math.round(580 * Properties.displayScale), parent.height - 36)
            anchors.centerIn: parent; radius: 28; color: Colors.surfaceContainerHigh; clip: true
            MouseArea { anchors.fill: parent }
            ColumnLayout {
                anchors.fill: parent; anchors.margins: 20; spacing: 14
                RowLayout {
                    Layout.fillWidth: true; spacing: 8
                    M3PillButton { text: "Back"; variant: "tonal"; onClicked: overlayWindow.activeStep = "photos" }
                    Text {
                        Layout.fillWidth: true; text: "Select a frame style"; font.pixelSize: Properties.fontTitleMedium
                        font.weight: Font.DemiBold; color: Colors.surfaceOn; horizontalAlignment: Text.AlignHCenter
                    }
                    Rectangle {
                        Layout.preferredWidth: 36; Layout.preferredHeight: 36; radius: 18
                        color: shapeCloseMouse.containsMouse ? Qt.alpha(Colors.surfaceOn, 0.12) : "transparent"
                        Item {
                            anchors.centerIn: parent; width: 20; height: 20
                            Image { id: shapeCloseSvg; anchors.fill: parent; visible: false; sourceSize: Qt.size(40, 40); source: multiPickerDialog.iconUrl("close_24dp.svg") }
                            MultiEffect { anchors.fill: shapeCloseSvg; source: shapeCloseSvg; visible: shapeCloseSvg.status === Image.Ready; autoPaddingEnabled: false; colorization: 1.0; colorizationColor: Colors.surfaceVariantOn }
                        }
                        MouseArea { id: shapeCloseMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: viewRoot.cancelOnboarding() }
                    }
                }
                Flickable {
                    Layout.fillWidth: true; Layout.fillHeight: true; contentWidth: width; contentHeight: shapeStepCol.implicitHeight
                    clip: true; boundsBehavior: Flickable.StopAtBounds
                    Column {
                        id: shapeStepCol; width: parent.width; spacing: Properties.sys.grid.md
                        Repeater {
                            model: viewRoot.frames
                            WidgetConfigOptionCard {
                                id: onboardCard
                                required property var modelData
                                readonly property bool isWide: modelData.frameType === "pill" || modelData.frameType === "rect"
                                width: shapeStepCol.width; label: modelData.label; selected: false
                                onClicked: viewRoot.finishOnboardingWithShape(modelData.id)
                                Item {
                                    anchors.centerIn: parent; width: parent.width
                                    height: onboardCard.isWide ? Math.round(parent.height * 0.62) : parent.height
                                    M3Shape { anchors.fill: parent; visible: onboardCard.modelData.frameType === "shape"; shape: onboardCard.modelData.m3Shape; color: Colors.primaryContainer }
                                    Rectangle {
                                        anchors.fill: parent; visible: onboardCard.modelData.frameType !== "shape"
                                        antialiasing: true; color: Colors.primaryContainer
                                        radius: {
                                            if (onboardCard.modelData.frameType === "circle" || onboardCard.modelData.frameType === "pill") return Math.min(width, height) * 0.5;
                                            if (onboardCard.modelData.frameType === "squircle") return Math.round(Math.min(width, height) * 0.24);
                                            return Math.round(Math.min(width, height) * 0.18);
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

    Column {
        id: contentCol
        width: parent.width; spacing: Properties.sys.grid.md; clip: true
        M3PillButton {
            width: contentCol.width
            text: viewRoot.savedPaths.length > 0 ? ("Selected photos (" + viewRoot.savedPaths.length + ")") : "Choose photos"
            variant: "tonal"; iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/add_photo_alternate_24dp.svg")
            onClicked: viewRoot.launchMultiPhotoPicker()
        }
        Repeater {
            model: viewRoot.frames
            WidgetConfigOptionCard {
                id: frameCard
                required property var modelData
                readonly property bool isWide: modelData.frameType === "pill" || modelData.frameType === "rect"
                readonly property color shapeFill: frameCard.selected ? Colors.primary : Colors.primaryContainer
                width: contentCol.width; label: modelData.label
                selected: Boolean(viewRoot.widgetData && viewRoot.widgetData.widgetId === modelData.id)
                onClicked: {
                    if (viewRoot.widgetService) viewRoot.widgetService.swapWidgetType(viewRoot.instanceId, modelData.id);
                    viewRoot.closeRequested();
                }
                Item {
                    anchors.centerIn: parent; width: parent.width
                    height: frameCard.isWide ? Math.round(parent.height * 0.62) : parent.height
                    M3Shape { anchors.fill: parent; visible: frameCard.modelData.frameType === "shape"; shape: frameCard.modelData.m3Shape; color: frameCard.shapeFill }
                    Rectangle {
                        anchors.fill: parent; visible: frameCard.modelData.frameType !== "shape"; antialiasing: true; color: frameCard.shapeFill
                        radius: {
                            if (frameCard.modelData.frameType === "circle" || frameCard.modelData.frameType === "pill") return Math.min(width, height) * 0.5;
                            if (frameCard.modelData.frameType === "squircle") return Math.round(Math.min(width, height) * 0.24);
                            return Math.round(Math.min(width, height) * 0.18);
                        }
                    }
                }
            }
        }
    }
}
