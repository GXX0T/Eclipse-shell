// M3/M3Dropdown.qml

import QtQuick
import Quickshell
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Window
import ".."
import "../config"
import "../components"
Item {
    id: dropdownRoot

    property string label: ""
    property var options: [] // Array of strings or { label, value }

    property int currentIndex: 0
    property string placeholder: "Select"
    property real minMenuWidth: 0
    property real maxMenuHeight: Properties.m3DropdownMaxMenuHeight
    property real minTriggerWidth: Properties.m3DropdownMinTriggerWidth
    property bool isOpen: false
    property bool openUpward: false
    property bool blocked: false
    property bool editable: false
    property string filterText: ""
    property real resolvedMenuHeight: Properties.m3DropdownDefaultMenuHeight
    property real resolvedMenuX: 0

    signal activated(int index, var value)

    readonly property real triggerLeftMargin: Properties.sys.grid.unit16
    readonly property real triggerRightMargin: Properties.unionMargin
    readonly property real triggerSpacing: Properties.m3DropdownTriggerSpacing
    readonly property real chevronSize: Properties.m3DropdownChevronSize
    readonly property real menuPadding: Properties.sys.shape.small
    readonly property real optionHorizontalPad: Properties.m3DropdownOptionHorizontalPad
    readonly property real optionHeight: Properties.m3DropdownOptionHeight
    readonly property real optionSpacing: Properties.sys.grid.xs
    readonly property real checkIconSpace: Properties.m3DropdownCheckIconSpace

    readonly property bool isEditing: editable && (filterInput.activeFocus || isOpen)

    readonly property var displayEntries: {
        const list = options || [];
        const q = (editable && isOpen) ? filterText.trim().toLowerCase() : "";
        const out = [];
        for (let i = 0; i < list.length; ++i) {
            const item = list[i];
            const lbl = (typeof item === "object" && item !== null)
                ? String(item.label ?? item.value ?? "")
                : String(item);
            const val = (typeof item === "object" && item !== null)
                ? (item.value !== undefined ? item.value : item.label)
                : item;
            if (q === "" || lbl.toLowerCase().indexOf(q) !== -1) {
                out.push({ sourceIndex: i, label: lbl, value: val });
            }
        }
        return out;
    }

    readonly property int optionCount: options ? options.length : 0
    readonly property int visibleOptionCount: displayEntries.length
    readonly property real totalListHeight: visibleOptionCount > 0
        ? (visibleOptionCount * optionHeight + (visibleOptionCount - 1) * optionSpacing)
        : optionHeight

    readonly property string currentLabel: {
        if (!options || options.length === 0) return placeholder;
        const idx = Math.max(0, Math.min(options.length - 1, currentIndex));
        const item = options[idx];
        if (item === undefined || item === null) return placeholder;
        return typeof item === "object" ? String(item.label ?? item.value ?? "") : String(item);
    }

    readonly property real widestOptionWidth: {
        let w = 0;
        for (let i = 0; i < optionCount; ++i) {
            const o = options[i];
            const s = (typeof o === "object" && o !== null)
                ? String(o.label ?? o.value ?? "")
                : String(o);
            w = Math.max(w, optionMetrics.advanceWidth(s));
        }
        return Math.ceil(w) + optionHorizontalPad * 2 + checkIconSpace + menuPadding * 2;
    }

    function openMenu() {
        const desiredH = Math.min(maxMenuHeight, totalListHeight + menuPadding * 2);
        const desiredW = Math.max(dropdownRoot.width, dropdownRoot.minMenuWidth, dropdownRoot.widestOptionWidth);
        const edgePad = Properties.sys.grid.md;
        const pos = dropdownRoot.mapToItem(null, 0, 0);
        const winH = (dropdownRoot.Window.window && dropdownRoot.Window.window.height > 0)
            ? dropdownRoot.Window.window.height
            : 900;
        const winW = (dropdownRoot.Window.window && dropdownRoot.Window.window.width > 0)
            ? dropdownRoot.Window.window.width
            : 1200;

        // Prefer right alignment when it fits; otherwise align left or clamp to the window.
        const rightAlignedX = dropdownRoot.width - desiredW;
        if (pos.x + rightAlignedX >= edgePad) {
            resolvedMenuX = rightAlignedX;
        } else if (pos.x + desiredW <= winW - edgePad) {
            resolvedMenuX = 0;
        } else {
            const minX = edgePad - pos.x;
            const maxX = (winW - edgePad - desiredW) - pos.x;
            resolvedMenuX = Math.max(minX, Math.min(maxX, rightAlignedX));
        }

        const spaceBelow = winH - (pos.y + dropdownRoot.height) - edgePad;
        const spaceAbove = pos.y - edgePad;

        if (spaceBelow < desiredH && spaceAbove > spaceBelow) {
            openUpward = true;
            resolvedMenuHeight = Math.min(desiredH, Math.max(optionHeight + menuPadding * 2, spaceAbove));
        } else {
            openUpward = false;
            resolvedMenuHeight = Math.min(desiredH, Math.max(optionHeight + menuPadding * 2, spaceBelow));
        }

        isOpen = true;
        menuPopup.open();
        if (editable) {
            filterInput.forceActiveFocus();
            filterInput.selectAll();
        }
    }

    implicitWidth: Math.max(
        minTriggerWidth,
        widestOptionWidth - (optionHorizontalPad * 2 + checkIconSpace + menuPadding * 2)
        + triggerLeftMargin + triggerRightMargin
        + triggerSpacing + chevronSize
    )
    implicitHeight: label.length > 0 ? Math.round(54 * Properties.displayScale) : Math.round(40 * Properties.displayScale)

    Layout.minimumWidth: minTriggerWidth
    Layout.preferredWidth: implicitWidth

    FontLoader {
        id: googleSansFlex
        source: "../fonts/GoogleSansFlex.ttf"
    }

    FontMetrics {
        id: optionMetrics
        font.family: googleSansFlex.name
        font.pixelSize: Properties.fontBodySmall
        font.weight: Font.Medium
    }

    // Material 3 Pill Dropdown Trigger
    Rectangle {
        id: triggerBox
        anchors.fill: parent
        radius: height / 2
        clip: true
        opacity: dropdownRoot.blocked ? 0.38 : 1.0
        color: dropdownRoot.isEditing
            ? Colors.surfaceContainerLowest
            : (dropdownRoot.isOpen
                ? Colors.surfaceContainerHighest
                : (triggerMouse.containsMouse ? Colors.surfaceContainerHighest : Colors.surfaceContainerHigh))
        border.width: dropdownRoot.isEditing ? Properties.sys.grid.micro : 0
        border.color: dropdownRoot.blocked ? Colors.outlineDisabled : Colors.primary

        Behavior on color {
            ColorAnimation {
                duration: 140
                easing.type: Easing.OutCubic
            }
        }

        Behavior on border.color {
            ColorAnimation {
                duration: 140
                easing.type: Easing.OutCubic
            }
        }

        Behavior on opacity {
            NumberAnimation {
                duration: 140
                easing.type: Easing.OutCubic
            }
        }

        Ripple {
            id: triggerRipple
            anchors.fill: parent
            maskRadius: height / 2
            rippleColor: Qt.alpha(Colors.surfaceOn, 0.12)
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: dropdownRoot.triggerLeftMargin
            anchors.rightMargin: dropdownRoot.triggerRightMargin
            spacing: dropdownRoot.triggerSpacing

            Column {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                spacing: Math.round(1 * Properties.displayScale)

                Text {
                    visible: dropdownRoot.label.length > 0
                    width: parent.width
                    text: dropdownRoot.label
                    font.family: googleSansFlex.name
                    font.pixelSize: Properties.fontLabelSmall
                    color: dropdownRoot.blocked ? Colors.surfaceOnDisabled
                        : (dropdownRoot.isOpen ? Colors.primary : Colors.surfaceVariantOn)
                    elide: Text.ElideRight
                }

                Text {
                    visible: !dropdownRoot.editable || !dropdownRoot.isOpen
                    width: parent.width
                    text: dropdownRoot.currentLabel
                    font.family: googleSansFlex.name
                    font.pixelSize: Properties.fontBodySmall
                    font.weight: Font.Medium
                    color: dropdownRoot.blocked ? Colors.surfaceOnDisabled : Colors.surfaceOn
                    elide: Text.ElideRight
                }

                TextInput {
                    id: filterInput
                    visible: dropdownRoot.editable && dropdownRoot.isOpen
                    width: parent.width
                    text: dropdownRoot.filterText
                    font.family: googleSansFlex.name
                    font.pixelSize: Properties.fontBodySmall
                    font.weight: Font.Medium
                    color: Colors.surfaceOn
                    selectionColor: Colors.primary
                    selectedTextColor: Colors.primaryOn
                    clip: true
                    onTextEdited: dropdownRoot.filterText = text
                    Keys.onReturnPressed: {
                        if (dropdownRoot.displayEntries.length > 0) {
                            const first = dropdownRoot.displayEntries[0];
                            dropdownRoot.isOpen = false;
                            dropdownRoot.filterText = "";
                            menuPopup.close();
                            dropdownRoot.activated(first.sourceIndex, first.value);
                        }
                    }
                    Keys.onEscapePressed: {
                        dropdownRoot.isOpen = false;
                        dropdownRoot.filterText = "";
                        menuPopup.close();
                    }
                }
            }

            // SVG Chevron rotated 90° (down) -> 270° (up)
            Item {
                Layout.preferredWidth: dropdownRoot.chevronSize
                Layout.preferredHeight: dropdownRoot.chevronSize
                rotation: dropdownRoot.isOpen ? 270 : 90

                Behavior on rotation {
                    NumberAnimation {
                        duration: 150
                        easing.type: Easing.OutCubic
                    }
                }

                Image {
                    id: arrowSvg
                    anchors.fill: parent
visible: false
sourceSize: Qt.size(width * 2, height * 2)
source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("chevron_right_24dp.svg"))
}
MultiEffect {
anchors.fill: arrowSvg
source: arrowSvg
autoPaddingEnabled: false
colorization: 1.0
colorizationColor: dropdownRoot.blocked ? Colors.surfaceOnDisabled
: (dropdownRoot.isOpen ? Colors.primary : Colors.surfaceVariantOn)
}
}
}
MouseArea {
id: triggerMouse
anchors.fill: parent
hoverEnabled: true
enabled: !dropdownRoot.blocked && !(dropdownRoot.editable && dropdownRoot.isOpen)
cursorShape: dropdownRoot.blocked ? Qt.ForbiddenCursor : Qt.PointingHandCursor
onPressed: (m) => triggerRipple.burst(m.x, m.y)
onClicked: {
if (dropdownRoot.blocked) return;
if (dropdownRoot.isOpen) {
dropdownRoot.isOpen = false;
dropdownRoot.filterText = "";
menuPopup.close();
} else {
dropdownRoot.filterText = dropdownRoot.editable ? dropdownRoot.currentLabel : "";
dropdownRoot.openMenu();
}
}
}
}
// Material 3 Rounded Dropdown Menu (auto-flips upward when near bottom edge)
Popup {
id: menuPopup
y: dropdownRoot.openUpward ? (-height - Properties.sys.grid.xs) : (dropdownRoot.height + Properties.sys.grid.xs)
 x: dropdownRoot.resolvedMenuX
width: Math.max(dropdownRoot.width, dropdownRoot.minMenuWidth, dropdownRoot.widestOptionWidth)
height: dropdownRoot.resolvedMenuHeight
padding: dropdownRoot.menuPadding
modal: !dropdownRoot.editable
focus: !dropdownRoot.editable
closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutsideParent | Popup.CloseOnPressOutside
onClosed: {
dropdownRoot.isOpen = false;
dropdownRoot.filterText = "";
}
enter: Transition {
ParallelAnimation {
NumberAnimation {
property: "opacity"
from: 0.0
to: 1.0
duration: 130
easing.type: Easing.OutCubic
}
NumberAnimation {
property: "scale"
from: 0.96
to: 1.0
duration: 170
easing.type: Easing.OutCubic
}
}
}
exit: Transition {
NumberAnimation {
property: "opacity"
from: 1.0
to: 0.0
duration: 90
easing.type: Easing.InCubic
}
}
background: Rectangle {
radius: Properties.sys.shape.large
color: Colors.surfaceContainerHigh
}
contentItem: Flickable {
id: menuFlick
clip: true
contentWidth: width
contentHeight: dropdownRoot.totalListHeight
boundsBehavior: Flickable.StopAtBounds
Column {
id: menuCol
width: menuFlick.width
spacing: dropdownRoot.optionSpacing
Repeater {
model: dropdownRoot.displayEntries
Rectangle {
id: optRow
required property var modelData
readonly property int sourceIndex: modelData.sourceIndex
readonly property bool isSelected: dropdownRoot.currentIndex === sourceIndex
readonly property string optLabel: modelData.label
readonly property var optValue: modelData.value
width: menuCol.width
height: dropdownRoot.optionHeight
radius: Properties.sys.shape.medium
clip: true
color: isSelected
? Colors.primary
: (optMouse.containsMouse ? Qt.alpha(Colors.surfaceOn, 0.08) : "transparent")
RowLayout {
anchors.fill: parent
anchors.leftMargin: dropdownRoot.optionHorizontalPad
anchors.rightMargin: dropdownRoot.optionHorizontalPad
spacing: Math.round(10 * Properties.displayScale)
Item {
visible: optRow.isSelected
Layout.preferredWidth: Math.round(18 * Properties.displayScale)
Layout.preferredHeight: Math.round(18 * Properties.displayScale)
Image {
id: checkSvg
anchors.fill: parent
visible: false
sourceSize: Qt.size(width * 2, height * 2)
source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("check_24dp.svg"))
}
MultiEffect {
anchors.fill: checkSvg
source: checkSvg
autoPaddingEnabled: false
colorization: 1.0
colorizationColor: Colors.primaryOn
}
}
Text {
Layout.fillWidth: true
text: optRow.optLabel
font.family: googleSansFlex.name
font.pixelSize: Properties.fontBodySmall
font.weight: optRow.isSelected ? Font.DemiBold : Font.Normal
color: dropdownRoot.blocked ? Colors.surfaceOnDisabled
: (optRow.isSelected ? Colors.primaryOn : Colors.surfaceOn)
elide: Text.ElideRight
}
}
MouseArea {
id: optMouse
anchors.fill: parent
hoverEnabled: true
enabled: !dropdownRoot.blocked
cursorShape: dropdownRoot.blocked ? Qt.ForbiddenCursor : Qt.PointingHandCursor
onClicked: {
if (dropdownRoot.blocked) return;
dropdownRoot.isOpen = false;
dropdownRoot.filterText = "";
menuPopup.close();
dropdownRoot.activated(optRow.sourceIndex, optRow.optValue);
}
}
}
}
}
}
}
}
