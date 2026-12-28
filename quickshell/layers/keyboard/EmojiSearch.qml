// layers/keyboard/EmojiSearch.qml
import QtQuick
import Quickshell
import QtQuick.Layouts
import QtQuick.Effects
import "../.."
import "../../config"
Column {
    id: searchRoot
    width: parent ? parent.width : 664
    spacing: Properties.unionSpacing

    property string query: ""
    property string fontFamilyName: ""
    property var fallbackEmojis: []
    property var cachedResults: []
    property var compiledIndex: []
    property bool inputFocused: false

    signal emojiPicked(string emoji)
    signal backRequested()
    signal clearRequested()

    EmojiTags {
        id: tagStore
    }

    // Build flat searchable index once at startup
    function buildIndex() {
        const list = [];
        const map = tagStore.map;
        const keys = Object.keys(map);
        for (let i = 0; i < keys.length; ++i) {
            const em = keys[i];
            list.push({
                emoji: em,
                tags: map[em]
            });
        }
        compiledIndex = list;
    }

    function recomputeResults() {
        const raw = query.trim().toLowerCase();
        if (raw === "") {
            // Copy fallbackEmojis to avoid reference sharing
            cachedResults = fallbackEmojis.slice ? fallbackEmojis.slice() : [...fallbackEmojis];
            return;
        }

        const tokens = raw.split(/\s+/);
        const scored = [];

        for (let i = 0; i < compiledIndex.length; ++i) {
            const entry = compiledIndex[i];
            const tags = entry.tags;
            let totalScore = 0;
            let allMatched = true;

            for (let t = 0; t < tokens.length; ++t) {
                const tok = tokens[t];
                let tokenScore = 0;
                for (let j = 0; j < tags.length; ++j) {
                    const tag = tags[j];
                    if (tag === tok) {
                        tokenScore = Math.max(tokenScore, 10);
                    } else if (tag.indexOf(tok) === 0) {
                        tokenScore = Math.max(tokenScore, 5);
                    } else if (tok.length >= 3 && tag.indexOf(tok) !== -1) {
                        tokenScore = Math.max(tokenScore, 2);
                    }
                }
                if (tokenScore === 0) {
                    allMatched = false;
                    break;
                }
                totalScore += tokenScore;
            }

            if (allMatched) {
                scored.push({ emoji: entry.emoji, score: totalScore });
            }
        }

        scored.sort(function(a, b) { return b.score - a.score; });

        const out = [];
        for (let k = 0; k < scored.length; ++k) {
            out.push(scored[k].emoji);
        }
        cachedResults = out;
    }

    onQueryChanged: debounceTimer.restart()
    onFallbackEmojisChanged: if (query.trim() === "") cachedResults = fallbackEmojis.slice ? fallbackEmojis.slice() : [...fallbackEmojis]

    Component.onCompleted: {
        buildIndex();
        recomputeResults();
    }

    Timer {
        id: debounceTimer
        interval: 35
        repeat: false
        onTriggered: searchRoot.recomputeResults()
    }

    // Back arrow + "Search emoji" header
    RowLayout {
        width: parent.width
        height: Math.round(34 * Properties.displayScale)
        spacing: Math.round(10 * Properties.displayScale)

        Item {
            width: Math.round(34 * Properties.displayScale)
            height: Math.round(34 * Properties.displayScale)

            Text {
                anchors.centerIn: parent
                text: "←"
                font.family: searchRoot.fontFamilyName
                font.pixelSize: 19
                color: Colors.surfaceOn
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: searchRoot.backRequested()
            }
        }

        Text {
            Layout.fillWidth: true
            text: "Search emoji"
            font.family: searchRoot.fontFamilyName
            font.pixelSize: Properties.fontBodyLarge
            font.weight: Font.Medium
            color: Colors.surfaceOn
        }
    }

    // Single-row horizontal emoji results strip
    Item {
        width: parent.width
        height: 44

        ListView {
            id: resultsList
            anchors.fill: parent
            clip: true
            orientation: ListView.Horizontal
            spacing: Properties.sys.grid.xs
            reuseItems: true
            boundsBehavior: Flickable.DragAndOvershootBounds
            model: searchRoot.cachedResults

            delegate: Item {
                required property var modelData
                width: 44
        height: Math.round(44 * Properties.displayScale)

                Rectangle {
                    anchors.centerIn: parent
                    width: Math.round(40 * Properties.displayScale)
                    height: Math.round(40 * Properties.displayScale)
                    radius: Properties.sys.shape.medium
                    color: cellMouse.pressed ? Colors.surfaceContainerHighest : "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: modelData || ""
                        font.family: "Noto Color Emoji"
                        font.pixelSize: 26
                    }
                }

                MouseArea {
                    id: cellMouse
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: searchRoot.emojiPicked(modelData)
                }
            }
        }

        Text {
            anchors.centerIn: parent
            visible: searchRoot.query.trim().length > 0 && searchRoot.cachedResults.length === 0
            text: "No matching emojis"
            font.family: searchRoot.fontFamilyName
            font.pixelSize: 13
            color: Colors.surfaceVariantOn
        }
    }

    // Rounded Search Input Pill with blinking cursor (only when focused) and clear button
    Rectangle {
        id: searchPill
        width: parent.width
        height: Math.round(38 * Properties.displayScale)
        radius: Math.round(19 * Properties.displayScale)
        antialiasing: true
        color: Colors.surfaceContainerHighest

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 14
            anchors.rightMargin: 10
            spacing: Properties.unionPadding

            Item {
                width: Math.round(17 * Properties.displayScale)
                height: Math.round(17 * Properties.displayScale)

                Image {
                    id: inlineSearchSvg
                    anchors.fill: parent
                    visible: false
                    smooth: true
                    sourceSize: Qt.size(Math.round(34 * Properties.displayScale), Math.round(34 * Properties.displayScale))
                    source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("search_24dp.svg"))
                }

                MultiEffect {
                    anchors.fill: inlineSearchSvg
                    source: inlineSearchSvg
                    autoPaddingEnabled: false
                    colorization: 1.0
                    colorizationColor: Colors.surfaceVariantOn
                }
            }

            Row {
                Layout.fillWidth: true
                spacing: Math.round(1 * Properties.displayScale)

                Text {
                    visible: searchRoot.query.length > 0
                    text: searchRoot.query
                    font.family: searchRoot.fontFamilyName
                    font.pixelSize: Properties.fontBodyMedium
                    color: Colors.surfaceOn
                }

                // Blinking cursor - only runs when input is focused
                Rectangle {
                    width: Math.round(2 * Properties.displayScale)
                    height: Math.round(18 * Properties.displayScale)
                    radius: Math.round(1 * Properties.displayScale)
                    color: Colors.primary
                    visible: searchRoot.inputFocused
                    SequentialAnimation on opacity {
                        id: cursorBlinkAnim
                        running: searchRoot.inputFocused
                        loops: Animation.Infinite
                        NumberAnimation { to: 0.0; duration: 500 }
                        NumberAnimation { to: 1.0; duration: 500 }
                    }
                }

                Text {
                    visible: searchRoot.query.length === 0
                    text: "Search"
                    font.family: searchRoot.fontFamilyName
                    font.pixelSize: Properties.fontBodyMedium
                    color: Colors.surfaceVariantOn
                }
            }

            Item {
                visible: searchRoot.query.length > 0
                width: Math.round(24 * Properties.displayScale)
                height: Math.round(24 * Properties.displayScale)

                Text {
                    anchors.centerIn: parent
                    text: "✕"
                    font.pixelSize: 13
                    color: Colors.surfaceVariantOn
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: searchRoot.clearRequested()
                }
            }
        }

        // Focus handling for cursor blink
        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            onPressed: searchRoot.inputFocused = true
            onReleased: searchRoot.inputFocused = false
            onCanceled: searchRoot.inputFocused = false
            // Also track focus via active focus
            onEntered: searchRoot.inputFocused = true
            onExited: searchRoot.inputFocused = false
        }

        // Clear focus when clicking outside
        Keys.onPressed: {
            if (event.key === Qt.Key_Escape) {
                searchRoot.inputFocused = false;
            }
        }
    }
}