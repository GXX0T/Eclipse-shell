// layers/pages/notifications/NotificationHistoryView.qml

import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import "../../.."
import "../../../config"
import "../../../components"
import "../../../M3"
import "../../../services"
Column {
    id: histRoot
    width: parent ? parent.width : 540
    spacing: Properties.sys.grid.xl

    // Hero Toggle Pill ("Use notification history")
    M3HeroSwitch {
        width: parent.width
        text: "Use notification history"
        checked: NotificationService.historyEnabled
        onToggled: NotificationService.historyEnabled = !NotificationService.historyEnabled
    }

    // Recently dismissed list

    Column {
        visible: NotificationService.historyEnabled
        width: parent.width
        spacing: 10

        RowLayout {
            width: parent.width

            Text {
                Layout.fillWidth: true
                text: "Recently dismissed"
                color: Colors.surfaceOn
                font.pixelSize: Properties.fontBodyMedium
                font.weight: Font.Medium
                leftPadding: Properties.sys.grid.xs
            }

            M3PillButton {
                visible: NotificationService.history.length > 0
                text: "Clear all"
                variant: "text"
                onClicked: NotificationService.clearHistory()
            }
        }

        Column {
            id: cardsStack
            width: parent.width
            spacing: Properties.popupListSpacing

            readonly property int itemCount: NotificationService.history.length

            Repeater {
                model: NotificationService.history

                Rectangle {
                    id: histCard
                    required property var modelData
                    required property int index

                    readonly property real outerRadius: Properties.popupItemOuterRadius
                    readonly property real innerRadius: Properties.popupItemInnerRadius

                    readonly property string resolvedImage: {
                        const img = modelData.image || "";
                        if (!img) return "";
                        if (img.startsWith("image://qsimage/") && modelData.expired) return "";
                        if (img.startsWith("file://") || img.startsWith("image://") || img.startsWith("/")) {
                            return img.startsWith("/") ? ("file://" + img) : img;
                        }
                        return Quickshell.iconPath(img, true);
                    }


                    readonly property string resolvedAppIcon: {
                        const ico = modelData.appIcon || "";
                        if (!ico) return "";
                        if (ico.startsWith("file://") || ico.startsWith("image://") || ico.startsWith("/")) {
                            return ico.startsWith("/") ? ("file://" + ico) : ico;
                        }
                        return Quickshell.iconPath(ico, true);
                    }

                    readonly property bool isKdeConnectAppIcon: (modelData.appName || "").toLowerCase() === "kde connect" && resolvedImage.startsWith("image://qsimage/")

                    readonly property bool isBadgeIcon: {
                        if (probeImg.status !== Image.Ready) return false;
                        if (isKdeConnectAppIcon) return true;
                        if (resolvedAppIcon !== "") return false;
                        const w = probeImg.implicitWidth;
                        const h = probeImg.implicitHeight;
                        if (w <= 0 || h <= 0) return false;
                        return (w <= 144 && h <= 144) || (Math.abs(w - h) <= 4 && w <= 256);
                    }

                    readonly property string effectiveBadgeSource: isBadgeIcon ? resolvedImage : resolvedAppIcon

                    Image {
                        id: probeImg
                        visible: false
                        source: histCard.resolvedImage
                        asynchronous: false
                    }

                    width: cardsStack.width
                    height: cardRow.implicitHeight + 28
                    clip: true

                    topLeftRadius: index === 0 ? outerRadius : innerRadius
                    topRightRadius: index === 0 ? outerRadius : innerRadius
                    bottomLeftRadius: index === cardsStack.itemCount - 1 ? outerRadius : innerRadius
                    bottomRightRadius: index === cardsStack.itemCount - 1 ? outerRadius : innerRadius

                    color: cardMouse.containsMouse ? Qt.alpha(Colors.secondary, 0.20) : Qt.alpha(Colors.secondary, 0.10)

                    Behavior on color {
                        ColorAnimation {
                            duration: Animations.expressiveFastEffectsDuration
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Animations.expressiveFastEffectsCurve
                        }
                    }

                    Ripple {
                        id: cardRipple
                        anchors.fill: parent
                        rippleColor: Qt.alpha(Colors.surfaceOn, 0.18)
                    }

                    RowLayout {
                        id: cardRow
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.leftMargin: 16
                        anchors.rightMargin: 16
                        spacing: 14

                        // Circular App Icon Badge

                        ClippingRectangle {
                            Layout.preferredWidth: Properties.popupItemBadgeSize + 4
                            Layout.preferredHeight: Properties.popupItemBadgeSize + 4
                            Layout.alignment: Qt.AlignTop
                            Layout.topMargin: 2
                            radius: width / 2
                            color: Qt.alpha(Colors.primary, 0.18)

                            Image {
                                id: appIconImg
                                anchors.fill: parent
                                visible: status === Image.Ready
                                source: histCard.effectiveBadgeSource
                                sourceSize: Qt.size(width * 2, height * 2)
                                fillMode: Image.PreserveAspectCrop
                                smooth: true
                            }

                            Item {
                                anchors.centerIn: parent
                                width: Properties.popupIconSize
                                height: Properties.popupIconSize
                                visible: appIconImg.status !== Image.Ready

                                Image {
                                    id: bellImg
                                    anchors.fill: parent
                                    visible: false
                                    sourceSize: Qt.size(width * 2, height * 2)
                                    source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("notifications_fill_24dp.svg"))
                                }

                                MultiEffect {
                                    anchors.fill: bellImg
                                    source: bellImg
                                    autoPaddingEnabled: false
                                    colorization: 1.0
                                    colorizationColor: Colors.primary
                                }
                            }
                        }

                        // Notification Text Content

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 3

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: Properties.unionPadding

                                Text {
                                    Layout.fillWidth: true
                                    text: histCard.modelData.appName
                                    color: Colors.surfaceVariantOn
                                    font.pixelSize: Properties.fontLabelSmall
                                    font.weight: Font.Medium
                                    elide: Text.ElideRight
                                }

                                Text {
                                    text: TimeService.formatClockTime(new Date(histCard.modelData.timestamp))
                                    color: Colors.outline
                                    font.pixelSize: Properties.fontLabelSmall
                                }
                            }

                            Text {
                                visible: text.length > 0
                                Layout.fillWidth: true
                                text: histCard.modelData.summary
                                color: Colors.surfaceOn
                                font.pixelSize: Properties.fontBodySmall
                                font.weight: Font.Bold
                                elide: Text.ElideRight
                                maximumLineCount: 1
                            }

                            Text {
                                visible: text.length > 0
                                Layout.fillWidth: true
                                text: histCard.modelData.body
                                color: Colors.surfaceVariantOn
                                font.pixelSize: Properties.fontBodySmall
                                wrapMode: Text.WordWrap
                                maximumLineCount: 2
                                elide: Text.ElideRight
                            }
                        }
                    }

                    MouseArea {
                        id: cardMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onPressed: (mouse) => cardRipple.burst(mouse.x, mouse.y)
                        onClicked: {
                            const item = histCard.modelData;
                            if (!item || item.expired || !item.defaultAction) return;
                            try {
                                item.defaultAction.invoke();
                            } catch (e) {
                                // Action expired; safely do nothing

                            }
                        }
                    }
                }
            }
        }
        // Empty state

        Text {
            visible: NotificationService.history.length === 0
            width: parent.width
            topPadding: Properties.sys.grid.xxl
            text: "No recent notifications"
            color: Colors.outline
            font.pixelSize: Properties.fontBodyMedium
            horizontalAlignment: Text.AlignHCenter
        }
    }
    // Disabled state note

    Text {
        visible: !NotificationService.historyEnabled
        width: parent.width
        topPadding: Properties.unionPadding
        leftPadding: Properties.sys.grid.xs
        rightPadding: Properties.sys.grid.xs
        text: "Turn on notification history to keep a log of recent and dismissed notifications."
        color: Colors.outline
        font.pixelSize: Properties.fontBodySmall
        wrapMode: Text.WordWrap
    }
}
