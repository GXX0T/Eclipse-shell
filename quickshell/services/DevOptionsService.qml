// services/DevOptionsService.qml
pragma Singleton
import QtQuick
import Quickshell
import "../config"

Singleton {
    id: root

    // Developer options visibility & unlock state (session-only -> hidden on reboot)
    property bool devOptionsUnlocked: false

    // Dev options features (persisted in Config/shell.json so changes stay)
    property bool showNavigationMode: Config.adapter?.devShowNavigationMode ?? false
    property bool showDisplaySlider: Config.adapter?.devShowDisplaySlider ?? false
    property bool showAccessibility: Config.adapter?.devShowAccessibility ?? false
    property bool disableOpacity: Config.adapter?.devDisableOpacity ?? false

    onShowNavigationModeChanged: {
        if (Config.adapter && Config.adapter.devShowNavigationMode !== showNavigationMode) {
            Config.adapter.devShowNavigationMode = showNavigationMode;
            Config.save();
        }
    }

    onShowDisplaySliderChanged: {
        if (Config.adapter && Config.adapter.devShowDisplaySlider !== showDisplaySlider) {
            Config.adapter.devShowDisplaySlider = showDisplaySlider;
            Config.save();
        }
    }

    onShowAccessibilityChanged: {
        if (Config.adapter && Config.adapter.devShowAccessibility !== showAccessibility) {
            Config.adapter.devShowAccessibility = showAccessibility;
            Config.save();
        }
    }

    onDisableOpacityChanged: {
        if (Config.adapter && Config.adapter.devDisableOpacity !== disableOpacity) {
            Config.adapter.devDisableOpacity = disableOpacity;
            Config.save();
        }
    }

    Connections {
        target: Config.adapter
        function onDevShowNavigationModeChanged() {
            root.showNavigationMode = Config.adapter.devShowNavigationMode ?? false;
        }
        function onDevShowDisplaySliderChanged() {
            root.showDisplaySlider = Config.adapter.devShowDisplaySlider ?? false;
        }
        function onDevShowAccessibilityChanged() {
            root.showAccessibility = Config.adapter.devShowAccessibility ?? false;
        }
        function onDevDisableOpacityChanged() {
            root.disableOpacity = Config.adapter.devDisableOpacity ?? false;
        }
    }

    // 7 taps tracker
    property int tapCount: 0
    property bool cooldownActive: false

    Timer {
        id: tapResetTimer
        interval: 2000
        repeat: false
        onTriggered: {
            root.tapCount = 0;
        }
    }

    Timer {
        id: cooldownTimer
        interval: 3500
        repeat: false
        onTriggered: {
            root.cooldownActive = false;
        }
    }

    function registerBuildNumberTap() {
        if (devOptionsUnlocked) {
            if (!cooldownActive) {
                cooldownActive = true;
                cooldownTimer.restart();
                Quickshell.execDetached(["notify-send", "-a", "Settings", "Developer options", "You are already a developer!"]);
            }
            return;
        }

        tapCount += 1;
        tapResetTimer.restart();

        if (tapCount >= 7) {
            tapCount = 0;
            devOptionsUnlocked = true;
            Quickshell.execDetached([
                "notify-send",
                "-a", "Settings",
                "Developer options",
                "You are now a developer!"
            ]);
        }
    }
}


