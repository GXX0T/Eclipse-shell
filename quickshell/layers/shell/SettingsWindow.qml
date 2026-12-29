import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import "../.."
import ".."
import "../dialogs" as Dialogs
import "../../config"
import "../../components"
import "../../M3"
import "../../services"
import "../../utils"

FloatingWindow {
    id: root

    title: "Shell Settings"
    implicitWidth: 920
    implicitHeight: 680
    minimumSize: Qt.size(360, 480)
    visible: Properties.settingsOpen
    color: Colors.surface

    onClosed: {
        Properties.settingsOpen = false;
        compactShowingDetail = false;
    }

    property string currentPageId: "network"
    property string searchQuery: ""

    // Measure actual allocated width from the window root item

    readonly property bool isCompact: windowContent.width > 0 && windowContent.width < (Properties.settingsSidebarWidth * 2)
    property bool compactShowingDetail: false

    property string storageSummary: "Calculating..."
    property string deviceSummary: "Arch / Hyprland"
    property string screenTimeSummary: "Active session"
    property string userDisplayName: Quickshell.env("USER") || "User"
    property int avatarRevision: 0
    readonly property string facePath: (Quickshell.env("HOME") || "") + "/.face"
    property bool hasFaceFile: false
    property int _faceRetries: 0

    function checkFaceFile() {
        _faceRetries = 0;
        faceRetryTimer.stop();
        faceCheckProc.running = false;
        faceCheckProc.running = true;
    }

    onAvatarRevisionChanged: checkFaceFile()
    Component.onCompleted: checkFaceFile()

    Timer {
        id: faceRetryTimer
        interval: 250
        onTriggered: {
            faceCheckProc.running = false;
            faceCheckProc.running = true;
        }
    }

    Process {
        id: faceCheckProc
        command: ["test", "-s", root.facePath]
        onExited: (code) => {
            if (code === 0) {
                root.hasFaceFile = true;
            } else if (root._faceRetries < 4) {
                root._faceRetries += 1;
                faceRetryTimer.restart();
            } else {
                root.hasFaceFile = false;
            }
        }
    }

    property var _cropCallback: null
    property var _imagePickerCallback: null
    property var _timePickerCallback: null
    property var _textInputCallback: null
    property var _passwordInputCallback: null
    property var _confirmCallback: null

    function openTextInput(opts) {
        root._textInputCallback = opts.onAccepted || null;
        globalTextInput.openWithText(opts.title || "Enter text", opts.text || "", opts.placeholder || "");
    }

    function openPasswordInput(opts) {
        root._passwordInputCallback = opts.onAccepted || null;
        globalPasswordDialog.openWithPassword(
            opts.title || "Hotspot password",
            opts.password || "",
            opts
        );
    }

    function openConfirm(opts) {
        root._confirmCallback = opts.onAccepted || null;
        globalConfirmDialog.openDialog(opts);
    }

    function openImageCrop(opts) {
        globalCropDialog.title = opts.title || "Adjust image";
        globalCropDialog.outputPath = opts.outputPath || "";
        globalCropDialog.secondaryOutputPath = opts.secondaryOutputPath || "";
        globalCropDialog.outputSize = opts.outputSize || Qt.size(512, 512);
        root._cropCallback = opts.onApplied || null;
        globalCropDialog.openWithFile(opts.sourcePath);
    }

    function openImagePicker(opts) {
        root._imagePickerCallback = opts.onSelected || null;
        globalImagePicker.openPicker(opts.title || "Choose image", opts.startFolder || "");
    }

    function openTimePicker(opts) {
        root._timePickerCallback = opts.onAccepted || null;
        globalTimePicker.openWithTime(opts.title || "Select time", opts.hour24 ?? 23, opts.minute ?? 0);
    }

    function openKeybindEditor(opts) {
        if (opts.index !== undefined && opts.index >= 0 && opts.item) {
            globalKeybindEditor.openEdit(opts.index, opts.item);
        } else {
            globalKeybindEditor.openNew();
        }
    }


    function navigateToSetting(pageId, subPage, payload) {
        root.currentPageId = pageId || "network";
        if (root.isCompact) {
            root.compactShowingDetail = true;
            root.compactOffsetX = 0.0;
            root.compactOpacity = 1.0;
        }
        const targetSub = subPage || "main";
        if (pageLoader.item && pageLoader.item.applyRoute && pageLoader.status === Loader.Ready) {
            pageLoader.item.applyRoute(targetSub, payload !== undefined ? payload : null);
        } else {
            Properties.settingsTargetPage = root.currentPageId;
            Properties.settingsTargetSubPage = targetSub;
            Properties.settingsTargetPayload = payload !== undefined ? payload : null;
        }
    }

    function navigateCompact(showDetail) {
        if (compactShowingDetail === showDetail) return;
        compactSlideAnim.stop();
        compactShowingDetail = showDetail;
        compactOffsetX = showDetail ? 28.0 : -28.0;
        compactOpacity = 0.0;
        compactSlideAnim.restart();
    }

    property real compactOffsetX: 0.0
    property real compactOpacity: 1.0

    ParallelAnimation {
        id: compactSlideAnim

        NumberAnimation {
            target: root
            property: "compactOffsetX"
            to: 0.0
            duration: Animations.expressiveDefaultSpatialDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.expressiveDefaultSpatialCurve
        }

        NumberAnimation {
            target: root
            property: "compactOpacity"
            to: 1.0
            duration: Animations.expressiveFastEffectsDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.expressiveFastEffectsCurve
        }
    }

    function applyPendingRoute() {
        if (Properties.settingsTargetPage.length > 0) {
            root.currentPageId = Properties.settingsTargetPage;
            root.compactShowingDetail = true;
            root.compactOffsetX = 0.0;
            root.compactOpacity = 1.0;

            if (pageLoader.item && pageLoader.item.applyRoute && Properties.settingsTargetSubPage.length > 0) {
                pageLoader.item.applyRoute(Properties.settingsTargetSubPage, Properties.settingsTargetPayload);
                Properties.settingsTargetSubPage = "";
                Properties.settingsTargetPayload = null;
            }
        }
    }

    Connections {
        target: Properties
        function onSettingsTargetPageChanged() {
            if (Properties.settingsOpen) root.applyPendingRoute();
        }
        function onSettingsTargetSubPageChanged() {
            if (Properties.settingsOpen) root.applyPendingRoute();
        }
        function onSettingsTargetPayloadChanged() {
            if (Properties.settingsOpen) root.applyPendingRoute();
        }
    }

    IpcHandler {
        target: "settings"
        function toggle(): void {
            Properties.settingsOpen = !Properties.settingsOpen;
        }
        function open(): void {
            Properties.settingsOpen = true;
        }
        function close(): void {
            Properties.settingsOpen = false;
        }
    }

    FontLoader {
        id: googleSansFlex
        source: "../../fonts/GoogleSansFlex.ttf"
    }

    Process {
        id: sysInfoProc
        command: [
            "sh", "-c",
            "df -BG / | awk 'NR==2 {gsub(\"G\",\"\",$4); print $5 \" used - \" $4 \" GB free\"}'; " +
            "P=$(hostnamectl --pretty 2>/dev/null); [ -n \"$P\" ] && echo \"$P\" || hostname; " +
            "uptime -p | sed 's/^up //'; " +
            "N=$(getent passwd \"$USER\" | cut -d: -f5 | cut -d, -f1); [ -n \"$N\" ] && echo \"$N\" || echo \"$USER\""
        ]
        property var lines: []
        stdout: SplitParser {
            onRead: (line) => {
                const t = line.trim();
                if (t.length > 0) sysInfoProc.lines.push(t);
            }
        }
        onExited: {
            if (lines.length >= 1) root.storageSummary = lines[0];
            if (lines.length >= 2) root.deviceSummary = lines[1];
            if (lines.length >= 3) root.screenTimeSummary = lines[2];
            if (lines.length >= 4) root.userDisplayName = lines[3];
            lines = [];
        }

    }

    onVisibleChanged: {
        if (visible) {
            sysInfoProc.lines = [];
            sysInfoProc.running = true;
            checkFaceFile();
            if (Properties.settingsTargetPage.length > 0) {
                root.applyPendingRoute();
            } else {
                root.compactShowingDetail = false;
            }
        }
    }

    readonly property var categoryGroups: [
        [
            {
                id: "account",
                title: root.userDisplayName,
                subtitle: "Account, avatar & user profile",
                icon: "person_24dp.svg",
                iconUrl: root.hasFaceFile ? ("file://" + root.facePath + "?rev=" + root.avatarRevision) : "",
                badgeBg: "#aadff8",
                badgeFg: "#507b89"
            }
        ],
        [
            {
                id: "network",
                title: "Network",
                subtitle: "Wi-Fi and hotspot",
                icon: "wifi_24dp.svg",
                badgeBg: "#64D2FF",
                badgeFg: "#005575"
            },
            {
                id: "bluetooth",
                title: "Connected devices",
                subtitle: "Bluetooth, pairing",
                icon: "devices_other_24dp.svg",
                badgeBg: "#64D2FF",
                badgeFg: "#005575"
            }
        ],
        [   
            {
                id: "apps",
                title: "Apps",
                subtitle: "Recent apps, default apps",
                icon: "apps_24dp.svg",
                badgeBg: "#90CAF9",
                badgeFg: "#0D47A1"
            },
            {
                id: "notifications",
                title: "Notifications",
                subtitle: "Notification history",
                icon: "notifications_fill_24dp.svg",
                badgeBg: "#F48FB1",
                badgeFg: "#7A1F44"
            },
            {
                id: "sound",
                title: "Sound",
                subtitle: "Volume",
                icon: "volume_up_fill_24dp.svg",
                badgeBg: "#F48FB1",
                badgeFg: "#7A1F44"
            },
            {
                id: "modes",
                title: "Modes",
                subtitle: "Do Not Disturb, game mode",
                icon: "do_not_disturb_on_fill_24dp.svg",
                badgeBg: "#EA80FC",
                badgeFg: "#681978"
            },
            {
                id: "display",
                title: "Display & touch",
                subtitle: "Dark theme, font size, touch",
                icon: "brightness_6_24dp.svg",
                badgeBg: "#FFCC80",
                badgeFg: "#754400"
            },
            {
                id: "wallpaper",
                title: "Wallpaper & style",
                subtitle: "Colors",
                icon: "palette_fill_24dp.svg",
                badgeBg: "#FFCC80",
                badgeFg: "#754400"
            }
        ],
        [
            {
                id: "storage",
                title: "Storage",
                subtitle: root.storageSummary,
                icon: "storage_fill_24dp.svg",
                badgeBg: "#FFD54F",
                badgeFg: "#6B5000"
            },
            {
                id: "battery",
                title: "Battery & performance",
                subtitle: "Power profile, battery status",
                icon: "battery_full_24dp.svg",
                badgeBg: "#81C784",
                badgeFg: "#1B6328"
            },
            {
                id: "system",
                title: "System",
                subtitle: "Languages, gestures, time",
                icon: "settings_fill_24dp.svg",
                badgeBg: "#E0E0E0",
                badgeFg: "#45474A"
            },
            {
                id: "about",
                title: "About device",
                subtitle: root.deviceSummary,
                icon: "info_fill_24dp.svg",
                badgeBg: "#E0E0E0",
                badgeFg: "#45474A"
            }
        ],
        [
            {
                id: "privacy",
                title: "Security & privacy",
                subtitle: "Sensitive content, auto enabling",
                icon: "shield_fill_24dp.svg",
                badgeBg: "#4FC3F7",
                badgeFg: "#005575"
            },
            {
                id: "wellbeing",
                title: "Digital Wellbeing",
                subtitle: WellbeingService.formatDuration(WellbeingService.totalSeconds),
                icon: "digital_wellbeing_24dp.svg",
                badgeBg: "#4DD0E1",
                badgeFg: "#005863"
            }

        ],
        [
            {
                id: "accessibility",
                title: "Accessibility",
                subtitle: "Display, interaction, audio",
                icon: "accessibility_24dp.svg",
                badgeBg: "#B39DDB",
                badgeFg: "#49277D"
            }
        ]
    ]
    readonly property var filteredGroups: {
        const q = root.searchQuery.trim().toLowerCase();
        if (q === "") return root.categoryGroups;
        const out = [];
        for (let g = 0; g < root.categoryGroups.length; ++g) {
            const matches = root.categoryGroups[g].filter(item =>
                item.title.toLowerCase().includes(q) ||
                item.subtitle.toLowerCase().includes(q)
            );
            if (matches.length > 0) out.push(matches);
        }
        return out;
    }
    readonly property var contextualSearchGroups: SettingsSearch.search(root.searchQuery)

    Item {
        id: windowContent
        anchors.fill: parent
        focus: true

        MouseArea {
            anchors.fill: parent
            propagateComposedEvents: true
            onPressed: (mouse) => {
                if (searchInput.activeFocus) {
                    searchInput.focus = false;
                }
                mouse.accepted = false;
            }
        }

        RowLayout {
            id: mainRow
            anchors.fill: parent
            spacing: 0
            // Navigation sidebar and search results.

            Rectangle {
                id: sidebarPane
                visible: !root.isCompact || !root.compactShowingDetail
                Layout.fillHeight: true
                Layout.fillWidth: root.isCompact
                Layout.preferredWidth: root.isCompact ? -1 : Properties.settingsSidebarWidth
                color: root.isCompact ? Colors.surface : Colors.surfaceContainerLow
                opacity: root.isCompact ? root.compactOpacity : 1.0
                clip: true
                transform: Translate {
                    x: root.isCompact ? root.compactOffsetX : 0.0
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.topMargin: Properties.windowPadding
                    anchors.leftMargin: Properties.windowPadding
                    anchors.rightMargin: Properties.windowPadding
                    anchors.bottomMargin: 0
                    spacing: Properties.unionMargin
                    // Pixel Search Settings Pill

                    Rectangle {
                        Layout.fillWidth: true
                        height: Properties.pillHeight + 8
                        radius: height / 2
                        color: Colors.surfaceContainerLowest
                        border.width: 1
                        border.color: searchInput.activeFocus ? Colors.primary : Colors.outlineVariant

                        Behavior on border.color {
                            ColorAnimation {
                                duration: Animations.expressiveFastEffectsDuration
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Animations.expressiveFastEffectsCurve
                            }
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 16
                            anchors.rightMargin: 12
                            spacing: 10

                            Item {
                                Layout.preferredWidth: Properties.popupIconSize
                                Layout.preferredHeight: Properties.popupIconSize

                                Image {
                                    id: searchIconImg
                                    anchors.fill: parent
                                    visible: false
                                    sourceSize: Qt.size(width * 2, height * 2)
                                    source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("search_24dp.svg"))
                                }

                                MultiEffect {
                                    anchors.fill: searchIconImg
                                    source: searchIconImg
                                    autoPaddingEnabled: false
                                    colorization: 1.0
                                    colorizationColor: Colors.surfaceVariantOn
                                }
                            }

                            TextInput {
                                id: searchInput
                                Layout.fillWidth: true
                                font.family: googleSansFlex.name
                                font.pixelSize: Properties.fontBodyMedium
                                color: Colors.surfaceOn
                                clip: true
                                selectByMouse: true
                                onTextChanged: root.searchQuery = text

                                Text {
                                    anchors.fill: parent
                                    verticalAlignment: Text.AlignVCenter
                                    text: "Search settings"
                                    font: searchInput.font
                                    color: Colors.surfaceVariantOn
                                    visible: searchInput.text.length === 0
                                }
                            }
                            // Clear search button

                            Item {
                                visible: searchInput.text.length > 0
                                Layout.preferredWidth: Properties.popupIconSize
                                Layout.preferredHeight: Properties.popupIconSize

                                Image {
                                    id: clearIconImg
                                    anchors.fill: parent
                                    visible: false
                                    sourceSize: Qt.size(width * 2, height * 2)
                                    source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("close_24dp.svg"))
                                }

                                MultiEffect {
                                    anchors.fill: clearIconImg
                                    source: clearIconImg
                                    autoPaddingEnabled: false
                                    colorization: 1.0
                                    colorizationColor: Colors.surfaceVariantOn
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        searchInput.text = "";
                                        searchInput.forceActiveFocus();
                                    }
                                }
                            }
                        }
                    }
                    // Scrollable Category List + Contextual Sub-page / Setting Search Results

                    Flickable {
                        id: sidebarFlick
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        contentWidth: width
                        contentHeight: groupsColumn.implicitHeight + Properties.unionMargin * 2
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds

                        Column {
                            id: groupsColumn
                            width: sidebarFlick.width
                            spacing: Properties.unionMargin + 4
                            // 1. Matching Top-Level Categories

                            Repeater {
                                model: root.filteredGroups

                                Column {
                                    id: groupBox
                                    required property var modelData
                                    width: groupsColumn.width
                                    spacing: Properties.popupListSpacing

                                    Repeater {
                                        model: groupBox.modelData

                                        M3SegmentedItem {
                                            required property int index
                                            required property var modelData
                                            width: groupBox.width
                                            rowIndex: index
                                            count: groupBox.modelData.length
                                            title: modelData.title
                                            subtitle: modelData.subtitle
                                            iconSource: modelData.iconUrl ? modelData.iconUrl : Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + (modelData.icon))
                                            iconFallback: modelData.id === "account" ? root.userDisplayName.charAt(0).toUpperCase() : ""
                                            badgeColor: modelData.badgeBg
                                            badgeIconColor: modelData.badgeFg
                                            enabled: modelData.id !== "accessibility"
                                            visible: modelData.id !== "accessibility" || DevOptionsService.showAccessibility
                                            opacity: modelData.id === "accessibility" ? 0.45 : 1.0
                                            active: !root.isCompact && root.currentPageId === modelData.id
                                            showChevron: false
                                            onClicked: {
                                                searchInput.focus = false;
                                                root.navigateToSetting(modelData.id, "main", null);
                                            }
                                        }
                                    }
                                }
                            }
                            // Search results grouped by page.

                            Repeater {
                                model: root.contextualSearchGroups

                                Column {
                                    id: ctxGroupBox
                                    required property var modelData
                                    width: groupsColumn.width
                                    spacing: Properties.unionSpacing
                                    // Link to the result's page.

                                    Text {
                                        text: ctxGroupBox.modelData.group
                                        color: Colors.primary
                                        font.family: googleSansFlex.name
                                        font.pixelSize: Properties.fontLabelSmall
                                        font.weight: Font.DemiBold
                                        leftPadding: Properties.unionSpacing
                                        elide: Text.ElideRight
                                        width: parent.width

                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                const first = ctxGroupBox.modelData.items;
                                                if (first) {
                                                    searchInput.focus = false;
                                                    root.navigateToSetting(first.pageId, first.subPage, null);
                                                }
                                            }
                                        }
                                    }

                                    Column {
                                        width: ctxGroupBox.width
                                        spacing: Properties.popupListSpacing

                                        Repeater {
                                            model: ctxGroupBox.modelData.items

                                            M3SegmentedItem {
                                                required property int index
                                                required property var modelData
                                                width: ctxGroupBox.width
                                                rowIndex: index
                                                count: ctxGroupBox.modelData.items.length
                                                title: modelData.title
                                                subtitle: modelData.subtitle
                                                hideIcon: true
                                                showSwitch: modelData.type === "toggle"
                                                checked: modelData.type === "toggle" && modelData.getChecked ? modelData.getChecked() : false
                                                showChevron: modelData.type !== "toggle"
                                                onToggled: {
                                                    if (modelData.type === "toggle" && modelData.toggleValue) {
                                                        modelData.toggleValue();
                                                    }
                                                }
                                                onClicked: {
                                                    searchInput.focus = false;
                                                    root.navigateToSetting(modelData.pageId, modelData.subPage, null);
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                            // Empty search state

                            Text {
                                visible: root.searchQuery.trim().length > 0 && root.filteredGroups.length === 0 && root.contextualSearchGroups.length === 0
                                width: groupsColumn.width
                                topPadding: 28
                                text: "No matching settings"
                                color: Colors.outline
                                font.family: googleSansFlex.name
                                font.pixelSize: Properties.fontBodyMedium
                                horizontalAlignment: Text.AlignHCenter
                            }
                        }
                    }
                }
            }
            // Right content panel.

            Item {
                id: rightPanel
                visible: !root.isCompact || root.compactShowingDetail
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumWidth: 0
                clip: true
                opacity: root.isCompact ? root.compactOpacity : 1.0
                transform: Translate {
                    x: root.isCompact ? root.compactOffsetX : 0.0
                }
                function indexOfCategory(catId) {
                    let idx = 0;
                    for (let g = 0; g < root.categoryGroups.length; ++g) {
                        for (let i = 0; i < root.categoryGroups[g].length; ++i) {
                            if (root.categoryGroups[g][i].id === catId) return idx;
                            idx++;
                        }
                    }
                    return 0;
                }
                property int lastCategoryIndex: 0
                readonly property var activeCategory: {
                    for (let g = 0; g < root.categoryGroups.length; ++g) {
                        for (let i = 0; i < root.categoryGroups[g].length; ++i) {
                            if (root.categoryGroups[g][i].id === root.currentPageId) {
                                return root.categoryGroups[g][i];
                            }
                        }
                    }
                    return root.categoryGroups;
                }
                property real pageOpacity: 1.0
                property real pageOffsetY: 0.0

                Connections {
                    target: root
                    function onCurrentPageIdChanged() {
                        const nextIdx = rightPanel.indexOfCategory(root.currentPageId);
                        const movingDown = nextIdx >= rightPanel.lastCategoryIndex;
                        rightPanel.lastCategoryIndex = nextIdx;
                        pageFlick.contentY = 0;
                        if (!root.isCompact) {
                            pageSwitchAnim.stop();
                            rightPanel.pageOpacity = 0.0;
                            rightPanel.pageOffsetY = movingDown ? 22.0 : -22.0;
                            pageSwitchAnim.restart();
                        } else {
                            rightPanel.pageOpacity = 1.0;
                            rightPanel.pageOffsetY = 0.0;
                        }
                    }
                }

                ParallelAnimation {
                    id: pageSwitchAnim

                    NumberAnimation {
                        target: rightPanel
                        property: "pageOpacity"
                        to: 1.0
                        duration: Animations.expressiveFastEffectsDuration
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Animations.expressiveFastEffectsCurve
                    }

                    NumberAnimation {
                        target: rightPanel
                        property: "pageOffsetY"
                        to: 0.0
                        duration: Animations.expressiveDefaultSpatialDuration
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Animations.expressiveDefaultSpatialCurve
                    }
                }

                Flickable {
                    id: pageFlick
                    anchors.fill: parent
                    contentWidth: width
                    contentHeight: pageColumn.implicitHeight + Properties.windowPadding * 2
                    flickableDirection: Flickable.VerticalFlick
                    boundsBehavior: Flickable.StopAtBounds
                    clip: true

                    Column {
                        id: pageColumn
                        readonly property real sidePad: Properties.windowPadding
                        x: sidePad
                        y: sidePad
                        width: Math.max(200, pageFlick.width - (sidePad * 2))
                        spacing: 18
                        opacity: rightPanel.pageOpacity
                        transform: Translate {
                            y: rightPanel.pageOffsetY
                        }
                        // Back bar for compact layouts.

                        M3SubPageHeader {
                            visible: root.isCompact && !(pageLoader.item && pageLoader.item.subPage !== undefined && pageLoader.item.subPage !== "main")
                            width: parent.width
                            title: "Settings"
                            onBackClicked: root.navigateCompact(false)
                        }
                        // Expressive M3 Page Header

                        Column {
                            width: parent.width
                            spacing: Properties.sys.grid.xs

                            Text {
                                text: rightPanel.activeCategory?.title ?? ""
                                font.family: googleSansFlex.name
                                font.pixelSize: Properties.fontHeadlineMedium
                                font.weight: Font.DemiBold
                                color: Colors.surfaceOn
                            }

                            Text {
                                visible: text.length > 0
                                text: rightPanel.activeCategory?.subtitle ?? ""
                                font.family: googleSansFlex.name
                                font.pixelSize: Properties.fontBodyMedium
                                color: Colors.outline
                            }
                        }
                        // Load the selected settings page.

                        Loader {
                            id: pageLoader
                            width: parent.width
                            source: Qt.resolvedUrl("../pages/" + root.currentPageId + "/Page.qml")
                            onLoaded: {
                                if (!item) return;
                                if (item.hasOwnProperty("settingsRoot")) {
                                    item.settingsRoot = root;
                                }
                                if (item.applyRoute && Properties.settingsTargetPage === root.currentPageId && Properties.settingsTargetSubPage.length > 0) {
                                    item.applyRoute(Properties.settingsTargetSubPage, Properties.settingsTargetPayload);
                                    Properties.settingsTargetSubPage = "";
                                    Properties.settingsTargetPayload = null;
                                }
                            }
                        }
                        // Fallback for pages that are not available.

                        Text {
                            visible: pageLoader.status === Loader.Error
                            width: parent.width
                            topPadding: Properties.sys.grid.xxxl
                            text: (rightPanel.activeCategory?.title ?? "This") + " settings coming soon"
                            font.family: googleSansFlex.name
                            font.pixelSize: Properties.fontBodyMedium
                            color: Colors.outline
                            horizontalAlignment: Text.AlignHCenter
                        }
                    }
                }
            }
        }
        // Shared image crop dialog.

        ImageCropDialog {
            id: globalCropDialog
            z: 50
            onApplied: {
                if (root._cropCallback) {
                    root._cropCallback();
                    root._cropCallback = null;
                }
            }
        }
        // Shared image picker dialog.

        Dialogs.ImagePickerDialog {
            id: globalImagePicker
            z: 55
            onFileSelected: (path) => {
                if (root._imagePickerCallback) {
                    const cb = root._imagePickerCallback;
                    root._imagePickerCallback = null;
                    cb(path);
                }
            }
            onCancelled: root._imagePickerCallback = null
        }
        // Shared time picker dialog.

        TimePickerDialog {
            id: globalTimePicker
            z: 50
            onAccepted: (h24, m) => {
                if (root._timePickerCallback) {
                    root._timePickerCallback(h24, m);
                    root._timePickerCallback = null;
                }
            }
        }

        TextInputDialog {
            id: globalTextInput
            z: 50
            onAccepted: (val) => {
                if (root._textInputCallback) {
                    root._textInputCallback(val);
                    root._textInputCallback = null;
                }
            }
        }

        Dialogs.PasswordDialog {
            id: globalPasswordDialog
            z: 50
            onAccepted: (val) => {
                if (root._passwordInputCallback) {
                    const cb = root._passwordInputCallback;
                    root._passwordInputCallback = null;
                    cb(val);
                }
            }
            onCancelled: root._passwordInputCallback = null
        }

        KeybindEditorDialog {
            id: globalKeybindEditor
            z: 50
            onSaved: (idx, entry) => KeybindService.upsertBind(idx, entry)
            onRemoved: (idx) => KeybindService.removeBind(idx)
        }

        Dialogs.ConfirmDialog {
            id: globalConfirmDialog
            z: 50
            onAccepted: {
                if (root._confirmCallback) {
                    const cb = root._confirmCallback;
                    root._confirmCallback = null;
                    cb();
                }
            }
            onCancelled: root._confirmCallback = null
        }

    }
}
