// layers/pages/account/Page.qml

import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import "../../.."
import "../../../config"
import "../../../components"
import "../../../M3"
Column {
    id: pageRoot
    property var settingsRoot: null
    width: parent ? parent.width : 540
    spacing: Properties.sys.grid.xl

    readonly property string linuxUser: Quickshell.env("USER") || "user"
    readonly property string homeDir: Quickshell.env("HOME") || ("/home/" + linuxUser)
    readonly property string facePath: homeDir + "/.face"
    property bool localHasFaceFile: false
    readonly property bool hasFaceFile: settingsRoot ? settingsRoot.hasFaceFile : localHasFaceFile

    Component.onCompleted: {
        if (!settingsRoot) localFaceCheckProc.running = true;
    }

    Process {
        id: localFaceCheckProc
        command: ["test", "-s", pageRoot.facePath]
        onExited: (code) => {
            pageRoot.localHasFaceFile = code === 0;
        }
    }

    property string displayName: settingsRoot?.userDisplayName || linuxUser
    property int avatarRevision: settingsRoot?.avatarRevision || 0
    property string statusMessage: ""

    function bumpAvatar() {
        avatarRevision += 1;
        if (settingsRoot) {
            settingsRoot.avatarRevision += 1;
        } else {
            localFaceCheckProc.running = true;
        }
    }

    function openCropPopup(filePath) {
        if (pageRoot.settingsRoot && pageRoot.settingsRoot.openImageCrop) {
            pageRoot.settingsRoot.openImageCrop( {
                title: "Adjust profile picture",
                sourcePath: filePath,
                outputPath: pageRoot.facePath,
                secondaryOutputPath: pageRoot.homeDir + "/.face.icon",
                outputSize: Qt.size(512, 512),
                onApplied: function() {
                    pageRoot.bumpAvatar();
                    pageRoot.statusMessage = "Profile picture updated";
                }
            });
        }
    }

    function openAvatarPicker() {
        if (pageRoot.settingsRoot && pageRoot.settingsRoot.openImagePicker) {
            pageRoot.settingsRoot.openImagePicker({
                title: "Choose profile picture",
                startFolder: pageRoot.homeDir + "/Pictures",
                onSelected: (pickedPath) => pageRoot.openCropPopup(pickedPath)
            });
        }
    }

    Process {
        id: removeAvatarProc
        command: ["sh", "-c", "rm -f \"$HOME/.face\" \"$HOME/.face.icon\""]
        onExited: {
            pageRoot.bumpAvatar();
            pageRoot.statusMessage = "Profile picture removed";
        }
    }

    Process {
        id: saveNameProc
        property string pendingName: ""
        command: ["sh", "-c", "chfn -f \"$1\" \"$USER\" 2>/dev/null || pkexec usermod -c \"$1\" \"$USER\"", "sh", pendingName]
        onExited: (code) => {
            if (code === 0) {
                pageRoot.displayName = pendingName;
                if (pageRoot.settingsRoot) {
                    pageRoot.settingsRoot.userDisplayName = pendingName;
                }
                pageRoot.statusMessage = "Display name saved";
            } else {
                pageRoot.statusMessage = "Could not update GECOS name (check chfn permissions)";
            }
        }
    }

    Column {
        width: parent.width
        spacing: Properties.unionMargin
        topPadding: Properties.unionPadding

        Item {
            width: 112
            height: 112
            anchors.horizontalCenter: parent.horizontalCenter

            Rectangle {
                id: avatarCircle
                anchors.fill: parent
                radius: width / 2
                color: Colors.primaryContainer

                Image {
                    id: heroAvatarImg
                    visible: false
                    cache: false
                    source: pageRoot.hasFaceFile ? ("file://" + pageRoot.facePath + "?rev=" + pageRoot.avatarRevision) : ""
                    onStatusChanged: if (status === Image.Ready) heroAvatarCanvas.requestPaint()
                    onSourceChanged: if (status === Image.Ready) heroAvatarCanvas.requestPaint()
                }

                Canvas {
                    id: heroAvatarCanvas
                    anchors.fill: parent
                    visible: pageRoot.hasFaceFile && heroAvatarImg.status === Image.Ready
                    antialiasing: true
                    onWidthChanged: requestPaint()
                    onHeightChanged: requestPaint()
                    onPaint: {
                        if (heroAvatarImg.status !== Image.Ready || width <= 0 || height <= 0) return;
                        const ctx = getContext("2d");
                        ctx.reset();
                        ctx.save();
                        ctx.beginPath();
                        ctx.arc(width / 2, height / 2, Math.min(width, height) / 2, 0, Math.PI * 2);
                        ctx.closePath();
                        ctx.clip();

                        const iw = heroAvatarImg.implicitWidth;
                        const ih = heroAvatarImg.implicitHeight;
                        const scale = Math.max(width / iw, height / ih);
                        const dw = iw * scale;
                        const dh = ih * scale;
                        ctx.drawImage(heroAvatarImg, (width - dw) / 2, (height - dh) / 2, dw, dh);
                        ctx.restore();
                    }
                }

                // Fallback initial when ~/.face is absent

                Text {
                    anchors.centerIn: parent
                    visible: heroAvatarImg.status !== Image.Ready
                    text: pageRoot.displayName.length > 0 ? pageRoot.displayName.charAt(0).toUpperCase() : "U"
                    color: Colors.primaryContainerOn
                    font.pixelSize: 44
                    font.weight: Font.DemiBold
                }
            }

            // Camera edit badge on bottom-right of avatar

            Rectangle {
                width: 34
                height: 34
                radius: 17
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                color: Colors.primary
                border.width: 2.5
                border.color: Colors.surface

                Item {
                    anchors.centerIn: parent
                    width: 18
                    height: 18

                    Image {
                        id: cameraIconImg
                        anchors.fill: parent
                        visible: false
                        sourceSize: Qt.size(width * 2, height * 2)
                        source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("photo_camera_fill_24dp.svg"))
                    }

                    MultiEffect {
                        anchors.fill: cameraIconImg
                        source: cameraIconImg
                        visible: cameraIconImg.status === Image.Ready
                        autoPaddingEnabled: false
                        colorization: 1.0
                        colorizationColor: Colors.primaryOn
                    }

                    Text {
                        anchors.fill: parent
                        visible: cameraIconImg.status !== Image.Ready
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        text: "\udb80\udd00"
                        color: Colors.primaryOn
                        font.pixelSize: Properties.fontBodyLarge
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: pageRoot.openAvatarPicker()
                }
            }
        }

        Column {
            width: parent.width
            spacing: Properties.sys.grid.micro

            Text {
                width: parent.width
                text: pageRoot.displayName
                color: Colors.surfaceOn
                font.pixelSize: Properties.fontTitleLarge
                font.weight: Font.DemiBold
                horizontalAlignment: Text.AlignHCenter
            }

            Text {
                width: parent.width
                text: pageRoot.linuxUser + "@" + (pageRoot.settingsRoot?.deviceSummary || "linux")
                color: Colors.outline
                font.pixelSize: Properties.fontBodySmall
                horizontalAlignment: Text.AlignHCenter
            }
        }
    }

    Column {
        width: parent.width
        spacing: Properties.unionPadding

        Text {
            text: "Profile picture"
            color: Colors.primary
            font.pixelSize: Properties.fontLabelSmall
            font.weight: Font.DemiBold
            leftPadding: Properties.sys.grid.xs
        }

        Column {
            width: parent.width
            spacing: Properties.popupListSpacing

            M3SegmentedItem {
                width: parent.width
                rowIndex: 0
                count: heroAvatarImg.status === Image.Ready ? 2 : 1
                title: "Choose photo"
                subtitle: "Sets ~/.face for lockscreen, greeter, and shell"
                iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("photo_camera_fill_24dp.svg"))
                iconFallback: "\udb80\udd00"
                onClicked: pageRoot.openAvatarPicker()
            }

            M3SegmentedItem {
                visible: heroAvatarImg.status === Image.Ready
                width: parent.width
                rowIndex: 1
                count: 2
                title: "Remove photo"
                subtitle: "Revert to default initial badge"
                iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("close_24dp.svg"))
                iconFallback: "\u2715"
                onClicked: removeAvatarProc.running = true
            }
        }
    }
   
    Column {
        width: parent.width
        spacing: Properties.unionPadding

        Text {
            text: "Display name"
            color: Colors.primary
            font.pixelSize: Properties.fontLabelSmall
            font.weight: Font.DemiBold
            leftPadding: Properties.sys.grid.xs
        }

        Rectangle {
            width: parent.width
            height: 56
            radius: Properties.popupItemOuterRadius
            color: Qt.alpha(Colors.secondary, 0.10)
            border.width: nameInput.activeFocus ? 1.5 : 0
            border.color: Colors.primary

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 16
                anchors.rightMargin: 10
                spacing: 10

                TextInput {
                    id: nameInput
                    Layout.fillWidth: true
                    text: pageRoot.displayName
                    color: Colors.surfaceOn
                    font.pixelSize: Properties.fontBodyMedium
                    selectByMouse: true
                    clip: true
                    onAccepted: saveBtn.triggerSave()
                }

                M3PillButton {
                    id: saveBtn
                    visible: nameInput.text.trim().length > 0 && nameInput.text.trim() !== pageRoot.displayName
                    text: "Save"
                    variant: "filled"
                    function triggerSave() {
                        const clean = nameInput.text.trim();
                        if (clean.length > 0) {
                            saveNameProc.pendingName = clean;
                            saveNameProc.running = true;
                        }
                    }
                    onClicked: triggerSave()
                }
            }
        }
    }
    // Status feedback

    Text {
        visible: pageRoot.statusMessage.length > 0
        width: parent.width
        text: pageRoot.statusMessage
        color: Colors.primary
        font.pixelSize: Properties.fontBodySmall
        leftPadding: Properties.sys.grid.xs
    }
}
