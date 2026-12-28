import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import "../../config"
import "../../M3"
import "../../services"
PanelWindow {
    id: wizardRoot

    property bool active: false
    signal completed()

    readonly property color wizSurface: "#0E1019"
    readonly property color wizContainerHigh: "#1B2030"
    readonly property color wizSurfaceOn: "#E3E8F8"
    readonly property color wizSurfaceVariantOn: "#A6B0CC"
    readonly property color wizPrimary: "#4B83F2"
    readonly property color wizPrimaryLight: "#8AB4F8"
    readonly property color wizPrimaryContainer: "#1D2B4D"

    readonly property var stepOrder: ["welcome", "wifi", "wallpaper", "display", "modes", "done"]
    property string currentStep: "welcome"
    readonly property int stepIndex: Math.max(0, stepOrder.indexOf(currentStep))

    function nextStep() {
        if (stepIndex < stepOrder.length - 1) {
            currentStep = stepOrder[stepIndex + 1];
        } else {
            Config.save();
            completed();
        }
    }

    function prevStep() {
        if (stepIndex > 0) {
            currentStep = stepOrder[stepIndex - 1];
        }
    }

    visible: active
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "eclipse-firstrun"
    color: wizSurface

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    onActiveChanged: {
        if (active) {
            currentStep = "welcome";
            pageContainer.resetImmediate("welcome");
            WallpaperService.refreshList();
        }
    }

    Rectangle {
        anchors.fill: parent
        color: wizardRoot.wizSurface

        // Full-screen Welcome stage (unclipped so cookie & arc span edge-to-edge)
        Loader {
            anchors.fill: parent
            active: wizardRoot.currentStep === "welcome"
            visible: active
            source: Qt.resolvedUrl("FirstRunWelcomeView.qml")
            onLoaded: {
                if (item) item.nextRequested.connect(() => wizardRoot.nextStep());
            }
        }

        Item {
            id: stageBox
            anchors.centerIn: parent
            width: Math.min(540, parent.width - Math.max(24, parent.width * 0.05))
            height: Math.min(760, parent.height - Math.max(24, parent.height * 0.05))
            visible: wizardRoot.stepIndex > 0

            Row {
                id: topChrome
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                height: 40
                spacing: 12
                visible: wizardRoot.stepIndex > 0
                opacity: wizardRoot.stepIndex > 0 ? 1.0 : 0.0

                Behavior on opacity {
                    NumberAnimation { duration: Animations.expressiveFastEffectsDuration }
                }

                Rectangle {
                    width: 40
                    height: 40
                    radius: 20
                    color: wizardRoot.wizContainerHigh

                    Image {
                        id: backSvg
                        anchors.centerIn: parent
                        width: 18
                        height: 18
                        source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("arrow_back_24dp.svg"))
                        sourceSize: Qt.size(18, 18)
                        visible: false
                    }

                    MultiEffect {
                        anchors.fill: backSvg
                        source: backSvg
                        colorization: 1.0
                        colorizationColor: wizardRoot.wizSurfaceOn
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: wizardRoot.prevStep()
                    }
                }

                Item {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 52
                    height: 6

                    M3SegmentedProgress {
                        anchors.fill: parent
                        barHeight: 6
                        barRadius: 3
                        innerRadius: 2
                        showStopDot: false
                        value: wizardRoot.stepIndex / Math.max(1, wizardRoot.stepOrder.length - 1)
                        activeColor: wizardRoot.wizPrimaryLight
                        trackColor: wizardRoot.wizPrimaryContainer
                    }
                }
            }

            M3SubPageContainer {
                id: pageContainer
                anchors.top: wizardRoot.stepIndex > 0 ? topChrome.bottom : parent.top
                anchors.topMargin: wizardRoot.stepIndex > 0 ? 16 : 0
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                currentPage: wizardRoot.currentStep
                rootPage: "welcome"
                showHeader: false

                Loader {
                    id: stepLoader
                    width: pageContainer.width
                    height: pageContainer.height
                    source: {
                        const map = {
                            wifi: "FirstRunWifiView.qml",
                            wallpaper: "FirstRunWallpaperView.qml",
                            display: "FirstRunDisplayView.qml",
                            modes: "FirstRunModesView.qml",
                            done: "FirstRunDoneView.qml"
                        };
                        return Qt.resolvedUrl(map[wizardRoot.currentStep] || "FirstRunWelcomeView.qml");
                    }
                }

                Connections {
                    target: stepLoader.item ?? null
                    ignoreUnknownSignals: true
                    function onNextRequested() { wizardRoot.nextStep(); }
                    function onBackRequested() { wizardRoot.prevStep(); }
                    function onSkipRequested() {
                        Config.save();
                        wizardRoot.completed();
                    }
                }
            }
        }
    }
}
