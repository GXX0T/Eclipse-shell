// layers/pages/wellbeing/Page.qml
import QtQuick
import "./components"
import QtQuick.Layouts
import "./"
import "../../.."
import "../../../config"
import "../../../components"
import "../../../M3"
import "../../../services"
import "../../../utils"

Column {
    id: pageRoot
    property var settingsRoot: null
    width: parent ? parent.width : 540
    spacing: Properties.sys.grid.xl

    // Sub-page route state ("main" | "activity_details")
    property string subPage: "main"

    function applyRoute(targetSubPage, payload) {
        const next = (targetSubPage === "activity_details") ? "activity_details" : "main";
        subPage = next;
        subNav.resetImmediate(next);
    }

    onVisibleChanged: {
        if (!visible) {
            subPage = "main";
            subNav.resetImmediate("main");
        }
    }

    M3SubPageContainer {
        id: subNav
        width: parent.width
        currentPage: pageRoot.subPage
        headerTitle: pageRoot.subPage === "activity_details" ? "App activity details" : ""
        onBackRequested: pageRoot.subPage = "main"

        // 1. Main Digital Wellbeing View
        Column {
            visible: pageRoot.subPage === "main"
            width: parent.width
            spacing: Properties.unionMargin

            // Hero Donut Chart Card
            Rectangle {
                width: parent.width
                height: heroContent.implicitHeight + 48
                radius: Properties.sys.shape.extraLarge
                color: Colors.surfaceContainer

                Column {
                    id: heroContent
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 24
                    spacing: Properties.sys.grid.xl

                    DonutChartComponent {
                        width: parent.width
                        centerOverline: "Today"
                        centerValue: WellbeingService.formatDuration(WellbeingService.totalSeconds)
                        segments: WellbeingService.chartSegments
                    }

                    // Active Session Length Pill
                    Text {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: "Current session: " + WellbeingService.formatDuration(WellbeingService.sessionSeconds)
                        color: Colors.surfaceVariantOn
                        font.pixelSize: Properties.fontBodySmall
                    }

                    // Outlined Pill Action Button
                    Rectangle {
                        id: detailsBtn
                        width: parent.width
                        height: Math.round(44 * Properties.displayScale)
                        radius: height / 2
                        clip: true
                        color: detailsMouse.containsMouse
                            ? Qt.alpha(Colors.primary, 0.08)
                            : "transparent"
                        border.width: Math.round(1 * Properties.displayScale)
                        border.color: Colors.outline

                        Behavior on color {
                            ColorAnimation {
                                duration: Animations.expressiveFastEffectsDuration
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Animations.expressiveFastEffectsCurve
                            }
                        }

                        Ripple {
                            id: detailsRipple
                            anchors.fill: parent
                            rippleColor: Qt.alpha(Colors.primary, 0.16)
                        }

                        Text {
                            anchors.centerIn: parent
                            text: "View app activity details"
                            color: Colors.primary
                            font.pixelSize: Properties.fontLabelLarge || Properties.fontBodyMedium
                            font.weight: Font.Medium
                        }

                        MouseArea {
                            id: detailsMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onPressed: (m) => detailsRipple.burst(m.x, m.y)
                            onClicked: pageRoot.subPage = "activity_details"
                        }
                    }
                }
            }

            // Two Split Stat Cards (Unlocks & Notifications)
            RowLayout {
                width: parent.width
                spacing: Properties.unionPadding

                // Left Card: Unlocks
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 108
                    color: Colors.surfaceContainer
                    topLeftRadius: 24
                    bottomLeftRadius: 24
                    topRightRadius: 8
                    bottomRightRadius: 8

                    Column {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.margins: 20
                        spacing: Properties.sys.grid.xs

                        Text {
                            text: String(WellbeingService.unlockCount)
                            color: Colors.surfaceOn
                            font.pixelSize: Properties.fontHeadlineLarge
                            font.weight: Font.Normal
                        }

                        Text {
                            text: "Unlocks"
                            color: Colors.surfaceVariantOn
                            font.pixelSize: Properties.fontBodyMedium
                        }
                    }
                }

                // Right Card: Notifications
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 108
                    color: Colors.surfaceContainer
                    topLeftRadius: 8
                    bottomLeftRadius: 8
                    topRightRadius: 24
                    bottomRightRadius: 24

                    Column {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.margins: 20
                        spacing: Properties.sys.grid.xs

                        Text {
                            text: String(WellbeingService.notificationsToday)
                            color: Colors.surfaceOn
                            font.pixelSize: Properties.fontHeadlineLarge
                            font.weight: Font.Normal
                        }

                        Text {
                            text: "Notifications"
                            color: Colors.surfaceVariantOn
                            font.pixelSize: Properties.fontBodyMedium
                        }
                    }
                }
            }

            // Footer Disclaimer Note
            Text {
                width: parent.width
                topPadding: Properties.unionPadding
                leftPadding: Properties.sys.grid.xs
                rightPadding: Properties.sys.grid.xs
                text: "This data is from your personal profile and doesn't include other profile activities."
                color: Colors.surfaceVariantOn
                font.pixelSize: Properties.fontBodyMedium
                wrapMode: Text.WordWrap
            }
        }

        // 2. Child Sub-Page View: App Activity Details
        AppActivityView {
            visible: pageRoot.subPage === "activity_details"
            width: parent.width
            settingsRoot: pageRoot.settingsRoot
        }
    }
}
