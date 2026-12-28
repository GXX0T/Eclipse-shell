// M3/M3GlobalLoading.qml
import QtQuick
import ".."
import "../config"

Item {
    id: loaderRoot

    property bool running: true
    property real scaleFactor: 1.0

    implicitWidth: Properties.m3GlobalLoadingWidth * scaleFactor
    implicitHeight: Properties.m3GlobalLoadingHeight * scaleFactor

    // 2-orbit master phase (0 .. 4*PI)
    property real phase: 0.0
    NumberAnimation on phase {
        running: loaderRoot.running
        from: 0.0
        to: Math.PI * 4.0
        duration: 11200
        loops: Animation.Infinite
    }

    // Continuous uniform oval path tilted slightly right (single deg -> rad conversion)
    readonly property real ovalCos: Math.cos(phase)
    readonly property real ovalSin: Math.sin(phase)
    readonly property real ovalRx: Properties.m3GlobalLoadingOvalRx
    readonly property real ovalRy: Properties.m3GlobalLoadingOvalRy
    readonly property real tiltRad: Properties.m3GlobalLoadingTiltDeg * Math.PI / 180.0
    readonly property real rawOvalX: ovalCos * ovalRx
    readonly property real rawOvalY: ovalSin * ovalRy
    readonly property real tiltedOvalX: rawOvalX * Math.cos(tiltRad) - rawOvalY * Math.sin(tiltRad)
    readonly property real tiltedOvalY: rawOvalX * Math.sin(tiltRad) + rawOvalY * Math.cos(tiltRad)

    // Smooth "uh nuh uh" window centered once per orbit (wrapped to -PI .. PI around PI)
    readonly property real distFromNoo: Math.abs(Math.atan2(Math.sin(phase - Math.PI), Math.cos(phase - Math.PI)))
    readonly property real nooT: Math.max(0.0, 1.0 - distFromNoo / (Math.PI * 0.55))
    readonly property real nooWindow: nooT * nooT * (3.0 - 2.0 * nooT)

    // Clockwise spin with gentle sinusoidal easing ("smoother-slower" feel) + "uh nuh uh" tilt shake
    readonly property real burstBaseSpin: ((phase - Math.sin(phase * 0.5) * 0.65) * 180.0 / Math.PI)
    readonly property real nooShakeAngle: nooWindow * Math.sin((phase - Math.PI) * 3.5) * 28.0

    // Subtle, quirky pivot/position drift for the clover so its rotation feels slightly off-center
    readonly property real cookiePivotOffsetX: Math.sin(phase * 1.5) * 4.5
    readonly property real cookiePivotOffsetY: Math.cos(phase * 0.5 + 0.7) * 3.5

    // Smooth periodic slowdown for the deep accent circle orbiting the coral contour
    readonly property real circleOrbitAngle: phase - 0.35 * Math.sin(phase * 2.0)

    // Smooth sinusoidal drift and pendulum rocking angle for the bottom pill
    readonly property real pillDrift: (1.0 - Math.cos(phase)) * 0.5
    readonly property real pillRockAngle: -20.0 + Math.sin(phase * 2.0) * 38.0

    Item {
        anchors.centerIn: parent
        width: 230
        height: 220
        scale: loaderRoot.scaleFactor
        rotation: Math.sin(loaderRoot.phase) * 3.5

        // Large 4-sided cookie / clover on top-right (clockwise spin + subtle shifting pivot/wander)
        M3Shape {
            shape: M3Shapes.cookie4
            width: 114
            height: 114
            x: 92 + loaderRoot.cookiePivotOffsetX
            y: 44 + loaderRoot.cookiePivotOffsetY
            transformOrigin: Item.Center
            color: Colors.primary
            scale: 1.0 + Math.sin(loaderRoot.phase * 2.0) * 0.045
            rotation: loaderRoot.phase * 180.0 / Math.PI + Math.sin(loaderRoot.phase * 1.5) * 4.0
        }

        // Soft-burst on left (full oval path + clockwise spin + softer "uh nuh uh" shake)
        M3Shape {
            shape: M3Shapes.softBurst
            width: 80
            height: 80
            x: 24 + loaderRoot.tiltedOvalX
            y: 66 + loaderRoot.tiltedOvalY
            color: Colors.primaryContainer
            scale: 1.0 + loaderRoot.nooWindow * 0.07
            rotation: loaderRoot.burstBaseSpin + loaderRoot.nooShakeAngle
        }

        // Deep accent circle arcing along the upper-left curve of the coral cookie
        M3Shape {
            shape: M3Shapes.circle
            width: 42
            height: 42
            x: 84 + Math.cos(loaderRoot.circleOrbitAngle) * 22.0
            y: 42 + Math.sin(loaderRoot.circleOrbitAngle) * 22.0
            color: Qt.darker(Colors.primary, 2.2)
            scale: 1.0 + Math.cos(loaderRoot.phase * 2.0) * 0.06
        }

        // Pill at bottom (slightly larger + pendulum rock + smooth right-to-left & downward glide)
        M3Shape {
            shape: M3Shapes.pill
            width: 78
            height: 46
            x: 75 - loaderRoot.pillDrift * 22.0
            y: 134 + loaderRoot.pillDrift * 9.0
            color: Colors.secondaryContainer
            scale: 1.0 + Math.sin(loaderRoot.phase * 2.0 + 1.4) * 0.05
            rotation: loaderRoot.pillRockAngle
        }
    }
}