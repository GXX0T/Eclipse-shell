// BarPopup.qml
import QtQuick
import Quickshell
import Quickshell.Hyprland
import ".."
import "../config"


PopupWindow {
    id: root

    required property var parentWindow
    required property Item anchorItem
    property bool open: false
    property real popupWidth: Properties.popupWidth
    default property alias content: contentContainer.data

    visible: open || closeAnim.running
    color: "transparent"

    property real computedX: 0
    property real computedY: Properties.barHeight + Properties.unionMargin
    readonly property real overshootPad: Properties.unionPadding
    readonly property real fullHeight: contentContainer.childrenRect.height + (Properties.popupPadding * 2)

    implicitWidth: root.popupWidth + (overshootPad * 2)
    implicitHeight: Math.max(Math.round(10 * Properties.displayScale), root.fullHeight + (overshootPad * 2))

    function updatePosition() {
        if (!anchorItem || !parentWindow || !parentWindow.contentItem) return;

        const pos = anchorItem.mapToItem(parentWindow.contentItem, 0, 0);
        const screenW = parentWindow.width;
        const idealX = pos.x + (anchorItem.width / 2) - (popupWidth / 2);

        computedX = Math.max(
            Properties.unionMargin,
            Math.min(screenW - popupWidth - Properties.unionMargin, idealX)
        );
        computedY = Properties.barHeight + Properties.unionMargin;
    }

    onOpenChanged: {
        if (open) updatePosition();
    }

    function toggle() {
        if (closeGuardTimer.running) return;
        if (!open) updatePosition();
        open = !open;
    }

    HyprlandFocusGrab {
        active: root.open
        windows: [root]
        onCleared: {
            closeGuardTimer.restart();
            root.open = false;
        }
    }

    Timer {
        id: closeGuardTimer
        interval: Animations.expressiveFastEffectsDuration
    }

        anchor {
            window: root.parentWindow
            edges: Edges.Top | Edges.Left
            gravity: Edges.Bottom | Edges.Right
            rect.x: root.computedX - root.overshootPad
            rect.y: root.computedY - root.overshootPad
            rect.width: Math.round(1 * Properties.displayScale)
            rect.height: Math.round(1 * Properties.displayScale)
        }

    Rectangle {
        id: card
        x: root.overshootPad
        y: root.overshootPad
        width: root.popupWidth
        height: root.fullHeight
        radius: Properties.popupRadius
        border.width: 0

        color: Qt.alpha(Colors.surfaceContainer, Properties.transparency)

        // Material 3 Expressive: Center-origin overshoot scale + crisp effects fade
        transformOrigin: Item.Center
        opacity: root.open ? 1.0 : 0.0
        scale: root.open ? 1.0 : 0.82

        Behavior on opacity {
            NumberAnimation {
                id: closeAnim
                duration: Animations.expressiveFastEffectsDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.expressiveFastEffectsCurve
            }
        }

        Behavior on scale {
            NumberAnimation {
                duration: root.open
                    ? Animations.expressiveFastSpatialDuration
                    : Animations.expressiveFastEffectsDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: root.open
                    ? Animations.expressiveFastSpatialCurve
                    : Animations.standardFastEffectsCurve
            }
        }

        Item {
            id: contentContainer
            anchors {
                top: parent.top
                left: parent.left
                right: parent.right
                margins: Properties.popupPadding
            }
            implicitHeight: childrenRect.height
        }
    }
}
