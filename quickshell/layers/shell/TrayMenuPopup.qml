// layers/shell/TrayMenuPopup.qml

import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import "../.."
import "../../config"
import "../../components"
import "../../M3"
BarPopup {
    id: popupRoot

    property SystemTrayItem trayItem: null
    // Each stack entry holds { title: string, entries: list<QsMenuEntry> }
    property var menuStack: []
    property bool submenuLoading: false
    readonly property var currentLevel: menuStack.length > 0 ? menuStack[menuStack.length - 1] : null
    readonly property bool canGoBack: menuStack.length > 1
    property int navDirection: 1
    property real pageSlideOffset: 0.0
    property real pageFade: 1.0

    ParallelAnimation {
        id: pageTransitionAnim

        NumberAnimation {
            target: popupRoot
            property: "pageSlideOffset"
            to: 0.0
            duration: Animations.expressiveFastSpatialDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.expressiveFastSpatialCurve
        }

        NumberAnimation {
            target: popupRoot
            property: "pageFade"
            to: 1.0
            duration: Animations.expressiveFastEffectsDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.expressiveFastEffectsCurve
        }
    }

    function runPageTransition(dir) {
        pageTransitionAnim.stop();
        navDirection = dir;
        pageSlideOffset = dir * Math.round(28 * Properties.displayScale);
        pageFade = 0.0;
        pageTransitionAnim.start();
    }

    Timer {
        id: submenuSettleTimer
        interval: 250
        repeat: false
        onTriggered: popupRoot.submenuLoading = false
    }

    function pushSubmenu(entry, childOpener) {
        if (!entry || !entry.hasChildren) return;
        const list = (childOpener && childOpener.children)
            ? Array.from(childOpener.children.values)
            : [];
        submenuLoading = list.length === 0;
        if (submenuLoading) submenuSettleTimer.restart();
        else submenuSettleTimer.stop();
        menuStack = [...menuStack, { title: entry.text || "Submenu", entries: list }];
        runPageTransition(1);
    }

    function popSubmenu() {
        if (menuStack.length <= 1) return;
        submenuLoading = false;
        submenuSettleTimer.stop();
        menuStack = menuStack.slice(0, menuStack.length - 1);
        runPageTransition(-1);
    }

    QsMenuOpener {
        id: rootMenuOpener
        menu: popupRoot.trayItem ? popupRoot.trayItem.menu : null
    }

    function fallbackSvgForIcon(rawIcon) {
        let s = String(rawIcon || "").trim().toLowerCase();
        if (!s) return "";
        if (s.indexOf("image://icon/") === 0) {
            s = s.slice("image://icon/".length).split("?")[0];
        } else if (s.indexOf("/") !== -1 || s.indexOf("image://") === 0) {
            return "";
        }

        const aliases = {
            "smartphone-symbolic": "smartphone_24dp.svg",
            "network-mobile-100-lte": "signal_cellular_alt_24dp.svg",
            "document-open-folder": "folder_open_24dp.svg",
            "document-share": "share_24dp.svg",
            "klipper": "content_paste_24dp.svg",
            "irc-voice": "mic_24dp.svg",
            "message-new": "chat_24dp.svg"
        };
        if (aliases[s]) return aliases[s];

        const cleaned = s
            .replace(/-symbolic$/, "")
            .replace(/[^a-z0-9]+/g, "_")
            .replace(/^_+|_+$/g, "");

        if (cleaned.indexOf("battery") !== -1) {
            return cleaned.indexOf("charging") !== -1
                ? "battery_charging_full_24dp.svg"
                : "battery_full_24dp.svg";
        }
        if (cleaned.indexOf("smartphone") !== -1 || cleaned.indexOf("phone") !== -1) {
            return "smartphone_24dp.svg";
        }
        if (cleaned.indexOf("folder") !== -1) {
            return "folder_24dp.svg";
        }

        return cleaned.length > 0 ? (cleaned + "_24dp.svg") : "apps_24dp.svg";
    }

    popupWidth: 264

    function openFor(item, anchorTarget) {
        if (!item || !item.hasMenu) return;
        if (popupRoot.open && popupRoot.trayItem === item && popupRoot.anchorItem === anchorTarget) {
            popupRoot.open = false;
            return;
        }
        menuStack = [{ title: item.title || item.id || "Menu", entries: null }];
        pageSlideOffset = 0.0;
        pageFade = 1.0;
        trayItem = item;
        anchorItem = anchorTarget;
        updatePosition();
        popupRoot.open = true;
    }

    onOpenChanged: {
        if (!open) {
            menuStack = [];
            submenuLoading = false;
            submenuSettleTimer.stop();
        }
    }

    onCurrentLevelChanged: menuFlick.contentY = 0

    // Group non-separator entries into segmented sections so each group gets M3 outer/inner corner radii

    readonly property var segmentedRows: {
        let raw = [];
        if (popupRoot.menuStack.length === 1) {
            raw = rootMenuOpener.children ? rootMenuOpener.children.values : [];
        } else if (popupRoot.currentLevel && popupRoot.currentLevel.entries) {
            raw = popupRoot.currentLevel.entries;
        }
        const groups = [];
        let currentGroup = [];
        for (let i = 0; i < raw.length; ++i) {
            const entry = raw[i];
            if (!entry) continue;
            if (entry.isSeparator) {
                if (currentGroup.length > 0) {
                    groups.push(currentGroup);
                    currentGroup = [];
                }
            } else {
                currentGroup.push(entry);
            }
        }
        if (currentGroup.length > 0) {
            groups.push(currentGroup);
        }
        return groups;
    }

    FontLoader {
        id: googleSansFlex
        source: "../../fonts/GoogleSansFlex.ttf"
    }

    Column {
        width: parent.width
        spacing: Properties.popupSpacing

        // Header: App Title (at root) or Back Header (inside a submenu)

        RowLayout {
            width: parent.width
            height: Math.max(28, Properties.switchHeight)
            spacing: Properties.unionSpacing

            Rectangle {
                visible: popupRoot.canGoBack
                Layout.preferredWidth: 28
                Layout.preferredHeight: 28
                opacity: popupRoot.pageFade
                radius: 14
                color: backMouse.containsMouse ? Qt.alpha(Colors.surfaceOn, 0.10) : "transparent"

                Ripple {
                    id: backRipple
                    anchors.fill: parent
                    maskRadius: 14
                    rippleColor: Qt.alpha(Colors.surfaceOn, 0.16)
                }

                Item {
                    anchors.centerIn: parent
                    width: Properties.popupIconSize
                    height: Properties.popupIconSize

                    Image {
                        id: backSvg
                        anchors.fill: parent
                        visible: false
                        smooth: true
                        sourceSize: Qt.size(width * 2, height * 2)
                        source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("arrow_back_24dp.svg"))
                    }

                    MultiEffect {
                        anchors.fill: backSvg
                        source: backSvg
                        visible: backSvg.status === Image.Ready
                        autoPaddingEnabled: false
                        colorization: 1.0
                        colorizationColor: Colors.surfaceOn
                    }
                }

                MouseArea {
                    id: backMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onPressed: (m) => backRipple.burst(m.x, m.y)
                    onClicked: {
                        popupRoot.popSubmenu();
                    }
                }
            }

            IconImage {
                visible: popupRoot.menuStack.length === 1 && popupRoot.trayItem !== null
                Layout.preferredWidth: Properties.popupIconSize + 2
                Layout.preferredHeight: Properties.popupIconSize + 2
                source: popupRoot.trayItem ? popupRoot.trayItem.icon : ""
            }

            Text {
                Layout.fillWidth: true
                text: {
                    if (popupRoot.currentLevel && popupRoot.canGoBack) {
                        return (popupRoot.currentLevel.title || "").replace(/&/g, "");
                    }
                    if (popupRoot.trayItem) {
                        return popupRoot.trayItem.title || popupRoot.trayItem.tooltipTitle || popupRoot.trayItem.id || "Application";
                    }
                    return "";
                }
                font.family: googleSansFlex.name
                font.pixelSize: Properties.fontTitleSmall
                font.weight: Font.DemiBold
                color: Colors.surfaceOn
                elide: Text.ElideRight
            }
        }

        // Scrollable Menu Groups

        Flickable {
            id: menuFlick
            width: parent.width
            readonly property real maxMenuHeight: 360
            height: Math.min(maxMenuHeight, Math.max(36, groupsCol.implicitHeight))
            contentWidth: width
            contentHeight: groupsCol.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            clip: true

            Column {
                id: groupsCol
                width: menuFlick.width
                opacity: popupRoot.pageFade
                spacing: Properties.unionPadding

                transform: Translate {
                    x: popupRoot.pageSlideOffset
                }

                Text {
                    visible: popupRoot.segmentedRows.length === 0 && !popupRoot.submenuLoading
                    width: parent.width
                    text: "No menu actions"
                    font.family: googleSansFlex.name
                    font.pixelSize: Properties.fontBodySmall
                    color: Colors.outline
                    horizontalAlignment: Text.AlignHCenter
                    topPadding: Properties.popupItemPadding
                    bottomPadding: Properties.popupItemPadding
                }

                Repeater {
                    model: popupRoot.segmentedRows

                    Column {
                        id: groupCol
                        required property var modelData
                        required property int index
                        width: groupsCol.width
                        spacing: Properties.popupListSpacing

                        Repeater {
                            model: groupCol.modelData

                            Rectangle {
                                id: entryRow
                                required property var modelData
                                required property int index

                                readonly property int totalInGroup: groupCol.modelData.length
                                readonly property bool isFirst: index === 0
                                readonly property bool isLast: index === totalInGroup - 1
                                readonly property bool isEnabled: modelData ? modelData.enabled : false
                                readonly property bool isCheckBox: modelData && modelData.buttonType === QsMenuButtonType.CheckBox
                                readonly property bool isRadio: modelData && modelData.buttonType === QsMenuButtonType.RadioButton
                                readonly property bool isChecked: modelData && modelData.checkState === Qt.Checked
                                readonly property bool hasSubmenu: modelData && modelData.hasChildren
                                readonly property string cleanLabel: modelData ? (modelData.text || "").replace(/&/g, "") : ""
                                readonly property string iconStr: modelData ? (modelData.icon || "").toString() : ""

                                QsMenuOpener {
                                    id: childOpener
                                    menu: entryRow.hasSubmenu ? entryRow.modelData : null
                                }

                                width: groupCol.width
                                height: Properties.popupItemHeight - 4
                                topLeftRadius: isFirst ? Properties.popupItemOuterRadius : Properties.popupItemInnerRadius
                                topRightRadius: isFirst ? Properties.popupItemOuterRadius : Properties.popupItemInnerRadius
                                bottomLeftRadius: isLast ? Properties.popupItemOuterRadius : Properties.popupItemInnerRadius
                                bottomRightRadius: isLast ? Properties.popupItemOuterRadius : Properties.popupItemInnerRadius
                                clip: true
                                opacity: isEnabled ? 1.0 : 0.42

            readonly property color baseRowColor: Colors.surfaceContainerHigh

                                color: (isEnabled && rowMouse.containsMouse)
                                ? Qt.tint(baseRowColor, Qt.alpha(Colors.surfaceOn, 0.08))
                                : baseRowColor

                                Behavior on color {
                                    ColorAnimation {
                                        duration: Animations.expressiveFastEffectsDuration
                                        easing.type: Easing.BezierSpline
                                        easing.bezierCurve: Animations.expressiveFastEffectsCurve
                                    }
                                }

                                Ripple {
                                    id: rowRipple
                                    anchors.fill: parent
                                    rippleColor: Qt.alpha(Colors.surfaceOn, 0.14)
                                }

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: Properties.unionMargin
                                    anchors.rightMargin: Properties.unionMargin
                                    spacing: Properties.unionPadding

                                    Item {
                                        id: iconSlot
                                        readonly property string mappedSvg: popupRoot.fallbackSvgForIcon(entryRow.modelData.icon)
                                        Layout.preferredWidth: Properties.popupIconSize + 2
                                        Layout.preferredHeight: Properties.popupIconSize + 2

                                        IconImage {
                                            anchors.centerIn: parent
                                            visible: iconSlot.mappedSvg === "" && String(entryRow.modelData.icon || "").length > 0 && width >= 12
                                            implicitWidth: Math.round(18 * Properties.displayScale)
                                            implicitHeight: Math.round(18 * Properties.displayScale)
                                            width: implicitWidth
                                            height: implicitHeight
                                            source: width > 4 && visible ? entryRow.modelData.icon : ""
                                        }

                                        Image {
                                            id: fallbackGlyph
                                            anchors.centerIn: parent
                                            visible: false
                                            width: Math.round(18 * Properties.displayScale)
                                            height: width
                                            sourceSize: Qt.size(Math.round(36 * Properties.displayScale), Math.round(36 * Properties.displayScale))
                                            property bool loadFailed: false
                                            readonly property url candidateUrl: iconSlot.mappedSvg !== "" ? Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + (iconSlot.mappedSvg)) : ""
                                            onCandidateUrlChanged: loadFailed = false
                                            onStatusChanged: {
                                                if (status === Image.Error && !loadFailed) {
                                                    loadFailed = true;
                                                }
                                            }
                                            source: loadFailed ? Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("apps_24dp.svg")) : candidateUrl
                                        }

                                        MultiEffect {
                                            anchors.fill: fallbackGlyph
                                            source: fallbackGlyph
                                            visible: iconSlot.mappedSvg !== "" && fallbackGlyph.status === Image.Ready
                                            autoPaddingEnabled: false
                                            colorization: 1.0
                                            colorizationColor: Colors.surfaceOn
                                        }
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: entryRow.cleanLabel
                                        font.family: googleSansFlex.name
                                        font.pixelSize: Properties.fontBodyMedium
                                        font.weight: entryRow.isChecked ? Font.DemiBold : Font.Normal
                                        color: entryRow.isChecked ? Colors.primary : Colors.surfaceOn
                                        elide: Text.ElideRight
                                    }

                                    M3Switch {
                                        visible: entryRow.isCheckBox
                                        checked: entryRow.isChecked
                                        enabled: false
                                    }

                                    M3RadioButton {
                                        visible: entryRow.isRadio
                                        selected: entryRow.isChecked
                                        enabled: false
                                    }

                                    Text {
                                        visible: entryRow.hasSubmenu && !entryRow.isCheckBox && !entryRow.isRadio
                                        text: "›"
                                        font.family: googleSansFlex.name
                                        font.pixelSize: Properties.fontTitleMedium
                                        color: Colors.surfaceVariantOn
                                    }
                                }

                                MouseArea {
                                    id: rowMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    enabled: entryRow.isEnabled
                                    cursorShape: entryRow.isEnabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                    onPressed: (m) => rowRipple.burst(m.x, m.y)
                                    onClicked: {
                                        if (!entryRow.modelData || !entryRow.isEnabled) return;
                                        if (entryRow.hasSubmenu) {
                                            popupRoot.pushSubmenu(entryRow.modelData, childOpener);
                                        } else {
                                            entryRow.modelData.triggered();
                                            popupRoot.open = false;
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
