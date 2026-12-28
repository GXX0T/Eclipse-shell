// layers/pages/system/CircleToSearchView.qml
import QtQuick
import "../../.."
import "../../../config"
import "../../../M3"

Column {
    id: viewRoot
    property var settingsRoot: null
    width: parent ? parent.width : 540
    spacing: Properties.sys.grid.xl

    readonly property bool ctsEnabled: Config.system?.circleToSearchEnabled ?? true
    readonly property string selectedEngine: (Config.system?.ctsImageSearchEngine === "yandex") ? "yandex" : "google"

    function setCtsEnabled(val) {
        if (Config.system) {
            Config.system.circleToSearchEnabled = val;
            Config.save();
        }
    }

    function setPreferredEngine(engine) {
        if (Config.system) {
            Config.system.ctsImageSearchEngine = engine;
            Config.save();
        }
    }

    FontLoader {
        id: googleSansFlex
        source: "../../../fonts/GoogleSansFlex.ttf"
    }

    // 1. Hero Toggle Banner
    M3HeroSwitch {
        width: parent.width
        text: "Use Circle to Search"
        checked: viewRoot.ctsEnabled
        onToggled: viewRoot.setCtsEnabled(!viewRoot.ctsEnabled)
    }

    // 2. Preferred Image Search Engine
    Column {
        width: parent.width
        spacing: Properties.unionPadding

        Text {
            text: "Preferred image search engine"
            color: Colors.primary
            font.family: googleSansFlex.name
            font.pixelSize: Properties.fontLabelSmall
            font.weight: Font.DemiBold
            leftPadding: Properties.sys.grid.xs
        }

        Column {
            width: parent.width
            spacing: Properties.popupListSpacing

            M3SegmentedItem {
                width: parent.width
                rowIndex: 0
                count: 2
                title: "Google"
                hideIcon: true
                showRadio: true
                radioSelected: viewRoot.selectedEngine === "google"
                active: viewRoot.selectedEngine === "google"
                blocked: !viewRoot.ctsEnabled
                onClicked: viewRoot.setPreferredEngine("google")
            }

            M3SegmentedItem {
                width: parent.width
                rowIndex: 1
                count: 2
                title: "Yandex"
                hideIcon: true
                showRadio: true
                radioSelected: viewRoot.selectedEngine === "yandex"
                active: viewRoot.selectedEngine === "yandex"
                blocked: !viewRoot.ctsEnabled
                onClicked: viewRoot.setPreferredEngine("yandex")
            }
        }

        Text {
            width: parent.width
            topPadding: Properties.sys.grid.xs
            leftPadding: Properties.sys.grid.xs
            rightPadding: Properties.sys.grid.xs
            text: "If your preferred engine isn't available, the other will be used automatically."
            font.family: googleSansFlex.name
            font.pixelSize: Properties.fontBodySmall
            color: Colors.surfaceVariantOn
            wrapMode: Text.WordWrap
        }
    }

    // 3. Footer Explanation
    Text {
        width: parent.width
        leftPadding: Properties.sys.grid.xs
        rightPadding: Properties.sys.grid.xs
        text: "Circle, highlight, or tap anything on your screen to search with Google."
        font.family: googleSansFlex.name
        font.pixelSize: Properties.fontBodySmall
        color: Colors.surfaceVariantOn
        wrapMode: Text.WordWrap
    }
}