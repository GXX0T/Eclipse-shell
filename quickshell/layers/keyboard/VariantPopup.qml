// layers/keyboard/VariantPopup.qml
import QtQuick
import "../.."
import "../../config"

Item {
    id: popupRoot
    anchors.fill: parent
    z: 40

    property color scrimColor: Colors.surfaceContainer
    property real scrimRadius: 28
    property string fontFamilyName: ""

    property bool active: false
    property var items: []
    property int selectedIndex: 0
    property real anchorCenterX: 0
    property real anchorTopY: 0
    property real _lastSceneX: 0

    signal committed(string chosenChar)

    function open(hostItem, keyItem, rawVariants, uppercase) {
        if (!hostItem || !keyItem || !rawVariants || rawVariants.length === 0) return;
        const formatted = new Array(rawVariants.length);
        if (uppercase) {
            for (let i = 0; i < rawVariants.length; ++i) {
                formatted[i] = rawVariants[i].toUpperCase();
            }
        } else {
            for (let i = 0; i < rawVariants.length; ++i) {
                formatted[i] = rawVariants[i];
            }
        }
        const pos = keyItem.mapToItem(hostItem, keyItem.width * 0.5, 0);
        anchorCenterX = pos.x;
        anchorTopY = pos.y;
        items = formatted;
        selectedIndex = formatted.length >> 1; // faster than Math.floor(length / 2)
        active = true;
    }

    function updateHover(hostItem, sceneX) {
        if (!active || !hostItem || items.length === 0 || sceneX === _lastSceneX) return;
        _lastSceneX = sceneX;
        const localPt = hostItem.mapFromItem(null, sceneX, 0);
        const relX = localPt.x - pillBox.x - 6;
        const slotWidth = 44;
        // Clamp the selected index.
        let idx = (relX / slotWidth) | 0; // floor via bitwise
        if (idx < 0) idx = 0;
        else if (idx >= items.length) idx = items.length - 1;
        selectedIndex = idx;
    }

    function commit() {
        if (!active) return;
        const chosen = items[selectedIndex];
        active = false;
        if (chosen) {
            committed(chosen);
        }
    }

    // Dims the keyboard behind the floating pill using the keyboard's own background color
    Rectangle {
        anchors.fill: parent
        radius: popupRoot.scrimRadius
        antialiasing: true
        color: popupRoot.scrimColor
        opacity: popupRoot.active ? 0.70 : 0.0
        visible: opacity > 0.001

        Behavior on opacity {
            NumberAnimation {
                duration: 120
                easing.type: Easing.OutCubic
            }
        }
    }

    // Borderless Floating Long-Press Diacritic / Symbol Pill
    Rectangle {
        id: pillBox
        visible: popupRoot.active && popupRoot.items.length > 0
        width: popupRoot.items.length * 44 + 12
        height: Math.round(54 * Properties.displayScale)
        radius: height / 2
        antialiasing: true
        color: Colors.surfaceContainerHighest

        x: Math.max(8, Math.min(popupRoot.width - width - 8, popupRoot.anchorCenterX - width * 0.5))
        y: Math.max(4, popupRoot.anchorTopY - height - 8)

        Row {
            anchors.centerIn: parent
            spacing: 0

            Repeater {
                model: popupRoot.items


                Item {
                    required property var modelData
                    required property int index
                    readonly property bool isSelected: index === popupRoot.selectedIndex
                    width: Math.round(44 * Properties.displayScale)
                    height: Math.round(44 * Properties.displayScale)

                    Rectangle {
                        anchors.centerIn: parent
                        width: Math.round(40 * Properties.displayScale)
                        height: Math.round(40 * Properties.displayScale)
                        radius: Properties.sys.shape.largeIncreased
                        antialiasing: true
                        color: parent.isSelected ? Colors.primary : "transparent"
                    }

                    Text {
                        anchors.centerIn: parent
                        text: modelData
                        font.family: popupRoot.fontFamilyName
                        font.pixelSize: 20
                        font.weight: parent.isSelected ? Font.DemiBold : Font.Normal
                        color: parent.isSelected ? Colors.primaryOn : Colors.surfaceOn
                    }
                }
            }
        }
    }
}
