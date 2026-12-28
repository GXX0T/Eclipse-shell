// layers/dialogs/TimePickerDialog.qml
import QtQuick
import "./components"
import "../.."
import "../../config"
import "../../M3"
import "../../utils"

Item {
    id: popupRoot
    anchors.fill: parent
    visible: isOpen || closeTimer.running
    opacity: isOpen ? 1.0 : 0.0

    property bool isOpen: false
    property string title: "Select time"
    property int initialHour24: 23
    property int initialMinute: 0

    signal accepted(int hour24, int minute)

    Behavior on opacity {
        NumberAnimation {
            duration: Animations.expressiveFastEffectsDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.expressiveFastEffectsCurve
        }
    }

    function openWithTime(pickerTitle, h24, m) {
        closeTimer.stop();
        title = pickerTitle || "Select time";
        initialHour24 = h24;
        initialMinute = m;
        timePicker.hour24 = h24;
        timePicker.minute = m;
        timePicker.selectingMinutes = false;
        timePicker.keyboardMode = false;
        isOpen = true;
    }

    function close() {
        isOpen = false;
        closeTimer.restart();
    }

    Timer {
        id: closeTimer
        interval: Animations.expressiveFastEffectsDuration
    }

    // Dimmed Scrim
    Rectangle {
        anchors.fill: parent
        color: Colors.scrim ?? "#000000"
        opacity: 0.55

        MouseArea {
            anchors.fill: parent
            onClicked: popupRoot.close()
        }
    }

    // Centered Solid Material 3 Expressive Time Picker Card
    Rectangle {
        id: dialogCard
        width: timePicker.implicitWidth
        height: timePicker.implicitHeight
        anchors.centerIn: parent
        radius: Properties.sys.shape.extraLarge
        color: Colors.surfaceContainerHigh
        clip: true
        scale: popupRoot.isOpen ? 1.0 : 0.90

        Behavior on scale {
            NumberAnimation {
                duration: Animations.expressiveDefaultSpatialDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveDefaultSpatialCurve
            }
        }

        // Prevent clicks inside card from dismissing scrim
        MouseArea {
            anchors.fill: parent
            onClicked: {}
        }

        TimePickerComponent {
            id: timePicker
            anchors.fill: parent
            title: popupRoot.title
            onCancelled: popupRoot.close()
            onAccepted: (h24, m) => {
                popupRoot.accepted(h24, m);
                popupRoot.close();
            }
        }
    }
}
