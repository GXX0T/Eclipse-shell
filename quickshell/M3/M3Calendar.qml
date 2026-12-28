// M3/M3Calendar.qml
import QtQuick
import Quickshell
import QtQuick.Layouts
import QtQuick.Effects
import ".."
import "../config"
import "../components"
import "../services"
ColumnLayout {
    id: calRoot

    spacing: Properties.unionPadding

    FontLoader {
        id: googleSansFlex
        source: "../fonts/GoogleSansFlex.ttf"
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Properties.sys.grid.xs

        Text {
            text: CalendarService.monthYearLabel
            font.family: googleSansFlex.name
            font.pixelSize: Properties.sys.typescale.titleMedium
            font.weight: Properties.sys.typescale.weightEmphasized
            color: Colors.surfaceOn
            Layout.fillWidth: true
            elide: Text.ElideRight
        }

        Rectangle {
            visible: !CalendarService.isCurrentMonthView
            implicitWidth: todayLbl.implicitWidth + Properties.sys.grid.lg
            implicitHeight: Properties.sys.grid.unit28
            radius: height / 2
            clip: true
            color: Colors.secondaryContainer

            Ripple {
                id: todayRipple
                anchors.fill: parent
                maskRadius: height / 2
                rippleColor: Qt.alpha(Colors.secondaryContainerOn, 0.16)
            }

            Text {
                id: todayLbl
                anchors.centerIn: parent
                text: "Today"
                font.family: googleSansFlex.name
                font.pixelSize: Properties.sys.typescale.labelSmall
                font.weight: Properties.sys.typescale.weightEmphasized
                color: Colors.secondaryContainerOn
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onPressed: (m) => todayRipple.burst(m.x, m.y)
                onClicked: CalendarService.resetToToday()
            }
        }

        Rectangle {
            width: Properties.sys.grid.unit28
            height: Properties.sys.grid.unit28
            radius: width / 2
            clip: true
            color: prevMouse.containsMouse ? Colors.surfaceContainerHighest : Colors.surfaceContainerHigh

            Ripple {
                id: prevRipple
                anchors.fill: parent
                maskRadius: width / 2
                rippleColor: Qt.alpha(Colors.surfaceOn, 0.16)
            }

            Item {
                anchors.centerIn: parent
                width: Properties.popupIconSize
                height: Properties.popupIconSize

                Image {
                    id: prevImg
                    anchors.fill: parent
                    visible: false
                    source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("chevron_left_24dp.svg"))
                    sourceSize: Qt.size(width * 2, height * 2)
                }

                MultiEffect {
                    anchors.fill: prevImg
                    source: prevImg
                    autoPaddingEnabled: false
                    colorization: 1.0
                    colorizationColor: Colors.surfaceOn
                }
            }

            MouseArea {
                id: prevMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onPressed: (m) => prevRipple.burst(m.x, m.y)
                onClicked: CalendarService.prevMonth()
            }
        }

        Rectangle {
            width: Properties.sys.grid.unit28
            height: Properties.sys.grid.unit28
            radius: width / 2
            clip: true
            color: nextMouse.containsMouse ? Colors.surfaceContainerHighest : Colors.surfaceContainerHigh

            Ripple {
                id: nextRipple
                anchors.fill: parent
                maskRadius: width / 2
                rippleColor: Qt.alpha(Colors.surfaceOn, 0.16)
            }

            Item {
                anchors.centerIn: parent
                width: Properties.popupIconSize
                height: Properties.popupIconSize

                Image {
                    id: nextImg
                    anchors.fill: parent
                    visible: false
                    source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("chevron_right_24dp.svg"))
                    sourceSize: Qt.size(width * 2, height * 2)
                }

                MultiEffect {
                    anchors.fill: nextImg
                    source: nextImg
                    autoPaddingEnabled: false
                    colorization: 1.0
                    colorizationColor: Colors.surfaceOn
                }
            }

            MouseArea {
                id: nextMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onPressed: (m) => nextRipple.burst(m.x, m.y)
                onClicked: CalendarService.nextMonth()
            }
        }
    }

    GridLayout {
        Layout.fillWidth: true
        columns: 7
        columnSpacing: Properties.sys.grid.micro
        rowSpacing: 0

        Repeater {
            model: CalendarService.weekdayHeaders

            Item {
                required property string modelData
                required property int index
                Layout.fillWidth: true
                implicitHeight: Properties.sys.grid.unit20

                Text {
                    anchors.centerIn: parent
                    text: modelData
                    font.family: googleSansFlex.name
                    font.pixelSize: Properties.sys.typescale.labelSmall
                    font.weight: Properties.sys.typescale.weightEmphasized
                    color: index >= 5 ? Colors.primary : Colors.surfaceVariantOn
                }
            }
        }
    }

    GridLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        columns: 7
        columnSpacing: Properties.sys.grid.micro
        rowSpacing: Properties.sys.grid.micro

        Repeater {
            model: CalendarService.cells

            Item {
                id: daySlot
                required property var modelData
                Layout.fillWidth: true
                Layout.fillHeight: true
                implicitHeight: Properties.sys.grid.unit32

                readonly property bool isToday: modelData.isToday
                readonly property bool isSelected: modelData.isSelected
                readonly property bool inMonth: modelData.inMonth

                Rectangle {
                    anchors.centerIn: parent
                    width: Math.min(parent.width, parent.height)
                    height: width
                    radius: daySlot.isToday
                        ? (width / 2)
                        : (daySlot.isSelected ? Properties.sys.shape.medium : (width / 2))
                    clip: true
                    color: daySlot.isToday
                        ? Colors.primary
                        : (daySlot.isSelected
                            ? Colors.secondaryContainer
                            : (dayMouse.containsMouse ? Qt.alpha(Colors.surfaceOn, 0.08) : "transparent"))
                    border.width: (!daySlot.isToday && !daySlot.isSelected && dayMouse.containsMouse) ? 1 : 0
                    border.color: Qt.alpha(Colors.outlineVariant, 0.5)

                    Behavior on radius {
                        NumberAnimation {
                            duration: Animations.expressiveFastSpatialDuration
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Animations.expressiveFastSpatialCurve
                        }
                    }

                    Behavior on color {
                        ColorAnimation {
                            duration: Animations.expressiveFastEffectsDuration
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Animations.expressiveFastEffectsCurve
                        }
                    }

                    Ripple {
                        id: dayRipple
                        anchors.fill: parent
                        maskRadius: parent.radius
                        rippleColor: Qt.alpha(daySlot.isToday ? Colors.primaryOn : Colors.surfaceOn, 0.18)
                    }

                    Text {
                        anchors.centerIn: parent
                        text: daySlot.modelData.day
                        font.family: googleSansFlex.name
                        font.pixelSize: Properties.sys.typescale.labelMedium
                        font.weight: (daySlot.isToday || daySlot.isSelected)
                            ? Properties.sys.typescale.weightEmphasized
                            : Properties.sys.typescale.weightRegular
                        color: daySlot.isToday
                            ? Colors.primaryOn
                            : (daySlot.isSelected
                                ? Colors.secondaryContainerOn
                                : (daySlot.inMonth ? Colors.surfaceOn : Qt.alpha(Colors.surfaceVariantOn, 0.45)))
                    }

                    MouseArea {
                        id: dayMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onPressed: (m) => dayRipple.burst(m.x, m.y)
                        onClicked: CalendarService.selectCell(daySlot.modelData)
                    }
                }
            }
        }
    }
}
