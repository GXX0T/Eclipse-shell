pragma Singleton
import QtQuick

QtObject {
    readonly property int pillHeight: 52
    readonly property int popupWidth: 460
    readonly property int popupPadding: 24
    readonly property int popupListMaxVisible: 6
    readonly property int popupListSpacing: 4
    readonly property int popupItemHeight: 64
    readonly property int popupItemOuterRadius: 24
    readonly property int popupItemInnerRadius: 6
    readonly property int popupItemBadgeSize: 40
    readonly property int popupItemPadding: 16
    readonly property int popupIconSize: 20
    readonly property int unionSpacing: 4
    readonly property int unionPadding: 4
    readonly property int unionMargin: 12

    readonly property int switchWidth: 52
    readonly property int switchHeight: 32
    readonly property int switchHandleOn: 24
    readonly property int switchHandleOff: 16

    readonly property int m3TextFieldWidth: 360
    readonly property int m3TextFieldHeight: 56

    readonly property int m3GlobalLoadingWidth: 168
    readonly property int m3GlobalLoadingHeight: 168
    readonly property real m3GlobalLoadingOvalRx: 26
    readonly property real m3GlobalLoadingOvalRy: 18
    readonly property real m3GlobalLoadingTiltDeg: -18

    readonly property int m3LoadingIndicatorSize: 56
    readonly property int m3CircularProgressSize: 36
    readonly property real m3CircularProgressStrokeWidth: 3.5
    readonly property real m3CircularProgressArcSweep: 120

    readonly property real m3LinearProgressImplicitWidth: 240
    readonly property real m3LinearProgressIndicatorImplicitWidth: 240
    readonly property int m3LinearProgressCycleDuration: 1500
    readonly property real m3ProgressBarImplicitWidth: 240
    readonly property real m3ProgressBarImplicitHeight: 18

    readonly property int m3RadioButtonImplicitWidth: 40
    readonly property int m3RadioButtonImplicitHeight: 40
    readonly property int m3HeroButtonWidth: 64
    readonly property int m3HeroButtonHeight: 52
    readonly property int m3HeroButtonRadius: 26

    readonly property int m3SubPageSlideDistance: 28
    readonly property real displayScale: 1.0
    readonly property real fontScale: 1.0
    readonly property int radius: pillHeight / 2

    readonly property int fontDisplaySmall: 34
    readonly property int fontHeadlineMedium: 28
    readonly property int fontTitleLarge: 22
    readonly property int fontTitleMedium: 16
    readonly property int fontBodyMedium: 15
    readonly property int fontBodySmall: 13
    readonly property int fontLabelLarge: 14
    readonly property int fontLabelSmall: 13

    readonly property QtObject sys: QtObject {
        readonly property QtObject grid: QtObject {
            readonly property int micro: 2
            readonly property int xs: 4
            readonly property int sm: 8
            readonly property int md: 12
            readonly property int lg: 16
            readonly property int unit20: 20
            readonly property int xl: 24
            readonly property int xxl: 28
            readonly property int unit28: 28
            readonly property int unit32: 32
            readonly property int unit64: 64
        }
        readonly property QtObject shape: QtObject {
            readonly property int extraSmall: 4
            readonly property int small: 8
            readonly property int medium: 12
            readonly property int large: 16
            readonly property int extraLarge: 28
        }
    }
}
