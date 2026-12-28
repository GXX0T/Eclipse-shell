// layers/lockscreen/LockScreen.qml

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../.."
import "../../config"
import "../../services"
import "../../widgets"

Item {
    id: root

    function isVideo(path) {
        if (!path) return false;
        const lower = path.toLowerCase();
        return lower.endsWith(".mp4") || lower.endsWith(".webm") || lower.endsWith(".mkv") || lower.endsWith(".mov");
    }

    function toFileUrl(path) {
        if (!path) return "";
        return path.startsWith("file://") ? path : ("file://" + path);
    }

    readonly property string rawWallpaperPath: {
        const p = WallpaperService.currentWallpaper || "";
        return p.startsWith("file://") ? p.slice(7) : p;
    }

    readonly property bool videoWallpaper: isVideo(rawWallpaperPath)
    property string cachedVideoFrameUrl: ""

    function updateLockWallpaper() {
        const path = root.rawWallpaperPath;
        if (!path || !root.videoWallpaper) {
            root.cachedVideoFrameUrl = "";
            return;
        }
        frameExtractProc.running = false;
        frameExtractProc.videoPath = path;
        Qt.callLater(() => {
            if (frameExtractProc.videoPath !== "") {
                frameExtractProc.running = true;
            }
        });
    }

    onRawWallpaperPathChanged: updateLockWallpaper()
    Component.onCompleted: updateLockWallpaper()

    Process {
        id: frameExtractProc
        property string videoPath: ""
        command: [
            "sh", "-c",
            "hash=$(printf '%s' \"$1\" | md5sum | cut -d' ' -f1); " +
            "dest=\"/tmp/qs_lock_${hash}.jpg\"; " +
            "if [ ! -s \"$dest\" ]; then " +
            "  ffmpeg -loglevel error -y -i \"$1\" -vframes 1 -q:v 2 \"$dest\" || exit 1; " +
            "fi; " +
            "printf '%s\\n' \"$dest\"",
            "sh", frameExtractProc.videoPath
        ]
        stdout: SplitParser {
            onRead: (data) => {
                const out = data.trim();
                if (out !== "" && frameExtractProc.videoPath === root.rawWallpaperPath) {
                    root.cachedVideoFrameUrl = "file://" + out;
                }
            }
        }
    }

    readonly property string resolvedLockImage: {
        if (root.videoWallpaper) return root.cachedVideoFrameUrl;
        return root.toFileUrl(root.rawWallpaperPath);
    }

    Image {
        width: Math.round(1 * Properties.displayScale)
        height: Math.round(1 * Properties.displayScale)
        opacity: 0
        source: root.resolvedLockImage
        asynchronous: false
        cache: true
    }

    WlSessionLock {
        id: sessionLock
        locked: LockService.locked

        WlSessionLockSurface {
            id: lockSurface
            color: "transparent"

            property bool inputRevealed: false
            property real dragProgress: 0.0
            property real revealValue: 0.0
            property bool isDragging: false
            property string currentPassword: ""
            property real shakeOffset: 0
            property var pendingUnlockNotif: null

            // AOD state

            property bool aodActive: false
            property real aodProgress: aodActive ? 1.0 : 0.0
            property real aodShiftX: 0
            property real aodShiftY: 0
            readonly property bool isBlackoutAod: DisplayService.aodMode === "blackout"
            readonly property real clampedReveal: Math.max(0.0, Math.min(1.0, revealValue))

            property string formattedTime: Qt.formatTime(new Date(), "HH:mm")
            property string formattedDate: Qt.formatDate(new Date(), "dddd, MMM d")

            Behavior on aodProgress {
                NumberAnimation {
                    duration: lockSurface.aodActive ? 900 : 280
                    easing.type: lockSurface.aodActive ? Easing.InOutCubic : Easing.OutCubic
                }
            }

            function _launchNotifTarget(entry) {
                if (!entry) return;
                const defAct = entry.defaultAction;
                const acts = entry.actions || [];
                if (defAct && typeof defAct.invoke === "function") {
                    defAct.invoke();
                } else if (acts.length > 0 && typeof acts[0].invoke === "function") {
                    acts[0].invoke();
                } else {
                    const bodyText = entry.body || "";
                    const fileMatch = bodyText.match(/(\/[^\s"'<>]+\.(?:png|jpg|jpeg|webp|mp4|mkv))/i);
 if (fileMatch && fileMatch.length > 1) {
                        Quickshell.execDetached(["xdg-open", fileMatch[1]]);
                        } else {
                            TrayFocusService.focusByAppName(entry.appName);
                        }
                        }
                        NotificationService.dismissFromShade(entry.id);
                        }

                        function wakeFromAod() {
                            if (aodActive) {
                                aodActive = false;
                                aodShiftX = 0;
                                aodShiftY = 0;
                            }
                            if (LockService.locked && DisplayService.alwaysOnDisplay && !inputRevealed) {
                                aodIdleTimer.restart();
                            } else {
                                aodIdleTimer.stop();
                            }
                        }

                        Timer {
                            id: aodIdleTimer
                            interval: 5 * 60 * 1000
                            repeat: false
                            running: LockService.locked && DisplayService.alwaysOnDisplay && !lockSurface.inputRevealed && !lockSurface.isDragging && !lockSurface.aodActive
                            onTriggered: {
                                if (LockService.locked && DisplayService.alwaysOnDisplay && !lockSurface.inputRevealed) {
                                    lockSurface.aodActive = true;
                                }
                            }
                        }

                        Timer {
                            interval: 60000
                            repeat: true
                            running: lockSurface.aodActive && lockSurface.isBlackoutAod
                            onTriggered: {
                                lockSurface.aodShiftX = (Math.random() * 16) - 8;
                                lockSurface.aodShiftY = (Math.random() * 16) - 8;
                            }
                        }

                        function rubberBand(v) {
                            if (v > 1.0) return 1.0 + Math.tanh((v - 1.0) * 2.5) * 0.08;
                            if (v < 0.0) return -Math.tanh((-v) * 2.5) * 0.06;
                            return v;
                        }

                        NumberAnimation {
                            id: snapAnim
                            target: lockSurface
                            property: "revealValue"
                            duration: Animations.expressiveFastSpatialDuration
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Animations.expressiveFastSpatialCurve
                        }

                        SequentialAnimation {
                            id: shakeAnim

                            NumberAnimation {
                                target: lockSurface;
                                property: "shakeOffset";
                                to: -14;
                                duration: 55;
                                easing.type: Easing.OutQuad
                            }

                            NumberAnimation {
                                target: lockSurface;
                                property: "shakeOffset";
                                to: 14;
                                duration: 75;
                                easing.type: Easing.InOutQuad
                            }

                            NumberAnimation {
                                target: lockSurface;
                                property: "shakeOffset";
                                to: -10;
                                duration: 70;
                                easing.type: Easing.InOutQuad
                            }

                            NumberAnimation {
                                target: lockSurface;
                                property: "shakeOffset";
                                to: 10;
                                duration: 70;
                                easing.type: Easing.InOutQuad
                            }

                            NumberAnimation {
                                target: lockSurface;
                                property: "shakeOffset";
                                to: -5;
                                duration: 60;
                                easing.type: Easing.InOutQuad
                            }

                            NumberAnimation {
                                target: lockSurface;
                                property: "shakeOffset";
                                to: 5;
                                duration: 60;
                                easing.type: Easing.InOutQuad
                            }

                            NumberAnimation {
                                target: lockSurface;
                                property: "shakeOffset";
                                to: 0;
                                duration: 55;
                                easing.type: Easing.OutQuad
                            }

                            ScriptAction {
                                script: {
                                    lockSurface.currentPassword = "";
                                    authStage.glyphStage.clearAnimated();
                                    keySink.forceActiveFocus();
                                }
                            }
                        }

                        function triggerErrorFeedback() {
                            lockSurface.currentPassword = "";
                            if (authStage.glyphStage.count === 0) {
                                authStage.glyphStage.pushGlyph();
                            }
                            if (!shakeAnim.running) {
                                shakeAnim.restart();
                            }
                            keySink.forceActiveFocus();
                        }

                        function animateRevealTo(targetVal) {
                            isDragging = false;
                            snapAnim.stop();
                            snapAnim.to = targetVal;
                            snapAnim.start();
                        }

                        function appendChar(ch) {
                            if (LockService.authenticating) return;
                            wakeFromAod();
                            if (!inputRevealed) revealInput();
                            if (shakeAnim.running) {
                                shakeAnim.stop();
                                shakeOffset = 0;
                                authStage.glyphStage.resetImmediate();
                            }
                            if (LockService.errorMessage !== "") LockService.errorMessage = "";
                            currentPassword += ch;
                            authStage.glyphStage.pushGlyph();
                        }

                        function eraseChar(clearAll) {
                            if (LockService.authenticating) return;
                            wakeFromAod();
                            if (shakeAnim.running) {
                                shakeAnim.stop();
                                shakeOffset = 0;
                                authStage.glyphStage.resetImmediate();
                                currentPassword = "";
                                LockService.errorMessage = "";
                                return;
                            }
                            if (LockService.errorMessage !== "") LockService.errorMessage = "";
                            if (clearAll) {
                                currentPassword = "";
                                authStage.glyphStage.clearAnimated();
                                return;
                            }
                            if (currentPassword.length > 0) {
                                currentPassword = currentPassword.slice(0, -1);
                                authStage.glyphStage.popGlyph(currentPassword.length);
                            }
                        }
                        function submitPassword() {
                            if (LockService.authenticating || currentPassword.length === 0) return;
                            const attempt = currentPassword;
                            currentPassword = "";
                            keySink.forceActiveFocus();
                            LockService.tryUnlock(attempt);
                        }
                        function revealInput() {
                            aodActive = false;
                            aodShiftX = 0;
                            aodShiftY = 0;
                            aodIdleTimer.stop();
                            inputRevealed = true;
                            animateRevealTo(1.0);
                            keySink.forceActiveFocus();
                        }
                        function hideInput() {
                            if (currentPassword.length === 0 && !LockService.authenticating) {
                                inputRevealed = false;
                                pendingUnlockNotif = null;
                                LockService.errorMessage = "";
                                animateRevealTo(0.0);
                                if (LockService.locked && DisplayService.alwaysOnDisplay) {
                                    aodIdleTimer.restart();
                                }
                            }
                        }

                        Connections {
                            target: LockService
                            function onErrorMessageChanged() {
                                if (LockService.errorMessage !== "") {
                                    lockSurface.triggerErrorFeedback();
                                }
                            }
                            function onAuthenticatingChanged() {
                                if (!LockService.authenticating && LockService.locked) {
                                    lockSurface.triggerErrorFeedback();
                                }
                            }
                            function onLockedChanged() {
                                if (LockService.locked) {
                                    snapAnim.stop();
                                    shakeAnim.stop();
                                    lkKeyboard.resetOnLock();
                                    lockNotifs.expanded = false;
                                    lockSurface.aodActive = false;
                                    lockSurface.aodShiftX = 0;
                                    lockSurface.aodShiftY = 0;
                                    lockSurface.shakeOffset = 0;
                                    lockSurface.isDragging = false;
                                    lockSurface.dragProgress = 0.0;
                                    lockSurface.revealValue = 0.0;
                                    lockSurface.inputRevealed = false;
                                    lockSurface.pendingUnlockNotif = null;
                                    lockSurface.currentPassword = "";
                                    authStage.glyphStage.resetImmediate();
                                    keySink.forceActiveFocus();
                                    if (DisplayService.alwaysOnDisplay) {
                                        aodIdleTimer.restart();
                                    }
                                    if (root.videoWallpaper && root.cachedVideoFrameUrl === "") {
                                        root.updateLockWallpaper();
                                    }
                                } else {
                                    aodIdleTimer.stop();
                                    lockSurface.aodActive = false;
                                    lockNotifs.expanded = false;
                                    keySink.focus = false;
                                    if (lockSurface.pendingUnlockNotif) {
                                        const targetEntry = lockSurface.pendingUnlockNotif;
                                        lockSurface.pendingUnlockNotif = null;
                                        Qt.callLater(() => lockSurface._launchNotifTarget(targetEntry));
                                    }
                                }
                            }
                        }

                        FontLoader {
                            id: googleSansFlex
                            source: "../../fonts/GoogleSansFlex.ttf"
                        }

                        Timer {
                            interval: 1000
                            running: sessionLock.locked
                            repeat: true
                            triggeredOnStart: true
                            onTriggered: {
                                const now = new Date();
                                lockSurface.formattedTime = Qt.formatTime(now, "HH:mm");
                                lockSurface.formattedDate = Qt.formatDate(now, "dddd, MMM d");
                            }
                        }

                        FocusScope {
                            id: keySink
                            anchors.fill: parent
                            focus: true
                            Component.onCompleted: forceActiveFocus()
                            Keys.onPressed: (event) => {
                                lockSurface.wakeFromAod();
                                if (event.key === Qt.Key_Escape) {
                                    if (lockSurface.currentPassword.length > 0) {
                                        lockSurface.eraseChar(true);
                                    } else {
                                        lockSurface.hideInput();
                                    }
                                    event.accepted = true;
                                    return;
                                }
                                if (event.key === Qt.Key_Backspace || event.key === Qt.Key_Delete) {
                                    const wipeAll = (event.modifiers & Qt.ControlModifier) || (event.modifiers & Qt.AltModifier);
                                    lockSurface.eraseChar(wipeAll);
                                    event.accepted = true;
                                    return;
                                }
                                if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                    lockSurface.submitPassword();
                                    event.accepted = true;
                                    return;
                                }
                                if ((event.modifiers & Qt.ControlModifier) || (event.modifiers & Qt.AltModifier) || (event.modifiers & Qt.MetaModifier)) {
                                    return;
                                }
                                if (event.text && event.text.length > 0 && event.text.charCodeAt(0) >= 32) {
                                    lockSurface.appendChar(event.text);
                                    event.accepted = true;
                                }
                            }
                        }
                        // Static wallpaper or extracted video frame

                        Item {
                            id: wallpaperLayer
                            anchors.fill: parent

                            Rectangle {
                                anchors.fill: parent
                                color: Colors.background
                            }

                            Image {
                                id: lockWallImg
                                anchors.fill: parent
                                visible: root.resolvedLockImage !== ""
                                source: root.resolvedLockImage
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: false
                                cache: true
                            }
                        }
                        // Progressive GPU blur on password reveal

                        MultiEffect {
                            id: wallpaperBlur
                            anchors.fill: wallpaperLayer
                            source: wallpaperLayer
                            autoPaddingEnabled: false
                            blurEnabled: blur > 0.001
                            blurMax: 64
                            blur: lockSurface.clampedReveal * 0.92
                        }
                        // Adaptive scrim

                        Rectangle {
                            anchors.fill: parent
                            color: Colors.scrim ?? "#000000"
                            opacity: Math.max(0.08, 0.14 + (lockSurface.revealValue * 0.34))
                        }
                        // AOD dimming or OLED blackout overlay.

                        Rectangle {
                            id: aodOverlay
                            anchors.fill: parent
                            color: "#000000"
                            opacity: lockSurface.aodProgress * (lockSurface.isBlackoutAod ? 1.0 : 0.85)
                            visible: opacity > 0.001
                        }
                        // Swipe area for revealing or dismissing the lock screen.

                        MouseArea {
                            id: gestureArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: lockSurface.aodActive ? Qt.BlankCursor : Qt.ArrowCursor
                            property real pressY: 0
                            property real lastY: 0
                            property real lastTime: 0
                            property real hoverX: -1
                            property real hoverY: -1
                            property real velocityY: 0
                            property real startReveal: 0
                            property bool moved: false
                            onEntered: keySink.forceActiveFocus()
                            onPressed: (mouse) => {
                                keySink.forceActiveFocus();
                                lockSurface.wakeFromAod();
                                snapAnim.stop();
                                pressY = mouse.y;
                                lastY = mouse.y;
                                lastTime = Date.now();
                                velocityY = 0;
                                startReveal = lockSurface.revealValue;
                                moved = false;
                            }
                            onPositionChanged: (mouse) => {
                                if (!pressed) {
                                    if (hoverX < 0 || hoverY < 0) {
                                        hoverX = mouse.x;
                                        hoverY = mouse.y;
                                        return;
                                    }
                                    if (Math.abs(mouse.x - hoverX) > 4 || Math.abs(mouse.y - hoverY) > 4) {
                                        hoverX = mouse.x;
                                        hoverY = mouse.y;
                                        lockSurface.wakeFromAod();
                                    }
                                    return;
                                }
                                lockSurface.wakeFromAod();
                                const now = Date.now();
                                const dt = Math.max(1, now - lastTime);
                                velocityY = (lastY - mouse.y) / dt;
                                lastY = mouse.y;
                                lastTime = now;
                                const dy = pressY - mouse.y;
                                if (!moved && Math.abs(dy) > 6) {
                                    moved = true;
                                    lockSurface.isDragging = true;
                                }
                                if (lockSurface.isDragging) {
                                    const travelDistance = Math.max(240, lockSurface.height * 0.36);
                                    lockSurface.dragProgress = startReveal + (dy / travelDistance);
                                    lockSurface.revealValue = lockSurface.rubberBand(lockSurface.dragProgress);
                                }
                            }
                            onReleased: {
                                keySink.forceActiveFocus();
                                if (lockSurface.isDragging) {
                                    lockSurface.isDragging = false;
                                    if (velocityY > 0.45 || lockSurface.dragProgress > 0.40) {
                                        lockSurface.revealInput();
                                    } else if (velocityY < -0.45 && lockSurface.currentPassword.length === 0) {
                                        lockSurface.hideInput();
                                    } else if (lockSurface.currentPassword.length === 0) {
                                        lockSurface.hideInput();
                                    } else {
                                        lockSurface.revealInput();
                                    }
                                } else if (!moved && !lockSurface.inputRevealed) {
                                    lockSurface.revealInput();
                                } else {
                                    lockSurface.animateRevealTo(lockSurface.inputRevealed ? 1.0 : 0.0);
                                }
                            }
                            onCanceled: {
                                lockSurface.isDragging = false;
                                if (lockSurface.inputRevealed || lockSurface.currentPassword.length > 0) {
                                    lockSurface.revealInput();
                                } else {
                                    lockSurface.hideInput();
                                }
                            }
                        }
                        readonly property bool hasLockNotifs: NotificationService.lockScreenEnabled && NotificationService.lockNotifications.length > 0
                        readonly property bool hasBelowClockContent: lockMediaWidget.hasActiveMedia || hasLockNotifs
                        // Clock and date.

                        LKClockHeader {
                            id: clockBox
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: ((parent.height * (lockSurface.hasBelowClockContent ? 0.26 : 0.40)) - (height * 0.5)) * (1.0 - lockSurface.revealValue)
                            + ((parent.height * (lkKeyboard.shown ? 0.14 : 0.24)) - (height * 0.5)) * lockSurface.revealValue
                            clampedReveal: lockSurface.clampedReveal
                            aodProgress: lockSurface.aodProgress
                            isBlackoutAod: lockSurface.isBlackoutAod
                            aodShiftX: lockSurface.aodShiftX
                            aodShiftY: lockSurface.aodShiftY
                            timeString: lockSurface.formattedTime
                            dateString: lockSurface.formattedDate
                        }
                        // Media and notifications below the clock.

                        Column {
                            id: belowClockStack
                            z: 2
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.top: clockBox.bottom
                            anchors.topMargin: Properties.barSpacing + 8
                            width: lockMediaWidget.width > 0 ? lockMediaWidget.width : Math.min(400, parent.width - 48)
                            spacing: Properties.unionMargin
                            opacity: Math.max(0.0, 1.0 - (lockSurface.clampedReveal * 2.4))
                            * (1.0 - lockSurface.aodProgress * (lockSurface.isBlackoutAod ? 1.0 : 0.45))
                            scale: 1.0 - (lockSurface.clampedReveal * 0.06)
                            visible: opacity > 0.01

                            MediaWidget {
                                id: lockMediaWidget
                                anchors.horizontalCenter: parent.horizontalCenter
                                visible: AudioService.showMediaOnLockScreen && lockMediaWidget.hasActiveMedia

                                MouseArea {
                                    anchors.fill: parent
                                    z: -1
                                    onPressed: (mouse) => {
                                        keySink.forceActiveFocus();
                                        lockSurface.wakeFromAod();
                                        mouse.accepted = true;
                                    }
                                }
                            }

                            LKNotifications {
                                id: lockNotifs
                                visible: lockSurface.hasLockNotifs
                                width: parent.width
                                onUserInteracted: {
                                    keySink.forceActiveFocus();
                                    lockSurface.wakeFromAod();
                                }
                                onCompactPillClicked: {
                                    keySink.forceActiveFocus();
                                    lockSurface.revealInput();
                                }
                                onNotificationActivated: (entry) => {
                                    lockSurface.pendingUnlockNotif = entry;
                                    lockSurface.revealInput();
                                }
                            }

                        }
                        // Password entry stage.

                        LKAuthStage {
                            id: authStage
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: ((parent.height * 0.68) - (height * 0.5)) * (1.0 - lockSurface.revealValue)
                            + ((parent.height * (lkKeyboard.shown ? 0.34 : 0.56)) - (height * 0.5)) * lockSurface.revealValue
                            width: Math.min(640, parent.width - 48)
                            revealValue: lockSurface.revealValue
                            shakeOffset: lockSurface.shakeOffset
                            shaking: shakeAnim.running
                        }
                        // Swipe or typing hint.

                        Text {
                            id: bottomHint
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: Math.round(42 * Properties.displayScale) + (Math.max(0, lockSurface.revealValue) * Math.round(48 * Properties.displayScale)) + (lkKeyboard.shown ? lkKeyboard.keyboardHeight + Math.round(16 * Properties.displayScale) : 0)
                            text: "Swipe up or press any key"
                            font.family: googleSansFlex.name
                            font.pixelSize: 13
                            font.weight: Font.Medium
                            color: Colors.surfaceOn
                            scale: 1.0 - (Math.max(0, lockSurface.revealValue) * 0.12)
                            opacity: Math.max(0.0, 0.85 * (1.0 - (lockSurface.revealValue * 2.4)))
                            * (1.0 - lockSurface.aodProgress * (lockSurface.isBlackoutAod ? 1.0 : 0.45))
                            visible: opacity > 0.001
                        }
                        // On-screen keyboard.

                        LKKeyboard {
                            id: lkKeyboard
                            anchors.fill: parent
                            inputRevealed: lockSurface.inputRevealed
                            onKeyTyped: (ch) => lockSurface.appendChar(ch)
                            onBackspacePressed: lockSurface.eraseChar(false)
                            onEnterPressed: lockSurface.submitPassword()
                            onRestoreFocusRequested: keySink.forceActiveFocus()
                        }
                    }
                }
                // Multi-screen unlock dissolve overlay

                Variants {
                    model: Quickshell.screens

                    PanelWindow {
                        id: screenDissolveWin
                        required property var modelData
                        screen: modelData
                        anchors {
                            top: true
                            bottom: true
                            left: true
                            right: true
                        }
                        exclusionMode: ExclusionMode.Ignore
                        WlrLayershell.namespace: "quickshell:lock-transition"
                        WlrLayershell.layer: WlrLayer.Overlay
                        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
                        color: "transparent"
                        visible: true
                        mask: Region {}
                        property bool wasLocked: false
                        property bool dissolving: false
                        property real progress: 1.0
                        readonly property real clampedProgress: Math.max(0.0, Math.min(1.0, progress))

                        Connections {
                            target: LockService
                            function onLockedChanged() {
                                if (LockService.locked) {
                                    overlayExitAnim.stop();
                                    screenDissolveWin.wasLocked = true;
                                    screenDissolveWin.dissolving = false;
                                    screenDissolveWin.progress = 0.0;
                                } else if (screenDissolveWin.wasLocked) {
                                    screenDissolveWin.wasLocked = false;
                                    screenDissolveWin.dissolving = true;
                                    screenDissolveWin.progress = 0.0;
                                    overlayExitAnim.restart();
                                }
                            }
                        }

                        SequentialAnimation {
                            id: overlayExitAnim

                            PauseAnimation {
                                duration: 160
                            }

                            NumberAnimation {
                                target: screenDissolveWin
                                property: "progress"
                                from: 0.0
                                to: 1.0
                                duration: 250
                                easing.type: Easing.Linear
                            }

                            ScriptAction {
                                script: {
                                    screenDissolveWin.dissolving = false;
                                    LockService.unlockingOut = false;
                                    screenDissolveWin.progress = 1.0;
                                }
                            }
                        }

                        Item {
                            anchors.fill: parent
                            layer.enabled: true
                            layer.smooth: true
                            visible: (LockService.locked || screenDissolveWin.dissolving) && screenDissolveWin.clampedProgress < 0.999
                            opacity: 1.0 - screenDissolveWin.clampedProgress

                            Item {
                                id: exitWallContainer
                                anchors.fill: parent

                                Image {
                                    anchors.fill: parent
                                    visible: root.resolvedLockImage !== ""
                                    source: root.resolvedLockImage
                                    fillMode: Image.PreserveAspectCrop
                                    asynchronous: false
                                    cache: true
                                }
                            }

                            MultiEffect {
                                anchors.fill: exitWallContainer
                                source: exitWallContainer
                                autoPaddingEnabled: false
                                blurEnabled: true
                                blurMax: 64
                                blur: 0.92
                            }

                            Rectangle {
                                anchors.fill: parent
                                color: Colors.scrim ?? "#000000"
                                opacity: 0.44
                            }
                        }
                    }
                }
            }
