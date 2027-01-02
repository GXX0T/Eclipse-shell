// layers/pages/wallpaper/Page.qml

import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import QtQuick.Window
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import "./"
import "../../.."
import "../../../config"
import "../../../components"
import "../../../M3"
import "../../../services"
Column {
    id: pageRoot
    property var settingsRoot: null
    width: parent ? parent.width : 540
    spacing: Properties.sys.grid.xl

    // Sub-page state ("main" | "colors" | "contrast")

    property string subPage: "main"

    // Active preview tab ("lock" | "home")

    property string activeTab: "lock"

    // Drag offset for interactive swipe between Lock screen & Home screen previews

    property real dragDeltaX: 0
    property int thumbRevision: 0

    function applyRoute(targetSubPage, payload) {
        const next = (targetSubPage === "colors" || targetSubPage === "contrast") ? targetSubPage : "main";
        subPage = next;
        subNav.resetImmediate(next);
    }

    onVisibleChanged: {
        if (!visible) {
            subPage = "main";
            subNav.resetImmediate("main");
        } else {
            thumbGenDelay.restart();
            wallpaperCarousel.scrollToIndex(activeWallpaperIndex, false);
        }
    }

    function toFileUrl(path) {
        if (!path) return "";
        return path.startsWith("file://") ? path : ("file://" + path);
    }

    function openInDolphin(target) {
        Quickshell.execDetached([
            "sh", "-c",
            "command -v dolphin >/dev/null 2>&1 && dolphin \"$1\" || xdg-open \"$1\"",
            "sh", target
        ]);
    }

    function ensureVideoThumbnails() {
        const list = WallpaperService.wallpapers || [];
        const pairs = [];
        for (let i = 0; i < list.length; ++i) {
            if (WallpaperService.isVideo(list[i])) {
                pairs.push(list[i]);
                pairs.push("/tmp/qs_wp_thumb_" + Qt.md5(list[i]) + ".jpg");
            }
        }
        if (pairs.length === 0) return;
        videoThumbProc.running = false;
        videoThumbProc.command = [
            "sh", "-c",
            "while [ $# -ge 2 ]; do " +
            "  src=\"$1\"; out=\"$2\"; shift 2; " +
            "  [ -s \"$out\" ] || ffmpeg -loglevel error -y -i \"$src\" -vframes 1 -q:v 3 \"$out\" >/dev/null 2>&1; " +
            "done",
            "sh"
        ].concat(pairs);
        videoThumbProc.running = true;
    }

    Timer {
        id: thumbGenDelay
        interval: 350
        onTriggered: pageRoot.ensureVideoThumbnails()
    }

    Process {
        id: videoThumbProc
        onExited: pageRoot.thumbRevision += 1
    }

    Component.onCompleted: thumbGenDelay.restart()

    readonly property string resolvedPreviewImage: {
        const p = WallpaperService.currentWallpaper || "";
        if (!p) return "";
        if (WallpaperService.isVideo(p)) {
            if (pageRoot.thumbRevision === 0) return "";
            return "file:///tmp/qs_wp_thumb_" + Qt.md5(p) + ".jpg?rev=" + pageRoot.thumbRevision;
        }
        return toFileUrl(p);
    }

    readonly property int activeWallpaperIndex: {
        const cur = WallpaperService.currentWallpaper || "";
        for (let i = 0; i < carouselWallpapers.length; ++i) {
            if (carouselWallpapers[i].path === cur) return i;
        }
        return 0;
    }

    readonly property var carouselWallpapers: {
        const rev = pageRoot.thumbRevision;
        const list = WallpaperService.wallpapers || [];
        const out = [];
        for (let i = 0; i < list.length; ++i) {
            const p = list[i];
            const isVid = WallpaperService.isVideo(p);
            const parts = p.split("/");
            const fileName = parts.length > 0 ? parts[parts.length - 1] : p;
            const thumbUrl = isVid
            ? (rev > 0 ? ("file:///tmp/qs_wp_thumb_" + Qt.md5(p) + ".jpg?rev=" + rev) : "")
            : toFileUrl(p);
            out.push( {
                path: p,
                title: fileName,
                isVideo: isVid,
                image: thumbUrl
            });
        }
        return out;
    }

    FontLoader {
        id: googleSansFlex
        source: "../../../fonts/GoogleSansFlex.ttf"
    }

    M3SubPageContainer {
        id: subNav
        width: parent.width
        currentPage: pageRoot.subPage
        headerTitle: {
            if (pageRoot.subPage === "colors") return "Colors";
            if (pageRoot.subPage === "contrast") return "Contrast";
            return "";
        }
        onBackRequested: pageRoot.subPage = "main"

        // Main Wallpaper & style view

        Column {
            visible: pageRoot.subPage === "main"
            width: subNav.width
            spacing: Properties.sys.grid.xl

            // Widescreen Lock screen & Home screen preview stage

            Item {
                id: previewStage
                width: parent.width
                height: cardHeight + 38
                clip: true

                readonly property real screenAspect: (Screen.width > 0 && Screen.height > 0)
                ? Math.max(1.2, Math.min(2.4, Screen.width / Screen.height))
                : (16.0 / 9.0)
                readonly property real cardWidth: Math.min(310, Math.max(220, width * 0.56))
                readonly property real cardHeight: Math.round(cardWidth / screenAspect)
                readonly property real cardGap: 18
                readonly property real centerBaseX: (width - cardWidth) / 2
                readonly property real shiftTarget: pageRoot.activeTab === "lock" ? 0 : -(cardWidth + cardGap)

                property real animatedShift: shiftTarget

                Behavior on animatedShift {
                    enabled: !stageDragArea.pressed

                    NumberAnimation {
                        duration: Animations.expressiveDefaultSpatialDuration
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Animations.expressiveDefaultSpatialCurve
                    }
                }

                readonly property real effectiveShift: stageDragArea.pressed
                ? (shiftTarget + pageRoot.dragDeltaX)
                : animatedShift

                // Lock screen column

                Column {
                    id: lockCol
                    readonly property bool isFocused: pageRoot.activeTab === "lock"
                    width: previewStage.cardWidth
                    x: previewStage.centerBaseX + previewStage.effectiveShift
                    y: 0
                    spacing: 10

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "Lock screen"
                        font.family: googleSansFlex.name
                        font.pixelSize: Properties.fontBodySmall
                        font.weight: parent.isFocused ? Font.DemiBold : Font.Medium
                        color: parent.isFocused ? Colors.surfaceOn : Colors.outline

                        Behavior on color {
                            ColorAnimation {
                                duration: 150;
                                easing.type: Easing.OutCubic
                            }
                        }
                    }

                    ClippingRectangle {
                        width: previewStage.cardWidth
                        height: previewStage.cardHeight
                        radius: 22
                        color: Colors.surfaceContainerLowest
                        opacity: parent.isFocused ? 1.0 : 0.48
                        scale: parent.isFocused ? 1.0 : 0.94

                        Behavior on opacity {
                            NumberAnimation {
                                duration: 180;
                                easing.type: Easing.OutCubic
                            }
                        }

                        Behavior on scale {
                            NumberAnimation {
                                duration: Animations.expressiveFastSpatialDuration
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Animations.expressiveFastSpatialCurve
                            }
                        }

                        Image {
                            id: lockPreviewImg
                            anchors.fill: parent
                            visible: pageRoot.resolvedPreviewImage !== ""
                            source: pageRoot.resolvedPreviewImage
                            sourceSize.width: 480
                            sourceSize.height: 270
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            cache: true
                        }

                        M3CircularProgressIndicator {
                            anchors.centerIn: parent
                            visible: pageRoot.resolvedPreviewImage === "" || lockPreviewImg.status === Image.Loading
                            running: visible
                        }

                        Rectangle {
                            anchors.fill: parent
                            color: "#000000"
                            opacity: 0.16
                        }

                        Text {
                            anchors.centerIn: parent
                            text: Qt.formatTime(TimeService.now, "HH:mm")
                            font.family: googleSansFlex.name
                            font.pixelSize: 42
                            font.variableAxes: ( {
                                "wdth": 76, "wght": 760, "ROND": 100
                            })
                            color: "#FFFFFF"
                        }
                    }
                }

                // Home screen column

                Column {
                    id: homeCol
                    readonly property bool isFocused: pageRoot.activeTab === "home"
                    width: previewStage.cardWidth
                    x: previewStage.centerBaseX + previewStage.effectiveShift + previewStage.cardWidth + previewStage.cardGap
                    y: 0
                    spacing: 10

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "Home screen"
                        font.family: googleSansFlex.name
                        font.pixelSize: Properties.fontBodySmall
                        font.weight: parent.isFocused ? Font.DemiBold : Font.Medium
                        color: parent.isFocused ? Colors.surfaceOn : Colors.outline

                        Behavior on color {
                            ColorAnimation {
                                duration: 150;
                                easing.type: Easing.OutCubic
                            }
                        }
                    }

                    ClippingRectangle {
                        width: previewStage.cardWidth
                        height: previewStage.cardHeight
                        radius: 22
                        color: Colors.surfaceContainerLowest
                        opacity: parent.isFocused ? 1.0 : 0.48
                        scale: parent.isFocused ? 1.0 : 0.94

                        Behavior on opacity {
                            NumberAnimation {
                                duration: 180;
                                easing.type: Easing.OutCubic
                            }
                        }

                        Behavior on scale {
                            NumberAnimation {
                                duration: Animations.expressiveFastSpatialDuration
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Animations.expressiveFastSpatialCurve
                            }
                        }

                        Image {
                            id: homePreviewImg
                            anchors.fill: parent
                            visible: pageRoot.resolvedPreviewImage !== ""
                            source: pageRoot.resolvedPreviewImage
                            sourceSize.width: 480
                            sourceSize.height: 270
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            cache: true
                        }

                        M3CircularProgressIndicator {
                            anchors.centerIn: parent
                            visible: pageRoot.resolvedPreviewImage === "" || homePreviewImg.status === Image.Loading
                            running: visible
                        }

                        Rectangle {
                            anchors.top: parent.top
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.margins: 8
                            height: 14
                            radius: 7
                            color: Qt.alpha(Colors.surfaceContainerHigh, 0.92)

                            Row {
                                anchors.left: parent.left
                                anchors.leftMargin: 6
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: Properties.sys.grid.xs

                                Rectangle {
                                    width: 12;
                                    height: 6;
                                    radius: 3;
                                    color: Colors.primary
                                }

                                Rectangle {
                                    width: 6;
                                    height: 6;
                                    radius: 3;
                                    color: Colors.secondary
                                }

                                Rectangle {
                                    width: 6;
                                    height: 6;
                                    radius: 3;
                                    color: Colors.tertiary
                                }
                            }
                        }
                    }
                }
                // Single top-level drag & click area

                MouseArea {
                    id: stageDragArea
                    anchors.fill: parent
                    preventStealing: true
                    cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                    property real pressX: 0
                    property bool moved: false
                    onPressed: (mouse) => {
                        pressX = mouse.x;
                        pageRoot.dragDeltaX = 0;
                        moved = false;
                    }
                    onPositionChanged: (mouse) => {
                        if (!pressed) return;
                        const dx = mouse.x - pressX;
                        if (Math.abs(dx) > 5) moved = true;
                        if (moved) {
                            pageRoot.dragDeltaX = Math.max(-240, Math.min(240, dx));
                        }
                    }
                    onReleased: (mouse) => {
                        if (moved) {
                            if (pageRoot.dragDeltaX < -28) pageRoot.activeTab = "home";
                            else if (pageRoot.dragDeltaX > 28) pageRoot.activeTab = "lock";
                        } else {
                            const lockCenter = lockCol.x + lockCol.width * 0.5;
                            const homeCenter = homeCol.x + homeCol.width * 0.5;
                            pageRoot.activeTab = (Math.abs(mouse.x - homeCenter) < Math.abs(mouse.x - lockCenter))
                            ? "home"
                            : "lock";
                        }
                        pageRoot.dragDeltaX = 0;
                    }
                    onCanceled: pageRoot.dragDeltaX = 0
                }
            }
            // Wallpaper carousel and right-aligned More wallpapers button

            Column {
                width: parent.width
                spacing: 10

                M3Carousel {
                    id: wallpaperCarousel
                    width: parent.width
                    itemHeight: 152
                    cardRadius: 24
                    largeRatio: 0.44
                    mediumRatio: 0.22
                    smallWidth: 22
                    initialIndex: pageRoot.activeWallpaperIndex
                    model: pageRoot.carouselWallpapers
                    onItemClicked: (idx, item) => {
                        if (item && item.path) {
                            WallpaperService.setWallpaper(item.path, Qt.point(0.5, 0.5));
                        }
                    }
                    delegate: Item {
                        readonly property var modelData: parent ? parent.slotModelData : null
                        readonly property int index: parent ? parent.slotIndex : 0
                        readonly property real itemWidth: parent ? parent.slotWidth : 160
                        readonly property real itemHeight: parent ? parent.slotHeight : 152
                        readonly property real expansion: parent ? parent.slotExpansion : 1.0
                        readonly property bool isCurrent: modelData && WallpaperService.currentWallpaper === modelData.path

                        Image {
                            id: carouselThumbImg
                            anchors.fill: parent
                            source: modelData ? modelData.image : ""
                            sourceSize.width: 320
                            sourceSize.height: 180
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            cache: true
                        }

                        M3CircularProgressIndicator {
                            anchors.centerIn: parent
                            visible: !modelData || modelData.image === "" || carouselThumbImg.status === Image.Loading
                            running: visible
                        }

                        Rectangle {
                            visible: isCurrent
                            anchors.top: parent.top
                            anchors.right: parent.right
                            anchors.margins: 10
                            width: 24
                            height: 24
                            radius: Properties.sys.shape.medium
                            color: Colors.primary
                            opacity: Math.max(0.0, (expansion - 0.3) / 0.7)

                            Image {
                                id: wpCheckSvg
                                anchors.centerIn: parent
                                width: Math.round(14 * Properties.displayScale)
                                height: Math.round(14 * Properties.displayScale)
                                visible: false
                                sourceSize: Qt.size(Math.round(28 * Properties.displayScale), Math.round(28 * Properties.displayScale))
                                source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("check_24dp.svg"))
                            }

                            MultiEffect {
                                anchors.fill: wpCheckSvg
                                source: wpCheckSvg
                                autoPaddingEnabled: false
                                colorization: 1.0
                                colorizationColor: Colors.primaryOn
                            }
                        }
                    }
                }

                Item {
                    width: parent.width
                    height: 40

                    Rectangle {
                        anchors.right: parent.right
                        width: moreWpRow.implicitWidth + 32
                        height: 40
                        radius: Properties.sys.shape.largeIncreased
                        clip: true
                        color: moreWpMouse.containsMouse ? Qt.alpha(Colors.primary, 0.10) : "transparent"

                        Ripple {
                            id: moreWpRipple
                            anchors.fill: parent
                            rippleColor: Qt.alpha(Colors.primary, 0.18)
                        }

                        Row {
                            id: moreWpRow
                            anchors.centerIn: parent
                            spacing: Properties.unionPadding

                            Item {
                                width: Math.round(18 * Properties.displayScale)
                                height: Math.round(18 * Properties.displayScale)
                                anchors.verticalCenter: parent.verticalCenter

                                Image {
                                    id: moreWpIco
                                    anchors.fill: parent
                                    visible: false
                                    sourceSize: Qt.size(Math.round(36 * Properties.displayScale), Math.round(36 * Properties.displayScale))
                                    source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("wallpaper_24dp.svg"))
                                }

                                MultiEffect {
                                    anchors.fill: moreWpIco
                                    source: moreWpIco
                                    autoPaddingEnabled: false
                                    colorization: 1.0
                                    colorizationColor: Colors.primary
                                }
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "More wallpapers"
                                font.family: googleSansFlex.name
                                font.pixelSize: Properties.fontLabelMedium
                                font.weight: Font.DemiBold
                                color: Colors.primary
                            }
                        }

                        MouseArea {
                            id: moreWpMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onPressed: (m) => moreWpRipple.burst(m.x, m.y)
                            onClicked: pageRoot.openInDolphin(WallpaperService.wallpaperDir)
                        }
                    }
                }
            }
            // Lock screen settings list

            Column {
                visible: pageRoot.activeTab === "lock"
                width: parent.width
                spacing: Properties.popupListSpacing

                Rectangle {
                    width: parent.width
                    height: Properties.popupItemHeight + 8
                    topLeftRadius: Properties.popupItemOuterRadius
                    topRightRadius: Properties.popupItemOuterRadius
                    bottomLeftRadius: Properties.popupItemInnerRadius
                    bottomRightRadius: Properties.popupItemInnerRadius
                    color: Qt.alpha(Colors.secondary, 0.10)

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Properties.popupItemPadding + 6
                        anchors.rightMargin: Properties.popupItemPadding
                        spacing: Properties.unionMargin

                        Column {
                            Layout.fillWidth: true
                            spacing: Properties.sys.grid.micro

                            Text {
                                text: "Clock"
                                color: Colors.surfaceOn
                                font.family: googleSansFlex.name
                                font.pixelSize: Properties.fontBodySmall
                                font.weight: Font.Medium
                            }

                            Text {
                                text: "Customize clock style & size"
                                color: Colors.outline
                                font.family: googleSansFlex.name
                                font.pixelSize: Properties.fontLabelSmall
                            }
                        }

                        Rectangle {
                            Layout.preferredWidth: 46
                            Layout.preferredHeight: 46
                            radius: 14
                            color: Colors.surfaceContainerLowest

                            Text {
                                anchors.centerIn: parent
                                text: "09\n30"
                                font.family: googleSansFlex.name
                                font.pixelSize: Properties.fontBodyMedium
                                font.weight: Font.Bold
                                font.variableAxes: ( {
                                    "wdth": 85, "wght": 800, "ROND": 100
                                })
                                lineHeight: 0.85
                                horizontalAlignment: Text.AlignHCenter
                                color: Colors.primary
                            }
                        }
                    }

                }

                M3SegmentedItem {
                    width: parent.width
                    rowIndex: 1
                    count: 3
                    title: "Notifications on lock screen"
                    subtitle: "Manage how notifications appear and what to show"
                    hideIcon: true
                    showChevron: true
                    onClicked: {
                        if (pageRoot.settingsRoot && pageRoot.settingsRoot.navigateToSetting) {
                            pageRoot.settingsRoot.navigateToSetting("notifications", "lock_screen", null);
                        }
                    }
                }

                M3SegmentedItem {
                    width: parent.width
                    rowIndex: 2
                    count: 3
                    title: "More lock screen settings"
                    subtitle: "Privacy and more"
                    hideIcon: true
                    showChevron: true
                    onClicked: {
                        if (pageRoot.settingsRoot && pageRoot.settingsRoot.navigateToSetting) {
                            pageRoot.settingsRoot.navigateToSetting("display", "lock_screen", null);
                        }
                    }
                }
            }
            // Home screen settings list

            Column {
                visible: pageRoot.activeTab === "home"
                width: parent.width
                spacing: Properties.popupListSpacing

                Rectangle {
                    width: parent.width
                    height: Properties.popupItemHeight + 8
                    topLeftRadius: Properties.popupItemOuterRadius
                    topRightRadius: Properties.popupItemOuterRadius
                    bottomLeftRadius: Properties.popupItemInnerRadius
                    bottomRightRadius: Properties.popupItemInnerRadius
                    clip: true
                    color: colorsRowMouse.containsMouse
                    ? Qt.alpha(Colors.secondary, 0.16)
                    : Qt.alpha(Colors.secondary, 0.10)

                    Ripple {
                        id: colorsRowRipple
                        anchors.fill: parent
                        rippleColor: Qt.alpha(Colors.surfaceOn, 0.12)
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Properties.popupItemPadding + 6
                        anchors.rightMargin: Properties.popupItemPadding
                        spacing: Properties.unionMargin

                        Column {
                            Layout.fillWidth: true
                            spacing: Properties.sys.grid.micro

                            Text {
                                text: "Colors"
                                color: Colors.surfaceOn
                                font.family: googleSansFlex.name
                                font.pixelSize: Properties.fontBodySmall
                                font.weight: Font.Medium
                            }

                            Text {
                                text: colorsView.activeSummary
                                color: Colors.outline
                                font.family: googleSansFlex.name
                                font.pixelSize: Properties.fontLabelSmall
                            }
                        }
                        // Rounded badge with 4-sided linear gradient circle

                        Rectangle {
                            Layout.preferredWidth: 46
                            Layout.preferredHeight: 46
                            radius: 14
                            color: Colors.surfaceContainerLowest

                            Canvas {
                                id: colorOrbCanvas
                                anchors.centerIn: parent
                                width: 28
                                height: 28
                                readonly property color cTop: Colors.primary
                                readonly property color cRight: Colors.tertiary
                                readonly property color cBottom: Colors.secondary
                                readonly property color cLeft: Colors.primaryContainer
                                onCTopChanged: requestPaint()
                                onCRightChanged: requestPaint()
                                onCBottomChanged: requestPaint()
                                onCLeftChanged: requestPaint()
                                onPaint: {
                                    const ctx = getContext("2d");
                                    ctx.clearRect(0, 0, width, height);
                                    ctx.save();
                                    ctx.beginPath();
                                    ctx.arc(width / 2, height / 2, width / 2, 0, Math.PI * 2);
                                    ctx.closePath();
                                    ctx.clip();
                                    // Top -> Bottom gradient

                                    const tb = ctx.createLinearGradient(0, 0, 0, height);
                                    tb.addColorStop(0.0, cTop.toString());
                                    tb.addColorStop(1.0, cBottom.toString());
                                    ctx.fillStyle = tb;
                                    ctx.fillRect(0, 0, width, height);
                                    // Left -> Right translucent gradient blend

                                    const lr = ctx.createLinearGradient(0, 0, width, 0);
                                    lr.addColorStop(0.0, Qt.alpha(cLeft, 0.72).toString());
                                    lr.addColorStop(0.5, "transparent");
                                    lr.addColorStop(1.0, Qt.alpha(cRight, 0.72).toString());
                                    ctx.fillStyle = lr;
                                    ctx.fillRect(0, 0, width, height);
                                    ctx.restore();
                                }
                            }
                        }
                    }

                    MouseArea {
                        id: colorsRowMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onPressed: (m) => colorsRowRipple.burst(m.x, m.y)
                        onClicked: pageRoot.subPage = "colors"
                    }
                }

                M3SegmentedItem {
                    width: parent.width
                    rowIndex: 1
                    count: 2
                    title: "Contrast"
                    subtitle: contrastView.selectedContrast === "high"
                    ? "High"
                    : (contrastView.selectedContrast === "medium" ? "Medium" : "Default")
                    hideIcon: true
                    showChevron: true
                    onClicked: pageRoot.subPage = "contrast"
                }
            }
        }
        // Colors sub-page

        ColorsView {
            id: colorsView
            visible: pageRoot.subPage === "colors"
            width: subNav.width
        }
        // Contrast sub-page

        ContrastView {
            id: contrastView
            visible: pageRoot.subPage === "contrast"
            width: subNav.width
        }
    }
}
