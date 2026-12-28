// layers/emoji/EmojiPickerOverlay.qml

import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../.."
import "../../config"
import "../../components"
import "../../M3"
import "../keyboard"

Scope {
    id: emojiScope

    property bool isOpen: false
    property bool kaomojiMode: false
    property string searchQuery: ""
    property int categoryIndex: 0
    property bool _pasting: false

    // Persistent position & size state

    property bool isDragging: false
    property string _dragOriginScreen: ""
    property bool hasCustomPos: false
    property string savedScreenName: ""
    property real savedX: -1
    property real savedY: -1
    property real savedWidth: -1
    property real savedHeight: -1

    readonly property string stateUrl: Qt.resolvedUrl("emoji_state.json").toString()
    readonly property string statePath: stateUrl.indexOf("file://") === 0 ? stateUrl.slice(7) : stateUrl

    property var recentEmojis: [
        "😊", "🥲", "😏", "😭", "😅", "🥵", "🙈", "🤤", "🤩",
        "👀", "❤️", "😁", "😉", "🙁", "😛", "🐱", "🥺", "😩"
    ]

    property var _cachedScreens: []
    property var _screenByNameCache: ( {}
    )

    readonly property string targetScreenName: {
        const screens = emojiScope._cachedScreens;
        if (!screens || screens.length === 0) return "";
        if (savedScreenName.length > 0 && _screenByNameCache[savedScreenName]) {
            return savedScreenName;
        }
        for (let i = 0; i < screens.length; ++i) {
            if (screens[i].active) return screens[i].name;
        }
        const primary = Config.display?.primaryMonitor || "";
        if (primary.length > 0 && _screenByNameCache[primary]) return primary;
        return screens[0].name || "";
    }

    readonly property string effectiveHostScreenName: {
        if (isDragging && _dragOriginScreen.length > 0) return _dragOriginScreen;
        return targetScreenName;
    }

    FileView {
        id: stateFile
        path: emojiScope.statePath
        blockLoading: false
        onLoaded: {
            try {
                const p = JSON.parse(stateFile.text());
                if (p && typeof p === "object") {
                    if (p.hasCustomPos) {
                        emojiScope.hasCustomPos = true;
                        emojiScope.savedScreenName = p.screenName || "";
                        emojiScope.savedX = Number(p.x);
                        emojiScope.savedY = Number(p.y);
                    }
                    if (Number(p.customWidth) > 0) emojiScope.savedWidth = Number(p.customWidth);
                    if (Number(p.customHeight) > 0) emojiScope.savedHeight = Number(p.customHeight);
                }
            } catch (e) {}
        }
    }

    Timer {
        id: persistTimer
        interval: 250
        repeat: false
        onTriggered: emojiScope.persistStateSync()
    }

    Timer {
        id: pasteFocusTimer
        interval: 120
        repeat: false
        onTriggered: emojiScope._pasting = false
    }

    function persistState() {
        persistTimer.restart();
    }

    function persistStateSync() {
        const payload = JSON.stringify( {
            hasCustomPos: hasCustomPos,
            screenName: savedScreenName,
            x: Math.round(savedX),
            y: Math.round(savedY),
            customWidth: savedWidth > 0 ? Math.round(savedWidth) : -1,
            customHeight: savedHeight > 0 ? Math.round(savedHeight) : -1
        });
        Quickshell.execDetached([
            "sh", "-c",
            "printf '%s\\n' \"$1\" > \"$2\"",
            "sh", payload, emojiScope.statePath
        ]);
    }

    function updateScreenCache() {
        const screens = Quickshell.screens || [];
        _cachedScreens = screens;
        const map = {}
        ;
        for (let i = 0; i < screens.length; ++i) {
            if (screens[i] && screens[i].name) map[screens[i].name] = screens[i];
        }
        _screenByNameCache = map;
    }

    function findScreenByName(name) {
        return _screenByNameCache[name] || (_cachedScreens.length > 0 ? _cachedScreens[0] : null);
    }

    function findNearestScreen(gx, gy) {
        const screens = _cachedScreens;
        if (!screens || screens.length === 0) return null;
        let best = screens[0];
        let bestDist = 1e18;
        for (let i = 0; i < screens.length; ++i) {
            const s = screens[i];
            if (gx >= s.x && gx < s.x + s.width && gy >= s.y && gy < s.y + s.height) return s;
            const cx = Math.max(s.x, Math.min(s.x + s.width, gx));
            const cy = Math.max(s.y, Math.min(s.y + s.height, gy));
            const d2 = (gx - cx) * (gx - cx) + (gy - cy) * (gy - cy);
            if (d2 < bestDist) {
                bestDist = d2;
                best = s;
            }
        }
        return best;
    }

    Component.onCompleted: updateScreenCache()

    Connections {
        target: Quickshell
        function onScreensChanged() {
            emojiScope.updateScreenCache()
        }
    }

    function open() {
        searchQuery = "";
        _pasting = false;
        isOpen = true;
    }

    function close() {
        if (!isOpen) return;
        isDragging = false;
        _dragOriginScreen = "";
        _pasting = false;
        isOpen = false;
        searchQuery = "";
    }

    function toggle() {
        if (isOpen) close();
        else open();
    }

    function recordRecent(em) {
        if (!em || kaomojiMode) return;
        const list = [em];
        for (let i = 0; i < recentEmojis.length && list.length < 18; ++i) {
            if (recentEmojis[i] !== em) list.push(recentEmojis[i]);
        }
        recentEmojis = list;
    }

    function commitEmoji(em) {
        if (!em) return;
        recordRecent(em);
        _pasting = true;
        pasteFocusTimer.restart();

        Quickshell.execDetached([
            "sh", "-c",
            "if command -v wl-copy >/dev/null 2>&1; then printf '%s' \"$1\" | wl-copy; fi; " +
            "sleep 0.04; " +
            "if command -v wtype >/dev/null 2>&1; then wtype -- \"$1\"; " +
            "elif command -v dotool >/dev/null 2>&1; then printf 'type %s\\n' \"$1\" | dotool; " +
            "elif command -v ydotool >/dev/null 2>&1; then ydotool type -- \"$1\"; fi",
            "sh", em
        ]);
    }

    IpcHandler {
        target: "emoji"
        function toggle(): void {
            emojiScope.toggle();
        }
        function open(): void {
            emojiScope.open();
        }
        function close(): void {
            emojiScope.close();
        }
    }

    KeyboardLayouts {
        id: layouts
    }

    KaomojiLayouts {
        id: kaomojiStore
    }

    EmojiSearch {
        id: tagSearch
        visible: false
        query: emojiScope.searchQuery
        fallbackEmojis: emojiScope.recentEmojis
    }

    readonly property var activeSections: {
        if (kaomojiMode) return kaomojiStore.sections;
        const recent = {
            iconName: "schedule_fill_24dp.svg",
            title: "RECENT",
            items: recentEmojis
        };
        return [recent].concat(layouts.baseEmojiSections || []);
    }

    readonly property var displayedSections: {
        const q = searchQuery.trim().toLowerCase();
        if (q === "" || !kaomojiMode) return activeSections;
        const out = [];
        for (let i = 0; i < activeSections.length; ++i) {
            const sec = activeSections[i];
            if (sec.title.toLowerCase().includes(q) || (sec.keywords && sec.keywords.includes(q))) {
                out.push(sec);
            }
        }
        return out;
    }

    FontLoader {
        id: googleSans
        source: "../../fonts/GoogleSans-Regular.ttf"
    }

    Variants {
        model: emojiScope._cachedScreens

        delegate: PanelWindow {
            id: emojiWin
            required property ShellScreen modelData
            screen: modelData

            readonly property bool isHostScreen: modelData.name === emojiScope.effectiveHostScreenName
            readonly property bool isDragPreview: emojiScope.isDragging && !isHostScreen && modelData.name === emojiScope.savedScreenName

            visible: emojiScope.isOpen && (isHostScreen || isDragPreview)
            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "quickshell:emoji-picker"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: (emojiScope.isOpen && isHostScreen && !emojiScope._pasting)
            ? WlrKeyboardFocus.OnDemand
            : WlrKeyboardFocus.None
            color: "transparent"
            mask: Region {
                item: card
            }

            Rectangle {
                id: card
                readonly property real winW: emojiWin.width > 0 ? emojiWin.width : modelData.width
                readonly property real winH: emojiWin.height > 0 ? emojiWin.height : modelData.height

                width: emojiScope.savedWidth > 0
                ? Math.max(320, Math.min(winW - 24, emojiScope.savedWidth))
                : Math.min(410, winW - 32)
                height: emojiScope.savedHeight > 0
                ? Math.max(280, Math.min(winH - 24, emojiScope.savedHeight))
                : Math.min(420, winH - 48)

                readonly property real defaultX: Math.round((winW - width) * 0.5)
                readonly property real defaultY: Math.round((winH - height) * 0.5)

                x: emojiScope.hasCustomPos
                ? (emojiScope.isDragging
                    ? ((emojiScope.findScreenByName(emojiScope.savedScreenName) || modelData).x - modelData.x + emojiScope.savedX)
                    : Math.max(12, Math.min(Math.max(12, winW - width - 12), emojiScope.savedX)))
                : defaultX

                y: emojiScope.hasCustomPos
                ? (emojiScope.isDragging
                    ? ((emojiScope.findScreenByName(emojiScope.savedScreenName) || modelData).y - modelData.y + emojiScope.savedY)
                    : Math.max(12, Math.min(Math.max(12, winH - height - 12), emojiScope.savedY)))
                : defaultY
                radius: Properties.sys.shape.extraLarge
                color: Colors.surfaceContainerHigh
                clip: true
                opacity: emojiScope.isOpen ? (emojiScope.isDragging ? 0.78 : 1.0) : 0.0
                scale: emojiScope.isOpen ? 1.0 : 0.94

                Behavior on opacity {
                    NumberAnimation {
                        duration: Animations.expressiveFastEffectsDuration
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Animations.expressiveFastEffectsCurve
                    }
                }

                Behavior on scale {
                    NumberAnimation {
                        duration: Animations.expressiveDefaultSpatialDuration
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Animations.expressiveDefaultSpatialCurve
                    }
                }

                FocusScope {
                    id: keyTrap
                    anchors.fill: parent
                    focus: emojiWin.visible && emojiWin.isHostScreen
                    Keys.onEscapePressed: emojiScope.close()
                    Keys.onReturnPressed: {
                        if (emojiScope.searchQuery.trim().length > 0 && !emojiScope.kaomojiMode && tagSearch.cachedResults.length > 0) {
                            searchBox.focus = false;
                            emojiScope.commitEmoji(tagSearch.cachedResults[0]);
                        }
                    }

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 12
                        spacing: 8
                        // Top Row: Borderless Pill Search + Mood Toggle + Drag Handle + Close Button

                        RowLayout {
                            Layout.fillWidth: true
                            Layout.fillHeight: false
                            Layout.preferredHeight: 38
                            Layout.maximumHeight: 38
                            spacing: 6

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                radius: height / 2
                                antialiasing: true
                                color: Colors.surfaceContainerLowest

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 14
                                    anchors.rightMargin: 12
                                    spacing: 8

                                    Item {
                                        width: 16
                                        height: 16

                                        Image {
                                            id: sIcon
                                            anchors.fill: parent
                                            visible: false
                                            sourceSize: Qt.size(32, 32)
                                            source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("search_24dp.svg"))
                                        }

                                        MultiEffect {
                                            anchors.fill: sIcon
                                            source: sIcon
                                            autoPaddingEnabled: false
                                            colorization: 1.0
                                            colorizationColor: Colors.surfaceVariantOn
                                        }
                                    }

                                    TextInput {
                                        id: searchBox
                                        Layout.fillWidth: true
                                        font.family: googleSans.name
                                        font.pixelSize: Properties.fontBodyMedium
                                        color: Colors.surfaceOn
                                        clip: true
                                        selectByMouse: true
                                        text: emojiScope.searchQuery
                                        onTextChanged: emojiScope.searchQuery = text

                                        Text {
                                            anchors.fill: parent
                                            verticalAlignment: Text.AlignVCenter
                                            text: emojiScope.kaomojiMode ? "Search kaomoji..." : "Search emoji..."
                                            font: searchBox.font
                                            color: Colors.surfaceVariantOn
                                            visible: searchBox.text.length === 0
                                        }
                                    }

                                    Text {
                                        visible: searchBox.text.length > 0
                                        text: "✕"
                                        font.pixelSize: 12
                                        color: Colors.surfaceVariantOn

                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                emojiScope.searchQuery = "";
                                                keyTrap.forceActiveFocus();
                                            }
                                        }
                                    }
                                }
                            }
                            // Emoji / Kaomoji Pill Toggle

                            Rectangle {
                                Layout.preferredWidth: 42
                                Layout.fillHeight: true
                                radius: height / 2
                                antialiasing: true
                                color: emojiScope.kaomojiMode ? Colors.secondaryContainer : Colors.surfaceContainerHighest

                                Item {
                                    visible: emojiScope.kaomojiMode
                                    anchors.centerIn: parent
                                    width: 18
                                    height: 18

                                    Image {
                                        id: moodIcon
                                        anchors.fill: parent
                                        visible: false
                                        sourceSize: Qt.size(36, 36)
                                        source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("mood_24dp.svg"))
                                    }

                                    MultiEffect {
                                        anchors.fill: moodIcon
                                        source: moodIcon
                                        autoPaddingEnabled: false
                                        colorization: 1.0
                                        colorizationColor: Colors.secondaryContainerOn
                                    }
                                }

                                Text {
                                    visible: !emojiScope.kaomojiMode
                                    anchors.centerIn: parent
                                    text: ":-)"
                                    font.family: googleSans.name
                                    font.pixelSize: 13
                                    font.weight: Font.DemiBold
                                    color: Colors.surfaceOn
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        emojiScope.kaomojiMode = !emojiScope.kaomojiMode;
                                        emojiScope.categoryIndex = 0;
                                        keyTrap.forceActiveFocus();
                                    }
                                }
                            }
                            // Drag Handle

                            Rectangle {
                                Layout.preferredWidth: 38
                                Layout.fillHeight: true
                                radius: height / 2
                                antialiasing: true
                                color: dragMouse.pressed || dragMouse.containsMouse
                                ? Colors.surfaceContainerHighest
                                : Colors.surfaceContainer

                                Item {
                                    anchors.centerIn: parent
                                    width: 18
                                    height: 18

                                    Image {
                                        id: dragIcon
                                        anchors.fill: parent
                                        visible: false
                                        sourceSize: Qt.size(36, 36)
                                        source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("open_with_24dp.svg"))
                                    }

                                    MultiEffect {
                                        anchors.fill: dragIcon
                                        source: dragIcon
                                        autoPaddingEnabled: false
                                        colorization: 1.0
                                        colorizationColor: dragMouse.pressed ? Colors.primary : Colors.surfaceVariantOn
                                    }
                                }

                                MouseArea {
                                    id: dragMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                                    property real pressX: 0
                                    property real pressY: 0
                                    onPressed: (m) => {
                                        pressX = m.x;
                                        pressY = m.y;
                                        emojiScope._dragOriginScreen = modelData.name;
                                        emojiScope.isDragging = true;
                                        if (!emojiScope.hasCustomPos) {
                                            emojiScope.hasCustomPos = true;
                                            emojiScope.savedScreenName = modelData.name;
                                            emojiScope.savedX = card.x;
                                            emojiScope.savedY = card.y;
                                        }
                                    }
                                    onPositionChanged: (m) => {
                                        if (!pressed) return;
                                        const dx = m.x - pressX;
                                        const dy = m.y - pressY;
                                        const originScr = emojiScope.findScreenByName(emojiScope._dragOriginScreen) || modelData;
                                        const curScr = emojiScope.findScreenByName(emojiScope.savedScreenName) || originScr;
                                        const nextGX = curScr.x + emojiScope.savedX + dx;
                                        const nextGY = curScr.y + emojiScope.savedY + dy;
                                        const targetScr = emojiScope.findNearestScreen(nextGX + card.width * 0.5, nextGY + card.height * 0.5) || originScr;
                                        emojiScope.savedScreenName = targetScr.name;
                                        emojiScope.savedX = nextGX - targetScr.x;
                                        emojiScope.savedY = nextGY - targetScr.y;
                                    }
                                    onReleased: {
                                        const finalScr = emojiScope.findScreenByName(emojiScope.savedScreenName) || modelData;
                                        const effW = Math.min(finalScr.width - 24, card.width);
                                        const effH = Math.min(finalScr.height - 24, card.height);
                                        emojiScope.savedScreenName = finalScr.name;
                                        emojiScope.savedX = Math.max(12, Math.min(Math.max(12, finalScr.width - effW - 12), emojiScope.savedX));
                                        emojiScope.savedY = Math.max(12, Math.min(Math.max(12, finalScr.height - effH - 12), emojiScope.savedY));
                                        emojiScope.isDragging = false;
                                        emojiScope._dragOriginScreen = "";
                                        emojiScope.persistState();
                                        keyTrap.forceActiveFocus();
                                    }
                                    onCanceled: {
                                        emojiScope.isDragging = false;
                                        emojiScope._dragOriginScreen = "";
                                    }
                                }
                            }
                            // Close (✕) Button

                            Rectangle {
                                Layout.preferredWidth: 38
                                Layout.fillHeight: true
                                radius: height / 2
                                antialiasing: true
                                color: closeMouse.pressed || closeMouse.containsMouse
                                ? Colors.surfaceContainerHighest
                                : Colors.surfaceContainer

                                Item {
                                    anchors.centerIn: parent
                                    width: 18
                                    height: 18

                                    Image {
                                        id: closeIcon
                                        anchors.fill: parent
                                        visible: false
                                        sourceSize: Qt.size(36, 36)
                                        source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("close_24dp.svg"))
                                    }

                                    MultiEffect {
                                        anchors.fill: closeIcon
                                        source: closeIcon
                                        autoPaddingEnabled: false
                                        colorization: 1.0
                                        colorizationColor: closeMouse.containsMouse ? Colors.error : Colors.surfaceVariantOn
                                    }
                                }

                                MouseArea {
                                    id: closeMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: emojiScope.close()
                                }
                            }
                        }
                        // Horizontal Quick Search Results Strip (supports mouse wheel scrolling)

                        Item {
                            visible: !emojiScope.kaomojiMode && emojiScope.searchQuery.trim().length > 0
                            Layout.fillWidth: true
                            Layout.fillHeight: false
                            Layout.preferredHeight: 46
                            Layout.maximumHeight: 46

                            ListView {
                                id: searchResultsStrip
                                anchors.fill: parent
                                clip: true
                                orientation: ListView.Horizontal
                                spacing: 4
                                boundsBehavior: Flickable.DragAndOvershootBounds
                                model: tagSearch.cachedResults

                                WheelHandler {
                                    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                                    onWheel: (event) => {
                                        const delta = event.angleDelta.y !== 0 ? event.angleDelta.y : event.angleDelta.x;
                                        const maxX = Math.max(0, searchResultsStrip.contentWidth - searchResultsStrip.width);
                                        searchResultsStrip.contentX = Math.max(0, Math.min(maxX, searchResultsStrip.contentX - delta * 0.6));
                                        event.accepted = true;
                                    }
                                }
                                delegate: Item {
                                    required property var modelData
                                    width: 44
                                    height: 44

                                    Rectangle {
                                        anchors.centerIn: parent
                                        width: 40
                                        height: 40
                                        radius: Properties.sys.shape.medium
                                        color: resMouse.pressed || resMouse.containsMouse
                                        ? Colors.surfaceContainerHighest
                                        : Colors.surfaceContainer

                                        Text {
                                            anchors.centerIn: parent
                                            text: modelData || ""
                                            font.family: "Noto Color Emoji"
                                            font.pixelSize: 24
                                        }
                                    }

                                    MouseArea {
                                        id: resMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            keyTrap.forceActiveFocus();
                                            emojiScope.commitEmoji(modelData);
                                        }
                                    }
                                }
                            }

                            Text {
                                anchors.centerIn: parent
                                visible: tagSearch.cachedResults.length === 0
                                text: "No matching emojis"
                                font.family: googleSans.name
                                font.pixelSize: Properties.fontBodySmall
                                color: Colors.outline
                            }
                        }
                        // Category Icon Strip

                        ListView {
                            id: catStrip
                            Layout.fillWidth: true
                            Layout.fillHeight: false
                            Layout.preferredHeight: 34
                            Layout.maximumHeight: 34
                            orientation: ListView.Horizontal
                            clip: true
                            interactive: contentWidth > width
                            spacing: 2
                            model: emojiScope.displayedSections
                            readonly property real slotWidth: Math.max(30, count > 0 ? (width - (count - 1) * spacing) / count : 32)
                            delegate: Item {
                                required property var modelData
                                required property int index
                                readonly property bool isActive: emojiScope.categoryIndex === index
                                width: catStrip.slotWidth
                                height: catStrip.height

                                Rectangle {
                                    anchors.centerIn: parent
                                    width: 30
                                    height: 30
                                    radius: 15
                                    color: parent.isActive ? Colors.primary : "transparent"
                                }

                                Item {
                                    anchors.centerIn: parent
                                    width: 17
                                    height: 17

                                    Image {
                                        id: catSvg
                                        anchors.fill: parent
                                        visible: false
                                        sourceSize: Qt.size(34, 34)
                                        source: modelData?.iconName ? Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + (modelData.iconName)) : ""
                                    }

                                    MultiEffect {
                                        anchors.fill: catSvg
                                        source: catSvg
                                        autoPaddingEnabled: false
                                        colorization: 1.0
                                        colorizationColor: parent.parent.isActive ? Colors.primaryOn : Colors.surfaceVariantOn
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        emojiScope.categoryIndex = index;
                                        gridSections.positionViewAtIndex(index, ListView.Beginning);
                                        keyTrap.forceActiveFocus();
                                    }
                                }
                            }
                        }
                        // Virtualized Emoji & Kaomoji Sections Grid

                        ListView {
                            id: gridSections
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true
                            reuseItems: true
                            cacheBuffer: 160
                            spacing: 10
                            boundsBehavior: Flickable.DragAndOvershootBounds
                            model: emojiScope.displayedSections
                            onContentYChanged: {
                                const idx = indexAt(16, contentY + 20);
                                if (idx >= 0 && emojiScope.categoryIndex !== idx) {
                                    emojiScope.categoryIndex = idx;
                                }
                            }
                            delegate: Column {
                                id: secCol
                                required property var modelData
                                width: gridSections.width
                                spacing: 4

                                Text {
                                    text: secCol.modelData?.title || ""
                                    font.family: googleSans.name
                                    font.pixelSize: Properties.fontLabelSmall
                                    font.weight: Font.DemiBold
                                    color: Colors.surfaceVariantOn
                                    leftPadding: 4
                                }

                                Grid {
                                    id: cellGrid
                                    width: parent.width
                                    columns: emojiScope.kaomojiMode
                                    ? Math.max(2, Math.floor(width / 130))
                                    : Math.max(5, Math.floor(width / 46))
                                    rowSpacing: 2
                                    columnSpacing: 2
                                    readonly property real cellW: (width - (columns - 1) * columnSpacing) / columns

                                    Repeater {
                                        model: secCol.modelData?.items || []

                                        Item {
                                            required property var modelData
                                            width: cellGrid.cellW
                                            height: emojiScope.kaomojiMode ? 36 : 42

                                            Rectangle {
                                                anchors.fill: parent
                                                radius: Properties.sys.shape.medium
                                                color: cellMouse.pressed || cellMouse.containsMouse
                                                ? Colors.surfaceContainerHighest
                                                : (emojiScope.kaomojiMode ? Colors.surfaceContainer : "transparent")

                                                Text {
                                                    anchors.centerIn: parent
                                                    text: modelData || ""
                                                    font.family: emojiScope.kaomojiMode ? googleSans.name : "Noto Color Emoji"
                                                    font.pixelSize: emojiScope.kaomojiMode ? 13 : 24
                                                    color: Colors.surfaceOn
                                                }
                                            }

                                            MouseArea {
                                                id: cellMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    keyTrap.forceActiveFocus();
                                                    emojiScope.commitEmoji(modelData);
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
                // Bottom-Right Corner Resize Grip (double-click to reset position & size)

                Item {
                    id: resizeGrip
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.margins: 4
                    width: 22
                    height: 22
                    z: 10

                    Canvas {
                        id: gripCanvas
                        anchors.fill: parent
                        onPaint: {
                            const ctx = getContext("2d");
                            ctx.clearRect(0, 0, width, height);
                            ctx.strokeStyle = gripMouse.pressed ? Colors.primary : Colors.surfaceVariantOn;
                            ctx.lineWidth = 1.6;
                            ctx.lineCap = "round";
                            ctx.beginPath();
                            ctx.moveTo(width - 12, height - 4);
                            ctx.lineTo(width - 4, height - 12);
                            ctx.moveTo(width - 8, height - 4);
                            ctx.lineTo(width - 4, height - 8);
                            ctx.stroke();
                        }

                        Connections {
                            target: gripMouse
                            function onPressedChanged() {
                                gripCanvas.requestPaint();
                            }
                        }
                    }

                    MouseArea {
                        id: gripMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.SizeFDiagCursor
                        property real pressX: 0
                        property real pressY: 0
                        onPressed: (m) => {
                            pressX = m.x;
                            pressY = m.y;
                        }
                        onPositionChanged: (m) => {
                            if (!pressed) return;
                            emojiScope.savedWidth = Math.max(320, Math.min(card.winW - card.x - 12, card.width + (m.x - pressX)));
                            emojiScope.savedHeight = Math.max(280, Math.min(card.winH - card.y - 12, card.height + (m.y - pressY)));
                        }
                        onReleased: {
                            emojiScope.persistState();
                            keyTrap.forceActiveFocus();
                        }
                        onDoubleClicked: {
                            emojiScope.hasCustomPos = false;
                            emojiScope.savedScreenName = "";
                            emojiScope.savedX = -1;
                            emojiScope.savedY = -1;
                            emojiScope.savedWidth = -1;
                            emojiScope.savedHeight = -1;
                            emojiScope.persistState();
                        }
                    }
                }
            }
        }
    }
}
