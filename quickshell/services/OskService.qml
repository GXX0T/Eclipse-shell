// services/OskService.qml
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: root

    property var oskInstance: null

    readonly property bool oskEnabled: Boolean(oskInstance?.oskEnabled ?? false)
    readonly property bool keyboardExpanded: Boolean(oskInstance?.keyboardExpanded ?? false)
    readonly property string targetScreenName: String(oskInstance?.targetScreenName ?? "")
    readonly property bool isDocked: Boolean(oskInstance?.isDocked ?? false)
    readonly property real dockedHeight: Number(oskInstance?.dockedHeight ?? 339)
}
