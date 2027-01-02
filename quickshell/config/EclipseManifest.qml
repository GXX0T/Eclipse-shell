// config/EclipseManifest.qml
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: manifest

    readonly property string productName: "Eclipse Shell"
    readonly property string releaseNumber: "17"
    readonly property string codename: "Almond"

    readonly property string releaseSummary: "Public Beta 1"
        readonly property var releaseNotes: [
        "Public Beta - submit feedback via Settings > System > Report a bug",
        "Fullscreen top-edge swipe gesture to peek status info and pull down Command Center",
        "Game Mode stability, detection, and performance optimization fixes",
        "Bundled notifications by app and a dedicated Silent section to reduce clutter",
        "People and pets widget",
        "Visual improvements",
        "Happy New Year!"
    ]

    readonly property bool isBeta: true
    readonly property string publicBetaNumber: "PB1"

    readonly property string baseBuildDate: "020127"
    readonly property string buildNumber: baseBuildDate + (isBeta ? "-" + publicBetaNumber : "")

    readonly property string shellEngine: "Quickshell"

    readonly property string versionLabel: isBeta ? (releaseNumber + " " + publicBetaNumber) : releaseNumber

    property bool easterEggOpen: false

    function openEasterEgg() {
        easterEggOpen = true;
    }

    function closeEasterEgg() {
        easterEggOpen = false;
    }
}
