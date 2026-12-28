// widgets/AtAGlanceWidget.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import ".."
import "../config"
import "../components"
import "../services"
import "../utils"

Rectangle {
    id: glanceCard

    implicitHeight: contentCol.implicitHeight + (Properties.unionMargin * 2)
    radius: Properties.sys.shape.extraLarge
    color: Qt.alpha(Colors.surfaceContainerLow, Properties.transparency)

    FontLoader {
        id: googleSansFlex
        source: "../fonts/GoogleSansFlex.ttf"
    }

    readonly property string formattedDateLine: Qt.formatDate(CalendarService.now, "dddd, MMM d")

    readonly property string statusSummary: {
        const parts = [];
        if (WeatherService.displayCity.length > 0 && WeatherService.displayCondition.length > 0) {
            parts.push(WeatherService.displayCity + " • " + WeatherService.displayCondition);
        } else if (WeatherService.displayCity.length > 0) {
            parts.push(WeatherService.displayCity);
        }
        if (BatteryService.hasBattery) {
            parts.push(BatteryService.percentage + "%" + (BatteryService.charging ? " Charging" : ""));
        }
        return parts.join("  •  ");
    }

    ColumnLayout {
        id: contentCol
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: Properties.unionMargin + Properties.sys.grid.micro
        anchors.rightMargin: Properties.unionMargin + Properties.sys.grid.micro
        spacing: Properties.sys.grid.xs

        RowLayout {
            Layout.fillWidth: true
            spacing: Properties.unionPadding

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Properties.sys.grid.micro

                Text {
                    text: glanceCard.formattedDateLine
                    font.family: googleSansFlex.name
                    font.pixelSize: Properties.sys.typescale.headlineSmall
                    font.weight: Properties.sys.typescale.weightEmphasized
                    color: Colors.surfaceOn
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }

                Text {
                    text: glanceCard.statusSummary
                    font.family: googleSansFlex.name
                    font.pixelSize: Properties.sys.typescale.bodySmall
                    font.weight: Properties.sys.typescale.weightRegular
                    color: Colors.surfaceVariantOn
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
            }

            // Live Weather Pill Chip
            Rectangle {
                visible: WeatherService.hasData && !WeatherService.hiddenByPrivacy
                implicitWidth: weatherRow.implicitWidth + Properties.sys.grid.lg
                implicitHeight: Properties.sys.grid.unit32 + Properties.sys.grid.xs
                radius: height / 2
                clip: true
                color: Colors.secondaryContainer

                Ripple {
                    id: weatherRipple
                    anchors.fill: parent
                    maskRadius: height / 2
                    rippleColor: Qt.alpha(Colors.secondaryContainerOn, 0.16)
                }

                RowLayout {
                    id: weatherRow
                    anchors.centerIn: parent
                    spacing: Properties.sys.grid.xs

                    Text {
                        text: WeatherService.conditionEmoji
                        font.pixelSize: Properties.sys.typescale.titleSmall
                    }

                    Text {
                        text: WeatherService.displayTemp
                        font.family: googleSansFlex.name
                        font.pixelSize: Properties.sys.typescale.labelLarge
                        font.weight: Properties.sys.typescale.weightEmphasized
                        color: Colors.secondaryContainerOn
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onPressed: (m) => weatherRipple.burst(m.x, m.y)
                    onClicked: WeatherService.refresh()
                }
            }
        }
    }
}
