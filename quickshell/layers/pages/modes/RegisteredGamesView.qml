// layers/pages/modes/RegisteredGamesView.qml
import QtQuick
import Quickshell
import "../../.."
import "../../../config"
import "../../../M3"
import "../../../services"
Column {
    id: registeredView
    property var settingsRoot: null
    property bool addingMode: false

    width: parent ? parent.width : 540
    spacing: Properties.sys.grid.xl

    onVisibleChanged: {
        if (!visible) addingMode = false;
    }

    M3PillButton {
        text: registeredView.addingMode ? "Done" : "Add game"
        iconSource: registeredView.addingMode
            ? Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("check_24dp.svg"))
            : Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("add_24dp.svg"))
        iconFallback: registeredView.addingMode ? "" : "+"
        variant: "filled"
        onClicked: registeredView.addingMode = !registeredView.addingMode
    }

    Column {
        visible: !registeredView.addingMode
        width: parent.width
        spacing: Properties.popupListSpacing

        Text {
            visible: GameService.registeredGames.length === 0
            width: parent.width
            text: "No registered games yet"
            color: Colors.surfaceVariantOn
            font.pixelSize: Properties.fontBodyMedium
            leftPadding: Properties.sys.grid.xs
        }

        Repeater {
            model: GameService.registeredGames

            delegate: M3SegmentedItem {
                required property var modelData
                required property int index

                width: parent.width
                rowIndex: index
                count: GameService.registeredGames.length
                title: modelData.name
                subtitle: modelData.sourceLabel
                iconSource: modelData.iconUrl
                iconFallback: "  "
                plainIcon: true
                trailingActionIconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("close_24dp.svg"))
                trailingActionFallback: "×"
                onClicked: Properties.openSettingsRoute("apps", "info", modelData.appItem)
                onTrailingActionClicked: {
                    const appId = modelData.id;
                    Qt.callLater(() => {
                        GameService.removeRegisteredGame(appId);
                    });
                }
            }
        }
    }

    Column {
        visible: registeredView.addingMode
        width: parent.width
        spacing: Properties.popupListSpacing

        Repeater {
            model: GameService.availableGamesToAdd

            delegate: M3SegmentedItem {
                required property var modelData
                required property int index

                width: parent.width
                rowIndex: index
                count: GameService.availableGamesToAdd.length
                title: modelData.name
                subtitle: modelData.sourceLabel
                iconSource: modelData.iconUrl
                iconFallback: "  "
                plainIcon: true
                trailingIconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("add_24dp.svg"))
                onClicked: {
                    const appId = modelData.id;
                    registeredView.addingMode = false;
                    Qt.callLater(() => {
                        GameService.addRegisteredGame(appId);
                    });
                }
            }
        }
    }
}
