pragma Singleton
import QtQuick
import Quickshell

Singleton {
    //  Material 3 Expressive Spatial (Position, Scale, Size, Popups, Swipe)

    readonly property int expressiveFastSpatialDuration: 350
    readonly property var expressiveFastSpatialCurve: [0.42, 1.67, 0.21, 0.90, 1.0, 1.0]

    readonly property int expressiveDefaultSpatialDuration: 500
    readonly property var expressiveDefaultSpatialCurve: [0.38, 1.21, 0.22, 1.00, 1.0, 1.0]

    readonly property int expressiveSlowSpatialDuration: 650
    readonly property var expressiveSlowSpatialCurve: [0.39, 1.29, 0.35, 0.98, 1.0, 1.0]

    // Material 3 Expressive Effects (Opacity, Color, Ripple, Hover)

    readonly property int expressiveFastEffectsDuration: 150
    readonly property var expressiveFastEffectsCurve: [0.31, 0.94, 0.34, 1.00, 1.0, 1.0]

    readonly property int expressiveDefaultEffectsDuration: 200
    readonly property var expressiveDefaultEffectsCurve: [0.34, 0.80, 0.34, 1.00, 1.0, 1.0]

    readonly property int expressiveSlowEffectsDuration: 300
    readonly property var expressiveSlowEffectsCurve: [0.34, 0.88, 0.34, 1.00, 1.0, 1.0]

    // Material 3 Standard Spatial (Subtle UI shifts without heavy bounce)

    readonly property int standardFastSpatialDuration: 350
    readonly property var standardFastSpatialCurve: [0.27, 1.06, 0.18, 1.00, 1.0, 1.0]

    readonly property int standardDefaultSpatialDuration: 500
    readonly property var standardDefaultSpatialCurve: [0.27, 1.06, 0.18, 1.00, 1.0, 1.0]

    readonly property int standardSlowSpatialDuration: 750
    readonly property var standardSlowSpatialCurve: [0.27, 1.06, 0.18, 1.00, 1.0, 1.0]

    // Material 3 Standard Effects

    readonly property int standardFastEffectsDuration: 150
    readonly property var standardFastEffectsCurve: [0.31, 0.94, 0.34, 1.00, 1.0, 1.0]

    readonly property int standardDefaultEffectsDuration: 200
    readonly property var standardDefaultEffectsCurve: [0.34, 0.80, 0.34, 1.00, 1.0, 1.0]

    readonly property int standardSlowEffectsDuration: 300
    readonly property var standardSlowEffectsCurve: [0.34, 0.88, 0.34, 1.00, 1.0, 1.0]

    // Snappy Micro-Controls (Switches, Toggles, Small Indicators)

    readonly property int snappySpatialDuration: 180
    readonly property var snappySpatialCurve: [0.34, 1.32, 0.24, 1.00, 1.0, 1.0]

    // Theme / Matugen Palette Crossfade

    readonly property int themeEffectsDuration: 250
    readonly property var themeEffectsCurve: [0.34, 0.88, 0.34, 1.00, 1.0, 1.0]

}
