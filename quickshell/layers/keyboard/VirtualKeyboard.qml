// layers/keyboard/VirtualKeyboard.qml

import QtQuick
import Quickshell
import "./components"
import QtQuick.Layouts
import QtQuick.Effects
import "../.."
import "../../config"
import "../../components"
import "../../M3"
import "../../services"
Rectangle {
    id: kbRoot

    property bool externalTarget: false
    property string enterIconName: "keyboard_return_24dp.svg"
    property bool dragging: false
    property bool docked: false
    property string keyboardStyle: "gboard"

    property bool immediateDismiss: false
    property bool lightweight: false
    property bool animateEntrance: false

    property var recentEmojis: [
        "😊", "🥲", "😏", "😭", "😅", "🥵", "🙈", "🤤", "🤩",
        "👀", "❤️", "😁", "😉", "🙁", "😛", "🐱", "🥺", "😩"
    ]

    signal keyTyped(string text)
    signal backspacePressed()
    signal enterPressed()
    signal cursorMoved(int delta)
    signal dismissRequested()
    signal openSettingsRequested(string pageId, string subPageId)
    signal dragStateChanged(bool active)
    signal moveRequested(real dx, real dy)
    signal moveFinished()
    signal toggleDockedRequested()
    signal dockedResizeRequested(real dy)
    signal resizeRequested(real dw, real dh)
    signal resizeFinished()
    signal resetPositionRequested()

    function dismiss() {
        kbRoot.dismissRequested();
    }

    function dismissImmediate() {
        kbRoot.immediateDismiss = true;
        kbRoot.opacity = 0.0;
        kbRoot.anchors.bottomMargin = -kbRoot.height - 24;
        kbRoot.dismissRequested();
        kbRoot.immediateDismiss = false;
    }

    function recordRecentEmoji(em) {
        if (!em) return;
        const list = [em];
        for (let i = 0; i < recentEmojis.length && list.length < 18; ++i) {
            if (recentEmojis[i] !== em) list.push(recentEmojis[i]);
        }
        recentEmojis = list;
    }

    property string activeLayer: "letters"
    property int shiftState: 0
    property int ctrlState: 0
    property int altState: 0
    property string langCode: "en"
    property bool emojiSearchActive: false
    property string emojiSearchQuery: ""

    readonly property var availableLanguages: {
        const list = [{ code: "en", shortLabel: "EN", title: "English (US)" }];
        const seen = { "en": true };
        try {
            const raw = (Config.adapter && Config.adapter.preferredLanguagesJson)
                ? Config.adapter.preferredLanguagesJson
                : "[]";
            const parsed = JSON.parse(raw);
            if (Array.isArray(parsed)) {
                for (let i = 0; i < parsed.length; ++i) {
                    const entry = parsed[i];
                    if (!entry || !entry.code) continue;
                    const shortCode = String(entry.code).split(/[_.-]/)[0].trim().toLowerCase();
                    if (!shortCode || seen[shortCode]) continue;
                    seen[shortCode] = true;
                    list.push({
                        code: shortCode,
                        shortLabel: shortCode.toUpperCase(),
                        title: String(entry.title || shortCode.toUpperCase()).split("(")[0].trim()
                    });
                }
            }
            const layoutCodes = Keyboard.layoutCodes || [];
            for (let i = 0; i < layoutCodes.length; ++i) {
                const shortCode = String(layoutCodes[i] || "").trim().toLowerCase();
                if (!shortCode || seen[shortCode]) continue;
                seen[shortCode] = true;
                list.push({
                    code: shortCode,
                    shortLabel: shortCode.toUpperCase(),
                    title: shortCode.toUpperCase()
                });
            }
        } catch (e) {}
        return list;
    }

    readonly property var activeLanguageEntry: {
        for (let i = 0; i < availableLanguages.length; ++i) {
            if (availableLanguages[i].code === langCode) return availableLanguages[i];
        }
        return availableLanguages[0];
    }

    onLangCodeChanged: kbLayouts.ensureLayoutLoaded(langCode)

    Connections {
        target: Keyboard
        function onShortNameChanged() {
            const next = String(Keyboard.shortName || "EN").toLowerCase();
            if (kbRoot.availableLanguages.some(l => l.code === next)) {
                kbRoot.langCode = next;
                kbLayouts.ensureLayoutLoaded(next);
            }
        }
    }

    readonly property bool isShifted: shiftState > 0
    readonly property bool isDesktop: keyboardStyle === "desktop"
    readonly property real baseImplicitHeight: isDesktop ? 368 : 339

    property real _fontScale: Math.max(0.72, Math.min(1.45, height / baseImplicitHeight))
    onHeightChanged: _fontScale = Math.max(0.72, Math.min(1.45, height / baseImplicitHeight))
    readonly property real fontScale: _fontScale

    opacity: dragging ? 0.62 : 1.0

    Behavior on opacity {
        NumberAnimation {
            duration: kbRoot.immediateDismiss ? 0 : 140
            easing.type: Easing.OutCubic
        }
    }

    SequentialAnimation {
        id: entranceAnim
        running: false

        PropertyAnimation {
            target: kbRoot;
            property: "opacity";
            from: 0.0;
            to: 1.0;
            duration: 180;
            easing.type: Easing.OutCubic
        }

        PropertyAnimation {
            target: kbRoot;
            property: "anchors.bottomMargin";
            from: -kbRoot.height - 24;
            to: 16;
            duration: 280;
            easing.type: Easing.OutExpo
        }
    }
    onAnimateEntranceChanged: {
        if (animateEntrance) {
            opacity = 0.0;
            anchors.bottomMargin = -height - 24;
            entranceAnim.start();
        }
    }

    KeyboardLayouts {
        id: kbLayouts
    }

    KeyboardBackend {
        id: backend
    }

    TextPredictionEngine {
        id: predictor;
        langCode: kbRoot.langCode
    }

    function toggleLanguage() {
        if (availableLanguages.length <= 1) return;
        let idx = 0;
        for (let i = 0; i < availableLanguages.length; ++i) {
            if (availableLanguages[i].code === langCode) {
                idx = i;
                break;
            }
        }
        const nextCode = availableLanguages[(idx + 1) % availableLanguages.length].code;
        langCode = nextCode;
        kbLayouts.ensureLayoutLoaded(nextCode);
        if (Keyboard.hasMultipleLayouts) Keyboard.switchNext();
        if (activeLayer === "emoji") activeLayer = "letters";
    }

    function handleDesktopKey(item) {
        if (!item) return;
        const code = item.code || "";
        if (code === "shift") {
            shiftState = (shiftState + 1) % 3;
            return;
        }
        if (code === "ctrl") {
            ctrlState = (ctrlState + 1) % 3;
            return;
        }
        if (code === "alt") {
            altState = (altState + 1) % 3;
            return;
        }
        if (code === "bs") {
            emitBackspace();
            return;
        }
        if (code === "ret") {
            emitEnter();
            return;
        }

        const keyMap = {
            "esc": "Escape", "tab": "Tab", "del": "Delete", "prtsc": "Print", "menu": "Menu",
            "f1": "F1", "f2": "F2", "f3": "F3", "f4": "F4", "f5": "F5", "f6": "F6",
            "f7": "F7", "f8": "F8", "f9": "F9", "f10": "F10", "f11": "F11", "f12": "F12"
        };

        if (code.length > 0 && keyMap[code]) {
            backend.sendCombo(keyMap[code], ctrlState > 0, altState > 0, shiftState > 0);
        } else if (ctrlState > 0 || altState > 0) {
            backend.sendCombo(item.k || "", ctrlState > 0, altState > 0, shiftState > 0);
        } else {
            const baseChar = item.k || "";
            const ch = isShifted ? (item.s || baseChar.toUpperCase()) : baseChar;
            emitChar(ch, true);
        }
        if (shiftState === 1) shiftState = 0;
        if (ctrlState === 1) ctrlState = 0;
        if (altState === 1) altState = 0;
    }

    function moveCursor(delta) {
        if (delta === 0) return;
        predictor.currentWord = "";
        predictor.autoCorrectCandidate = "";
        predictor.updateSuggestions();
        if (externalTarget) cursorMoved(delta);
        else backend.send(delta < 0 ? "left" : "right", "");
    }

    function applySuggestion(chosen) {
        if (!chosen) return;
        const oldLen = predictor.currentWord.length;
        if (oldLen > 0) backend.sendBackspaceBatch(oldLen);
        if (externalTarget) keyTyped(chosen + " ");
        else backend.send("text", chosen + " ");
        predictor.onSuggestionAccepted(chosen);
        if (shiftState === 1) shiftState = 0;
    }

    function emitChar(ch, alreadyFormatted) {
        if (!ch) return;
        if (emojiSearchActive && (!alreadyFormatted || ch === " ")) {
            emojiSearchQuery += ch;
            return;
        }
        const out = (!alreadyFormatted && activeLayer === "letters" && isShifted) ? ch.toUpperCase() : ch;
        if (out === " ") {
            const oldWord = predictor.currentWord;
            const corrected = predictor.onSpaceOrCommit(false);
            if (corrected.length > 0 && oldWord.length > 0) {
                backend.sendBackspaceBatch(oldWord.length);
                if (externalTarget) keyTyped(corrected + " ");
                else backend.send("text", corrected + " ");
            } else {
                if (externalTarget) keyTyped(" ");
                else backend.send("text", " ");
            }
            if (shiftState === 1) shiftState = 0;
            return;
        }
        if (externalTarget) keyTyped(out);
        else backend.send("text", out);
        if (!isDesktop) predictor.onCharTyped(out);
        if (shiftState === 1) shiftState = 0;
    }

    function emitBackspace() {
        if (emojiSearchActive) {
            if (emojiSearchQuery.length > 0) emojiSearchQuery = emojiSearchQuery.slice(0, -1);
            else {
                emojiSearchActive = false;
                activeLayer = "emoji";
            }
            return;
        }
        if (!isDesktop) predictor.onBackspace();
        if (externalTarget) backspacePressed();
        else backend.send("bs", "");
    }

    function emitEnter() {
        if (emojiSearchActive) {
            emojiSearchActive = false;
            activeLayer = "emoji";
            return;
        }
        if (!isDesktop) predictor.onSpaceOrCommit(true);
        if (externalTarget) enterPressed();
        else backend.send("ret", "");
    }

    implicitWidth: isDesktop ? 820 : 680
    implicitHeight: baseImplicitHeight
    width: implicitWidth
    height: implicitHeight
    radius: docked ? 0 : 28
    antialiasing: true
    color: Colors.surfaceContainer

    // Use static GoogleSans to avoid variable-font warnings.

    FontLoader {
        id: googleSans
        source: "../../fonts/GoogleSans-Regular.ttf"
    }

    ColumnLayout {
        id: mainCol
        anchors.fill: parent
        anchors.margins: 8
        spacing: Math.max(3, Math.round(6 * kbRoot.fontScale))

        // Top utility toolbar + move handle + 3-slot predictive strip

        RowLayout {
            visible: !kbRoot.emojiSearchActive && kbRoot.activeLayer !== "emoji"
            Layout.fillWidth: true
            Layout.preferredHeight: Math.max(26, Math.round(34 * kbRoot.fontScale))
            Layout.maximumHeight: 38
            spacing: Properties.unionSpacing

            KeyButtonComponent {
                Layout.preferredWidth: 36
                Layout.fillHeight: true
                variant: "action"
                color: "transparent"
                iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("settings_24dp.svg"))
                iconSize: Math.max(15, Math.round(19 * kbRoot.fontScale))
                onClicked: kbRoot.openSettingsRequested("system", "keyboard")
            }

            KeyButtonComponent {
                Layout.preferredWidth: 36
                Layout.fillHeight: true
                variant: "action"
                color: "transparent"
                iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("palette_24dp.svg"))
                iconSize: Math.max(15, Math.round(19 * kbRoot.fontScale))
                onClicked: kbRoot.openSettingsRequested("wallpaper", "main")
            }

            Item {
                id: moveHandle
                Layout.preferredWidth: 36
                Layout.fillHeight: true

                Rectangle {
                    anchors.fill: parent
                    radius: 17
                    antialiasing: true
                    color: moveMouse.pressed || moveMouse.containsMouse || kbRoot.docked
                    ? Colors.surfaceContainerHighest
                    : "transparent"
                }

                Item {
                    readonly property real iconDim: Math.max(15, Math.round(19 * kbRoot.fontScale))
                    anchors.centerIn: parent
                    width: iconDim
                    height: iconDim

                    Image {
                        id: moveSvg
                        anchors.fill: parent
                        visible: false
                        smooth: true
                        sourceSize: Qt.size(Math.round(parent.iconDim * 2), Math.round(parent.iconDim * 2))
                        source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + (kbRoot.docked ? "height_24dp.svg" : "open_with_24dp.svg"))
                    }

                    MultiEffect {
                        anchors.fill: moveSvg
                        source: moveSvg
                        autoPaddingEnabled: false
                        colorization: 1.0
                        colorizationColor: moveMouse.pressed || kbRoot.docked
                        ? Colors.primary
                        : Colors.surfaceVariantOn
                    }
                }

                MouseArea {
                    id: moveMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: kbRoot.docked ? Qt.SizeVerCursor : (pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor)
                    property real pressX: 0
                    property real pressY: 0
                    property bool dragged: false
                    onPressed: (mouse) => {
                        pressX = mouse.x;
                        pressY = mouse.y;
                        dragged = false;
                        kbRoot.dragStateChanged(true);
                    }
                    onPositionChanged: (mouse) => {
                        if (!pressed) return;
                        const dx = mouse.x - pressX;
                        const dy = mouse.y - pressY;
                        if (Math.abs(dx) > 0.5 || Math.abs(dy) > 0.5) {
                            dragged = true;
                            if (kbRoot.docked) kbRoot.dockedResizeRequested(dy);
                            else kbRoot.moveRequested(dx, dy);
                        }
                    }
                    onReleased: {
                        kbRoot.dragStateChanged(false);
                        if (dragged) kbRoot.moveFinished();
                        dragged = false;
                    }
                    onCanceled: {
                        kbRoot.dragStateChanged(false);
                        dragged = false;
                    }
                    onDoubleClicked: kbRoot.toggleDockedRequested()
                }
            }

            RowLayout {
                visible: !kbRoot.isDesktop && predictor.suggestions.length > 0
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 0

                Repeater {
                    model: predictor.suggestions

                    Item {
                        required property var modelData
                        required property int index
                        readonly property bool isAutoCorrect: predictor.autoCorrectCandidate.length > 0 && modelData === predictor.autoCorrectCandidate
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        Rectangle {
                            visible: index > 0
                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter
                            width: 1
                            height: Math.min(18, parent.height * 0.6)
                            color: Colors.outlineVariant
                        }

                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: 2
                            radius: 14
                            antialiasing: true
                            color: parent.isAutoCorrect ? Colors.secondaryContainer : (sugMouse.pressed ? Colors.surfaceContainerHighest : "transparent")
                        }

                        Text {
                            anchors.centerIn: parent
                            width: parent.width - 14
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideRight
                            text: modelData || ""
                            font.family: googleSans.name
                            font.pixelSize: Math.max(12, Math.round(14 * kbRoot.fontScale))
                            font.weight: parent.isAutoCorrect ? Font.DemiBold : Font.Normal
                            color: parent.isAutoCorrect ? Colors.secondaryContainerOn : Colors.surfaceOn
                        }

                        MouseArea {
                            id: sugMouse
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: kbRoot.applySuggestion(modelData)
                        }
                    }
                }
            }

            Item {
                visible: kbRoot.isDesktop || predictor.suggestions.length === 0
                Layout.fillWidth: true
            }
        }
        // Lazy-loaded Emoji Search Engine

        Loader {
            active: kbRoot.emojiSearchActive
            visible: active
            Layout.fillWidth: true
            sourceComponent: EmojiSearch {
                width: mainCol.width
                query: kbRoot.emojiSearchQuery
                fontFamilyName: googleSans.name
                fallbackEmojis: kbRoot.recentEmojis
                onEmojiPicked: (em) => {
                    kbRoot.recordRecentEmoji(em);
                    kbRoot.emitChar(em, true);
                }
                onBackRequested: {
                    kbRoot.emojiSearchActive = false;
                    kbRoot.activeLayer = "emoji";
                }
                onClearRequested: kbRoot.emojiSearchQuery = ""
            }
        }
        // Lazy-loaded Desktop Layout

        Loader {
            active: kbRoot.isDesktop && kbRoot.activeLayer !== "emoji"
            visible: active
            Layout.fillWidth: true
            Layout.fillHeight: true
            sourceComponent: DesktopKeyboardLayer {
                layouts: kbLayouts
                langCode: kbRoot.langCode
                langTitle: kbRoot.activeLanguageEntry.title
                isShifted: kbRoot.isShifted
                ctrlState: kbRoot.ctrlState
                altState: kbRoot.altState
                fontScale: kbRoot.fontScale
                lightweight: kbRoot.lightweight
                enterIconName: kbRoot.enterIconName
                onKeyTriggered: (item) => kbRoot.handleDesktopKey(item)
                onSpacePressed: kbRoot.emitChar(" ", true)
                onCursorMoved: (delta) => kbRoot.moveCursor(delta)
            }
        }
        // Qboard Letters Layer

        QboardLettersLayer {
            visible: !kbRoot.isDesktop && kbRoot.activeLayer === "letters"
            Layout.fillWidth: true
            Layout.fillHeight: true
            layouts: kbLayouts
            langCode: kbRoot.langCode
            isShifted: kbRoot.isShifted
            fontScale: kbRoot.fontScale
            lightweight: kbRoot.lightweight
            enterIconName: kbRoot.enterIconName
            emojiSearchActive: kbRoot.emojiSearchActive
            onCharTyped: (ch) => kbRoot.emitChar(ch, false)
            onSpacePressed: kbRoot.emitChar(" ", true)
            onShiftClicked: kbRoot.shiftState = (kbRoot.shiftState + 1) % 3
            onBackspacePressed: kbRoot.emitBackspace()
            onEnterPressed: kbRoot.emitEnter()
            onSwitchToSymbols: kbRoot.activeLayer = "symbols"
            onSwitchToEmoji: {
                kbRoot.emojiSearchActive = false;
                kbRoot.activeLayer = "emoji";
            }
            onCursorMoved: (delta) => kbRoot.moveCursor(delta)
            onPopupStarted: (item, items) => variantPopup.open(kbRoot, item, items, kbRoot.isShifted)
            onPopupMoved: (sx) => variantPopup.updateHover(kbRoot, sx)
            onPopupCommitted: variantPopup.commit()
        }
        // Lazy-loaded Symbols Layers (?123 & =<)

        Loader {
            active: !kbRoot.isDesktop && (kbRoot.activeLayer === "symbols" || kbRoot.activeLayer === "symbols2")
            visible: active
            Layout.fillWidth: true
            Layout.fillHeight: true
            sourceComponent: QboardSymbolsLayer {
                layouts: kbLayouts
                secondary: kbRoot.activeLayer === "symbols2"
                langCode: kbRoot.langCode
                fontScale: kbRoot.fontScale
                lightweight: kbRoot.lightweight
                enterIconName: kbRoot.enterIconName
                onCharTyped: (ch) => kbRoot.emitChar(ch, false)
                onBackspacePressed: kbRoot.emitBackspace()
                onEnterPressed: kbRoot.emitEnter()
                onToggleSecondary: kbRoot.activeLayer = (kbRoot.activeLayer === "symbols") ? "symbols2" : "symbols"
                onSwitchToLetters: kbRoot.activeLayer = "letters"
                onSwitchToNumpad: kbRoot.activeLayer = "numpad"
                onCursorMoved: (delta) => kbRoot.moveCursor(delta)
                onPopupStarted: (item, items) => variantPopup.open(kbRoot, item, items, false)
                onPopupMoved: (sx) => variantPopup.updateHover(kbRoot, sx)
                onPopupCommitted: variantPopup.commit()
            }
        }
        // Lazy-loaded Numpad Layer (12/34)

        Loader {
            active: !kbRoot.isDesktop && kbRoot.activeLayer === "numpad"
            visible: active
            Layout.fillWidth: true
            Layout.fillHeight: true
            sourceComponent: QboardNumpadLayer {
                fontScale: kbRoot.fontScale
                lightweight: kbRoot.lightweight
                enterIconName: kbRoot.enterIconName
                onCharTyped: (ch) => kbRoot.emitChar(ch, ch === " ")
                onBackspacePressed: kbRoot.emitBackspace()
                onEnterPressed: kbRoot.emitEnter()
                onSwitchToLetters: kbRoot.activeLayer = "letters"
                onSwitchToSymbols: kbRoot.activeLayer = "symbols"
            }
        }
        // Lazy-loaded Emoji Picker Layer

        Loader {
            active: kbRoot.activeLayer === "emoji"
            visible: active
            Layout.fillWidth: true
            Layout.fillHeight: true
            sourceComponent: EmojiPicker {
                fontScale: kbRoot.fontScale
                dragging: kbRoot.dragging
                baseSections: kbLayouts.baseEmojiSections
                fontFamilyName: googleSans.name
                recentEmojis: kbRoot.recentEmojis
                searchQuery: kbRoot.emojiSearchActive ? "" : kbRoot.emojiSearchQuery
                searchModeActive: kbRoot.emojiSearchActive
                onEmojiPicked: (em) => {
                    kbRoot.recordRecentEmoji(em);
                    kbRoot.emitChar(em, true);
                }
                onSearchRequested: {
                    kbRoot.emojiSearchActive = true;
                    kbRoot.activeLayer = "letters";
                }
                onClearSearchRequested: {
                    kbRoot.emojiSearchQuery = "";
                    kbRoot.emojiSearchActive = false;
                }
                onBackToLettersRequested: {
                    kbRoot.emojiSearchActive = false;
                    kbRoot.activeLayer = "letters";
                }
                onBackspaceRequested: kbRoot.emitBackspace()
            }
        }
        // Bottom dismiss chevron + language switch + corner resize grip

        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: 24
            Layout.minimumHeight: 24

            Item {
                width: 36
                height: 24
                anchors.left: parent.left
                anchors.leftMargin: 8

                Image {
                    id: downArrowSvg
                    anchors.centerIn: parent
                    width: 20
                    height: 20
                    visible: false
                    smooth: true
                    sourceSize: Qt.size(Math.round(40 * Properties.displayScale), Math.round(40 * Properties.displayScale))
                    source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("keyboard_arrow_down_24dp.svg"))
                }

                MultiEffect {
                    anchors.fill: downArrowSvg
                    source: downArrowSvg
                    autoPaddingEnabled: false
                    colorization: 1.0
                    colorizationColor: Colors.surfaceVariantOn
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: kbRoot.dismissRequested()
                }
            }

            Row {
                anchors.right: parent.right
                anchors.rightMargin: 4
                height: 24
                spacing: Properties.sys.grid.xs

                Item {
                    width: 36
                    height: 24

                    Text {
                        anchors.centerIn: parent
                        text: kbRoot.activeLanguageEntry.shortLabel
                        font.family: googleSans.name
                        font.pixelSize: Properties.fontLabelSmall
                        font.weight: Font.DemiBold
                        color: Colors.surfaceVariantOn
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: kbRoot.toggleLanguage()
                    }
                }

                Item {
                    id: resizeHandle
                    visible: !kbRoot.docked
                    width: 28
                    height: 24

                    Canvas {
                        id: resizeCanvas
                        anchors.fill: parent
                        onPaint: {
                            const ctx = getContext("2d");
                            ctx.clearRect(0, 0, width, height);
                            ctx.strokeStyle = resizeMouse.pressed ? Colors.primary : Colors.surfaceVariantOn;
                            ctx.lineWidth = 1.6;
                            ctx.lineCap = "round";
                            ctx.beginPath();
                            ctx.moveTo(width - 14, height - 5);
                            ctx.lineTo(width - 5, height - 14);
                            ctx.moveTo(width - 9, height - 5);
                            ctx.lineTo(width - 5, height - 9);
                            ctx.stroke();
                        }

                        Connections {
                            target: resizeMouse
                            function onPressedChanged() {
                                resizeCanvas.requestPaint();
                            }
                        }
                    }

                    MouseArea {
                        id: resizeMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.SizeFDiagCursor
                        property real pressX: 0
                        property real pressY: 0
                        property bool resized: false
                        onPressed: (mouse) => {
                            pressX = mouse.x;
                            pressY = mouse.y;
                            resized = false;
                            kbRoot.dragStateChanged(true);
                        }
                        onPositionChanged: (mouse) => {
                            if (!pressed) return;
                            const dw = mouse.x - pressX;
                            const dh = mouse.y - pressY;
                            if (Math.abs(dw) > 0.5 || Math.abs(dh) > 0.5) {
                                resized = true;
                                kbRoot.resizeRequested(dw, dh);
                            }
                        }
                        onReleased: {
                            kbRoot.dragStateChanged(false);
                            if (resized) kbRoot.resizeFinished();
                            resized = false;
                        }
                        onCanceled: {
                            kbRoot.dragStateChanged(false);
                            resized = false;
                        }
                        onDoubleClicked: kbRoot.resetPositionRequested()
                    }
                }
            }
        }
    }

    VariantPopup {
        id: variantPopup
        scrimColor: kbRoot.color
        scrimRadius: kbRoot.radius
        fontFamilyName: googleSans.name
        onCommitted: (chosen) => kbRoot.emitChar(chosen, false)
    }
}
