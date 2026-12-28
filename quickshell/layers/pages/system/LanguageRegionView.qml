// layers/pages/system/LanguageRegionView.qml

import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import "../../.."
import "../../../config"
import "../../../components"
import "../../../M3"
import "../../../services"
Column {
    id: langRoot
    width: parent ? parent.width : 540
    spacing: Properties.sys.grid.xl

    signal openAddLanguageRequested()

    property var preferredLanguages: [
        {
            code: "en_US.UTF-8", title: "English (United States)"
        }
    ]

    property string regionPreference: Config.system?.regionPreference || "United States"
    property string temperatureUnit: Config.system?.temperatureUnit || "celsius"
    property string measurementSystem: Config.system?.measurementSystem || "metric"
    property string firstDayOfWeek: Config.system?.firstDayOfWeek || "monday"

    readonly property var regionOptions: [
        {
            label: "Russia", value: "Russia"
        },
        {
            label: "United States", value: "United States"
        },
        {
            label: "United Kingdom", value: "United Kingdom"
        },
        {
            label: "Germany", value: "Germany"
        },
        {
            label: "Kazakhstan", value: "Kazakhstan"
        },
        {
            label: "Belarus", value: "Belarus"
        },
        {
            label: "Japan", value: "Japan"
        }
    ]

    readonly property var temperatureOptions: [
        {
            label: "Celsius (°C)", value: "celsius"
        },
        {
            label: "Fahrenheit (°F)", value: "fahrenheit"
        }
    ]

    readonly property var measurementOptions: [
        {
            label: "Metric", value: "metric"
        },
        {
            label: "Imperial (US)", value: "imperial_us"
        },
        {
            label: "Imperial (UK)", value: "imperial_uk"
        }
    ]

    readonly property var firstDayOptions: [
        {
            label: "Monday", value: "monday"
        },
        {
            label: "Sunday", value: "sunday"
        },
        {
            label: "Saturday", value: "saturday"
        }
    ]

    function indexFor(list, val) {
        for (let i = 0; i < list.length; ++i) {
            if (list[i].value === val) return i;
        }
        return 0;
    }

    function loadSavedLanguages() {
        const raw = Config.system?.preferredLanguagesJson;
        if (!raw) return;
        try {
            const arr = JSON.parse(raw);
            if (Array.isArray(arr) && arr.length > 0 && arr[0] && arr[0].title) {
                preferredLanguages = arr;
            }
        } catch (e) {}
    }

    function saveLanguages(list) {
        if (!Array.isArray(list) || list.length === 0) return;
        preferredLanguages = list;
        if (Config.system && "preferredLanguagesJson" in Config.system) {
            Config.system.preferredLanguagesJson = JSON.stringify(list);
            Config.save();
        }
        const first = list[0];
        const primaryCode = (first && first.code) ? first.code : "en_US.UTF-8";
        const langChain = list
        .filter(item => item && item.code)
        .map(item => String(item.code).split(".")[0])
        .join(":");

        const xkbList = xkbCodesForLanguages(list);
        const kbLayout = xkbList.join(",");
        const kbOptions = xkbList.length > 1 ? "grp:win_space_toggle" : "";

        writeLocaleProc.running = false;
        writeLocaleProc.command = [
            "python3", "-c",
            "import os, re, subprocess, sys\n" +
            "primary_code, lang_chain, kb_layout, kb_options = sys.argv[1:5]\n" +
            "home = os.path.expanduser('~')\n" +
            "env_dir = os.path.join(home, '.config', 'environment.d')\n" +
            "os.makedirs(env_dir, exist_ok=True)\n" +
            "with open(os.path.join(env_dir, 'locale.conf'), 'w') as f:\n" +
            "    f.write(f'LANG={primary_code}\\nLANGUAGE={lang_chain}\\n')\n" +
            "hypr_dir = os.path.join(os.environ.get('XDG_CONFIG_HOME') or os.path.join(home, '.config'), 'hypr')\n" +
            "input_lua = os.path.join(hypr_dir, 'input.lua')\n" +
            "if os.path.isfile(input_lua):\n" +
            "    with open(input_lua, 'r', errors='replace') as f: txt = f.read()\n" +
            "    if re.search(r'kb_layout\\s*=', txt): txt = re.sub(r'kb_layout\\s*=\\s*\"[^\"]*\"', f'kb_layout = \"{kb_layout}\"', txt)\n" +
            "    else: txt += f'\\nhl.config({{ input = {{ kb_layout = \"{kb_layout}\", kb_options = \"{kb_options}\" }} }})\\n'\n" +
            "    if re.search(r'kb_options\\s*=', txt): txt = re.sub(r'kb_options\\s*=\\s*\"[^\"]*\"', f'kb_options = \"{kb_options}\"', txt)\n" +
            "    with open(input_lua, 'w') as f: f.write(txt)\n" +
            "subprocess.call(['hyprctl', 'keyword', 'input:kb_layout', kb_layout], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)\n" +
            "subprocess.call(['hyprctl', 'keyword', 'input:kb_options', kb_options], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)\n",
            primaryCode, langChain, kbLayout, kbOptions
        ];
        writeLocaleProc.running = true;
    }

    function xkbCodesForLanguages(list) {
        const map = { en: "us", ru: "ru", de: "de", fr: "fr", es: "es", it: "it", pt: "pt", pl: "pl", be: "by", kk: "kz", ja: "jp", ko: "kr", zh: "cn", tr: "tr", ar: "ara", he: "il", fi: "fi", sv: "se", nb: "no", da: "dk", nl: "nl", cs: "cz", sk: "sk", hu: "hu", ro: "ro", bg: "bg", el: "gr", vi: "vn", th: "th" };
        const out = [];
        for (let i = 0; i < list.length; ++i) {
            const item = list[i];
            if (!item || !item.code) continue;
            const lang = String(item.code).split("_")[0].split(".")[0].toLowerCase();
            const xkb = map[lang] || lang;
            if (xkb && out.indexOf(xkb) === -1) out.push(xkb);
        }
        return out.length > 0 ? out : ["us"];
    }

    function promoteLanguage(idx) {
        if (idx <= 0 || idx >= preferredLanguages.length) return;
        const copy = preferredLanguages.slice();
        const removed = copy.splice(idx, 1);
        if (removed && removed.length > 0 && removed[0]) {
            copy.unshift(removed[0]);
            saveLanguages(copy);
        }
    }

    function removeLanguage(idx) {
        if (preferredLanguages.length <= 1 || idx < 0 || idx >= preferredLanguages.length) return;
        const copy = preferredLanguages.slice();
        copy.splice(idx, 1);
        saveLanguages(copy);
    }

    function addLanguage(code, title) {
        if (!code || !title) return;
        for (let i = 0; i < preferredLanguages.length; ++i) {
            if (preferredLanguages[i] && preferredLanguages[i].code === code) return;
        }
        const copy = preferredLanguages.slice();
        copy.push( {
            code: code, title: title
        });
        saveLanguages(copy);
    }

    onRegionPreferenceChanged: {
        if (Config.system && "regionPreference" in Config.system && Config.system.regionPreference !== regionPreference) {
            Config.system.regionPreference = regionPreference;
            Config.save();
        }
    }

    onTemperatureUnitChanged: {
        if (Config.system && "temperatureUnit" in Config.system && Config.system.temperatureUnit !== temperatureUnit) {
            Config.system.temperatureUnit = temperatureUnit;
            Config.save();
        }
    }

    onMeasurementSystemChanged: {
        if (Config.system && "measurementSystem" in Config.system && Config.system.measurementSystem !== measurementSystem) {
            Config.system.measurementSystem = measurementSystem;
            Config.save();
        }
    }

    onFirstDayOfWeekChanged: {
        if (Config.system && "firstDayOfWeek" in Config.system && Config.system.firstDayOfWeek !== firstDayOfWeek) {
            Config.system.firstDayOfWeek = firstDayOfWeek;
            Config.save();
        }
    }

    Process {
        id: writeLocaleProc
    }

    Connections {
        target: Config.system
        function onPreferredLanguagesJsonChanged() {
            langRoot.loadSavedLanguages();
        }
    }

    Component.onCompleted: loadSavedLanguages()

    FontLoader {
        id: googleSansFlex
        source: "../../../fonts/GoogleSansFlex.ttf"
    }

    // Intro Description

    Text {
        width: parent.width
        text: "Your device, apps, and websites use the first supported language from your preferred language list."
        color: Colors.surfaceVariantOn
        font.family: googleSansFlex.name
        font.pixelSize: Properties.fontBodyMedium
        wrapMode: Text.WordWrap
        leftPadding: Properties.sys.grid.xs
        rightPadding: Properties.sys.grid.xs
    }

    // Section 1: Preferred Languages

    Column {
        width: parent.width
        spacing: Properties.unionMargin

        Text {
            text: "Preferred Languages"
            color: Colors.primary
            font.family: googleSansFlex.name
            font.pixelSize: Properties.fontLabelSmall
            font.weight: Font.DemiBold
            leftPadding: Properties.sys.grid.xs
        }

        Column {
            id: langList
            width: parent.width
            spacing: Properties.popupListSpacing

            Repeater {
                model: langRoot.preferredLanguages

                Rectangle {
                    id: langRow
                    required property var modelData
                    required property int index

                    readonly property real outerR: Properties.popupItemOuterRadius
                    readonly property real innerR: Properties.popupItemInnerRadius
                    readonly property int totalCount: langRoot.preferredLanguages.length

                    width: langList.width
                    height: Properties.popupItemHeight + 10
                    clip: true
                    topLeftRadius: index === 0 ? outerR : innerR
                    topRightRadius: index === 0 ? outerR : innerR
                    bottomLeftRadius: index === totalCount - 1 ? outerR : innerR
                    bottomRightRadius: index === totalCount - 1 ? outerR : innerR

                    color: langMouse.containsMouse
                    ? Qt.alpha(Colors.secondary, 0.20)
                    : Qt.alpha(Colors.secondary, 0.10)

                    Behavior on color {
                        ColorAnimation {
                            duration: Animations.expressiveFastEffectsDuration
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Animations.expressiveFastEffectsCurve
                        }
                    }

                    Ripple {
                        id: langRipple
                        anchors.fill: parent
                        rippleColor: Qt.alpha(Colors.surfaceOn, 0.16)
                    }

                    MouseArea {
                        id: langMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: langRow.index > 0 ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onPressed: (m) => langRipple.burst(m.x, m.y)
                        onClicked: {
                            if (langRow.index > 0) {
                                langRoot.promoteLanguage(langRow.index);
                            }
                        }
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 20
                        anchors.rightMargin: 12
                        spacing: Properties.sys.grid.lg

                        // Rank number (1, 2, ...)

                        Text {
                            Layout.preferredWidth: 18
                            horizontalAlignment: Text.AlignHCenter
                            text: String(langRow.index + 1)
                            font.family: googleSansFlex.name
                            font.pixelSize: Properties.fontTitleMedium
                            font.weight: Font.Medium
                            color: Colors.surfaceOn
                        }

                        Column {
                            Layout.fillWidth: true
                            spacing: Properties.sys.grid.micro

                            Text {
                                text: langRow.modelData.title || ""
                                font.family: googleSansFlex.name
                                font.pixelSize: Properties.fontBodyMedium
                                font.weight: Font.Medium
                                color: Colors.surfaceOn
                                elide: Text.ElideRight
                                width: parent.width
                            }

                            Text {
                                text: langRow.index === 0 ? "Primary language" : "Tap to set as primary"
                                font.family: googleSansFlex.name
                                font.pixelSize: Properties.fontLabelSmall
                                color: Colors.outline
                                elide: Text.ElideRight
                                width: parent.width
                            }
                        }
                        // Remove button (only when more than 1 language is in list)

                        Rectangle {
                            visible: langRoot.preferredLanguages.length > 1
                            Layout.preferredWidth: 34
                            Layout.preferredHeight: 34
                            radius: 17
                            color: delMouse.containsMouse ? Qt.alpha(Colors.surfaceOn, 0.12) : "transparent"

                            Item {
                                anchors.centerIn: parent
                                width: Math.round(18 * Properties.displayScale)
                                height: Math.round(18 * Properties.displayScale)

                                Image {
                                    id: delSvg
                                    anchors.fill: parent
                                    visible: false
                                    sourceSize: Qt.size(Math.round(36 * Properties.displayScale), Math.round(36 * Properties.displayScale))
                                    source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("close_24dp.svg"))
                                }

                                MultiEffect {
                                    anchors.fill: delSvg
                                    source: delSvg
                                    autoPaddingEnabled: false
                                    colorization: 1.0
                                    colorizationColor: Colors.surfaceVariantOn
                                }
                            }

                            MouseArea {
                                id: delMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: langRoot.removeLanguage(langRow.index)
                            }
                        }
                    }
                }
            }
        }
        // "+ Add a language" Tonal Pill Button

        Rectangle {
            id: addLangBtn
            width: addLangRow.implicitWidth + 36
            height: 44
            radius: height / 2
            clip: true
            color: addLangMouse.containsMouse
            ? Qt.tint(Colors.secondaryContainer, Qt.alpha(Colors.surfaceOn, 0.08))
            : Colors.secondaryContainer

            Behavior on color {
                ColorAnimation {
                    duration: Animations.expressiveFastEffectsDuration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Animations.expressiveFastEffectsCurve
                }
            }

            Ripple {
                id: addLangRipple
                anchors.fill: parent
                rippleColor: Qt.alpha(Colors.secondaryContainerOn, 0.16)
            }

            Row {
                id: addLangRow
                anchors.centerIn: parent
                spacing: Properties.unionPadding

                Item {
                    width: Math.round(18 * Properties.displayScale)
                    height: Math.round(18 * Properties.displayScale)
                    anchors.verticalCenter: parent.verticalCenter

                    Image {
                        id: addSvg
                        anchors.fill: parent
                        visible: false
                        sourceSize: Qt.size(Math.round(36 * Properties.displayScale), Math.round(36 * Properties.displayScale))
                        source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("add_24dp.svg"))
                    }

                    MultiEffect {
                        anchors.fill: addSvg
                        source: addSvg
                        autoPaddingEnabled: false
                        colorization: 1.0
                        colorizationColor: Colors.secondaryContainerOn
                    }
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Add a language"
                    font.family: googleSansFlex.name
                    font.pixelSize: Properties.fontLabelMedium
                    font.weight: Font.DemiBold
                    color: Colors.secondaryContainerOn
                }
            }

            MouseArea {
                id: addLangMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onPressed: (m) => addLangRipple.burst(m.x, m.y)
                onClicked: langRoot.openAddLanguageRequested()
            }
        }
    }
    // Section 2: Regional preferences

    Column {
        width: parent.width
        spacing: Properties.unionPadding

        Text {
            text: "Regional preferences"
            color: Colors.primary
            font.family: googleSansFlex.name
            font.pixelSize: Properties.fontLabelSmall
            font.weight: Font.DemiBold
            leftPadding: Properties.sys.grid.xs
        }

        Column {
            width: parent.width
            spacing: Properties.popupListSpacing
            // Row 0: Region

            Rectangle {
                width: parent.width
                height: Properties.popupItemHeight + 8
                topLeftRadius: Properties.popupItemOuterRadius
                topRightRadius: Properties.popupItemOuterRadius
                bottomLeftRadius: Properties.popupItemInnerRadius
                bottomRightRadius: Properties.popupItemInnerRadius
                color: Qt.alpha(Colors.secondary, 0.10)

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Properties.popupItemPadding + 6
                    anchors.rightMargin: Properties.popupItemPadding
                    spacing: Properties.unionMargin

                    Column {
                        Layout.fillWidth: true
                        spacing: Properties.sys.grid.micro

                        Text {
                            text: "Region"
                            color: Colors.surfaceOn
                            font.family: googleSansFlex.name
                            font.pixelSize: Properties.fontBodyMedium
                            font.weight: Font.Medium
                        }

                        Text {
                            text: langRoot.regionPreference
                            color: Colors.outline
                            font.family: googleSansFlex.name
                            font.pixelSize: Properties.fontLabelSmall
                        }
                    }

                    M3Dropdown {
                        options: langRoot.regionOptions
                        currentIndex: langRoot.indexFor(langRoot.regionOptions, langRoot.regionPreference)
                        minTriggerWidth: 150
                        onActivated: (idx, val) => {
                            langRoot.regionPreference = val;
                        }
                    }
                }
            }
            // Row 1: Temperature

            Rectangle {
                width: parent.width
                height: Properties.popupItemHeight + 8
                radius: Properties.popupItemInnerRadius
                color: Qt.alpha(Colors.secondary, 0.10)

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Properties.popupItemPadding + 6
                    anchors.rightMargin: Properties.popupItemPadding
                    spacing: Properties.unionMargin

                    Column {
                        Layout.fillWidth: true
                        spacing: Properties.sys.grid.micro

                        Text {
                            text: "Temperature"
                            color: Colors.surfaceOn
                            font.family: googleSansFlex.name
                            font.pixelSize: Properties.fontBodyMedium
                            font.weight: Font.Medium
                        }

                        Text {
                            text: langRoot.temperatureUnit === "fahrenheit" ? "Fahrenheit (°F)" : "Celsius (°C)"
                            color: Colors.outline
                            font.family: googleSansFlex.name
                            font.pixelSize: Properties.fontLabelSmall
                        }
                    }

                    M3Dropdown {
                        options: langRoot.temperatureOptions
                        currentIndex: langRoot.indexFor(langRoot.temperatureOptions, langRoot.temperatureUnit)
                        minTriggerWidth: 150
                        onActivated: (idx, val) => {
                            langRoot.temperatureUnit = val;
                        }
                    }
                }
            }
            // Row 2: Measurement system

            Rectangle {
                width: parent.width
                height: Properties.popupItemHeight + 8
                radius: Properties.popupItemInnerRadius
                color: Qt.alpha(Colors.secondary, 0.10)

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Properties.popupItemPadding + 6
                    anchors.rightMargin: Properties.popupItemPadding
                    spacing: Properties.unionMargin

                    Column {
                        Layout.fillWidth: true
                        spacing: Properties.sys.grid.micro

                        Text {
                            text: "Measurement system"
                            color: Colors.surfaceOn
                            font.family: googleSansFlex.name
                            font.pixelSize: Properties.fontBodyMedium
                            font.weight: Font.Medium
                        }

                        Text {
                            text: {
                                if (langRoot.measurementSystem === "imperial_us") return "Imperial (US)";
                                if (langRoot.measurementSystem === "imperial_uk") return "Imperial (UK)";
                                return "Metric";
                            }
                            color: Colors.outline
                            font.family: googleSansFlex.name
                            font.pixelSize: Properties.fontLabelSmall
                        }
                    }

                    M3Dropdown {
                        options: langRoot.measurementOptions
                        currentIndex: langRoot.indexFor(langRoot.measurementOptions, langRoot.measurementSystem)
                        minTriggerWidth: 150
                        onActivated: (idx, val) => {
                            langRoot.measurementSystem = val;
                        }
                    }
                }
            }
            // Row 3: First day of week

            Rectangle {
                width: parent.width
                height: Properties.popupItemHeight + 8
                topLeftRadius: Properties.popupItemInnerRadius
                topRightRadius: Properties.popupItemInnerRadius
                bottomLeftRadius: Properties.popupItemOuterRadius
                bottomRightRadius: Properties.popupItemOuterRadius
                color: Qt.alpha(Colors.secondary, 0.10)

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Properties.popupItemPadding + 6
                    anchors.rightMargin: Properties.popupItemPadding
                    spacing: Properties.unionMargin

                    Column {
                        Layout.fillWidth: true
                        spacing: Properties.sys.grid.micro

                        Text {
                            text: "First day of week"
                            color: Colors.surfaceOn
                            font.family: googleSansFlex.name
                            font.pixelSize: Properties.fontBodyMedium
                            font.weight: Font.Medium
                        }

                        Text {
                            text: {
                                if (langRoot.firstDayOfWeek === "sunday") return "Sunday";
                                if (langRoot.firstDayOfWeek === "saturday") return "Saturday";
                                return "Monday";
                            }
                            color: Colors.outline
                            font.family: googleSansFlex.name
                            font.pixelSize: Properties.fontLabelSmall
                        }
                    }

                    M3Dropdown {
                        options: langRoot.firstDayOptions
                        currentIndex: langRoot.indexFor(langRoot.firstDayOptions, langRoot.firstDayOfWeek)
                        minTriggerWidth: 150
                        onActivated: (idx, val) => {
                            langRoot.firstDayOfWeek = val;
                        }
                    }
                }
            }
        }
    }
    // Footer Info Note

    Column {
        width: parent.width
        topPadding: Properties.sys.grid.xs
        spacing: 10

        Item {
            width: Math.round(20 * Properties.displayScale)
            height: Math.round(20 * Properties.displayScale)

            Image {
                id: infoSvg
                anchors.fill: parent
                visible: false
                sourceSize: Qt.size(Math.round(40 * Properties.displayScale), Math.round(40 * Properties.displayScale))
                source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("info_24dp.svg"))
            }

            MultiEffect {
                anchors.fill: infoSvg
                source: infoSvg
                autoPaddingEnabled: false
                colorization: 1.0
                colorizationColor: Colors.surfaceVariantOn
            }
        }

        Text {
            width: parent.width
            text: "If an app doesn't support regional preferences, the app will use its default locale settings."
            font.family: googleSansFlex.name
            font.pixelSize: Properties.fontLabelSmall
            color: Colors.surfaceVariantOn
            wrapMode: Text.WordWrap
        }
    }
}
