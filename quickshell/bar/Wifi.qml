// Wifi.qml

import QtQuick
import QtQuick.Effects
import Quickshell
import ".."
import "../config"
import "../components"
import "../M3"
import "../services"
Rectangle {
    id: pill

    required property var parentWindow
    property bool inButtonGroup: false
    readonly property bool expanded: popup.open
    property bool hideNames: Config.appearance.privacyMode

    Connections {
        target: Config.appearance
        function onPrivacyModeChanged() {
            pill.hideNames = Config.appearance.privacyMode;
        }
    }

    function displaySsid(realSsid, index) {
        if (!hideNames) return realSsid;
        if (index === -1) return "Home Wi-Fi";
        return "Wi-Fi Network " + (index + 1);
    }

    function openNetworkDetails(ssid, isConnected) {
        if (popup.open) popup.toggle();
        Properties.openSettingsRoute("network", "network_detail", ( {
            ssid: ssid, connected: isConnected
        }));
    }

    function openWifiPassword(ssid, security) {
        if (popup.open) popup.toggle();
        Properties.openSettingsRoute("network", "wifi_password", ( {
            ssid: ssid, security: security || ""
        }));
    }

    Connections {
        target: WifiService
        function onPasswordRequired(ssid, security) {
            if (popup.open) {
                pill.openWifiPassword(ssid, security);
            }
        }
    }

    implicitWidth: Properties.pillHeight
    implicitHeight: Properties.pillHeight
    radius: Properties.radius
    clip: true

    color: Qt.alpha(Colors.surfaceContainer, Properties.transparency)

    Rectangle {
        anchors.fill: parent
        radius: pill.radius
        color: {
            if (pill.expanded) return Qt.alpha(Colors.secondary, 0.16);
            if (iconMouse.containsMouse) return Qt.alpha(Colors.surfaceOn, 0.10);
            return "transparent";
        }

        Behavior on color {
            ColorAnimation {
                duration: 150
                easing.type: Easing.OutCubic
            }
        }
    }

    Ripple {
        id: ripple
        rippleColor: Qt.alpha(Colors.surfaceOn, 0.12)
    }

    // Bar Pill Icon

    Item {
        width: Properties.pillHeight
        height: Properties.pillHeight
        anchors.centerIn: parent

        Item {
            anchors.centerIn: parent
            width: Properties.logoIconSize
            height: Properties.logoIconSize

            Image {
                id: wifiBarIcon
                anchors.fill: parent
                visible: false
                sourceSize: Qt.size(width * 2, height * 2)
                smooth: true
                source: WifiService.statusIcon(WifiService.enabled, WifiService.hasConnected, WifiService.activeSignal)
            }

            MultiEffect {
                anchors.fill: wifiBarIcon
                source: wifiBarIcon
                visible: wifiBarIcon.status === Image.Ready
                autoPaddingEnabled: false
                colorization: 1.0
                colorizationColor: !WifiService.enabled ? Colors.outline : Colors.secondary
            }

            Text {
                anchors.fill: parent
                visible: wifiBarIcon.status !== Image.Ready
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: {
                    if (!WifiService.enabled) return "\udb82\udd2d";
                    if (!WifiService.hasConnected) return "\udb82\udd2f";
                    if (WifiService.activeSignal >= 67) return "\udb82\udd28";
                    if (WifiService.activeSignal >= 34) return "\udb82\udd25";
                    return "\udb82\udd22";
                }
                color: !WifiService.enabled ? Colors.outline : Colors.secondary
                font.pixelSize: Properties.logoIconSize
            }
        }

        MouseArea {
            id: iconMouse
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor

            onPressed: (mouse) => {
                ripple.burst(mouse.x, mouse.y);
                if (pill.inButtonGroup && pill.parent && pill.parent.pills) {
                    pill.parent.activeIndex = pill.parent.pills.indexOf(pill);
                }
            }
            onReleased: {
                if (pill.inButtonGroup && pill.parent) pill.parent.activeIndex = -1;
            }
            onCanceled: {
                if (pill.inButtonGroup && pill.parent) pill.parent.activeIndex = -1;
            }
            onClicked: (mouse) => {
                if (mouse.button === Qt.RightButton) {
                    WifiService.toggle();
                } else {
                    popup.toggle();
                    if (popup.open) WifiService.rescan();
                }
            }
        }
    }

    // Popup Content

    BarPopup {
        id: popup
        parentWindow: pill.parentWindow
        anchorItem: pill
        popupWidth: Properties.popupWidth

        // Manual pull-to-refresh state (only shows M3LoadingIndicator when pulled from top of list)

        property bool holdSpinning: false
        readonly property bool isRefreshing: WifiService.enabled && holdSpinning

        Timer {
            id: minSpinTimer
            interval: 2500
            onTriggered: popup.holdSpinning = false
        }

        function triggerRefresh() {
            if (!WifiService.enabled) return;
            popup.holdSpinning = true;
            minSpinTimer.restart();
            WifiService.rescan();
        }

        // Top-of-list pull state (endless hyperbolic pull + linear spin while list stays stationary)

        property real rawDragY: 0.0
        property real pullOffset: 0.0
        property bool isPulling: false
        readonly property real triggerThreshold: Math.round(52.0 * Properties.displayScale)
        readonly property real maxPull: Math.round(220.0 * Properties.displayScale)
        readonly property real pullProgress: Math.max(0.0, Math.min(1.0, pullOffset / triggerThreshold))
        readonly property bool indicatorVisible: WifiService.enabled && (popup.isRefreshing || pullOffset > Math.round(2.0 * Properties.displayScale))

        function rubberBandPull(rawDy) {
            if (rawDy <= 0) return 0.0;
            return maxPull * (rawDy / (rawDy + Math.round(180.0 * Properties.displayScale)));
        }

        function releasePull() {
            if (!isPulling) return;
            isPulling = false;
            if (WifiService.enabled && pullOffset >= triggerThreshold && !popup.isRefreshing) {
                popup.triggerRefresh();
            }
            pullResetAnim.restart();
        }

        ParallelAnimation {
            id: pullResetAnim

            NumberAnimation {
                target: popup
                property: "pullOffset"
                to: 0.0
                duration: Animations.expressiveDefaultSpatialDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveDefaultSpatialCurve
            }

            NumberAnimation {
                target: popup
                property: "rawDragY"
                to: 0.0
                duration: Animations.expressiveDefaultSpatialDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveDefaultSpatialCurve
            }
        }

        Connections {
            target: popup
            function onOpenChanged() {
                if (!popup.open) {
                    pullResetAnim.stop();
                    minSpinTimer.stop();
                    popup.holdSpinning = false;
                    popup.isPulling = false;
                    popup.rawDragY = 0.0;
                    popup.pullOffset = 0.0;
                    networkFlickable.contentY = 0;
                    pill.hideNames = Config.appearance.privacyMode;
                }
            }
        }

        Column {
            width: parent.width
            spacing: Properties.popupSpacing

            // Header + Privacy Toggle + M3Switch (pinned at top)

            Item {
                width: parent.width
                height: Math.max(Math.round(28 * Properties.displayScale), Properties.switchHeight)

                Text {
                    text: "Wi-Fi"
                    color: Colors.surfaceOn
                    font.pixelSize: Properties.fontTitleMedium
                    font.weight: Font.DemiBold
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                }

                // Privacy toggle button (masks SSIDs for screen recording)

                Rectangle {
                    id: privacyBtn
                    width: Properties.switchHeight
                    height: Properties.switchHeight
                    radius: height / 2
                    anchors.right: wifiSwitch.left
                    anchors.rightMargin: Properties.unionSpacing
                    anchors.verticalCenter: parent.verticalCenter
                    color: pill.hideNames
                    ? Qt.alpha(Colors.primary, 0.20)
                    : (privacyMouse.containsMouse ? Qt.alpha(Colors.surfaceOn, 0.10) : "transparent")

                    Behavior on color {
                        ColorAnimation {
                            duration: 150
                            easing.type: Easing.OutCubic
                        }
                    }

                    Item {
                        anchors.centerIn: parent
                        width: Properties.popupIconSize
                        height: Properties.popupIconSize

                        Image {
                            id: privacyIcon
                            anchors.fill: parent
                            visible: false
                            smooth: true
                            sourceSize: Qt.size(width * 2, height * 2)
                            source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + (pill.hideNames ? "visibility_off_filled_24dp.svg" : "visibility_filled_24dp.svg"))
                        }

                        MultiEffect {
                            anchors.fill: privacyIcon
                            source: privacyIcon
                            visible: privacyIcon.status === Image.Ready
                            autoPaddingEnabled: false
                            colorization: 1.0
                            colorizationColor: pill.hideNames ? Colors.primary : Colors.outline
                        }
                    }

                    MouseArea {
                        id: privacyMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: pill.hideNames = !pill.hideNames
                    }
                }

                M3Switch {
                    id: wifiSwitch
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    checked: WifiService.enabled
                    onToggled: WifiService.toggle()
                }
            }
            // Connected Section Header (pinned)

            Text {
                visible: WifiService.enabled && WifiService.hasConnected
                text: "Connected"
                color: Colors.primary
                font.pixelSize: Properties.fontLabelSmall
                font.weight: Font.DemiBold
                    topPadding: Math.round(2 * Properties.displayScale)
                }
            // Connected Network Card (pinned)

            M3SegmentedItem {
                visible: WifiService.enabled && WifiService.hasConnected
                title: pill.displaySsid(WifiService.activeSsid, -1)
                subtitle: "Connected • " + WifiService.activeSignal + "%"
                iconSource: WifiService.signalIcon(WifiService.activeSignal)
                trailingIconSource: (WifiService.activeSecurity.length > 0 && WifiService.activeSecurity !== "--")
                ? WifiService.lockIcon() : ""
                active: true
                swipeable: false
                rowIndex: 0
                count: 1
                onClicked: WifiService.disconnect()
            }
            // Available Networks Section Header (pinned)

            Text {
                visible: WifiService.enabled
                text: (popup.isRefreshing || WifiService.scanning) ? "Available networks • Scanning..." : "Available networks"
                color: Colors.outline
                font.pixelSize: Properties.fontLabelSmall
                font.weight: Font.DemiBold
                    topPadding: WifiService.hasConnected ? Math.round(4 * Properties.displayScale) : Math.round(2 * Properties.displayScale)
            }
            // Scrollable Available Networks list + top-of-list floating M3LoadingIndicator overlay

            Item {
                id: availablePullRegion
                visible: WifiService.enabled
                width: parent.width
                readonly property real maxListHeight: Math.round(320 * Properties.displayScale)
                height: Math.min(maxListHeight, Math.max(Math.round(56 * Properties.displayScale), availableContent.implicitHeight))
                clip: false
                // Handle downward pulls at the top; otherwise let the Flickable scroll.

                DragHandler {
                    id: pullDrag
                    target: null
                    xAxis.enabled: false
                    yAxis.enabled: WifiService.enabled && (networkFlickable.atYBeginning || popup.isPulling)
                    grabPermissions: PointerHandler.CanTakeOverFromItems | PointerHandler.CanTakeOverFromAnything
                    onTranslationChanged: {
                        if (!active || !WifiService.enabled) return;
                        if (translation.y > Math.round(4 * Properties.displayScale) && (networkFlickable.atYBeginning || popup.isPulling)) {
                            if (!popup.isPulling) {
                                pullResetAnim.stop();
                                popup.isPulling = true;
                            }
                            networkFlickable.contentY = 0;
                            popup.rawDragY = Math.max(0.0, translation.y - 4);
                            popup.pullOffset = popup.rubberBandPull(popup.rawDragY);
                        } else if (!popup.isPulling && translation.y < Math.round(-4 * Properties.displayScale)) {
                            // User is scrolling down through the list -> release grab back to Flickable

                            pullDrag.enabled = false;
                            pullDrag.enabled = Qt.binding(() => WifiService.enabled && (networkFlickable.atYBeginning || popup.isPulling));
                        }
                    }
                    onActiveChanged: {
                        if (!active && popup.isPulling) {
                            popup.releasePull();
                        }
                    }
                }

                Flickable {
                    id: networkFlickable
                    anchors.fill: parent
                    contentWidth: width
                    contentHeight: availableContent.implicitHeight
                    flickableDirection: Flickable.VerticalFlick
                    boundsBehavior: Flickable.StopAtBounds
                    interactive: !popup.isPulling
                    clip: true

                    Item {
                        id: availableContent
                        width: networkFlickable.width
                        implicitHeight: WifiService.availableNetworks.length > 0 ? availableList.implicitHeight : emptyAvailableText.implicitHeight

                        Text {
                            id: emptyAvailableText
                            visible: WifiService.availableNetworks.length === 0
                            text: (popup.isRefreshing || WifiService.scanning) ? "Scanning for networks..." : "No networks found"
                            color: Colors.outline
                            font.pixelSize: Properties.fontBodySmall
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            topPadding: Properties.popupItemPadding
                            bottomPadding: Properties.popupItemPadding
                        }

                        M3SegmentedList {
                            id: availableList
                            visible: WifiService.availableNetworks.length > 0
                            swipeable: true
                            model: WifiService.availableNetworks
                            delegate: M3SegmentedItem {
                                required property var modelData
                                required property int index
                                readonly property bool secured: modelData.security.length > 0 && modelData.security !== "--"
                                readonly property bool saved: WifiService.isSaved(modelData.ssid)
                                rowIndex: index
                                count: availableList.count
                                title: pill.displaySsid(modelData.ssid, index)
                                subtitle: (saved ? "Saved • " : "") + (secured ? modelData.security : "Open") + " • " + modelData.signal + "%"
                                iconSource: WifiService.signalIcon(modelData.signal)
                                trailingIconSource: secured ? WifiService.lockIcon() : ""
                                active: false
                                busy: WifiService.connectingSsid === modelData.ssid
                                swipeable: true
                                onClicked: {
                                    if (secured && !saved) {
                                        pill.openWifiPassword(modelData.ssid, modelData.security);
                                    } else {
                                        WifiService.connect(modelData.ssid);
                                    }
                                }
                                onPressAndHold: pill.openNetworkDetails(modelData.ssid, false)
                                onSwiped: {
                                    if (saved) WifiService.forget(modelData.ssid);
                                }
                            }
                        }
                    }
                }
                // Floating M3LoadingIndicator overlay (glides above the stationary list when pulling at the top)

                M3LoadingIndicator {
                    id: refreshIndicator
                    z: 20
                    anchors.horizontalCenter: parent.horizontalCenter
                    contained: true
                    containerSize: Math.round(40 * Properties.displayScale)
                    indicatorSize: Math.round(28 * Properties.displayScale)
                    running: popup.isRefreshing
                    pullProgress: popup.pullProgress
                    pullAngle: popup.rawDragY * 1.45
                    readonly property real restingY: Math.round(8.0 * Properties.displayScale)
                    readonly property real hiddenY: -height - Math.round(8.0 * Properties.displayScale)
                    readonly property real targetY: {
                        if (!WifiService.enabled) return hiddenY;
                        if (popup.isPulling) {
                            const draggedY = hiddenY + popup.pullOffset;
                            return popup.isRefreshing ? Math.max(restingY, draggedY) : draggedY;
                        }
                        if (popup.isRefreshing) return restingY;
                        return popup.pullOffset > 2 ? hiddenY + popup.pullOffset : hiddenY;
                    }
                    y: targetY
                    opacity: popup.indicatorVisible ? Math.min(1.0, Math.max(popup.isRefreshing ? 1.0 : 0.0, popup.pullProgress * 1.3)) : 0.0

                    Behavior on y {
                        enabled: !popup.isPulling

                        NumberAnimation {
                            duration: Animations.expressiveDefaultSpatialDuration
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Animations.expressiveDefaultSpatialCurve
                        }
                    }

                    Behavior on opacity {
                        NumberAnimation {
                            duration: Animations.expressiveFastEffectsDuration
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Animations.expressiveFastEffectsCurve
                        }
                    }
                }
            }
            // Wi-Fi Off Empty State

            Text {
                visible: !WifiService.enabled
                text: "Wi-Fi is off"
                color: Colors.outline
                font.pixelSize: Properties.fontBodySmall
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                topPadding: Properties.popupItemPadding
                bottomPadding: Properties.popupItemPadding
            }
        }
    }
}
