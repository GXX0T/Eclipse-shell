// layers/keyboard/EmojiPicker.qml

import QtQuick
import Quickshell
import "./components"
import QtQuick.Layouts
import QtQuick.Effects
import "../.."
import "../../config"
import "../../M3"
Item {
    id: pickerRoot
    implicitWidth: 664
    implicitHeight: 299

    required property var baseSections
    property string fontFamilyName: ""
    property string searchQuery: ""
    property bool searchModeActive: false
    property bool kaomojiMode: false
    property bool programmaticScroll: false
    property real fontScale: 1.0
    property bool dragging: false

    property int categoryIndex: 0
    property var recentEmojis: [
        "😊", "🥲", "😏", "😭", "😅", "🥵", "🙈", "🤤", "🤩",
        "👀", "❤️", "😁", "😉", "🙁", "😛", "🐱", "🥺", "😩"
    ]

    KaomojiLayouts {
        id: kaomojiStore
    }

    signal emojiPicked(string emoji)
    signal searchRequested()
    signal clearSearchRequested()
    signal backToLettersRequested()
    signal backspaceRequested()

    property var _cachedAllSections: []
    property var _cachedFilteredSections: []

    function updateAllSections() {
        if (kaomojiMode) {
            _cachedAllSections = kaomojiStore.sections;
        } else {
            const recent = {
                iconName: "schedule_fill_24dp.svg",
                title: "RECENT EMOJI",
                keywords: "recent history clock",
                items: pickerRoot.recentEmojis
            };
            _cachedAllSections = [recent].concat(pickerRoot.baseSections || []);
        }
        updateFilteredSections();
    }

    function updateFilteredSections() {
        const q = searchQuery.trim().toLowerCase();
        if (q === "" || kaomojiMode) {
            _cachedFilteredSections = _cachedAllSections;
        } else {
            const out = [];
            for (let i = 1; i < _cachedAllSections.length; ++i) {
                const sec = _cachedAllSections[i];
                if (sec.title.toLowerCase().indexOf(q) !== -1 || sec.keywords.indexOf(q) !== -1) {
                    out.push(sec);
                }
            }
            _cachedFilteredSections = out.length > 0 ? out : _cachedAllSections;
        }
    }

    Component.onCompleted: updateAllSections()
    onKaomojiModeChanged: updateAllSections()
    onBaseSectionsChanged: updateAllSections()
    onRecentEmojisChanged: {
        if (!kaomojiMode) updateAllSections();
    }
    onSearchQueryChanged: updateFilteredSections()

    function recordRecent(em) {
        if (kaomojiMode) return;
        const list = [em];
        for (let i = 0; i < recentEmojis.length && list.length < 18; ++i) {
            if (recentEmojis[i] !== em) list.push(recentEmojis[i]);
        }
        recentEmojis = list;
    }

    function scrollToCategory(idx) {
        if (idx < 0 || idx >= sectionList.count) return;
        programmaticScroll = true;
        sectionList.positionViewAtIndex(idx, ListView.Beginning);
        tabStrip.positionViewAtIndex(idx, ListView.Contain);
        Qt.callLater(() => {
            pickerRoot.programmaticScroll = false;
        });
    }

    property bool _scrollSyncPending: false
    function syncCategoryFromScroll() {
        if (programmaticScroll || _scrollSyncPending) return;
        _scrollSyncPending = true;
        Qt.callLater(function() {
            _scrollSyncPending = false;
            if (programmaticScroll) return;
            const idx = sectionList.indexAt(16, sectionList.contentY + 24);
            if (idx >= 0 && categoryIndex !== idx) {
                categoryIndex = idx;
                tabStrip.positionViewAtIndex(idx, ListView.Contain);
            }
        });
    }

    // Freeze heavy grid re-layout while actively dragging; top/bottom bars scale live

    property real _settledGridScale: fontScale
    property real _settledGridWidth: width
    onDraggingChanged: {
        if (!dragging) {
            _settledGridScale = fontScale;
            _settledGridWidth = width;
        }
    }
    onFontScaleChanged: {
        if (!dragging) _settledGridScale = fontScale;
    }
    onWidthChanged: {
        if (!dragging && width > 0) _settledGridWidth = width;
    }

    readonly property int emojiColumns: Math.max(6, Math.floor(Math.max(360, _settledGridWidth) / Math.max(46, Math.round(68 * _settledGridScale))))
    readonly property int kaomojiColumns: Math.max(2, Math.floor(Math.max(360, _settledGridWidth) / Math.max(135, Math.round(205 * _settledGridScale))))
    readonly property real cellHeight: Math.max(28, Math.round(42 * _settledGridScale))

    ColumnLayout {
        anchors.fill: parent
        spacing: Math.max(3, Math.round(Properties.unionSpacing * pickerRoot.fontScale))

        // Header adapts to the available space.

        RowLayout {
            readonly property real barHeight: Math.max(26, Math.round(40 * pickerRoot.fontScale))
            Layout.fillWidth: true
            Layout.fillHeight: false
            Layout.preferredHeight: barHeight
            Layout.maximumHeight: barHeight
            spacing: Math.max(4, Math.round(Properties.unionSpacing * pickerRoot.fontScale))

            Rectangle {
                readonly property real btnSize: Math.max(24, Math.round(36 * pickerRoot.fontScale))
                Layout.preferredWidth: btnSize
                Layout.preferredHeight: btnSize
                Layout.alignment: Qt.AlignVCenter
                radius: btnSize * 0.5
                antialiasing: true
                color: backTabMouse.pressed ? Colors.surfaceContainerHighest : Colors.surfaceContainerHigh

                Text {
                    anchors.centerIn: parent
                    text: "←"
                    font.family: pickerRoot.fontFamilyName
                    font.pixelSize: Math.max(12, Math.round(17 * pickerRoot.fontScale))
                    color: Colors.surfaceOn
                }

                MouseArea {
                    id: backTabMouse
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: pickerRoot.backToLettersRequested()
                }
            }

            Rectangle {
                readonly property real pillH: Math.max(24, Math.round(36 * pickerRoot.fontScale))
                Layout.preferredWidth: Math.max(76, Math.min(Math.round(132 * pickerRoot.fontScale), pickerRoot.width * 0.22))
                Layout.preferredHeight: pillH
                Layout.alignment: Qt.AlignVCenter
                radius: pillH * 0.5
                antialiasing: true
                color: Colors.surfaceContainerHighest

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Math.max(8, Math.round(11 * pickerRoot.fontScale))
                    anchors.rightMargin: Math.max(6, Math.round(9 * pickerRoot.fontScale))
                    spacing: Math.max(4, Math.round(Properties.unionSpacing * pickerRoot.fontScale))

                    Item {
                        readonly property real iconDim: Math.max(12, Math.round(16 * Properties.displayScale * pickerRoot.fontScale))
                        Layout.preferredWidth: iconDim
                        Layout.preferredHeight: iconDim
                        Layout.alignment: Qt.AlignVCenter

                        Image {
                            id: searchSvg
                            anchors.fill: parent
                            visible: false
                            smooth: true
                            mipmap: true
                            sourceSize: Qt.size(Math.round(parent.iconDim * 2), Math.round(parent.iconDim * 2))
                            source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("search_24dp.svg"))
                        }

                        MultiEffect {
                            anchors.fill: searchSvg
                            source: searchSvg
                            autoPaddingEnabled: false
                            colorization: 1.0
                            colorizationColor: Colors.surfaceVariantOn
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        text: pickerRoot.searchQuery.length > 0 ? pickerRoot.searchQuery : "Search"
                        font.family: pickerRoot.fontFamilyName
                        font.pixelSize: Math.max(10, Math.round(13 * pickerRoot.fontScale))
                        color: pickerRoot.searchQuery.length > 0 ? Colors.surfaceOn : Colors.surfaceVariantOn
                        elide: Text.ElideRight
                    }

                    Item {
                        visible: pickerRoot.searchQuery.length > 0
                        Layout.preferredWidth: 14
                        Layout.preferredHeight: 14
                        Layout.alignment: Qt.AlignVCenter

                        Text {
                            anchors.centerIn: parent
                            text: "✕"
                            font.pixelSize: Math.max(9, Math.round(Properties.fontLabelSmall * pickerRoot.fontScale))
                            color: Colors.surfaceVariantOn
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: pickerRoot.clearSearchRequested()
                        }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    z: -1
                    cursorShape: Qt.PointingHandCursor
                    onClicked: pickerRoot.searchRequested()
                }
            }

            // Responsive Category Tab Strip

            ListView {
                id: tabStrip
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                orientation: ListView.Horizontal
                interactive: contentWidth > width
                boundsBehavior: Flickable.StopAtBounds
                spacing: 2
                model: pickerRoot._cachedFilteredSections
                readonly property real slotWidth: Math.max(
                    Math.max(26, Math.round(34 * pickerRoot.fontScale)),
                    count > 0 ? (width - (count - 1) * spacing) / count : 34
                )
                delegate: Item {
                    id: tabDelegate
                    required property var modelData
                    required property int index
                    readonly property bool isActive: pickerRoot.categoryIndex === index
                    width: tabStrip.slotWidth
                    height: tabStrip.height

                    Rectangle {
                        readonly property real dotSize: Math.max(22, Math.min(tabStrip.height, Math.round(34 * pickerRoot.fontScale)))
                        anchors.centerIn: parent
                        width: dotSize
                        height: dotSize
                        radius: dotSize * 0.5
                        antialiasing: true
                        color: tabDelegate.isActive ? Colors.primary : "transparent"
                    }

                    Item {
                        readonly property real tabIconDim: Math.max(13, Math.round(19 * Properties.displayScale * pickerRoot.fontScale))
                        anchors.centerIn: parent
                        width: tabIconDim
                        height: tabIconDim

                        Image {
                            id: tabSvg
                            anchors.fill: parent
                            visible: false
                            smooth: true
                            mipmap: true
                            sourceSize: Qt.size(Math.round(parent.tabIconDim * 2), Math.round(parent.tabIconDim * 2))
                            source: (modelData && modelData.iconName) ? Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + (modelData.iconName)) : ""
                        }

                        MultiEffect {
                            anchors.fill: tabSvg
                            source: tabSvg
                            autoPaddingEnabled: false
                            colorization: 1.0
                            colorizationColor: tabDelegate.isActive ? Colors.primaryOn : Colors.surfaceVariantOn
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (pickerRoot.searchQuery.length > 0) {
                                pickerRoot.clearSearchRequested();
                            }
                            pickerRoot.categoryIndex = index;
                            pickerRoot.scrollToCategory(index);
                        }
                    }
                }
            }
        }
        // Virtualized Section ListView

        ListView {
            id: sectionList
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 40
            topMargin: 4
            clip: true
            reuseItems: true
            cacheBuffer: 180
            spacing: Math.max(4, Math.round(10 * pickerRoot._settledGridScale))
            boundsBehavior: Flickable.DragAndOvershootBounds
            model: pickerRoot._cachedFilteredSections
            onContentYChanged: pickerRoot.syncCategoryFromScroll()
            delegate: Column {
                required property var modelData
                required property int index
                width: sectionList.width
                spacing: Math.max(2, Math.round(Properties.sys.grid.xs * pickerRoot._settledGridScale))

                Text {
                    text: modelData?.title || ""
                    font.family: pickerRoot.fontFamilyName
                    font.pixelSize: Math.max(9, Math.round(Properties.fontLabelSmall * pickerRoot._settledGridScale))
                    font.weight: Font.Medium
                    color: Colors.surfaceVariantOn
                    leftPadding: Properties.unionSpacing
                }

                Grid {
                    id: itemGrid
                    width: parent.width
                    columns: pickerRoot.kaomojiMode
                    ? pickerRoot.kaomojiColumns
                    : pickerRoot.emojiColumns
                    rowSpacing: 2
                    columnSpacing: 2
                    readonly property real itemWidth: Math.max(18, (width - (columns - 1) * columnSpacing) / columns)

                    Repeater {
                        model: modelData?.items || []

                        Item {
                            required property var modelData
                            width: itemGrid.itemWidth
                            height: pickerRoot.cellHeight

                            Rectangle {
                                anchors.fill: parent
                                radius: Properties.sys.shape.medium
                                color: pickerRoot.kaomojiMode
                                ? (emMouse.pressed ? Colors.surfaceContainerHighest : Colors.surfaceContainerHigh)
                                : (emMouse.pressed ? Colors.surfaceContainerHighest : "transparent")

                                Text {
                                    anchors.centerIn: parent
                                    text: modelData || ""
                                    font.family: pickerRoot.kaomojiMode
                                    ? pickerRoot.fontFamilyName
                                    : "Noto Color Emoji"
                                    font.pixelSize: pickerRoot.kaomojiMode
                                    ? Math.max(10, Math.round(14 * pickerRoot._settledGridScale))
                                    : Math.max(18, Math.round(27 * pickerRoot._settledGridScale))
                                    color: Colors.surfaceOn
                                }
                            }

                            MouseArea {
                                id: emMouse
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    pickerRoot.recordRecent(modelData);
                                    pickerRoot.emojiPicked(modelData);
                                }
                            }
                        }
                    }
                }
            }
        }
        // Bottom action bar.

        RowLayout {
            readonly property real barHeight: Math.max(28, Math.round(44 * pickerRoot.fontScale))
            Layout.fillWidth: true
            Layout.fillHeight: false
            Layout.preferredHeight: barHeight
            Layout.maximumHeight: barHeight
            spacing: Math.max(4, Math.round(Properties.unionPadding * pickerRoot.fontScale))

            KeyButtonComponent {
                Layout.preferredWidth: Math.max(44, Math.round(64 * pickerRoot.fontScale))
                Layout.fillHeight: true
                variant: "action"
                color: "transparent"
                fontSize: Math.max(11, Math.round(14 * pickerRoot.fontScale))
                label: "ABC"
                onClicked: pickerRoot.backToLettersRequested()
            }

            Item {
                Layout.fillWidth: true
            }

            KeyButtonComponent {
                Layout.preferredWidth: Math.max(44, Math.round(64 * pickerRoot.fontScale))
                Layout.fillHeight: true
                variant: "pillAction"
                active: !pickerRoot.kaomojiMode
                iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("mood_fill_24dp.svg"))
                iconSize: Math.max(15, Math.round(22 * Properties.displayScale * pickerRoot.fontScale))
                onClicked: {
                    if (pickerRoot.kaomojiMode) {
                        pickerRoot.kaomojiMode = false;
                        pickerRoot.categoryIndex = 0;
                    } else {
                        pickerRoot.backToLettersRequested();
                    }
                }
            }

            KeyButtonComponent {
                Layout.preferredWidth: Math.max(44, Math.round(64 * pickerRoot.fontScale))
                Layout.fillHeight: true
                variant: "pillAction"
                active: pickerRoot.kaomojiMode
                label: ":-)"
                fontSize: Math.max(11, Math.round(15 * pickerRoot.fontScale))
                onClicked: {
                    pickerRoot.kaomojiMode = !pickerRoot.kaomojiMode;
                    pickerRoot.categoryIndex = 0;
                }
            }

            Item {
                Layout.fillWidth: true
            }

            KeyButtonComponent {
                Layout.preferredWidth: Math.max(40, Math.round(56 * pickerRoot.fontScale))
                Layout.fillHeight: true
                variant: "action"
                color: "transparent"
                autoRepeat: true
                iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("backspace_24dp.svg"))
                iconSize: Math.max(15, Math.round(21 * Properties.displayScale * pickerRoot.fontScale))
                onClicked: pickerRoot.backspaceRequested()
            }
        }
    }
}
