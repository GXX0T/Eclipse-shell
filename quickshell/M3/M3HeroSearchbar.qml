import QtQuick
import Quickshell
import QtQuick.Effects

Rectangle {
    id: root
    property string text: ""
    property string placeholderText: "Search settings"
    signal textChanged(string value)
    signal cleared()

    height: 52
    radius: height / 2
    color: Colors.surfaceContainerLowest
    border.width: 1
    border.color: input.activeFocus ? Colors.primary : Colors.outlineVariant

    Image {
        id: searchIcon
        anchors.left: parent.left
        anchors.leftMargin: 16
        anchors.verticalCenter: parent.verticalCenter
        width: 22; height: 22
        source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("search_24dp.svg"))
        visible: false
    }
    MultiEffect {
        source: searchIcon
        anchors.fill: searchIcon
        colorization: 1.0
        colorizationColor: Colors.surfaceVariantOn
    }

    TextInput {
        id: input
        anchors.fill: parent
        anchors.leftMargin: 52
        anchors.rightMargin: 48
        verticalAlignment: Text.AlignVCenter
        text: root.text
        onTextChanged: { root.text = text; root.textChanged(text) }
        color: Colors.surfaceOn
        font.pixelSize: 16
    }

    Text {
        anchors.left: parent.left
        anchors.leftMargin: 52
        anchors.verticalCenter: parent.verticalCenter
        text: root.placeholderText
        color: Colors.surfaceVariantOn
        visible: input.text.length === 0
    }
}
