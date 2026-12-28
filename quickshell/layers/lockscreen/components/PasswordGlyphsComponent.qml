// M3/PasswordGlyphsComponent.qml
import QtQuick
import "../../.."
import "../../../config"
import "../../../M3"

Item {
    id: root

    property int maxGlyphs: Properties.m3PasswordMaxGlyphs
    property real slotStep: Properties.pillHeight
    property color glyphColor: Colors.primary
    property bool hasError: false

    readonly property int count: activeGlyphCount
    property int activeGlyphCount: 0
    property int lastShapeIndex: -1

    // M3Shapes identifiers used by the password glyphs.
    readonly property var allowedShapes: [
        M3Shapes.pill,
        M3Shapes.diamond,
        M3Shapes.clover4,
        M3Shapes.pentagon,
        M3Shapes.sunny,
        M3Shapes.arrow
    ]

    ListModel {
        id: glyphModel
    }

    function nextShapeIndex() {
        const total = allowedShapes.length;
        if (total <= 1) return 0;
        let pick = Math.floor(Math.random() * total);
        if (pick === lastShapeIndex) {
            pick = (pick + 1) % total;
        }
        lastShapeIndex = pick;
        return pick;
    }

    function pushGlyph() {
        if (activeGlyphCount >= maxGlyphs) return;
        const idx = activeGlyphCount;
        activeGlyphCount += 1;
        glyphModel.append({
            "slotIndex": idx,
            "variant": nextShapeIndex(),
            "seed": idx * 0.65,
            "exiting": false
        });
    }

    function popGlyph(targetLength) {
        if (activeGlyphCount <= targetLength || activeGlyphCount <= 0) return;
        for (let i = glyphModel.count - 1; i >= 0; --i) {
            if (!glyphModel.get(i).exiting) {
                activeGlyphCount -= 1;
                glyphModel.setProperty(i, "exiting", true);
                break;
            }
        }
    }

    function clearAnimated() {
        activeGlyphCount = 0;
        for (let i = 0; i < glyphModel.count; ++i) {
            glyphModel.setProperty(i, "exiting", true);
        }
    }

    function resetImmediate() {
        activeGlyphCount = 0;
        glyphModel.clear();
    }

    function removeExitedGlyph(targetSlotIndex) {
        for (let i = 0; i < glyphModel.count; ++i) {
            const item = glyphModel.get(i);
            if (item.exiting && item.slotIndex === targetSlotIndex) {
                glyphModel.remove(i);
                break;
            }
        }
    }

    Repeater {
        model: glyphModel

        Item {
            id: glyphSlot
            required property int slotIndex
            required property int variant
            required property real seed
            required property bool exiting

            width: Properties.sys.grid.xxxl
            height: Properties.sys.grid.xxxl
            anchors.verticalCenter: parent.verticalCenter

            readonly property int effectiveTotal: Math.max(1, root.activeGlyphCount)
            readonly property real targetX: (root.width * 0.5)
                + ((slotIndex - (effectiveTotal - 1) * 0.5) * root.slotStep)
                - (width * 0.5)

            x: targetX

            Behavior on x {
                enabled: !glyphSlot.exiting
                NumberAnimation {
                    duration: Animations.expressiveFastSpatialDuration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Animations.expressiveFastSpatialCurve
                }
            }

            property real morphProgress: 0.0
            property real enterScale: Properties.m3PasswordEnterScale
            property real exitScale: 1.0
            property real enterRotation: 0.0
            property real breathScale: 1.0

            readonly property color activeColor: root.hasError ? Colors.error : root.glyphColor
            readonly property string activeShapeName: root.allowedShapes[variant % root.allowedShapes.length]

            scale: enterScale * breathScale * exitScale
            opacity: exiting ? Math.min(1.0, exitScale / 0.35) : 1.0

            onExitingChanged: {
                if (exiting) {
                    spawnAnim.stop();
                    ambientPulse.stop();
                    exitAnim.start();
                }
            }

            Component.onCompleted: {
                x = targetX;
                spawnAnim.start();
            }

            ParallelAnimation {
                id: spawnAnim

                NumberAnimation {
                    target: glyphSlot
                    property: "enterScale"
                    from: enterScale
                    to: 1.0
                    duration: 340
                    easing.type: Easing.OutBack
                    easing.overshoot: 2.1
                }

                NumberAnimation {
                    target: glyphSlot
                    property: "enterRotation"
                    from: enterRotation
                    to: 0.0
                    duration: 380
                    easing.type: Easing.OutBack
                    easing.overshoot: 1.4
                }

                SequentialAnimation {
                    PauseAnimation { duration: 240 }

                    NumberAnimation {
                        target: glyphSlot
                        property: "morphProgress"
                        from: 0.0
                        to: 1.0
                        duration: 320
                        easing.type: Easing.OutBack
                        easing.overshoot: 1.6
                    }

                    ScriptAction { script: ambientPulse.start() }
                }
            }

            NumberAnimation {
                id: exitAnim
                target: glyphSlot
                property: "exitScale"
                to: 0.0
                duration: 240
                easing.type: Easing.OutCubic
                onFinished: root.removeExitedGlyph(glyphSlot.slotIndex)
            }

            SequentialAnimation {
                id: ambientPulse
                loops: Animation.Infinite

                PauseAnimation { duration: Math.round(seed * 220) }

                NumberAnimation {
                    target: glyphSlot
                    property: "breathScale"
                    from: 1.0
                    to: 1.07
                    duration: 950
                    easing.type: Easing.InOutSine
                }

                NumberAnimation {
                    target: glyphSlot
                    property: "breathScale"
                    from: 1.07
                    to: 0.95
                    duration: 950
                    easing.type: Easing.InOutSine
                }

                NumberAnimation {
                    target: glyphSlot
                    property: "breathScale"
                    from: 0.95
                    to: 1.0
                    duration: 750
                    easing.type: Easing.InOutSine
                }
            }

            // Morph the selected shape into a circle.
            M3ShapeMorph {
                anchors.centerIn: parent
                width: Math.round(26 * Properties.displayScale) - (glyphSlot.morphProgress * 8)
                height: Math.round(26 * Properties.displayScale) - (glyphSlot.morphProgress * 8)
                rotation: glyphSlot.enterRotation
                fromShape: glyphSlot.activeShapeName
                toShape: M3Shapes.circle
                progress: glyphSlot.morphProgress
                color: glyphSlot.activeColor
            }
        }
    }
}
