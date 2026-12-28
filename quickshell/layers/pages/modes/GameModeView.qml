// layers/pages/modes/GameModeView.qml
import QtQuick
import "../../.."
import "../../../config"
import "../../../M3"
import "../../../services"
import "../../../utils"

Column {
    id: gameView
    property var settingsRoot: null
    signal openRegisteredGames()

    width: parent ? parent.width : 540
    spacing: Properties.sys.grid.xl

    // Hero toggle pill on top
    M3HeroSwitch {
        width: parent.width
        text: GameService.active ? "On" : "Turn on now"
        checked: GameService.active
        onToggled: GameService.setManual(!GameService.active)
    }

    // Options segmented list
    Column {
        width: parent.width
        spacing: Properties.popupListSpacing

        M3SegmentedItem {
            width: parent.width
            rowIndex: 0
            count: 3
            title: "Auto enable"
            subtitle: GameService.autoEnable ? "Turns on when a game opens" : "Off"
            hideIcon: true
            showSwitch: true
            checked: GameService.autoEnable
            onToggled: GameService.setAutoEnable(!GameService.autoEnable)
            onClicked: GameService.setAutoEnable(!GameService.autoEnable)
        }

        M3SegmentedItem {
            width: parent.width
            rowIndex: 1
            count: 3
            title: "Allow notifications"
            subtitle: GameService.allowNotifications ? "Show alerts while playing" : "Muted during Game Mode"
            hideIcon: true
            showSwitch: true
            checked: GameService.allowNotifications
            onToggled: GameService.setAllowNotifications(!GameService.allowNotifications)
            onClicked: GameService.setAllowNotifications(!GameService.allowNotifications)
        }

        M3SegmentedItem {
            width: parent.width
            rowIndex: 2
            count: 3
            title: "Registered games"
            subtitle: GameService.registeredGames.length === 1
                ? "1 game added"
                : (GameService.registeredGames.length + " games added")
            hideIcon: true
            showChevron: true
            onClicked: gameView.openRegisteredGames()
        }
    }
}
