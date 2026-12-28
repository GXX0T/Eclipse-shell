// M3/TimePickerComponent.qml

import QtQuick
import Quickshell
import QtQuick.Layouts
import QtQuick.Effects
import "."
import "../../.."
import "../../../config"
import "../../../components"
import "../../../M3"
Item {
    id: picker

    property string title: "Select time"
    property int hour24: 23
    property int minute: 0
    property bool selectingMinutes: false
    property bool blocked: false
    property bool keyboardMode: false

    signal accepted(int hour24, int minute)
    signal cancelled()

    readonly property bool isPm: hour24 >= 12
    readonly property int hour12: {
        const h = hour24 % 12;
        return h === 0 ? 12 : h;
    }

    opacity: blocked ? 0.38 : 1.0
    implicitWidth: Properties.m3TimePickerImplicitWidth
    implicitHeight: mainCol.implicitHeight + Properties.sys.grid.unit48

    FontLoader {
        id: googleSansFlex
        source: "../../../fonts/GoogleSansFlex.ttf"
    }

    function setHour12(h12, pm) {
        const normalized = ((h12 - 1) % 12 + 12) % 12 + 1;
        hour24 = pm
        ? (normalized === 12 ? 12 : normalized + 12)
        : (normalized === 12 ? 0 : normalized);
        syncTextFields();
    }

    function setMinute(m) {
        minute = ((m % 60) + 60) % 60;
        syncTextFields();
    }

    function setAmPm(pm) {
        if (pm === isPm) return;
        hour24 = pm ? (hour24 + 12) % 24 : (hour24 - 12 + 24) % 24;
        syncTextFields();
    }

    function pad2(n) {
        return n < 10 ? ("0" + n) : ("" + n);
    }

    function syncTextFields() {
        if (!hourInput.activeFocus) hourInput.text = pad2(hour12);
        if (!minuteInput.activeFocus) minuteInput.text = pad2(minute);
    }

    onHour24Changed: syncTextFields()
    onMinuteChanged: syncTextFields()
    Component.onCompleted: syncTextFields()

    ColumnLayout {
        id: mainCol
        anchors.fill: parent
        anchors.margins: Properties.sys.grid.xxl
        spacing: Properties.m3TimePickerSpacing

        // Header label

        Text {
            text: picker.keyboardMode ? "Enter time" : picker.title
            font.family: googleSansFlex.name
            font.pixelSize: Properties.fontLabelMedium
            font.weight: Font.Medium
            color: Colors.surfaceVariantOn
        }

        // Digital Time Display + Expressive AM/PM Vertical Pill Group

        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(10 * Properties.displayScale)

            // Hour Box

            ColumnLayout {
                Layout.preferredWidth: 96
                Layout.fillWidth: true
                spacing: Properties.unionSpacing

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 80
                    radius: Math.round(14 * Properties.displayScale)
                    clip: true
                    color: !picker.selectingMinutes ? Colors.primaryContainer : Colors.surfaceContainerHighest
                    border.width: picker.keyboardMode && !picker.selectingMinutes ? Properties.sys.grid.micro : 0
                    border.color: Colors.primary

                    Behavior on color {
                        ColorAnimation {
                            duration: 150;
                            easing.type: Easing.OutCubic
                        }
                    }

                    Text {
                        visible: !picker.keyboardMode
                        anchors.centerIn: parent
                        text: picker.pad2(picker.hour12)
                        font.family: googleSansFlex.name
                        font.pixelSize: 44
                        font.weight: Font.Normal
                        color: !picker.selectingMinutes ? Colors.primaryContainerOn : Colors.surfaceOn
                    }

                    TextInput {
                        id: hourInput
                        visible: picker.keyboardMode
                        enabled: !picker.blocked
                        anchors.fill: parent
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        font.family: googleSansFlex.name
                        font.pixelSize: 44
                        color: !picker.selectingMinutes ? Colors.primaryContainerOn : Colors.surfaceOn
                        selectionColor: Colors.primary
                        selectedTextColor: Colors.primaryOn
                        inputMethodHints: Qt.ImhDigitsOnly
                        maximumLength: 2
                        selectByMouse: true
                        validator: IntValidator {
                            bottom: 1;
                            top: 12
                        }
                        onActiveFocusChanged: {
                            if (activeFocus) {
                                picker.selectingMinutes = false;
                                selectAll();
                            } else {
                                const parsed = parseInt(text, 10);
                                if (!isNaN(parsed) && parsed >= 1 && parsed <= 12) {
                                    picker.setHour12(parsed, picker.isPm);
                                }
                                text = picker.pad2(picker.hour12);
                            }
                        }
                        onTextEdited: {
                            const parsed = parseInt(text, 10);
                            if (!isNaN(parsed) && parsed >= 1 && parsed <= 12) {
                                picker.setHour12(parsed, picker.isPm);
                                if (text.length === 2) {
                                    picker.selectingMinutes = true;
                                    minuteInput.forceActiveFocus();
                                }
                            }
                        }
                    }

                    MouseArea {
                        visible: !picker.keyboardMode
                        anchors.fill: parent
                        enabled: !picker.blocked
                        cursorShape: picker.blocked ? Qt.ArrowCursor : Qt.PointingHandCursor
                        onClicked: if (!picker.blocked) picker.selectingMinutes = false
                    }
                }

                Text {
                    visible: picker.keyboardMode
                    text: "Hour"
                    font.family: googleSansFlex.name
                    font.pixelSize: Properties.fontLabelSmall
                    color: Colors.surfaceVariantOn
                }
            }

            // Colon Separator

            Text {
                Layout.alignment: Qt.AlignTop
                topPadding: Math.round(14 * Properties.displayScale)
                text: ":"
                font.family: googleSansFlex.name
                font.pixelSize: 44
                font.weight: Font.Bold
                color: Colors.surfaceOn
            }

            // Minute Box

            ColumnLayout {
                Layout.preferredWidth: 96
                Layout.fillWidth: true
                spacing: Properties.unionSpacing

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 80
                    radius: Math.round(14 * Properties.displayScale)
                    clip: true
                    color: picker.selectingMinutes ? Colors.primaryContainer : Colors.surfaceContainerHighest
                    border.width: picker.keyboardMode && picker.selectingMinutes ? Properties.sys.grid.micro : 0
                    border.color: Colors.primary

                    Behavior on color {
                        ColorAnimation {
                            duration: 150;
                            easing.type: Easing.OutCubic
                        }
                    }

                    Text {
                        visible: !picker.keyboardMode
                        anchors.centerIn: parent
                        text: picker.pad2(picker.minute)
                        font.family: googleSansFlex.name
                        font.pixelSize: 44
                        font.weight: Font.Normal
                        color: picker.selectingMinutes ? Colors.primaryContainerOn : Colors.surfaceOn
                    }

                    TextInput {
                        id: minuteInput
                        visible: picker.keyboardMode
                        enabled: !picker.blocked
                        anchors.fill: parent
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        font.family: googleSansFlex.name
                        font.pixelSize: 44
                        color: picker.selectingMinutes ? Colors.primaryContainerOn : Colors.surfaceOn
                        selectionColor: Colors.primary
                        selectedTextColor: Colors.primaryOn
                        inputMethodHints: Qt.ImhDigitsOnly
                        maximumLength: 2
                        selectByMouse: true
                        validator: IntValidator {
                            bottom: 0;
                            top: 59
                        }
                        onActiveFocusChanged: {
                            if (activeFocus) {
                                picker.selectingMinutes = true;
                                selectAll();
                            } else {
                                const parsed = parseInt(text, 10);
                                if (!isNaN(parsed) && parsed >= 0 && parsed <= 59) {
                                    picker.setMinute(parsed);
                                }
                                text = picker.pad2(picker.minute);
                            }
                        }
                        onTextEdited: {
                            const parsed = parseInt(text, 10);
                            if (!isNaN(parsed) && parsed >= 0 && parsed <= 59) {
                                picker.setMinute(parsed);
                            }
                        }
                    }

                    MouseArea {
                        visible: !picker.keyboardMode
                        anchors.fill: parent
                        enabled: !picker.blocked
                        cursorShape: picker.blocked ? Qt.ArrowCursor : Qt.PointingHandCursor
                        onClicked: if (!picker.blocked) picker.selectingMinutes = true
                    }
                }

                Text {
                    visible: picker.keyboardMode
                    text: "Minute"
                    font.family: googleSansFlex.name
                    font.pixelSize: Properties.fontLabelSmall
                    color: Colors.surfaceVariantOn
                }
            }

            // Expressive AM / PM Vertical Button Group

            VerticalButtonGroupComponent {
                Layout.alignment: Qt.AlignTop
                Layout.preferredWidth: 56
                options: ["AM", "PM"]
                currentIndex: picker.isPm ? 1 : 0
                itemHeight: Properties.m3VerticalButtonGroupItemHeight
                spacingValue: Properties.sys.grid.xs
                blocked: picker.blocked
                onSelected: (idx) => { if (!picker.blocked) picker.setAmPm(idx === 1) }
            }
        }
        // Reusable Analog Clock Dial

        ClockDialComponent {
            visible: !picker.keyboardMode
            Layout.alignment: Qt.AlignHCenter
            minuteMode: picker.selectingMinutes
            hour12: picker.hour12
            minute: picker.minute
            blocked: picker.blocked
            onHourPicked: (h12) => { if (!picker.blocked) picker.setHour12(h12, picker.isPm) }
            onMinutePicked: (m) => { if (!picker.blocked) picker.setMinute(m) }
            onInteractionFinished: {
                if (!picker.selectingMinutes) {
                    picker.selectingMinutes = true;
                }
            }
        }
        // Bottom Bar: Keyboard/Dial Toggle + Cancel / OK Buttons

        RowLayout {
            Layout.fillWidth: true
            spacing: Properties.sys.grid.sm
            // Mode Toggle Icon Button (Keyboard <-> Analog Clock)

            Rectangle {
                Layout.preferredWidth: 40
                Layout.preferredHeight: 40
                radius: Properties.sys.grid.xl
                clip: true
                color: modeBtnMouse.containsMouse ? Qt.alpha(Colors.surfaceOn, 0.10) : "transparent"

                Ripple {
                    id: modeBtnRipple
                    anchors.fill: parent
                    rippleColor: Qt.alpha(Colors.surfaceOn, 0.16)
                }

                Item {
                    anchors.centerIn: parent
                    width: Math.round(22 * Properties.displayScale)
                    height: Math.round(22 * Properties.displayScale)

                    Image {
                        id: modeIconImg
                        anchors.fill: parent
                        visible: false
                        sourceSize: Qt.size(width * 2, height * 2)
                        source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + (picker.keyboardMode ? "schedule_24dp.svg" : "keyboard_24dp.svg"))
                    }

                    MultiEffect {
                        anchors.fill: modeIconImg
                        source: modeIconImg
                        visible: modeIconImg.status === Image.Ready
                        autoPaddingEnabled: false
                        colorization: 1.0
                        colorizationColor: Colors.surfaceVariantOn
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: modeIconImg.status !== Image.Ready
                        text: picker.keyboardMode ? "🕒" : "⌨"
                        font.pixelSize: Properties.fontBodyLarge
                        color: Colors.surfaceVariantOn
                    }
                }

                MouseArea {
                    id: modeBtnMouse
                    anchors.fill: parent
                    enabled: !picker.blocked
                    hoverEnabled: true
                    cursorShape: picker.blocked ? Qt.ArrowCursor : Qt.PointingHandCursor
                    onPressed: (m) => { if (!picker.blocked) modeBtnRipple.burst(m.x, m.y) }
                    onClicked: {
                        if (picker.blocked) return;
                        picker.keyboardMode = !picker.keyboardMode;
                        if (picker.keyboardMode) {
                            picker.syncTextFields();
                            if (picker.selectingMinutes) minuteInput.forceActiveFocus();
                            else hourInput.forceActiveFocus();
                        }
                    }
                }
            }

            Item {
                Layout.fillWidth: true
            }
            // Cancel text button

            Rectangle {
                implicitWidth: cancelLbl.implicitWidth + Properties.sys.grid.xxl
                implicitHeight: Properties.pillHeight
                radius: Properties.radius
                clip: true
                color: cancelMouse.containsMouse ? Qt.alpha(Colors.primary, 0.10) : "transparent"

                Ripple {
                    id: cancelRipple
                    anchors.fill: parent
                    rippleColor: Qt.alpha(Colors.primary, 0.18)
                }

                Text {
                    id: cancelLbl
                    anchors.centerIn: parent
                    text: "Cancel"
                    font.family: googleSansFlex.name
                    font.pixelSize: Properties.fontLabelMedium
                    font.weight: Font.DemiBold
                    color: Colors.primary
                }

                MouseArea {
                    id: cancelMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: !picker.blocked
                    cursorShape: picker.blocked ? Qt.ArrowCursor : Qt.PointingHandCursor
                    onPressed: (m) => { if (!picker.blocked) cancelRipple.burst(m.x, m.y) }
                    onClicked: if (!picker.blocked) picker.cancelled()
                }
            }
            // OK text button

            Rectangle {
                implicitWidth: okLbl.implicitWidth + Properties.sys.grid.xxl
                implicitHeight: Properties.pillHeight
                radius: Properties.radius
                clip: true
                color: okMouse.containsMouse ? Qt.alpha(Colors.primary, 0.10) : "transparent"

                Ripple {
                    id: okRipple
                    anchors.fill: parent
                    rippleColor: Qt.alpha(Colors.primary, 0.18)
                }

                Text {
                    id: okLbl
                    anchors.centerIn: parent
                    text: "OK"
                    font.family: googleSansFlex.name
                    font.pixelSize: Properties.fontLabelMedium
                    font.weight: Font.DemiBold
                    color: Colors.primary
                }

                MouseArea {
                    id: okMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: !picker.blocked
                    cursorShape: picker.blocked ? Qt.ArrowCursor : Qt.PointingHandCursor
                    onPressed: (m) => { if (!picker.blocked) okRipple.burst(m.x, m.y) }
                    onClicked: { if (picker.blocked) return;
                        if (picker.keyboardMode) {
                            const ph = parseInt(hourInput.text, 10);
                            if (!isNaN(ph) && ph >= 1 && ph <= 12) picker.setHour12(ph, picker.isPm);
                            const pm = parseInt(minuteInput.text, 10);
                            if (!isNaN(pm) && pm >= 0 && pm <= 59) picker.setMinute(pm);
                        }
                        picker.accepted(picker.hour24, picker.minute);
                    }
                }
            }
        }
    }
}
