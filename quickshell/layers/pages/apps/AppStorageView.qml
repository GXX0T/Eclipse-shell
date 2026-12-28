// layers/pages/apps/AppStorageView.qml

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
    property var appsPage: null
    property var appItem: null
    width: parent ? parent.width : 540
    spacing: Properties.sys.grid.xl

    signal backRequested()

    readonly property string appName: (appItem && appItem.name) ? String(appItem.name) : "App"
    readonly property string appIconUrl: (appItem && appItem.iconUrl) ? String(appItem.iconUrl) : ""
    readonly property string appId: (appItem && appItem.id) ? String(appItem.id) : ""
    readonly property bool isMatchingStorage: appId.length > 0 && AppService.inspectedStorageAppId === appId
    readonly property bool isMatchingInfo: appId.length > 0 && AppService.inspectedAppId === appId
    readonly property string appVersion: isMatchingInfo ? AppService.inspectedVersion : ""

    readonly property real appBytes: isMatchingStorage ? AppService.inspectedAppBytes : 0
    readonly property real userDataBytes: isMatchingStorage ? AppService.inspectedUserDataBytes : 0
    readonly property real cacheBytes: isMatchingStorage ? AppService.inspectedCacheBytes : 0
    readonly property real totalBytes: appBytes + userDataBytes + cacheBytes

    readonly property bool hasUserData: isMatchingStorage && (userDataBytes > 0 || AppService._inspectedDataDirs.length > 0)
    readonly property bool hasCache: isMatchingStorage && (cacheBytes > 0 || AppService._inspectedCacheDirs.length > 0)

    onAppItemChanged: {
        if (visible && appItem) {
            AppService.inspectAppStorage(appItem);
        }
    }

    onVisibleChanged: {
        if (visible && appItem) {
            AppService.inspectAppStorage(appItem);
        }
    }

    FontLoader {
        id: googleSansFlex
        source: "../../../fonts/GoogleSansFlex.ttf"
    }

    // Top bar: [ <- ]  Storage

    RowLayout {
        width: parent.width
        spacing: Properties.sys.grid.md

        Rectangle {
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
                onClicked: {
                    if (viewRoot.appsPage) {
                        viewRoot.appsPage.subPage = "app_info";
                    } else {
                        viewRoot.backRequested();
                    }
                }
            }
        }

        Text {
            Layout.fillWidth: true
            text: "Storage"
            font.family: googleSansFlex.name
            font.pixelSize: Properties.fontTitleLarge
            font.weight: Font.Normal
            color: Colors.surfaceOn
            elide: Text.ElideRight
        }
    }

    // Centered app icon + app name + version

    Column {
        width: parent.width
        spacing: Properties.sys.grid.xs

        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.round(56 * Properties.displayScale)
            height: Math.round(56 * Properties.displayScale)

            Image {
                id: heroAppImg
                anchors.fill: parent
                source: viewRoot.appIconUrl
                sourceSize: Qt.size(width * 2, height * 2)
                fillMode: Image.PreserveAspectFit
                smooth: true
                mipmap: true
                visible: viewRoot.appIconUrl.length > 0 && status === Image.Ready
            }

            Rectangle {
                anchors.fill: parent
                radius: width / 2
                color: Colors.surfaceContainerHigh
                visible: !heroAppImg.visible

                Text {
                    anchors.centerIn: parent
                    text: viewRoot.appName.charAt(0).toUpperCase()
                    font.family: googleSansFlex.name
                    font.pixelSize: Properties.fontHeadlineSmall
                    font.weight: Font.DemiBold
                    color: Colors.surfaceOn
                }
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            topPadding: Properties.sys.grid.sm
            width: Math.min(implicitWidth, parent.width)
            horizontalAlignment: Text.AlignHCenter
            text: viewRoot.appName
            font.family: googleSansFlex.name
            font.pixelSize: Properties.fontTitleLarge
            font.weight: Font.Normal
            color: Colors.surfaceOn
            elide: Text.ElideRight
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: viewRoot.appVersion.length > 0
            text: viewRoot.appVersion
            font.family: googleSansFlex.name
            font.pixelSize: Properties.fontBodySmall
            color: Colors.surfaceVariantOn
        }
    }

    // Hero actions: Clear storage + Clear cache

    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: Properties.sys.grid.xxl

        M3HeroActionButton {
            label: "Clear storage"
            enabled: viewRoot.hasUserData || viewRoot.hasCache
            iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("delete_24dp.svg"))
            iconFallback: "\u{1F5D1}"
            containerColor: (viewRoot.hasUserData || viewRoot.hasCache)
            ? Colors.primary
            : Colors.surfaceContainerLowest
            contentColor: (viewRoot.hasUserData || viewRoot.hasCache)
            ? Colors.primaryOn
            : Colors.outline
            onClicked: {
                if (!viewRoot.appItem || !(viewRoot.hasUserData || viewRoot.hasCache)) return;
                const target = viewRoot.appItem;
                if (viewRoot.settingsRoot && viewRoot.settingsRoot.openConfirm) {
                    viewRoot.settingsRoot.openConfirm( {
                        title: "Clear app storage?",
                        message: "All configuration, user data, and cache folders for " + viewRoot.appName + " will be permanently deleted.",
                        confirmText: "OK",
                        cancelText: "Cancel",
                        onAccepted: () => AppService.clearAppStorage(target)
                    });
                }
            }
        }

        M3HeroActionButton {
            label: "Clear cache"
            enabled: viewRoot.hasCache
            iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("delete_history_24dp.svg"))
            iconFallback: "\u21BB"
            containerColor: viewRoot.hasCache
            ? Colors.primary
            : Colors.surfaceContainerLowest
            contentColor: viewRoot.hasCache
            ? Colors.primaryOn
            : Colors.outline
            onClicked: {
                if (!viewRoot.appItem || !viewRoot.hasCache) return;
                const target = viewRoot.appItem;
                if (viewRoot.settingsRoot && viewRoot.settingsRoot.openConfirm) {
                    viewRoot.settingsRoot.openConfirm( {
                        title: "Clear cache?",
                        message: "Cached files for " + viewRoot.appName + " will be removed without resetting your settings.",
                        confirmText: "OK",
                        cancelText: "Cancel",
                        onAccepted: () => AppService.clearAppCache(target)
                    });
                }
            }
        }
    }

    // Space used section

    Column {
        width: parent.width
        spacing: Properties.unionPadding

        Text {
            text: "Space used"
            font.family: googleSansFlex.name
            font.pixelSize: Properties.fontLabelSmall
            font.weight: Font.DemiBold
            color: Colors.primary
            leftPadding: Properties.sys.grid.xs
        }

        Column {
            width: parent.width
            spacing: Properties.popupListSpacing

            M3SegmentedItem {
                width: parent.width
                rowIndex: 0
                count: 4
                hideIcon: true
                title: "App size"
                subtitle: AppService.formatStorageBytes(viewRoot.appBytes)
            }

            M3SegmentedItem {
                width: parent.width
                rowIndex: 1
                count: 4
                hideIcon: true
                title: "User data"
                subtitle: AppService.formatStorageBytes(viewRoot.userDataBytes)
            }

            M3SegmentedItem {
                width: parent.width
                rowIndex: 2
                count: 4
                hideIcon: true
                title: "Cache"
                subtitle: AppService.formatStorageBytes(viewRoot.cacheBytes)
            }

            M3SegmentedItem {
                width: parent.width
                rowIndex: 3
                count: 4
                hideIcon: true
                title: "Total"
                subtitle: AppService.formatStorageBytes(viewRoot.totalBytes)
            }
        }
    }
}
