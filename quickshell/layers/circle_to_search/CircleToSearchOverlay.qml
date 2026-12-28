// layers/circle_to_search/CircleToSearchOverlay.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import "../../config"
import "../../services"
PanelWindow {
    id: ctsWin
    visible: CircleSearchService.active && isTargetScreen
    property bool ctsOpenedKeyboard: false

    readonly property bool isTargetScreen: {
        if (!screen)
            return false;
        const screens = Quickshell.screens;
        if (!screens || screens.length === 0)
            return false;
        const target = CircleSearchService.targetScreenName;
        if (target && target.length > 0) {
            for (let i = 0; i < screens.length; ++i) {
                if (screens[i] && screens[i].name === target)
                    return screen.name === target;
            }
        }
        return screen.name === screens[0].name;
    }

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "quickshell:circle-to-search"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    color: "transparent"

    // Track keyboard state for this screen
    readonly property bool keyboardVisible: OskService.oskEnabled && OskService.keyboardExpanded && OskService.targetScreenName === screen?.name
    readonly property bool keyboardDocked: keyboardVisible && OskService.isDocked
    readonly property real keyboardHeight: keyboardDocked ? Math.max(220, Math.min(screen.height * 0.65, OskService.dockedHeight)) : 0

    onVisibleChanged: {
        if (visible) {
            bottomSearchBar.resetText();
            escScope.forceActiveFocus();
            // Show virtual keyboard when Circle to Search opens
            if (OskService.oskEnabled && !OskService.keyboardExpanded) {
                OskService.oskInstance.keyboardExpanded = true;
                ctsOpenedKeyboard = true;
            }
            // Enable external target mode for keyboard to send input to search bar
            OskService.oskInstance.externalTarget = true;
            // Connect keyboard signals to search input
            keyboardConnections.enabled = true;
        } else if (ctsOpenedKeyboard) {
            // Close keyboard if we opened it
            OskService.oskInstance.keyboardExpanded = false;
            ctsOpenedKeyboard = false;
        }
        // Disable external target mode when CTS closes
        OskService.oskInstance.externalTarget = false;
        keyboardConnections.enabled = false;
    }

    Connections {
        id: keyboardConnections
        target: OskService.oskInstance
        enabled: false
        function handleKeyTyped(text) {
            bottomSearchBar.searchInput.text += text;
        }
        function handleBackspacePressed() {
            const input = bottomSearchBar.searchInput;
            if (input.text.length > 0) {
                input.text = input.text.slice(0, -1);
            }
        }
        function handleEnterPressed() {
            CircleSearchService.searchText(bottomSearchBar.searchInput.text);
        }
        function handleCursorMoved(delta) {
            const input = bottomSearchBar.searchInput;
            input.cursorPosition = Math.max(0, Math.min(input.text.length, input.cursorPosition + delta));
        }
    }

    FontLoader {
        id: googleSansFlex
        source: "../../fonts/GoogleSansFlex.ttf"
    }

    Item {
        id: stageRoot
        anchors.fill: parent

        FocusScope {
            id: escScope
            anchors.fill: parent
            focus: true
            Keys.onEscapePressed: CircleSearchService.close()
            Keys.onPressed: (event) => {
                if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_C) {
                    if (CircleSearchService.selectionW > 0 && CircleSearchService.selectionH > 0) {
                        CircleSearchService.copyRegionToClipboard(
                            CircleSearchService.selectionX,
                            CircleSearchService.selectionY,
                            CircleSearchService.selectionW,
                            CircleSearchService.selectionH,
                            ctsWin.width, ctsWin.height);
                        event.accepted = true;
                    }
                }
            }
        }

        // Layer 1: Frozen Screen, Rounded Dim Cutout, Edge Glow, Pen Lasso & Selection Frame
        SelectionCanvas {
            id: selectionCanvas
            anchors.fill: parent
        }

        // Top Bar: [X] ----- Google ----- [History]
        Item {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.topMargin: 24
            anchors.leftMargin: 28
            anchors.rightMargin: 28
            height: Math.round(44 * Properties.displayScale)

            // Left Circular Close Button
            Rectangle {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                width: Math.round(42 * Properties.displayScale)
                height: Math.round(42 * Properties.displayScale)
                radius: Math.round(21 * Properties.displayScale)
                color: closeBtnMouse.pressed
                    ? Qt.rgba(0.18, 0.18, 0.20, 0.85)
                    : (closeBtnMouse.containsMouse ? Qt.rgba(0.14, 0.14, 0.16, 0.78) : Qt.rgba(0.08, 0.08, 0.10, 0.62))

                Item {
                    anchors.centerIn: parent
                    width: Math.round(18 * Properties.displayScale)
                    height: Math.round(18 * Properties.displayScale)

                    Image {
                        id: closeCtsSvg
                        anchors.fill: parent
                        visible: false
                        smooth: true
                        sourceSize: Qt.size(36, 36)
                        source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("close_24dp.svg"))
                    }

                    MultiEffect {
                        anchors.fill: closeCtsSvg
                        source: closeCtsSvg
                        autoPaddingEnabled: false
                        colorization: 1.0
                        colorizationColor: "#FFFFFF"
                    }
                }

                MouseArea {
                    id: closeBtnMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: CircleSearchService.close()
                }
            }

            // Center Crisp White Provider Wordmark
            Text {
                anchors.centerIn: parent
                text: CircleSearchService.methodLabel
                font.family: googleSansFlex.name
                font.pixelSize: 24
                font.weight: Font.Bold
                font.letterSpacing: -0.4
                color: "#FFFFFF"
            }

            // Right Circular History Button
            Rectangle {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: Math.round(42 * Properties.displayScale)
                height: Math.round(42 * Properties.displayScale)
                radius: Math.round(21 * Properties.displayScale)
                color: lensBtnMouse.pressed
                    ? Qt.rgba(0.18, 0.18, 0.20, 0.85)
                    : (lensBtnMouse.containsMouse ? Qt.rgba(0.14, 0.14, 0.16, 0.78) : Qt.rgba(0.08, 0.08, 0.10, 0.62))

                Item {
                    anchors.centerIn: parent
                    width: Math.round(18 * Properties.displayScale)
                    height: Math.round(18 * Properties.displayScale)

                    Image {
                        id: histCtsSvg
                        anchors.fill: parent
                        visible: false
                        smooth: true
                        sourceSize: Qt.size(36, 36)
                        source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("schedule_24dp.svg"))
                    }

                    MultiEffect {
                        anchors.fill: histCtsSvg
                        source: histCtsSvg
                        autoPaddingEnabled: false
                        colorization: 1.0
                        colorizationColor: "#FFFFFF"
                    }
                }

                MouseArea {
                    id: lensBtnMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: CircleSearchService.openResultUrl("https://google.com")
                }
            }
        }

        // Layer 2: Extracted Bottom Pitch-Black "Ask anything" Search Bar
        CircleSearchBar {
            id: bottomSearchBar
            visible: CircleSearchService.stage !== "results"
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: ctsWin.keyboardDocked ? (ctsWin.keyboardHeight + 16) : 32

            Behavior on anchors.bottomMargin {
                NumberAnimation {
                    duration: 200
                    easing.type: Easing.OutCubic
                }
            }
        }

        // Layer 3: Stage 3 Native QML Visual Similarity Results Sheet
        SearchResultsSheet {
            id: resultsSheet
            anchors.fill: parent
        }
    }
}
