// layers/pages/system/KeybindsView.qml

import QtQuick
import Quickshell
import QtQuick.Layouts
import "../../.."
import "../../../config"
import "../../../components"
import "../../../M3"
import "../../../services"
Column {
    id: viewRoot
    property var settingsRoot: null
    width: parent ? parent.width : 540
    spacing: Properties.sys.grid.xl

    property string searchQuery: ""

    readonly property var categoryOrder: ["System & windows", "Apps & commands", "Workspaces"]

    readonly property var groupedBinds: {
        const q = searchQuery.trim().toLowerCase();
        const all = KeybindService.binds;
        const groups = [];

        for (let c = 0; c < categoryOrder.length; ++c) {
            const catName = categoryOrder[c];
            const items = [];
            for (let i = 0; i < all.length; ++i) {
                const b = all[i];
                if (b.category !== catName) continue;
                const matches = q === "" ||
                    (b.title || "").toLowerCase().includes(q) ||
                    (b.combo || "").toLowerCase().includes(q) ||
                    (b.dispatcher || "").toLowerCase().includes(q) ||
                    (b.arg || "").toLowerCase().includes(q);
                if (matches) {
                    items.push({ bind: b, sourceIndex: i });
                }
            }
            if (items.length > 0) {
                groups.push({ name: catName, items: items });
            }
        }
        return groups;
    }

    FontLoader {
        id: googleSansFlex
        source: "../../../fonts/GoogleSansFlex.ttf"
    }

    function buildKeyTokens(modsStr, keyStr) {
        const tokens = [];
        const rawMods = (modsStr || "").split(/[\s_+]+/).filter(Boolean);
        for (let i = 0; i < rawMods.length; ++i) {
            const up = rawMods[i].toUpperCase();
            if (up === "SUPER" || up === "MOD4") {
                tokens.push({ icon: "\udb81\ude33", label: "Meta", isMod: true });
            } else if (up === "CTRL" || up === "CONTROL") {
                tokens.push({ icon: "\udb81\ude34", label: "Ctrl", isMod: true });
            } else if (up === "ALT" || up === "MOD1") {
                tokens.push({ icon: "\udb81\ude35", label: "Alt", isMod: true });
            } else if (up === "SHIFT") {
                tokens.push({ icon: "\udb81\ude36", label: "Shift", isMod: true });
            } else {
                tokens.push({ icon: "", label: rawMods[i], isMod: true });
            }
        }

        const k = (keyStr || "").trim();
        if (k !== "") {
            const low = k.toLowerCase();
            const keyMap = {
                "return": { icon: "\udb80\udf11", label: "Enter" },
                "enter": { icon: "\udb80\udf11", label: "Enter" },
                "space": { icon: "\udb84\udc50", label: "Space" },
                "backspace": { icon: "\udb80\udc6e", label: "Backspace" },
                "tab": { icon: "\udb81\udcb2", label: "Tab" },
                "escape": { icon: "", label: "Esc" },
                "left": { icon: "", label: "←" },
                "right": { icon: "", label: "→" },
                "up": { icon: "", label: "↑" },
                "down": { icon: "", label: "↓" },
                "mouse:272": { icon: "\udb80\udf7d", label: "Left Click" },
                "mouse:273": { icon: "\udb80\udf7d", label: "Right Click" },
                "mouse_up": { icon: "\udb80\udf7d", label: "Scroll Up" },
                "mouse_down": { icon: "\udb80\udf7d", label: "Scroll Down" },
                "equal": { icon: "", label: "=" },
                "minus": { icon: "", label: "-" },
                "plus": { icon: "", label: "+" }
            };
            if (keyMap[low]) {
                tokens.push({ icon: keyMap[low].icon, label: keyMap[low].label, isMod: false });
            } else if (low.startsWith("xf86audio")) {
                tokens.push({ icon: "\udb81\udd7e", label: k.replace(/^XF86Audio/i, ""), isMod: false });
            } else if (low.startsWith("xf86monbrightness")) {
                tokens.push({ icon: "\udb80\udce0", label: k.replace(/^XF86MonBrightness/i, "Brightness "), isMod: false });
            } else {
                tokens.push({ icon: "", label: k.length === 1 ? k.toUpperCase() : k, isMod: false });
            }
        }
        return tokens;
    }

    // Subtitle
    Text {
        width: parent.width
        leftPadding: Properties.sys.grid.xs
        rightPadding: Properties.sys.grid.xs
        text: "Tap any shortcut to customize its key combination or action."
        font.family: googleSansFlex.name
        font.pixelSize: Properties.fontBodySmall
        color: Colors.surfaceVariantOn
        wrapMode: Text.WordWrap
    }

    // Search pill + New shortcut button
    RowLayout {
        width: parent.width
        spacing: Properties.unionMargin

        Rectangle {
            Layout.fillWidth: true
            height: Properties.pillHeight + 2
            radius: height / 2
            color: Colors.surfaceContainerLowest
            border.width: 1
            border.color: searchInput.activeFocus ? Colors.primary : Colors.outlineVariant

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 16
                anchors.rightMargin: 14
                spacing: 8

                TextInput {
                    id: searchInput
                    Layout.fillWidth: true
                    font.family: googleSansFlex.name
                    font.pixelSize: Properties.fontBodyMedium
                    color: Colors.surfaceOn
                    clip: true
                    selectByMouse: true
                    onTextChanged: viewRoot.searchQuery = text

                    Text {
                        anchors.fill: parent
                        verticalAlignment: Text.AlignVCenter
                        text: "Search shortcuts"
                        font: searchInput.font
                        color: Colors.surfaceVariantOn
                        visible: searchInput.text.length === 0
                    }
                }
            }
        }

        M3PillButton {
            text: "New shortcut"
            variant: "filled"
            iconSource: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("add_24dp.svg"))
            onClicked: {
                if (viewRoot.settingsRoot && viewRoot.settingsRoot.openKeybindEditor) {
                    viewRoot.settingsRoot.openKeybindEditor({});
                }
            }
        }
    }

    // Loading indicator
    M3LoadingIndicator {
        visible: KeybindService.loading
        anchors.horizontalCenter: parent.horizontalCenter
    }

    // Empty state
    Text {
        visible: !KeybindService.loading && viewRoot.groupedBinds.length === 0
        width: parent.width
        topPadding: 20
        bottomPadding: 20
        text: viewRoot.searchQuery.trim().length > 0
            ? "No matching shortcuts"
            : "No shortcuts configured yet"
        font.family: googleSansFlex.name
        font.pixelSize: Properties.fontBodyMedium
        color: Colors.outline
        horizontalAlignment: Text.AlignHCenter
    }

    // Categorized Pixel Shortcut Cards
    Repeater {
        model: KeybindService.loading ? [] : viewRoot.groupedBinds

        Column {
            id: sectionCol
            required property var modelData
            width: viewRoot.width
            spacing: Properties.unionPadding

            Text {
                text: sectionCol.modelData.name
                color: Colors.primary
                font.family: googleSansFlex.name
                font.pixelSize: Properties.fontLabelSmall
                font.weight: Font.DemiBold
                leftPadding: Properties.sys.grid.xs
            }

            Column {
                width: parent.width
                spacing: Properties.popupListSpacing

                Repeater {
                    model: sectionCol.modelData.items

                    Rectangle {
                        id: shortcutRow
                        required property var modelData
                        required property int index

                        readonly property int totalCount: sectionCol.modelData.items.length
                        readonly property bool isFirst: index === 0
                        readonly property bool isLast: index === totalCount - 1
                        readonly property var keyTokens: viewRoot.buildKeyTokens(
                            shortcutRow.modelData.bind.mods,
                            shortcutRow.modelData.bind.key
                        )

                        width: parent.width
                        height: Properties.popupItemHeight + 2
                        topLeftRadius: isFirst ? Properties.popupItemOuterRadius : Properties.popupItemInnerRadius
                        topRightRadius: isFirst ? Properties.popupItemOuterRadius : Properties.popupItemInnerRadius
                        bottomLeftRadius: isLast ? Properties.popupItemOuterRadius : Properties.popupItemInnerRadius
                        bottomRightRadius: isLast ? Properties.popupItemOuterRadius : Properties.popupItemInnerRadius
                        clip: true

                        color: rowMouse.containsMouse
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
                            id: rowRipple
                            anchors.fill: parent
rippleColor: Qt.alpha(Colors.surfaceOn, 0.12)
}
RowLayout {
id: rowLayout
anchors.fill: parent
anchors.leftMargin: 16
anchors.rightMargin: 14
spacing: 12
Text {
Layout.fillWidth: true
Layout.alignment: Qt.AlignVCenter
text: shortcutRow.modelData.bind.title
font.family: googleSansFlex.name
font.pixelSize: Properties.fontTitleSmall
font.weight: Font.Medium
color: Colors.surfaceOn
elide: Text.ElideRight
}
Row {
Layout.alignment: Qt.AlignVCenter
spacing: 4
Repeater {
model: shortcutRow.keyTokens
Row {
id: tokenDelegate
required property var modelData
required property int index
spacing: 4
Text {
visible: tokenDelegate.index > 0
anchors.verticalCenter: parent.verticalCenter
text: "+"
font.family: googleSansFlex.name
font.pixelSize: 10
font.weight: Font.Bold
color: Colors.outline
}
Rectangle {
anchors.verticalCenter: parent.verticalCenter
height: 24
implicitWidth: chipRow.implicitWidth + 14
radius: 7
color: tokenDelegate.modelData.isMod ? Colors.primary : Colors.secondaryContainer
Row {
id: chipRow
anchors.centerIn: parent
spacing: 4
Text {
visible: tokenDelegate.modelData.icon !== ""
anchors.verticalCenter: parent.verticalCenter
text: tokenDelegate.modelData.icon
font.pixelSize: 12
color: tokenDelegate.modelData.isMod ? Colors.primaryOn : Colors.secondaryContainerOn
}
Text {
visible: tokenDelegate.modelData.label !== ""
anchors.verticalCenter: parent.verticalCenter
text: tokenDelegate.modelData.label
font.family: googleSansFlex.name
font.pixelSize: 11
font.weight: Font.DemiBold
color: tokenDelegate.modelData.isMod ? Colors.primaryOn : Colors.secondaryContainerOn
}
}
}
}
}
}
}
MouseArea {
id: rowMouse
anchors.fill: parent
hoverEnabled: true
cursorShape: Qt.PointingHandCursor
onPressed: (m) => rowRipple.burst(m.x, m.y)
onClicked: {
if (viewRoot.settingsRoot && viewRoot.settingsRoot.openKeybindEditor) {
viewRoot.settingsRoot.openKeybindEditor({
index: shortcutRow.modelData.sourceIndex,
item: shortcutRow.modelData.bind
});
}
}
}
}
}
}
}
}
}