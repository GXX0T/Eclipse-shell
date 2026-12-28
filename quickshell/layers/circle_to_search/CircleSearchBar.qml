// layers/circle_to_search/CircleSearchBar.qml
import QtQuick
import Quickshell
import QtQuick.Layouts
import QtQuick.Effects
import "../../config"
import "../../services"
Rectangle {
    id: searchBarRoot

    function clearAndFocus() {
        searchInput.text = "";
        searchInput.forceActiveFocus();
    }

    function resetText() {
        searchInput.text = "";
    }

    width: Math.min(540, parent ? parent.width - 48 : 540)
    height: Math.round(58 * Properties.displayScale)
    radius: Math.round(29 * Properties.displayScale)
    color: "#0A0A0C"
    border.width: searchInput.activeFocus ? 1.5 : 1
    border.color: searchInput.activeFocus ? "#8AB4F8" : Qt.rgba(1, 1, 1, 0.10)

    FontLoader {
        id: googleSansFlex
        source: "../../fonts/GoogleSansFlex.ttf"
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 18
        anchors.rightMargin: 12
        spacing: Math.round(14 * Properties.displayScale)

        Item {
            Layout.preferredWidth: 24
            Layout.preferredHeight: 24
            Layout.alignment: Qt.AlignVCenter

            Image {
                anchors.fill: parent
                smooth: true
                mipmap: true
                sourceSize: Qt.size(48, 48)
                source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("logo_color.svg"))
            }
        }

        TextInput {
            id: searchInput
            Layout.fillWidth: true
            Layout.fillHeight: true
            verticalAlignment: TextInput.AlignVCenter
            font.family: googleSansFlex.name
            font.pixelSize: 16
            color: "#FFFFFF"
            selectionColor: "#394457"
            selectedTextColor: "#FFFFFF"
            clip: true

            Keys.onEscapePressed: CircleSearchService.close()
            Keys.onReturnPressed: CircleSearchService.searchText(text)
            Keys.onEnterPressed: CircleSearchService.searchText(text)

            Text {
                anchors.fill: parent
                verticalAlignment: TextInput.AlignVCenter
                visible: searchInput.text.length === 0
                text: "Ask anything"
                font.family: googleSansFlex.name
                font.pixelSize: 16
                color: "#9AA0A6"
            }
        }

        // Clear Query Button
        Rectangle {
            visible: searchInput.text.length > 0
            Layout.preferredWidth: 30
            Layout.preferredHeight: 30
            radius: Math.round(15 * Properties.displayScale)
            color: clearQueryMouse.containsMouse ? "#1E1F20" : "transparent"

            Text {
                anchors.centerIn: parent
                text: "✕"
                font.pixelSize: 13
                color: "#9AA0A6"
            }

            MouseArea {
                id: clearQueryMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: searchBarRoot.clearAndFocus()
            }
        }

        // Right Circular Search Action Button
        Rectangle {
            Layout.preferredWidth: 40
            Layout.preferredHeight: 40
            radius: Math.round(20 * Properties.displayScale)
            color: searchInput.text.trim().length > 0 ? "#8AB4F8" : "#1B1B1F"

            Item {
                anchors.centerIn: parent
                width: Math.round(18 * Properties.displayScale)
                height: Math.round(18 * Properties.displayScale)

                Image {
                    id: barSearchSvg
                    anchors.fill: parent
                    visible: false
                    smooth: true
                    sourceSize: Qt.size(36, 36)
                    source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("search_24dp.svg"))
                }

                MultiEffect {
                    anchors.fill: barSearchSvg
                    source: barSearchSvg
                    autoPaddingEnabled: false
                    colorization: 1.0
                    colorizationColor: searchInput.text.trim().length > 0
                        ? "#062E6F"
                        : "#E3E3E3"
                }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: CircleSearchService.searchText(searchInput.text)
            }
        }
    }
}
