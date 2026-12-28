// layers/pages/storage/Page.qml

import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import "../../.."
import "../../../config"
import "../../../components"
import "../../../M3"
import "../../../services"
Column {
    id: pageRoot
    property var settingsRoot: null
    width: parent ? parent.width : 540
    spacing: Properties.sys.grid.xl

    property string subPage: "main"

    function applyRoute(targetSubPage, payload) {
        subPage = "main";
        subNav.resetImmediate("main");
    }

    function openInDolphin(target) {
        Quickshell.execDetached([
            "sh", "-c",
            "command -v dolphin >/dev/null 2>&1 && dolphin \"$1\" || xdg-open \"$1\"",
            "sh", target
        ]);
    }

    onVisibleChanged: {
        if (!visible) {
            subPage = "main";
            subNav.resetImmediate("main");
        } else {
            StorageService.refresh();
        }
    }

    readonly property string homeDir: Quickshell.env("HOME") || "/home"

    readonly property var categoryItems: [
        {
            title: "Apps",
            icon: "apps_24dp.svg",
            bytes: StorageService.appsBytes,
            target: "/usr/share/applications"
        },
        {
            title: "Images",
            icon: "image_24dp.svg",
            bytes: StorageService.imagesBytes,
            target: homeDir + "/Pictures"
        },
        {
            title: "Videos",
            icon: "movie_24dp.svg",
            bytes: StorageService.videosBytes,
            target: homeDir + "/Videos"
        },
        {
            title: "Games",
            icon: "stadia_controller_24dp.svg",
            bytes: StorageService.gamesBytes,
            target: homeDir + "/.local/share/Steam"
        },
        {
            title: "Trash",
            icon: "delete_24dp.svg",
            bytes: StorageService.trashBytes,
            target: "trash:/"
        },
        {
            title: "Other",
            icon: "category_24dp.svg",
            bytes: StorageService.otherBytes,
            target: homeDir
        },
        {
            title: "Audio",
            icon: "music_note_24dp.svg",
            bytes: StorageService.audioBytes,
            target: homeDir + "/Music"
        },
        {
            title: "Documents",
            icon: "folder_24dp.svg",
            bytes: StorageService.documentsBytes,
            target: homeDir + "/Documents"
        }
    ]

    readonly property var systemItems: [
        {
            title: StorageService.osName,
            icon: "settings_24dp.svg",
            bytes: StorageService.systemBytes,
            target: "/"
        },
        {
            title: "Temporary system files",
            icon: "storage_24dp.svg",
            bytes: StorageService.tempBytes,
            target: homeDir + "/.cache"
        }
    ]

    FontLoader {
        id: googleSansFlex
        source: "../../../fonts/GoogleSansFlex.ttf"
    }

    M3SubPageContainer {
        id: subNav
        width: parent.width
        currentPage: pageRoot.subPage
        headerTitle: ""
        onBackRequested: pageRoot.subPage = "main"

        Column {
            visible: pageRoot.subPage === "main"
            width: subNav.width
            spacing: Properties.sys.grid.xl

            // Indeterminate M3 header loader while scanning disk usage

            M3LinearProgressIndicator {
                width: parent.width
                running: StorageService.loading
                visible: StorageService.loading
                thickness: 3.0
            }

            // 1. Hero Storage Headline + Segmented Bar

            Column {
                width: parent.width
                spacing: Properties.unionMargin

                RowLayout {
                    width: parent.width
                    spacing: Properties.unionPadding

                    Text {
                        Layout.alignment: Qt.AlignBaseline
                        text: StorageService.formatNumberOnly(StorageService.usedBytes)
                        font.family: googleSansFlex.name
                        font.pixelSize: 44
                        font.weight: Font.Normal
                        color: Colors.surfaceOn
                    }

                    Text {
                        Layout.alignment: Qt.AlignBaseline
                        text: "GB used"
                        font.family: googleSansFlex.name
                        font.pixelSize: Properties.fontBodySmall
                        font.weight: Font.Medium
                        color: Colors.surfaceVariantOn
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    Text {
                        Layout.alignment: Qt.AlignBaseline
                        text: StorageService.formatSize(StorageService.totalBytes) + " total"
                        font.family: googleSansFlex.name
                        font.pixelSize: Properties.fontBodySmall
                        font.weight: Font.Medium
                        color: Colors.surfaceVariantOn
                    }
                }

                M3SegmentedProgress {
                    width: parent.width
                    barHeight: 36
                    barRadius: 16
                    innerRadius: 4
                    gapWidth: 4
                    value: StorageService.usedRatio
                }
            }

            // 2. Storage Category Breakdown List

            Column {
                id: catList
                width: parent.width
                spacing: Properties.popupListSpacing

                Repeater {
                    model: pageRoot.categoryItems

                    Rectangle {
                        id: catRow
                        required property var modelData
                        required property int index

                        readonly property real outerR: Properties.popupItemOuterRadius
                        readonly property real innerR: Properties.popupItemInnerRadius
                        readonly property int totalCount: pageRoot.categoryItems.length

                        width: catList.width
                        height: 68
                        clip: true
                        topLeftRadius: index === 0 ? outerR : innerR
                        topRightRadius: index === 0 ? outerR : innerR
                        bottomLeftRadius: index === totalCount - 1 ? outerR : innerR
                        bottomRightRadius: index === totalCount - 1 ? outerR : innerR

                        color: rowMouse.containsMouse
                        ? Qt.alpha(Colors.secondary, 0.20)
                        : Qt.alpha(Colors.secondary, 0.10)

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
                            rippleColor: Qt.alpha(Colors.surfaceOn, 0.16)
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 18
                            anchors.rightMargin: 18
                            spacing: Properties.sys.grid.lg

                            Item {
                                Layout.preferredWidth: Math.round(22 * Properties.displayScale)
                                Layout.preferredHeight: Math.round(22 * Properties.displayScale)

                                Image {
                                    id: catSvg
                                    anchors.fill: parent
                                    visible: false
                                    sourceSize: Qt.size(Math.round(44 * Properties.displayScale), Math.round(44 * Properties.displayScale))
                                    source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + (catRow.modelData.icon))
                                }

                                MultiEffect {
                                    anchors.fill: catSvg
                                    source: catSvg
                                    autoPaddingEnabled: false
                                    colorization: 1.0
                                    colorizationColor: Colors.surfaceVariantOn
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: Properties.unionPadding

                                RowLayout {
                                    Layout.fillWidth: true

                                    Text {
                                        Layout.fillWidth: true
                                        text: catRow.modelData.title
                                        font.family: googleSansFlex.name
                                        font.pixelSize: Properties.fontBodyMedium
                                        font.weight: Font.Medium
                                        color: Colors.surfaceOn
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        text: StorageService.formatSize(catRow.modelData.bytes)
                                        font.family: googleSansFlex.name
                                        font.pixelSize: Properties.fontBodySmall
                                        color: Colors.surfaceVariantOn
                                    }
                                }

                                M3SegmentedProgress {
                                    Layout.fillWidth: true
                                    barHeight: 5
                                    value: StorageService.totalBytes > 0
                                    ? (catRow.modelData.bytes / StorageService.totalBytes)
                                    : 0
                                }
                            }
                        }

                        MouseArea {
                            id: rowMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onPressed: (m) => rowRipple.burst(m.x, m.y)
                            onClicked: pageRoot.openInDolphin(catRow.modelData.target)
                        }
                    }
                }
            }
            // 3. System Storage Section

            Column {
                width: parent.width
                spacing: Properties.unionPadding

                Text {
                    text: "System"
                    color: Colors.primary
                    font.family: googleSansFlex.name
                    font.pixelSize: Properties.fontLabelSmall
                    font.weight: Font.DemiBold
                    leftPadding: Properties.sys.grid.xs
                }

                Column {
                    id: sysList
                    width: parent.width
                    spacing: Properties.popupListSpacing

                    Repeater {
                        model: pageRoot.systemItems

                        Rectangle {
                            id: sysRow
                            required property var modelData
                            required property int index
                            readonly property real outerR: Properties.popupItemOuterRadius
                            readonly property real innerR: Properties.popupItemInnerRadius
                            readonly property int totalCount: pageRoot.systemItems.length
                            width: sysList.width
                            height: 68
                            clip: true
                            topLeftRadius: index === 0 ? outerR : innerR
                            topRightRadius: index === 0 ? outerR : innerR
                            bottomLeftRadius: index === totalCount - 1 ? outerR : innerR
                            bottomRightRadius: index === totalCount - 1 ? outerR : innerR
                            color: sysMouse.containsMouse
                            ? Qt.alpha(Colors.secondary, 0.20)
                            : Qt.alpha(Colors.secondary, 0.10)

                            Behavior on color {
                                ColorAnimation {
                                    duration: Animations.expressiveFastEffectsDuration
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: Animations.expressiveFastEffectsCurve
                                }
                            }

                            Ripple {
                                id: sysRipple
                                anchors.fill: parent
                                rippleColor: Qt.alpha(Colors.surfaceOn, 0.16)
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 18
                                anchors.rightMargin: 18
                                spacing: Properties.sys.grid.lg

                                Item {
                                    Layout.preferredWidth: Math.round(22 * Properties.displayScale)
                                    Layout.preferredHeight: Math.round(22 * Properties.displayScale)

                                    Image {
                                        id: sysSvg
                                        anchors.fill: parent
                                        visible: false
                                        sourceSize: Qt.size(Math.round(44 * Properties.displayScale), Math.round(44 * Properties.displayScale))
                                        source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + (sysRow.modelData.icon))
                                    }

                                    MultiEffect {
                                        anchors.fill: sysSvg
                                        source: sysSvg
                                        autoPaddingEnabled: false
                                        colorization: 1.0
                                        colorizationColor: Colors.surfaceVariantOn
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: Properties.unionPadding

                                    RowLayout {
                                        Layout.fillWidth: true

                                        Text {
                                            Layout.fillWidth: true
                                            text: sysRow.modelData.title
                                            font.family: googleSansFlex.name
                                            font.pixelSize: Properties.fontBodyMedium
                                            font.weight: Font.Medium
                                            color: Colors.surfaceOn
                                            elide: Text.ElideRight
                                        }

                                        Text {
                                            text: StorageService.formatSize(sysRow.modelData.bytes)
                                            font.family: googleSansFlex.name
                                            font.pixelSize: Properties.fontBodySmall
                                            color: Colors.surfaceVariantOn
                                        }
                                    }

                                    M3SegmentedProgress {
                                        Layout.fillWidth: true
                                        barHeight: 5
                                        value: StorageService.totalBytes > 0
                                        ? (sysRow.modelData.bytes / StorageService.totalBytes)
                                        : 0
                                    }
                                }
                            }

                            MouseArea {
                                id: sysMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onPressed: (m) => sysRipple.burst(m.x, m.y)
                                onClicked: pageRoot.openInDolphin(sysRow.modelData.target)
                            }
                        }
                    }
                }
            }
        }
    }
}
