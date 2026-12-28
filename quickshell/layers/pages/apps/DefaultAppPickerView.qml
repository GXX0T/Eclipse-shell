// layers/pages/apps/DefaultAppPickerView.qml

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
    property var appsPage: null
    readonly property var roleMeta: (appsPage && appsPage.selectedDefaultRole) ? appsPage.selectedDefaultRole : null
    width: parent ? parent.width : 540
    spacing: Properties.sys.grid.xl

    property bool showAllApps: false

    readonly property string roleKey: (roleMeta && roleMeta.key) ? String(roleMeta.key) : ""
    readonly property string pickerTitle: (roleMeta && roleMeta.pickerTitle) ? String(roleMeta.pickerTitle) : "Default app"
    readonly property string roleDescription: (roleMeta && roleMeta.description) ? String(roleMeta.description) : ""

    readonly property string selectedCleanId: {
        const _b = AppService.defaultBrowserId;
        const _mu = AppService.defaultMusicId;
        const _v = AppService.defaultVideoId;
        const _f = AppService.defaultFilesId;
        const _e = AppService.defaultEditorId;
        const _em = AppService.defaultEmailId;
        return AppService.currentDefaultIdForRole(roleKey)
            .replace(/\.desktop$/i, "")
            .toLowerCase();
    }

    readonly property var candidates: {
        const _all = AppService.allApps;
        const _cur = selectedCleanId;
        return roleMeta ? AppService.candidateAppsForDefaultRole(roleMeta, showAllApps) : [];
    }

    onRoleKeyChanged: showAllApps = false

    FontLoader {
        id: googleSansFlex
        source: "../../../fonts/GoogleSansFlex.ttf"
    }

    // Top bar: [ <- ]  Default <role> app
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
                        viewRoot.appsPage.subPage = "default_apps";
                    }
                }
            }
        }

        Text {
            Layout.fillWidth: true
            text: viewRoot.pickerTitle
            font.family: googleSansFlex.name
            font.pixelSize: Properties.fontTitleLarge
            font.weight: Font.Normal
            color: Colors.surfaceOn
            elide: Text.ElideRight
        }
    }

    // Detected candidate apps + "Add manually" row
    Column {
        width: parent.width
        spacing: Properties.popupListSpacing

        readonly property int rowCount: viewRoot.candidates.length + (viewRoot.showAllApps ? 0 : 1)

        Repeater {
            model: viewRoot.candidates

            M3SegmentedItem {
                required property var modelData
                required property int index

                readonly property string itemCleanId: String(modelData.id || "")
                    .replace(/\.desktop$/i, "")
                    .toLowerCase()

                width: parent.width
                rowIndex: index
                count: parent.rowCount
                title: modelData.name
                iconSource: modelData.iconUrl
                iconFallback: modelData.name.charAt(0).toUpperCase()
                showRadio: true
                radioSelected: viewRoot.selectedCleanId.length > 0 && itemCleanId === viewRoot.selectedCleanId
                onClicked: AppService.setDefaultAppForRole(viewRoot.roleMeta, modelData)
            }
        }

        M3SegmentedItem {
            visible: !viewRoot.showAllApps
            width: parent.width
            rowIndex: viewRoot.candidates.length
            count: parent.rowCount
            title: "Add manually"
            subtitle: viewRoot.candidates.length === 0
                ? "No matching apps detected — browse all installed apps"
                : "Choose another installed app"
            iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("add_24dp.svg"))
            iconFallback: "+"
            plainIcon: true
            onClicked: viewRoot.showAllApps = true
        }
    }

    // Info caption footer
    Column {
        visible: viewRoot.roleDescription.length > 0
        width: parent.width
        spacing: Properties.sys.grid.sm
        leftPadding: Properties.sys.grid.xs
        rightPadding: Properties.sys.grid.xs

        Item {
            width: Math.round(20 * Properties.displayScale)
            height: Math.round(20 * Properties.displayScale)

            Image {
                id: infoSvg
                anchors.fill: parent
                visible: false
                sourceSize: Qt.size(width * 2, height * 2)
                source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("info_24dp.svg"))
            }

            MultiEffect {
                anchors.fill: infoSvg
                source: infoSvg
                visible: infoSvg.status === Image.Ready
                autoPaddingEnabled: false
                colorization: 1.0
                colorizationColor: Colors.surfaceVariantOn
            }

            Text {
                anchors.fill: parent
                visible: infoSvg.status !== Image.Ready
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: "i"
                font.family: googleSansFlex.name
                font.pixelSize: Properties.fontBodySmall
                color: Colors.surfaceVariantOn
            }
        }

        Text {
            width: parent.width
            text: viewRoot.roleDescription
            font.family: googleSansFlex.name
            font.pixelSize: Properties.fontBodySmall
            color: Colors.surfaceVariantOn
            wrapMode: Text.WordWrap
        }
    }
}
