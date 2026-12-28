// layers/pages/apps/AllAppsView.qml

import QtQuick
import Quickshell
import QtQuick.Layouts
import QtQuick.Effects
import "../../.."
import "../../../config"
import "../../../components"
import "../../../M3"
import "../../../services"
Column {
    id: viewRoot
    property var settingsRoot: null
    width: parent ? parent.width : 540
    spacing: Properties.sys.grid.lg

    signal backRequested()
    signal appSelected(var appItem)

    property string _rawQuery: ""
    property string searchQuery: ""
    property int filterIndex: 0 // 0: All apps, 1: User apps, 2: System apps

    readonly property var filterOptions: ["All apps", "User apps", "System apps"]

    Timer {
        id: searchDebounce
        interval: 100
        repeat: false
        onTriggered: viewRoot.searchQuery = viewRoot._rawQuery.trim().toLowerCase()
    }

    readonly property var filteredApps: {
        const q = viewRoot.searchQuery;
        const mode = viewRoot.filterIndex;
        const list = AppService.allApps;
        if (mode === 0 && q.length === 0) return list;

        const out = [];
        for (let i = 0; i < list.length; ++i) {
            const item = list[i];
            if (mode === 1 && !item.isUserApp) continue;
            if (mode === 2 && item.isUserApp) continue;
            if (q.length > 0 && !item.searchBlob.includes(q)) continue;
            out.push(item);
        }
        return out;
    }

    // Locate parent Flickable with valid viewport height
    readonly property Flickable hostFlickable: {
        let p = viewRoot.parent;
        while (p) {
            if (p.contentY !== undefined && p.contentHeight !== undefined && p.height > 0) {
                return p;
            }
            p = p.parent;
        }
        return null;
    }

    readonly property real itemHeight: (poolRepeater.count > 0 && poolRepeater.itemAt(0) && poolRepeater.itemAt(0).height > 0)
        ? poolRepeater.itemAt(0).height
        : (Properties.settingsItemHeight || Math.round(52 * Properties.displayScale))
    readonly property real rowStride: itemHeight + Properties.popupListSpacing
    readonly property int overscanRows: 4
    readonly property int poolSize: 26

    // Cached Y offset of appsListViewport inside hostFlickable.contentItem
    property real cachedListTopInFlick: 0

    function updateListOffset() {
        const flick = hostFlickable;
        if (!flick || !flick.contentItem || !viewRoot.visible) return;
        cachedListTopInFlick = appsListViewport.mapToItem(flick.contentItem, 0, 0).y;
    }

    readonly property int firstVisibleIndex: {
        if (!viewRoot.visible || filteredApps.length === 0) return 0;
        const flick = hostFlickable;
        if (!flick || flick.height <= 0) return 0;
        const relTop = Math.max(0, flick.contentY - cachedListTopInFlick);
        const idx = Math.floor(relTop / rowStride) - overscanRows;
        return isFinite(idx) ? Math.max(0, idx) : 0;
    }

    readonly property int lastVisibleIndex: {
        if (!viewRoot.visible || filteredApps.length === 0) return -1;
        const flick = hostFlickable;
        const viewH = (flick && flick.height > 0) ? flick.height : 900;
        const relBottom = Math.max(viewH, (flick ? flick.contentY : 0) + viewH - cachedListTopInFlick);
        const rawEnd = Math.ceil(relBottom / rowStride) + overscanRows;
        const safeEnd = isFinite(rawEnd) ? Math.max(15, rawEnd) : 15;
        return Math.min(filteredApps.length - 1, firstVisibleIndex + poolSize - 1, safeEnd);
    }

    onVisibleChanged: {
        if (!visible) {
            searchDebounce.stop();
            searchBar.clear();
            _rawQuery = "";
            searchQuery = "";
            filterDropdown.currentIndex = 0;
            viewRoot.filterIndex = 0;
        } else {
            Qt.callLater(updateListOffset);
        }
    }

    onWidthChanged: Qt.callLater(updateListOffset)

    FontLoader {
        id: googleSansFlex
        source: "../../../fonts/GoogleSansFlex.ttf"
    }

    // 1. Top Header Bar: [ <- ]  [ Borderless M3Searchbar ("Search...") ]
    RowLayout {
        width: parent.width
        spacing: Properties.sys.grid.md
        onHeightChanged: Qt.callLater(viewRoot.updateListOffset)

        // Circular Back Button
        Rectangle {
            id: backBtn
            Layout.preferredWidth: Properties.pillHeight
            Layout.preferredHeight: Properties.pillHeight
            radius: Properties.radius
            clip: true
            color: backMouse.containsMouse ? Qt.alpha(Colors.surfaceOn, 0.10) : Colors.surfaceContainerHigh

            Ripple {
                id: backRipple
                anchors.fill: parent
                rippleColor: Qt.alpha(Colors.surfaceOn, 0.18)
            }

            Item {
                anchors.centerIn: parent
                width: Math.round(Properties.sys.grid.xl * Properties.displayScale)
                height: Math.round(Properties.sys.grid.xl * Properties.displayScale)

                Image {
                    id: backIconImg
                    anchors.fill: parent
                    visible: false
                    sourceSize: Qt.size(width * 2, height * 2)
                    source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("arrow_back_24dp.svg"))
                }

                MultiEffect {
                    anchors.fill: backIconImg
                    source: backIconImg
                    visible: backIconImg.status === Image.Ready
                    autoPaddingEnabled: false
                    colorization: 1.0
                    colorizationColor: Colors.surfaceOn
                }

                Text {
                    anchors.fill: parent
                    visible: backIconImg.status !== Image.Ready
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: "\u2190"
                    color: Colors.surfaceOn
                    font.pixelSize: Math.round(18 * Properties.displayScale)
                }
            }

            MouseArea {
                id: backMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onPressed: (mouse) => backRipple.burst(mouse.x, mouse.y)
                onClicked: viewRoot.backRequested()
            }
        }

        // Borderless M3Searchbar
        M3Searchbar {
            id: searchBar
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            placeholderText: "Search..."
            focusedBorder: false
            onTextChanged: {
                viewRoot._rawQuery = text;
                if (text.length === 0) {
                    searchDebounce.stop();
                    viewRoot.searchQuery = "";
                } else {
                    searchDebounce.restart();
                }
            }
            onEscapePressed: {
                if (text.length > 0) clear();
                else viewRoot.backRequested();
            }
        }
    }

    // 2. Native M3Dropdown Filter ("All apps v")
    M3Dropdown {
        id: filterDropdown
        options: viewRoot.filterOptions
        currentIndex: viewRoot.filterIndex
        minTriggerWidth: Math.round(132 * Properties.displayScale)
        minMenuWidth: Math.round(184 * Properties.displayScale)
        onActivated: (index, value) => {
            currentIndex = index;
            viewRoot.filterIndex = index;
        }
    }

    // 3. Zero-Allocation Recycled Delegate Pool
    Item {
        id: appsListViewport
        width: parent.width
        visible: viewRoot.filteredApps.length > 0
        height: viewRoot.filteredApps.length > 0
            ? Math.max(0, viewRoot.filteredApps.length * viewRoot.rowStride - Properties.popupListSpacing)
            : 0
        onYChanged: viewRoot.updateListOffset()

        Repeater {
            id: poolRepeater
            model: viewRoot.poolSize

            M3SegmentedItem {
                required property int index

                readonly property int baseRow: viewRoot.firstVisibleIndex - (viewRoot.firstVisibleIndex % viewRoot.poolSize)
                readonly property int candidateRow: baseRow + index
                readonly property int actualIndex: candidateRow < viewRoot.firstVisibleIndex
                    ? (candidateRow + viewRoot.poolSize)
                    : candidateRow
                readonly property bool inRange: viewRoot.visible
                    && actualIndex >= viewRoot.firstVisibleIndex
                    && actualIndex <= viewRoot.lastVisibleIndex
                    && actualIndex < viewRoot.filteredApps.length
                readonly property var itemData: inRange ? viewRoot.filteredApps[actualIndex] : null

                visible: inRange
                width: appsListViewport.width
                y: inRange ? (actualIndex * viewRoot.rowStride) : 0
                rowIndex: inRange ? actualIndex : 0
                count: viewRoot.filteredApps.length
                title: itemData ? itemData.name : ""
                subtitle: itemData ? itemData.subtitle : ""
                iconSource: itemData ? itemData.iconUrl : ""
                iconFallback: ""
                plainIcon: itemData ? !itemData.hasIcon : false

                onClicked: {
                    if (itemData) viewRoot.appSelected(itemData);
                }
            }
        }
    }

    // Empty search state
    Text {
        visible: viewRoot.filteredApps.length === 0
        width: parent.width
        topPadding: Properties.sys.grid.xxxl
        text: "No apps found"
        font.family: googleSansFlex.name
        font.pixelSize: Properties.fontBodyMedium
        color: Colors.outline
        horizontalAlignment: Text.AlignHCenter
    }
}
