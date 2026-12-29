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
    property bool hasFaceFile: false

    FileView {
        id: faceProbe
        path: pageRoot.facePath
        watchChanges: true
        onLoaded: pageRoot.hasFaceFile = true
        onLoadFailed: pageRoot.hasFaceFile = false
    }

    property string displayName: settingsRoot?.userDisplayName || linuxUser
    property int avatarRevision: settingsRoot?.avatarRevision || 0
    property string statusMessage: ""

    function bumpAvatar() {
        avatarRevision += 1;
        faceProbe.reload();
        if (settingsRoot) {
            settingsRoot.avatarRevision += 1;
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

    // Open the crop dialog for the selected file.

    Process {
        id: pickAvatarProc
        command: [
            "sh", "-c",
            "FILE=''; " +
            "if command -v zenity >/dev/null 2>&1; then " +
            "  FILE=$(zenity --file-selection --modal --title='Choose Profile Picture' --file-filter='Images | *.png *.jpg *.jpeg *.webp'); " +
            "elif command -v kdialog >/dev/null 2>&1; then " +
            "  FILE=$(kdialog --title 'Choose Profile Picture' --getopenfilename \"$HOME\" 'Image files (*.png *.jpg *.jpeg *.webp)'); " +
            "elif command -v yad >/dev/null 2>&1; then " +
            "  FILE=$(yad --file --modal --title='Choose Profile Picture'); " +
            "fi; " +
            "if [ -n \"$FILE\" ] && [ -f \"$FILE\" ]; then " +
            "  echo \"$FILE\"; " +
            "fi"
        ]

        stdout: SplitParser {
            onRead: (line) => {
                const picked = line.trim();
                if (picked.length > 0) {
                    pageRoot.openCropPopup(picked);
                }
            }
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
                    anchors.fill: parent
                    visible: false
                    smooth: true
                    mipmap: true
                    cache: false
                    source: pageRoot.hasFaceFile ? ("file://" + pageRoot.facePath + "?rev=" + pageRoot.avatarRevision) : ""
                }

                Shape {
                    id: heroShape
                    anchors.fill: parent
                    visible: heroAvatarImg.status === Image.Ready
                    preferredRendererType: Shape.CurveRenderer

                    ShapePath {
                        readonly property real imgW: heroAvatarImg.implicitWidth
                        readonly property real imgH: heroAvatarImg.implicitHeight
                        readonly property real s: (imgW > 0 && imgH > 0)
                        ? Math.max(heroShape.width / imgW, heroShape.height / imgH)
                        : 1.0
                        readonly property real tx: (heroShape.width - imgW * s) * 0.5
                        readonly property real ty: (heroShape.height - imgH * s) * 0.5

                        strokeWidth: 0
                        strokeColor: "transparent"
                        fillItem: heroAvatarImg
                        fillTransform: Qt.matrix4x4(
                            s, 0, 0, tx,
                            0, s, 0, ty,
                            0, 0, 1, 0,
                            0, 0, 0, 1
                        )
                        startX: avatarCircle.width
                        startY: avatarCircle.height / 2

                        PathAngleArc {
                            centerX: avatarCircle.width / 2
                            centerY: avatarCircle.height / 2
                            radiusX: avatarCircle.width / 2
                            radiusY: avatarCircle.height / 2
                            startAngle: 0
                            sweepAngle: 360
                        }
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
                    onClicked: pickAvatarProc.running = true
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
                onClicked: pickAvatarProc.running = true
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
