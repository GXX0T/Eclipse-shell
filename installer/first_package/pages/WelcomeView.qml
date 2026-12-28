import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import "../config"
import "../components"
import "../services"

Item {
    id: root

    property string pendingTargetPage: ""
    property bool transitioningOut: false

    function startExitTo(targetPage) {
        if (transitioningOut) return;
        pendingTargetPage = targetPage;
        transitioningOut = true;
        exitTransition.start();
    }

    SequentialAnimation {
        id: exitTransition

        // 1. Gentle anticipation squeeze + fade out logo & text chrome
        ParallelAnimation {
            NumberAnimation {
                target: badgeShape
                property: "scale"
                to: 0.92
                duration: 180
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveDefaultSpatialCurve
            }
            NumberAnimation {
                target: logoHolder
                property: "opacity"
                to: 0.0
                duration: 200
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveDefaultEffectsCurve
            }
            NumberAnimation {
                target: headerCol
                property: "opacity"
                to: 0.0
                duration: 240
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveDefaultEffectsCurve
            }
            NumberAnimation {
                target: headerCol
                property: "y"
                to: headerCol.y - 16
                duration: 260
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveDefaultSpatialCurve
            }
            NumberAnimation {
                target: footerCol
                property: "opacity"
                to: 0.0
                duration: 220
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveDefaultEffectsCurve
            }
            NumberAnimation {
                target: footerCol
                property: "y"
                to: footerCol.y + 20
                duration: 260
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveDefaultSpatialCurve
            }
        }

        // 2. Slow, smooth M3 Expressive bloom of the blue scalloped shape alone
        ParallelAnimation {
            NumberAnimation {
                target: badgeShape
                property: "scale"
                to: 6.4
                duration: 620
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveSlowSpatialCurve
            }
            NumberAnimation {
                target: badgeShape
                property: "rotation"
                from: badgeShape.rotation
                to: badgeShape.rotation + 55
                duration: 620
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveSlowSpatialCurve
            }
            SequentialAnimation {
                PauseAnimation { duration: 240 }
                NumberAnimation {
                    target: badgeShape
                    property: "opacity"
                    to: 0.0
                    duration: 380
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Animations.expressiveSlowEffectsCurve
                }
            }
        }

        ScriptAction {
            script: {
                if (root.pendingTargetPage === "recover") {
                    InstallerService.refreshBackups();
                }
                InstallerService.navigateTo(root.pendingTargetPage);
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Properties.sys.grid.xl
        spacing: Properties.sys.grid.lg

        // Passive Dry Run indicator (only visible when launched with --dry-run / ECLIPSE_DRY_RUN=1)
        RowLayout {
            Layout.fillWidth: true
            visible: InstallerService.dryRun
            opacity: root.transitioningOut ? 0.0 : 1.0
            Behavior on opacity { NumberAnimation { duration: 150 } }

            Item { Layout.fillWidth: true }

            Rectangle {
                implicitWidth: dryBadgeText.implicitWidth + 20
                implicitHeight: 28
                radius: 14
                color: Colors.tertiaryContainer

                Text {
                    id: dryBadgeText
                    anchors.centerIn: parent
                    text: "DRY RUN"
                    color: Colors.tertiaryContainerOn
                    font.pixelSize: 11
                    font.weight: Font.Bold
                    font.letterSpacing: 0.6
                }
            }
        }

        // Bold Left-Aligned OOBE Headline & Subtitle
        ColumnLayout {
            id: headerCol
            Layout.fillWidth: true
            Layout.topMargin: InstallerService.dryRun ? Properties.sys.grid.xs : Properties.sys.grid.xl
            spacing: Properties.sys.grid.md

            Text {
                Layout.fillWidth: true
                text: "Welcome to\nEclipse Shell"
                color: Colors.surfaceOn
                font.pixelSize: Properties.fontDisplaySmall
                font.weight: Font.DemiBold
                lineHeight: 1.12
                wrapMode: Text.WordWrap
            }

            Text {
                Layout.fillWidth: true
                text: "Set up your Hyprland workspace, Material You theming, and dotfiles—or restore an existing snapshot."
                color: Colors.surfaceVariantOn
                font.pixelSize: Properties.fontBodyMedium
                lineHeight: 1.35
                wrapMode: Text.WordWrap
            }
        }

        // Centerpiece: Blue Scalloped Shape + Independent Eclipse Logo
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            M3Shape {
                id: badgeShape
                anchors.centerIn: parent
                width: 184
                height: 184
                transformOrigin: Item.Center
                shape: M3Shapes.cookie4
                color: Colors.primaryContainer

                RotationAnimation on rotation {
                    running: !root.transitioningOut
                    from: 0
                    to: 360
                    duration: 42000
                    loops: Animation.Infinite
                }
            }

            Item {
                id: logoHolder
                anchors.centerIn: parent
                width: 72
                height: 72

                Image {
                    id: welcomeLogoSvg
                    anchors.fill: parent
                    visible: false
                    sourceSize: Qt.size(144, 144)
                    source: Qt.resolvedUrl("../icons/logo.svg")
                }

                MultiEffect {
                    anchors.fill: parent
                    source: welcomeLogoSvg
                    visible: welcomeLogoSvg.status === Image.Ready
                    autoPaddingEnabled: false
                    colorization: 1.0
                    colorizationColor: Colors.primaryContainerOn
                }
            }
        }

        // Bottom Stacked Full-Width Pill Buttons
        ColumnLayout {
            id: footerCol
            Layout.fillWidth: true
            spacing: Properties.sys.grid.md

            M3PillButton {
                Layout.fillWidth: true
                text: "Continue"
                variant: "filled"
                blocked: root.transitioningOut
                onClicked: root.startExitTo("backup")
            }

            M3PillButton {
                Layout.fillWidth: true
                text: InstallerService.availableBackups.length > 0
                    ? ("Recover from backup (" + InstallerService.availableBackups.length + ")")
                    : "Recover from backup"
                variant: "outlined"
                blocked: root.transitioningOut
                onClicked: root.startExitTo("recover")
            }
        }
    }
}
