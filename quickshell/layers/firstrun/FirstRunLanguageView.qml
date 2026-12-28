import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import "../../config"
Item {
    id: root

    signal backRequested()
    signal nextRequested()

    property string selectedCode: "en_US.UTF-8"

    readonly property var suggestedLanguages: [
        { code: "en_US.UTF-8", title: "English (United States)", xkb: "us" },
        { code: "ru_RU.UTF-8", title: "Русский (Россия)", xkb: "ru" },
        { code: "pl_PL.UTF-8", title: "Polski (Polska)", xkb: "pl" }
    ]

    readonly property var allLanguages: [
        { code: "af_ZA.UTF-8", title: "Afrikaans", xkb: "us" },
        { code: "az_AZ.UTF-8", title: "Azərbaycan (latın)", xkb: "az" },
        { code: "bs_BA.UTF-8", title: "Bosanski (latinica)", xkb: "ba" },
        { code: "ca_ES.UTF-8", title: "Català", xkb: "es" },
        { code: "cs_CZ.UTF-8", title: "Čeština", xkb: "cz" },
        { code: "da_DK.UTF-8", title: "Dansk", xkb: "dk" },
        { code: "de_DE.UTF-8", title: "Deutsch", xkb: "de" },
        { code: "es_ES.UTF-8", title: "Español", xkb: "es" },
        { code: "fr_FR.UTF-8", title: "Français", xkb: "fr" },
        { code: "it_IT.UTF-8", title: "Italiano", xkb: "it" },
        { code: "ja_JP.UTF-8", title: "日本語", xkb: "jp" },
        { code: "ko_KR.UTF-8", title: "한국어", xkb: "kr" },
        { code: "pt_PT.UTF-8", title: "Português", xkb: "pt" },
        { code: "tr_TR.UTF-8", title: "Türkçe", xkb: "tr" }
    ]

    function selectLanguage(item) {
        selectedCode = item.code;
        const nextList = [{ code: item.code, title: item.title }];
        if (item.code !== "en_US.UTF-8") {
            nextList.push({ code: "en_US.UTF-8", title: "English (United States)" });
        }
        if (Config.system && "preferredLanguagesJson" in Config.system) {
            Config.system.preferredLanguagesJson = JSON.stringify(nextList);
            Config.save();
        }
        const kbLayout = item.xkb === "us" ? "us" : (item.xkb + ",us");
        const kbOpts = item.xkb === "us" ? "" : "grp:win_space_toggle";
        Quickshell.execDetached([
            "sh", "-c",
            "mkdir -p \"$HOME/.config/environment.d\" && " +
            "printf 'LANG=%s\\n' \"$1\" > \"$HOME/.config/environment.d/locale.conf\" && " +
            "hyprctl keyword input:kb_layout \"$2\" >/dev/null 2>&1 || true && " +
            "hyprctl keyword input:kb_options \"$3\" >/dev/null 2>&1 || true",
            "sh", item.code, kbLayout, kbOpts
        ]);
        root.nextRequested();
    }

    Item {
        anchors.fill: parent

        Column {
            id: headerCol
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            spacing: 14

            Item {
                width: 32
                height: 32

                Image {
                    id: globeSvg
                    anchors.fill: parent
                    source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("language_24dp.svg"))
                    sourceSize: Qt.size(32, 32)
                    visible: false
                }

                MultiEffect {
                    anchors.fill: globeSvg
                    source: globeSvg
                    colorization: 1.0
                    colorizationColor: "#4B83F2"
                }
            }

            Text {
                text: "Language"
                color: "#E3E8F8"
                font.pixelSize: 32
            }
        }

        Flickable {
            anchors.top: headerCol.bottom
            anchors.topMargin: 16
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            contentHeight: langCol.implicitHeight
            clip: true

            Column {
                id: langCol
                width: parent.width
                spacing: 4

                Repeater {
                    model: root.suggestedLanguages

                    Rectangle {
                        required property var modelData
                        width: langCol.width
                        height: 52
                        radius: 14
                        color: sugMouse.containsMouse ? "#1B2030" : "transparent"

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.leftMargin: 8
                            text: modelData.title
                            color: root.selectedCode === modelData.code ? "#8AB4F8" : "#E3E8F8"
                            font.pixelSize: 16
                            font.weight: root.selectedCode === modelData.code ? Font.Medium : Font.Normal
                        }

                        MouseArea {
                            id: sugMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.selectLanguage(modelData)
                        }
                    }
                }

                Rectangle {
                    width: parent.width
                    height: 1
                    color: "#22293D"
                }

                Repeater {
                    model: root.allLanguages

                    Rectangle {
                        required property var modelData
                        width: langCol.width
                        height: 50
                        radius: 14
                        color: allMouse.containsMouse ? "#1B2030" : "transparent"

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.leftMargin: 8
                            text: modelData.title
                            color: root.selectedCode === modelData.code ? "#8AB4F8" : "#C4CCE0"
                            font.pixelSize: 15
                        }

                        MouseArea {
                            id: allMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.selectLanguage(modelData)
                        }
                    }
                }
            }
        }
    }
}
