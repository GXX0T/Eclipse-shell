// Colors.qml

pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "config"

Singleton {
    id: root

    property var data: {
        try {
            return JSON.parse(colorFile.text());
        } catch (e) {
            return ( {}
            );
        }
    }

    FileView {
        id: colorFile
        path: Qt.resolvedUrl("colors.json")
        blockLoading: true
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                root.data = JSON.parse(colorFile.text());
            } catch (e) {
                root.data = {};
            }
        }
    }

    // Primary

    property color primary: data.primary ?? "#ffb4ab"
    property color primaryOn: data.primaryOn ?? "#690005"
    property color primaryContainer: data.primaryContainer ?? "#93000a"
    property color primaryContainerOn: data.primaryContainerOn ?? "#ffdad6"

    // Secondary

    property color secondary: data.secondary ?? "#e7bdb8"
    property color secondaryOn: data.secondaryOn ?? "#442926"
    property color secondaryContainer: data.secondaryContainer ?? "#5d3f3c"
    property color secondaryContainerOn: data.secondaryContainerOn ?? "#ffdad6"

    // Tertiary

    property color tertiary: data.tertiary ?? "#e0c38c"
    property color tertiaryOn: data.tertiaryOn ?? "#3f2e04"
    property color tertiaryContainer: data.tertiaryContainer ?? "#574419"
    property color tertiaryContainerOn: data.tertiaryContainerOn ?? "#fde0a6"

    // Surfaces & Backgrounds

    property color background: data.background ?? "#1a1110"
    property color backgroundOn: data.backgroundOn ?? "#f1dfdd"
    property color surface: data.surface ?? "#1a1110"
    property color surfaceOn: data.surfaceOn ?? "#f1dfdd"
    property color surfaceVariant: data.surfaceVariant ?? "#534341"
    property color surfaceVariantOn: data.surfaceVariantOn ?? "#d8c2bf"
    property color surfaceContainerLowest: data.surfaceContainerLowest ?? "#140c0b"
    property color surfaceContainerLow: data.surfaceContainerLow ?? "#231918"
    property color surfaceContainer: data.surfaceContainer ?? "#271d1c"
    property color surfaceContainerHigh: data.surfaceContainerHigh ?? "#322827"
    property color surfaceContainerHighest: data.surfaceContainerHighest ?? "#3d3231"

    // Outlines & Errors

    property color outline: data.outline ?? "#a08c8a"
    property color outlineVariant: data.outlineVariant ?? "#534341"
    property color error: data.error ?? "#ffb4ab"
    property color errorOn: data.errorOn ?? "#690005"
    property color errorContainer: data.errorContainer ?? "#93000a"
    property color errorContainerOn: data.errorContainerOn ?? "#ffdad6"

    // Inverse & Utility

    property color inverseSurface: data.inverseSurface ?? "#f1dfdd"
    property color inverseSurfaceOn: data.inverseSurfaceOn ?? "#392e2d"
    property color inversePrimary: data.inversePrimary ?? "#904a43"
    property color scrim: data.scrim ?? "#000000"
    property color shadow: data.shadow ?? "#000000"


    // Smooth Global Color Transitions
    
    Behavior on primary { ColorAnimation { duration: Animations.themeEffectsDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: Animations.themeEffectsCurve } }
    Behavior on primaryOn { ColorAnimation { duration: Animations.themeEffectsDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: Animations.themeEffectsCurve } }
    Behavior on primaryContainer { ColorAnimation { duration: Animations.themeEffectsDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: Animations.themeEffectsCurve } }
    Behavior on primaryContainerOn { ColorAnimation { duration: Animations.themeEffectsDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: Animations.themeEffectsCurve } }

    Behavior on secondary { ColorAnimation { duration: Animations.themeEffectsDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: Animations.themeEffectsCurve } }
    Behavior on secondaryOn { ColorAnimation { duration: Animations.themeEffectsDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: Animations.themeEffectsCurve } }
    Behavior on secondaryContainer { ColorAnimation { duration: Animations.themeEffectsDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: Animations.themeEffectsCurve } }
    Behavior on secondaryContainerOn { ColorAnimation { duration: Animations.themeEffectsDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: Animations.themeEffectsCurve } }

    Behavior on tertiary { ColorAnimation { duration: Animations.themeEffectsDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: Animations.themeEffectsCurve } }
    Behavior on tertiaryOn { ColorAnimation { duration: Animations.themeEffectsDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: Animations.themeEffectsCurve } }
    Behavior on tertiaryContainer { ColorAnimation { duration: Animations.themeEffectsDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: Animations.themeEffectsCurve } }
    Behavior on tertiaryContainerOn { ColorAnimation { duration: Animations.themeEffectsDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: Animations.themeEffectsCurve } }

    Behavior on background { ColorAnimation { duration: Animations.themeEffectsDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: Animations.themeEffectsCurve } }
    Behavior on backgroundOn { ColorAnimation { duration: Animations.themeEffectsDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: Animations.themeEffectsCurve } }
    Behavior on surface { ColorAnimation { duration: Animations.themeEffectsDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: Animations.themeEffectsCurve } }
    Behavior on surfaceOn { ColorAnimation { duration: Animations.themeEffectsDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: Animations.themeEffectsCurve } }
    Behavior on surfaceVariant { ColorAnimation { duration: Animations.themeEffectsDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: Animations.themeEffectsCurve } }
    Behavior on surfaceVariantOn { ColorAnimation { duration: Animations.themeEffectsDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: Animations.themeEffectsCurve } }

    Behavior on surfaceContainerLowest { ColorAnimation { duration: Animations.themeEffectsDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: Animations.themeEffectsCurve } }
    Behavior on surfaceContainerLow { ColorAnimation { duration: Animations.themeEffectsDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: Animations.themeEffectsCurve } }
    Behavior on surfaceContainer { ColorAnimation { duration: Animations.themeEffectsDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: Animations.themeEffectsCurve } }
    Behavior on surfaceContainerHigh { ColorAnimation { duration: Animations.themeEffectsDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: Animations.themeEffectsCurve } }
    Behavior on surfaceContainerHighest { ColorAnimation { duration: Animations.themeEffectsDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: Animations.themeEffectsCurve } }

    Behavior on outline { ColorAnimation { duration: Animations.themeEffectsDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: Animations.themeEffectsCurve } }
    Behavior on outlineVariant { ColorAnimation { duration: Animations.themeEffectsDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: Animations.themeEffectsCurve } }
    Behavior on error { ColorAnimation { duration: Animations.themeEffectsDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: Animations.themeEffectsCurve } }
    Behavior on errorOn { ColorAnimation { duration: Animations.themeEffectsDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: Animations.themeEffectsCurve } }
    Behavior on errorContainer { ColorAnimation { duration: Animations.themeEffectsDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: Animations.themeEffectsCurve } }
    Behavior on errorContainerOn { ColorAnimation { duration: Animations.themeEffectsDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: Animations.themeEffectsCurve } }

    Behavior on inverseSurface { ColorAnimation { duration: Animations.themeEffectsDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: Animations.themeEffectsCurve } }
    Behavior on inverseSurfaceOn { ColorAnimation { duration: Animations.themeEffectsDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: Animations.themeEffectsCurve } }
    Behavior on inversePrimary { ColorAnimation { duration: Animations.themeEffectsDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: Animations.themeEffectsCurve } }
    Behavior on scrim { ColorAnimation { duration: Animations.themeEffectsDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: Animations.themeEffectsCurve } }
    Behavior on shadow { ColorAnimation { duration: Animations.themeEffectsDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: Animations.themeEffectsCurve } }

}
