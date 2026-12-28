// M3/M3TextField.qml
import QtQuick
import Quickshell
import QtQuick.Layouts
import QtQuick.Effects
import ".."
import "../config"
Column {
    id: fieldRoot

    property alias text: input.text
    property string label: ""
    property string placeholderText: ""
    property string helperText: ""
    property bool passwordMode: false
    property bool passwordVisible: false
    property bool blocked: false
    readonly property bool inputFocused: input.activeFocus

    signal accepted()

    function clear() {
        input.text = "";
    }

        function forceInputFocus() {
        if (!fieldRoot.blocked)
            input.forceActiveFocus();
    }

    width: Properties.m3TextFieldWidth
    spacing: Properties.unionSpacing
    opacity: fieldRoot.blocked ? 0.38 : 1.0


    Rectangle {
        id: box
        width: parent.width
        height: Properties.m3TextFieldHeight
        topLeftRadius: Properties.sys.shape.small
        topRightRadius: Properties.sys.shape.small
        bottomLeftRadius: 0
        bottomRightRadius: 0
        color: fieldRoot.blocked ? Qt.alpha(Colors.outlineVariant, 0.11) : (input.activeFocus ? Qt.alpha(Colors.secondary, 0.16) : Qt.alpha(Colors.secondary, 0.11))

        Behavior on color {
            ColorAnimation {
                duration: Animations.expressiveFastEffectsDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveFastEffectsCurve
            }
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Properties.sys.grid.lg
            anchors.rightMargin: fieldRoot.passwordMode ? 10 : Properties.sys.grid.lg
            spacing: Properties.sys.grid.sm

            Column {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: Properties.sys.grid.micro

                Text {
                    visible: fieldRoot.label.length > 0
                    text: fieldRoot.label
                    color: fieldRoot.blocked ? Colors.outline : (input.activeFocus ? Colors.primary : Colors.surfaceVariantOn)
                    font.pixelSize: Properties.fontLabelSmall
                    font.weight: Font.Medium
                }

                Item {
                    width: parent.width
                    height: Properties.sys.grid.xxl

                    TextInput {
                        id: input
                        anchors.fill: parent
                        verticalAlignment: TextInput.AlignVCenter
                        echoMode: (fieldRoot.passwordMode && !fieldRoot.passwordVisible) ? TextInput.Password : TextInput.Normal
                        enabled: !fieldRoot.blocked
                        color: fieldRoot.blocked ? Colors.outline : Colors.surfaceOn
                        selectionColor: Qt.alpha(Colors.primary, 0.35)
                        selectedTextColor: fieldRoot.blocked ? Colors.outline : Colors.surfaceOn
                        font.pixelSize: Properties.fontBodyMedium
                        selectByMouse: true
                        clip: true
                        onAccepted: if (!fieldRoot.blocked) fieldRoot.accepted()
                    }

                    Text {
                        anchors.fill: parent
                        verticalAlignment: TextInput.AlignVCenter
                        text: fieldRoot.placeholderText
                        color: fieldRoot.blocked ? Colors.outlineVariant : Colors.outline
                        font.pixelSize: Properties.fontBodyMedium
                        visible: input.text.length === 0 && fieldRoot.placeholderText.length > 0
                        elide: Text.ElideRight
                    }
                }
            }

            // Password visibility eye toggle button
            Rectangle {
                visible: fieldRoot.passwordMode
                Layout.preferredWidth: Properties.pillHeight
                Layout.preferredHeight: Properties.pillHeight
                radius: Properties.radius
                color: eyeMouse.containsMouse ? Qt.alpha(Colors.surfaceOn, 0.08) : "transparent"

                Item {
                    anchors.centerIn: parent
                    width: Math.round(22 * Properties.displayScale)
                    height: Math.round(22 * Properties.displayScale)

                    Image {
                        id: eyeImg
                        anchors.fill: parent
                        visible: false
                        sourceSize: Qt.size(Math.round(44 * Properties.displayScale), Math.round(44 * Properties.displayScale))
                        source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + (fieldRoot.passwordVisible ? "visibility_off_filled_24dp.svg" : "visibility_filled_24dp.svg"))
                    }

                    MultiEffect {
                        anchors.fill: eyeImg
                        source: eyeImg
                        visible: eyeImg.status === Image.Ready
                        autoPaddingEnabled: false
                        colorization: 1.0
                        colorizationColor: Colors.surfaceVariantOn
                    }
                }

                MouseArea {
                    id: eyeMouse
                    anchors.fill: parent
                    enabled: !fieldRoot.blocked
                    hoverEnabled: !fieldRoot.blocked
                    cursorShape: fieldRoot.blocked ? Qt.ArrowCursor : Qt.PointingHandCursor
                    onClicked: if (!fieldRoot.blocked) fieldRoot.passwordVisible = !fieldRoot.passwordVisible
                }
            }
        }

        // Bottom active indicator bar
        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: input.activeFocus ? Properties.sys.grid.micro : 1
            color: fieldRoot.blocked ? Colors.outlineVariant : (input.activeFocus ? Colors.primary : Colors.outline)
        }
    }

    Text {
        visible: fieldRoot.helperText.length > 0
        text: fieldRoot.helperText
        color: fieldRoot.blocked ? Colors.outlineVariant : Colors.surfaceVariantOn
        font.pixelSize: Properties.fontLabelSmall
        leftPadding: Properties.sys.grid.xs
    }
}
