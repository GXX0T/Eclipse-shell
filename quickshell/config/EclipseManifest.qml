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
        "Open Public Beta testing; report any bug in Settings > System > Report a bug",
        "Varios bug fixes and perfomance improvemnts"
    ]

    readonly property bool isBeta: true
    readonly property string publicBetaNumber: "PB1"

    readonly property string baseBuildDate: "122926.05"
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
