// M3/M3Searchbar.qml
import QtQuick
import Quickshell
import QtQuick.Effects
import ".."
import "../config"
Rectangle {
    id: root

    property string text: ""
    property string placeholderText: "Search"
    property bool focusedBorder: true

    property string ghostSuffix: ""
    property url leadingIconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("search_24dp.svg"))
    property color leadingIconColor: Colors.surfaceVariantOn
    property real barHeight: Math.round(44 * Properties.displayScale)
    property real fontPixelSize: Properties.fontBodyMedium
    property bool showClearButton: true

    signal cleared()
    signal accepted()
    signal escapePressed()
    signal upPressed()
    signal downPressed()
    signal tabPressed()

    function forceInputFocus() {
        input.forceActiveFocus();
    }

    function clear() {
        input.text = "";
        root.text = "";
        root.cleared();
    }

    onTextChanged: {
        if (input.text !== root.text) {
            input.text = root.text;
        }
    }

    implicitHeight: barHeight
    height: barHeight
    radius: height / 2
    color: Colors.surfaceContainerLowest
    border.width: focusedBorder ? (input.activeFocus ? Math.round(1.5 * Properties.displayScale) : Math.round(1 * Properties.displayScale)) : 0
    border.color: input.activeFocus ? Colors.primary : Colors.outlineVariant

    Image {
        id: searchIcon
        anchors.left: parent.left
        anchors.leftMargin: Math.max(12, Math.round((root.height - width) / 2))
        anchors.verticalCenter: parent.verticalCenter
        width: Math.round(20 * Properties.displayScale)
        height: Math.round(20 * Properties.displayScale)
        source: root.leadingIconSource
        sourceSize: Qt.size(Math.round(20 * Properties.displayScale), Math.round(20 * Properties.displayScale))
        visible: false
    }

    MultiEffect {
        source: searchIcon
        anchors.fill: searchIcon
        visible: searchIcon.status === Image.Ready
        colorization: 1.0
        colorizationColor: root.leadingIconColor
    }

    TextMetrics {
        id: typedMetrics
        font.family: input.font.family
        font.pixelSize: input.font.pixelSize
        font.weight: input.font.weight
        text: input.text
    }

        Item {
        anchors.fill: parent
        anchors.leftMargin: Math.max(Math.round(44 * Properties.displayScale), root.height)
        anchors.rightMargin: Math.max(Math.round(40 * Properties.displayScale), root.height)
        clip: true

        Text {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            text: root.placeholderText
            color: Colors.surfaceVariantOn
            font.pixelSize: root.fontPixelSize
            elide: Text.ElideRight
            visible: input.text.length === 0
        }

        // Inline ghost completion (e.g. " - open" or " = 42")
        Text {
            x: typedMetrics.advanceWidth
            anchors.verticalCenter: parent.verticalCenter
            text: root.ghostSuffix
            color: Colors.surfaceVariantOn
            opacity: 0.62
            font.pixelSize: root.fontPixelSize
            visible: root.ghostSuffix.length > 0
                     && input.text.length > 0
                     && input.cursorPosition === input.text.length
        }

        TextInput {
            id: input
            anchors.fill: parent
            verticalAlignment: TextInput.AlignVCenter
            text: root.text
            color: Colors.surfaceOn
            selectionColor: Qt.alpha(Colors.primary, 0.30)
            selectedTextColor: Colors.surfaceOn
            font.pixelSize: root.fontPixelSize

            onTextEdited: {
                root.text = text;
            }

            Keys.onReturnPressed: event => { event.accepted = true; root.accepted(); }
            Keys.onEnterPressed: event => { event.accepted = true; root.accepted(); }
            Keys.onEscapePressed: event => { event.accepted = true; root.escapePressed(); }
            Keys.onUpPressed: event => { event.accepted = true; root.upPressed(); }
            Keys.onDownPressed: event => { event.accepted = true; root.downPressed(); }
            Keys.onTabPressed: event => { event.accepted = true; root.tabPressed(); }
        }
    }

    // Clear button when text is non-empty
    Rectangle {
        anchors.right: parent.right
        anchors.rightMargin: Math.max(10, Math.round((root.height - width) / 2))
        anchors.verticalCenter: parent.verticalCenter
        width: Math.round(28 * Properties.displayScale)
        height: Math.round(28 * Properties.displayScale)
        radius: Math.round(14 * Properties.displayScale)
        visible: root.showClearButton && input.text.length > 0
        color: clearHover.hovered ? Qt.alpha(Colors.surfaceOn, 0.08) : "transparent"

        Image {
            id: clearIcon
            anchors.centerIn: parent
            width: Math.round(18 * Properties.displayScale)
            height: Math.round(18 * Properties.displayScale)
            source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("close_24dp.svg"))
            sourceSize: Qt.size(Math.round(18 * Properties.displayScale), Math.round(18 * Properties.displayScale))
            visible: false
        }

        MultiEffect {
            anchors.fill: clearIcon
            source: clearIcon
            visible: clearIcon.status === Image.Ready
            colorization: 1.0
            colorizationColor: Colors.surfaceVariantOn
        }

        HoverHandler { id: clearHover; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: root.clear() }
    }
}
