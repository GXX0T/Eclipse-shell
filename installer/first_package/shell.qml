import QtQuick
import Quickshell
import "config"
import "services"
import "pages"

FloatingWindow {
    id: win

    title: "Eclipse Installer"
    implicitWidth: InstallerService.currentPage === "hyprland" ? 920 : 460
    Behavior on implicitWidth {
        NumberAnimation {
            duration: Animations.expressiveDefaultSpatialDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.expressiveDefaultSpatialCurve
        }
    }
    implicitHeight: 740
    minimumSize: Qt.size(implicitWidth, implicitHeight)
    maximumSize: Qt.size(implicitWidth, implicitHeight)
    color: Colors.surface

    Rectangle {
        anchors.fill: parent
        color: Colors.surface

        Loader {
            id: pageLoader
            anchors.fill: parent
            source: {
                switch (InstallerService.currentPage) {
                    case "welcome":   return "pages/WelcomeView.qml";
                    case "recover":   return "pages/RecoverView.qml";
                    case "backup":    return "pages/BackupView.qml";
                    case "languages": return "pages/LanguagesView.qml";
                    case "mode":      return "pages/ModeView.qml";
                    case "packages":  return "pages/PackagesView.qml";
                    case "apps":      return "pages/AppsView.qml";
                    case "dotfiles":  return "pages/DotfilesView.qml";
                    case "hyprland":  return "pages/HyprlandView.qml";
                    case "review":    return "pages/ReviewView.qml";
                    case "apply":     return "pages/ApplyView.qml";
                    default:          return "pages/WelcomeView.qml";
                }
            }


            onLoaded: {
                if (item) {
                    item.opacity = 0;
                    item.y = 14;
                    enterAnim.restart();
                }
            }

            ParallelAnimation {
                id: enterAnim
                NumberAnimation {
                    target: pageLoader.item
                    property: "opacity"
                    from: 0.0
                    to: 1.0
                    duration: Animations.expressiveDefaultEffectsDuration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Animations.expressiveDefaultEffectsCurve
                }
                NumberAnimation {
                    target: pageLoader.item
                    property: "y"
                    from: 14
                    to: 0
                    duration: Animations.expressiveDefaultSpatialDuration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Animations.expressiveDefaultSpatialCurve
                }
            }
        }
    }
}
