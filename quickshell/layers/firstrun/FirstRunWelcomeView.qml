// layers/firstrun/FirstRunWelcomeView.qml

import QtQuick
import "../../config"
import "../../M3"

Item {
    id: root

    signal nextRequested()

    readonly property var greetings: [
        "Hi there",
        "こんにちは",
        "Bonjour",
        "Привет",
        "Hola",
        "Hallo"
    ]
    property int greetingIdx: 0
    property real cookieYNorm: 0.0 // 0.0 (rest) -> 1.0 (impact)

    property real cookieSquashX: 1.0
    property real cookieSquashY: 1.0
    property real ringPushNorm: 0.0

    // Normalized spring bounce so travel scales proportionally to any screen height

    SequentialAnimation {
        running: root.visible
        loops: Animation.Infinite

        NumberAnimation {
            target: root
            property: "cookieYNorm"
            from: 0.0
            to: 0.80
            duration: 660
            easing.type: Easing.InQuad
        }

        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "cookieSquashX"
                to: 1.15
                duration: 120
                easing.type: Easing.OutQuad
            }

            NumberAnimation {
                target: root
                property: "cookieSquashY"
                to: 0.85
                duration: 120
                easing.type: Easing.OutQuad
            }

            NumberAnimation {
                target: root
                property: "cookieYNorm"
                to: 1.0
                duration: 130
                easing.type: Easing.OutQuad
            }

            NumberAnimation {
                target: root
                property: "ringPushNorm"
                to: 1.0
                duration: 140
                easing.type: Easing.OutQuad
            }
        }

        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "cookieSquashX"
                to: 1.0
                duration: 160
                easing.type: Easing.OutQuad
            }

            NumberAnimation {
                target: root
                property: "cookieSquashY"
                to: 1.0
                duration: 160
                easing.type: Easing.OutQuad
            }

            NumberAnimation {
                target: root
                property: "cookieYNorm"
                to: 0.0
                duration: 820
                easing.type: Easing.OutCubic
            }

            NumberAnimation {
                target: root
                property: "ringPushNorm"
                to: 0.0
                duration: 680
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveFastSpatialCurve
            }
        }

        PauseAnimation {
            duration: 340
        }
    }

    Timer {
        interval: 2600
        running: root.visible
        repeat: true
        onTriggered: greetingSwipeAnim.restart()
    }

    SequentialAnimation {
        id: greetingSwipeAnim

        ParallelAnimation {
            NumberAnimation {
                target: greetingText
                property: "opacity"
                to: 0.0
                duration: 240
                easing.type: Easing.OutCubic
            }

            NumberAnimation {
                target: greetingText
                property: "anchors.horizontalCenterOffset"
                to: -56
                duration: 240
                easing.type: Easing.OutCubic
            }
        }

        ScriptAction {
            script: {
                root.greetingIdx = (root.greetingIdx + 1) % root.greetings.length;
                greetingText.anchors.horizontalCenterOffset = 56;
            }
        }

        ParallelAnimation {
            NumberAnimation {
                target: greetingText
                property: "opacity"
                to: 1.0
                duration: 320
                easing.type: Easing.OutCubic
            }

            NumberAnimation {
                target: greetingText
                property: "anchors.horizontalCenterOffset"
                to: 0
                duration: 380
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveFastSpatialCurve
            }
        }
    }

    Item {
        id: canvas
        anchors.fill: parent
        clip: true

        readonly property real padX: Math.max(20, width * 0.04)
        readonly property real stageW: Math.min(540, width - padX * 2)
        readonly property real stageLeft: (width - stageW) / 2

        // Proportional vertical layout guaranteed never to collide on short screens

        readonly property real bottomMargin: Math.max(20, height * 0.045)
        readonly property real btnHeight: Math.round(Math.max(48, Math.min(60, height * 0.072)))
        readonly property real greetingGap: Math.max(16, height * 0.03)
        readonly property real greetingHeight: Math.round(Math.max(48, Math.min(72, height * 0.085)))
        readonly property real greetingFontSize: Math.round(Math.max(32, Math.min(52, Math.min(stageW * 0.10, height * 0.062))))

        // Available vertical space above greetingBox for the cookie + bounce + ring

        readonly property real topReserve: Math.max(16, height * 0.04)
        readonly property real heroZoneBottom: height - bottomMargin - btnHeight - greetingGap - greetingHeight - Math.max(16, height * 0.025)
        readonly property real heroZoneHeight: Math.max(160, heroZoneBottom - topReserve)

        readonly property real cookieSize: Math.max(130, Math.min(340, Math.min(width * 0.42, heroZoneHeight * 0.62)))
        readonly property real bounceTravel: Math.max(36, Math.min(110, heroZoneHeight * 0.28))
        readonly property real ringPushTravel: Math.max(12, Math.min(30, bounceTravel * 0.27))

        readonly property real restTopY: topReserve + Math.max(0, (heroZoneHeight - cookieSize - bounceTravel) * 0.45)
        readonly property real ringTopY: restTopY + cookieSize + bounceTravel * 0.80
        readonly property real giantRingSize: Math.max(width * 1.45, height * 1.35)

        // Large outlined circle, pushed down on impact

        Rectangle {
            id: giantCircle
            width: canvas.giantRingSize
            height: canvas.giantRingSize
            radius: width / 2
            x: (canvas.width - width) * 0.35
            y: canvas.ringTopY + root.ringPushNorm * canvas.ringPushTravel
            color: "transparent"
            border.width: 1.75
            border.color: "#7E79B8"
        }

        // Small outlined circle near the bottom-left

        Rectangle {
            width: Math.max(240, Math.min(canvas.width * 0.55, canvas.height * 0.48))
            height: width
            radius: width / 2
            x: canvas.stageLeft - width * 0.62
            y: canvas.height - width * 0.42 + (root.ringPushNorm * canvas.ringPushTravel) * 0.35
            color: "transparent"
            border.width: 1.4
            border.color: "#635E96"
        }

        // Outlined cookie in the top-right

        Item {
            id: cookieRing
            width: canvas.cookieSize
            height: canvas.cookieSize
            x: Math.min(canvas.width - width * 0.72, canvas.stageLeft + canvas.stageW - width * 0.68)
            y: canvas.restTopY + root.cookieYNorm * canvas.bounceTravel

            transform: Scale {
                origin.x: cookieRing.width / 2
                origin.y: cookieRing.height
                xScale: root.cookieSquashX
                yScale: root.cookieSquashY
            }

            M3Shape {
                anchors.fill: parent
                shape: M3Shapes.cookie9
                color: "#6C8CE8"

                RotationAnimation on rotation {
                    from: 0
                    to: 360
                    duration: 60000
                    loops: Animation.Infinite
                    running: root.visible
                }
            }

            M3Shape {
                anchors.fill: parent
                anchors.margins: 2.5
                shape: M3Shapes.cookie9
                color: "#0E1019"

                RotationAnimation on rotation {
                    from: 0
                    to: 360
                    duration: 60000
                    loops: Animation.Infinite
                    running: root.visible
                }
            }
        }

        // Multilingual greeting transition

        Item {
            id: greetingBox
            width: canvas.stageW
            height: canvas.greetingHeight
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: startPillBtn.top
            anchors.bottomMargin: canvas.greetingGap

            Text {
                id: greetingText
                anchors.verticalCenter: parent.verticalCenter
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.horizontalCenterOffset: 0
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                text: root.greetings[root.greetingIdx]
                color: "#E3E8F8"
                font.pixelSize: canvas.greetingFontSize
                font.weight: Font.Normal
            }
        }

        // Full-width continue button

        Rectangle {
            id: startPillBtn
            width: canvas.stageW
            height: canvas.btnHeight
            radius: height / 2
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: canvas.bottomMargin
            color: startMouse.containsMouse ? "#5C90F5" : "#4B83F2"
            scale: startMouse.pressed ? 0.97 : 1.0

            Behavior on scale {
                NumberAnimation {
                    duration: Animations.expressiveFastSpatialDuration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Animations.expressiveFastSpatialCurve
                }
            }

            Text {
                anchors.centerIn: parent
                text: "→"
                color: "#091838"
                font.pixelSize: Math.round(canvas.btnHeight * 0.42)
                font.weight: Font.Medium
            }

            MouseArea {
                id: startMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.nextRequested()
            }
        }
    }
}
