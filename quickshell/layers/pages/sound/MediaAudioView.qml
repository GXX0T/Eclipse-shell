// layers/pages/sound/MediaAudioView.qml
import QtQuick
import "../../.."
import "../../../config"
import "../../../M3"
import "../../../services"

Column {
    id: mediaAudioRoot
    width: parent ? parent.width : 540
    spacing: Properties.popupListSpacing

    // 1. Pin media player
    M3SegmentedItem {
        width: parent.width
        rowIndex: 0
        count: 2
        title: "Pin media player"
        subtitle: "To quickly resume playback, media player stays open in Panel menu"
        hideIcon: true
        showSwitch: true
        checked: AudioService.pinMediaPlayer
        onToggled: AudioService.pinMediaPlayer = !AudioService.pinMediaPlayer
        onClicked: AudioService.pinMediaPlayer = !AudioService.pinMediaPlayer
    }

    // 2. Show media on lock screen
    M3SegmentedItem {
        width: parent.width
        rowIndex: 1
        count: 2
        title: "Show media on lock screen"
        hideIcon: true
        showSwitch: true
        checked: AudioService.showMediaOnLockScreen
        onToggled: AudioService.showMediaOnLockScreen = !AudioService.showMediaOnLockScreen
        onClicked: AudioService.showMediaOnLockScreen = !AudioService.showMediaOnLockScreen
    }
}
