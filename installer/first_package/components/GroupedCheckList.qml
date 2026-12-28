import QtQuick
import QtQuick.Layouts
import "../config"

Flickable {
    id: root

    property var items: []
    property var selectedIds: []
    property bool checkInstalled: false
    property var isInstalledFn: null
    property var isUpdatableFn: null
    property string optionalHeader: "Available to install"
    property string installedHeader: "Already installed"
    property string forcedHeader: "Required for Eclipse"

    signal itemToggled(string itemId)

    readonly property var sections: {
        const opt = [];
        const inst = [];
        const forced = [];

        for (const it of (items || [])) {
            const locked = Boolean(it.required || it.locked);
            const installed = checkInstalled && isInstalledFn && it.pkg ? isInstalledFn(it.pkg) : false;
            const hasUpdate = installed && isUpdatableFn ? isUpdatableFn(it.pkg) : false;

            if (locked) {
                forced.push(it);
            } else if (installed) {
                inst.push(Object.assign({}, it, { _hasUpdate: hasUpdate }));
            } else {
                opt.push(it);
            }
        }

        const out = [];
        if (opt.length > 0) out.push({ title: optionalHeader, entries: opt, kind: "optional" });
        if (inst.length > 0) out.push({ title: installedHeader, entries: inst, kind: "installed" });
        if (forced.length > 0) out.push({ title: forcedHeader, entries: forced, kind: "forced" });
        return out;
    }

    clip: true
    contentWidth: width
    contentHeight: outerCol.implicitHeight
    boundsBehavior: Flickable.StopAtBounds

    Column {
        id: outerCol
        width: root.width
        spacing: Properties.sys.grid.lg

        Repeater {
            model: root.sections

            Column {
                id: secCol
                required property var modelData
                width: outerCol.width
                spacing: Properties.sys.grid.sm

                Text {
                    width: parent.width
                    leftPadding: Properties.sys.grid.xs
                    text: secCol.modelData.title
                    color: Colors.primary
                    font.pixelSize: Properties.fontLabelLarge
                    font.weight: Font.DemiBold
                }

                M3SegmentedList {
                    id: segList
                    width: parent.width
                    nonInteractive: true
                    maxExplicitHeight: 10000
                    model: secCol.modelData.entries

                    delegate: M3SegmentedItem {
                        required property var modelData
                        required property int index

                        readonly property string itemKey: modelData.locale ? modelData.locale : modelData.id
                        readonly property bool isLocked: Boolean(modelData.required || modelData.locked)
                        readonly property bool isUpToDate: secCol.modelData.kind === "installed" && !Boolean(modelData._hasUpdate)
                        readonly property bool isDisabled: isLocked || isUpToDate
                        readonly property bool isChecked: isLocked || (!isUpToDate && root.selectedIds.indexOf(itemKey) !== -1)

                        rowIndex: index
                        count: segList.count
                        hideIcon: true
                        active: isChecked
                        blocked: isDisabled
                        title: modelData.name || modelData.label || ""
                        subtitle: {
                            const base = modelData.desc || modelData.target || modelData.locale || "";
                            if (secCol.modelData.kind === "installed") {
                                return modelData._hasUpdate ? (base + "  ·  Update available") : (base + "  ·  Installed · Up to date");
                            }
                            if (isLocked) return base + "  ·  Required for Eclipse";
                            return base;
                        }
                        trailingIconSource: isUpToDate ? Qt.resolvedUrl("../icons/check_24dp.svg") : ""
                        showCheckbox: !isUpToDate
                        checked: isChecked
                        onClicked: if (!isDisabled) root.itemToggled(itemKey)
                        onToggled: if (!isDisabled) root.itemToggled(itemKey)
                    }
                }
            }
        }
    }
}
