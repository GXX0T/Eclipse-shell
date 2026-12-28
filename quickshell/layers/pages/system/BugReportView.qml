// layers/pages/system/BugReportView.qml
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../../.."
import "../../../config"
import "../../../components"
import "../../../M3"
import "../../../services"

Column {
    id: bugRoot
    width: parent ? parent.width : 540
    spacing: Properties.sys.grid.lg

    property var settingsRoot: null
    property bool consentSystemInfo: false
    property bool consentLogs: false
    property bool submitting: false
    property string resultMode: ""      // "" | "created" | "clipboard_browser"
    property string resultMessage: ""
    property string resultUrl: ""
    property string diagPreviewText: "Collecting system info..."
    property string diagPreviewLogs: "Loading recent logs..."
    property int expandedDiagIndex: -1
    property bool autoSubmitAvailable: false
    property string submitMode: "manual" // "auto" | "manual"

    readonly property bool canSubmit: titleField.text.trim().length > 0
        && descInput.text.trim().length > 0
        && consentSystemInfo
        && consentLogs
        && !submitting

    FontLoader {
        id: googleSansFlex
        source: "../../../fonts/GoogleSansFlex.ttf"
    }

    Component.onCompleted: diagPreviewProc.running = true

    Process {
        id: diagPreviewProc
        command: ["python3", Quickshell.env("HOME") + "/.config/quickshell/utils/bug_reporter.py", "status"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(this.text);
                    if (d.ok) {
                        bugRoot.diagPreviewText = d.systemBlock.replace(/\*\*/g, "");
                        bugRoot.diagPreviewLogs = d.logExcerpt || "No recent logs found.";
                        bugRoot.autoSubmitAvailable = Boolean(d.autoAvailable);
                        bugRoot.submitMode = bugRoot.autoSubmitAvailable ? "auto" : "manual";
                    }
                } catch (e) {}
            }
        }
    }

    Process {
        id: submitProc
        property string issueTitle: ""
        property string issueDesc: ""
        command: [
            "python3",
            Quickshell.env("HOME") + "/.config/quickshell/utils/bug_reporter.py",
            "submit",
            "--title", issueTitle,
            "--description", issueDesc,
            "--mode", bugRoot.submitMode
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                bugRoot.submitting = false;
                try {
                    const res = JSON.parse(this.text);
                    if (res.ok === false) {
                        bugRoot.resultMessage = res.message || "Failed to prepare bug report.";
                    } else if (res.issueUrl && res.issueUrl.length > 0) {
                        bugRoot.resultMessage = "";
                        BrowserService.openTab(res.issueUrl);
                    }
                } catch (e) {
                    bugRoot.resultMessage = "Failed to prepare bug report: " + e;
                }
            }
        }
        stderr: StdioCollector {
            onStreamFinished: {
                if (this.text && this.text.trim().length > 0 && bugRoot.resultMessage.length === 0) {
                    bugRoot.submitting = false;
                    bugRoot.resultMessage = this.text.trim();
                }
            }
        }
    }

    // Header
    Column {
        width: parent.width
        spacing: Properties.sys.grid.xs

        Text {
            width: parent.width
            text: "Report a bug"
            font.family: googleSansFlex.name
            font.pixelSize: Properties.fontHeadlineMedium
            font.weight: Font.DemiBold
            color: Colors.surfaceOn
        }

        Text {
            width: parent.width
            text: "Tell us what went wrong. Reports are posted as public issues on GitHub so we can fix them."
            font.family: googleSansFlex.name
            font.pixelSize: Properties.fontBodyMedium
            color: Colors.outline
            wrapMode: Text.WordWrap
        }
    }

    // Form
    Column {
        width: parent.width
        spacing: Properties.sys.grid.md

        M3TextField {
            id: titleField
            width: parent.width
            label: "What went wrong?*"
            placeholderText: "Short summary of the issue"
        }

        Rectangle {
            width: parent.width
            implicitHeight: Math.max(120, descInput.contentHeight + 40)
            radius: Properties.sys.shape.medium
            bottomLeftRadius: 0
            bottomRightRadius: 0
            color: Colors.surfaceContainerHighest

            ColumnLayout {
                anchors.fill: parent
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                anchors.topMargin: 10
                anchors.bottomMargin: 10
                spacing: 4

                Text {
                    text: "Details & steps to reproduce*"
                    font.family: googleSansFlex.name
                    font.pixelSize: Properties.fontLabelSmall
                    color: descInput.activeFocus ? Colors.primary : Colors.surfaceVariantOn
                }

                Flickable {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    contentWidth: width
                    contentHeight: descInput.contentHeight
                    boundsBehavior: Flickable.StopAtBounds

                    TextEdit {
                        id: descInput
                        width: parent.width
                        font.family: googleSansFlex.name
                        font.pixelSize: Properties.fontBodyMedium
                        color: Colors.surfaceOn
                        wrapMode: TextEdit.Wrap
                        selectByMouse: true

                        Text {
                            visible: descInput.text.length === 0
                            width: parent.width
                            text: "Describe what you expected and what actually happened..."
                            font: descInput.font
                            color: Colors.outline
                            wrapMode: Text.WordWrap
                        }
                    }
                }
            }

            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: descInput.activeFocus ? 2 : 1
                color: descInput.activeFocus ? Colors.primary : Colors.outline
            }
        }
    }

    // Diagnostics & Consent
    Column {
        width: parent.width
        spacing: Properties.unionPadding

        Text {
            text: "Diagnostics to include"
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
                model: [
                    { title: "Share device & system info", subtitle: "OS, kernel, GPU, Hyprland & Quickshell versions", preview: bugRoot.diagPreviewText, isChecked: bugRoot.consentSystemInfo, key: "sys" },
                    { title: "Include recent shell logs", subtitle: "Last 35 sanitized lines (paths & tokens redacted)", preview: bugRoot.diagPreviewLogs, isChecked: bugRoot.consentLogs, key: "logs" }
                ]

                Rectangle {
                    id: diagCard
                    required property var modelData
                    required property int index
                    readonly property bool isExpanded: bugRoot.expandedDiagIndex === index
                    readonly property real outerR: Properties.popupItemOuterRadius
                    readonly property real innerR: Properties.popupItemInnerRadius
                    width: parent.width
                    implicitHeight: diagBody.implicitHeight + 24
                    height: implicitHeight
                    clip: true
                    topLeftRadius: (index === 0 || isExpanded) ? outerR : innerR
                    topRightRadius: topLeftRadius
                    bottomLeftRadius: (index === 1 || isExpanded) ? outerR : innerR
                    bottomRightRadius: bottomLeftRadius
                    color: isExpanded ? Qt.alpha(Colors.primary, 0.16) : (modelData.isChecked ? Qt.alpha(Colors.primary, 0.12) : Qt.alpha(Colors.secondary, 0.10))

                    Behavior on height {
                        NumberAnimation {
                            duration: Animations.expressiveFastSpatialDuration
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Animations.expressiveFastSpatialCurve
                        }
                    }

                    ColumnLayout {
                        id: diagBody
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 12
                        spacing: 10

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2
                                Text {
                                    Layout.fillWidth: true
                                    text: diagCard.modelData.title
                                    font.family: googleSansFlex.name
                                    font.pixelSize: Properties.fontBodySmall
                                    font.weight: Font.DemiBold
                                    color: Colors.surfaceOn
                                    elide: Text.ElideRight
                                }
                                Text {
                                    Layout.fillWidth: true
                                    text: diagCard.modelData.subtitle
                                    font.family: googleSansFlex.name
                                    font.pixelSize: Properties.fontLabelSmall
                                    color: diagCard.modelData.isChecked ? Colors.primary : Colors.outline
                                    elide: Text.ElideRight
                                }
                            }
                            M3Checkbox {
                                checked: diagCard.modelData.isChecked
                                onToggled: {
                                    if (diagCard.modelData.key === "sys") bugRoot.consentSystemInfo = !bugRoot.consentSystemInfo;
                                    else bugRoot.consentLogs = !bugRoot.consentLogs;
                                }
                            }
                            Rectangle {
                                Layout.preferredWidth: 36
                                Layout.preferredHeight: 36
                                radius: 18
                                color: diagChevMouse.containsMouse ? Qt.alpha(Colors.surfaceOn, 0.10) : "transparent"
                                Item {
                                    anchors.centerIn: parent
                                    width: 20
                                    height: 20
                                    rotation: diagCard.isExpanded ? 270 : 90
                                    Behavior on rotation {
                                        NumberAnimation {
                                            duration: Animations.expressiveFastSpatialDuration
                                            easing.type: Easing.BezierSpline
                                            easing.bezierCurve: Animations.expressiveFastSpatialCurve
                                        }
                                    }
                                    Image {
                                        id: diagChevSvg
                                        anchors.fill: parent
                                        visible: false
                                        sourceSize: Qt.size(40, 40)
                                        source: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("chevron_right_24dp.svg"))
                                    }
                                    MultiEffect {
                                        anchors.fill: diagChevSvg
                                        source: diagChevSvg
                                        visible: diagChevSvg.status === Image.Ready
                                        autoPaddingEnabled: false
                                        colorization: 1.0
                                        colorizationColor: diagCard.isExpanded ? Colors.primary : Colors.outline
                                    }
                                }
                                MouseArea {
                                    id: diagChevMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: bugRoot.expandedDiagIndex = bugRoot.expandedDiagIndex === index ? -1 : index
                                }
                            }
                        }
                        Rectangle {
                            visible: diagCard.isExpanded
                            Layout.fillWidth: true
                            implicitHeight: Math.min(180, Math.max(64, diagCodeTxt.implicitHeight + 16))
                            radius: Properties.sys.shape.medium
                            color: Colors.surfaceContainerLowest
                            border.width: 1
                            border.color: Colors.outlineVariant
                            Flickable {
                                anchors.fill: parent
                                anchors.margins: 8
                                clip: true
                                contentWidth: diagCodeTxt.implicitWidth
                                contentHeight: diagCodeTxt.implicitHeight
                                boundsBehavior: Flickable.StopAtBounds
                                Text {
                                    id: diagCodeTxt
                                    text: diagCard.modelData.preview
                                    color: Colors.surfaceVariantOn
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 11
                                    lineHeight: 1.25
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // Submission Method
    Column {
        width: parent.width
        spacing: Properties.unionPadding

        Text {
            text: "How to send"
            color: Colors.primary
            font.family: googleSansFlex.name
            font.pixelSize: Properties.fontLabelSmall
            font.weight: Font.DemiBold
            leftPadding: Properties.sys.grid.xs
        }

        Column {
            width: parent.width
            spacing: Properties.popupListSpacing

            M3SegmentedItem {
                width: parent.width
                rowIndex: 0
                count: 2
                hideIcon: true
                blocked: !bugRoot.autoSubmitAvailable
                active: bugRoot.submitMode === "auto"
                title: "Send automatically"
                subtitle: bugRoot.autoSubmitAvailable
                    ? "Creates the issue directly on GitHub"
                    : "Sign in with gh auth login to enable"
                showRadio: true
                radioSelected: bugRoot.submitMode === "auto"
                onClicked: if (bugRoot.autoSubmitAvailable) bugRoot.submitMode = "auto"
            }

            M3SegmentedItem {
                width: parent.width
                rowIndex: 1
                count: 2
                hideIcon: true
                active: bugRoot.submitMode === "manual"
                title: "Review in browser first"
                subtitle: "Copies report to clipboard and opens GitHub so you can review before posting"
                showRadio: true
                radioSelected: bugRoot.submitMode === "manual"
                onClicked: bugRoot.submitMode = "manual"
}
}
}
Text {
visible: bugRoot.resultMessage.length > 0
width: parent.width
text: bugRoot.resultMessage
font.family: googleSansFlex.name
font.pixelSize: Properties.fontBodySmall
color: Colors.error
wrapMode: Text.WordWrap
}
// Submit Button
M3PillButton {
width: parent.width
text: {
if (bugRoot.submitting) return "Sending report...";
return bugRoot.submitMode === "auto"
? "Submit issue to GitHub"
: "Copy & open GitHub";
}
variant: "filled"
blocked: !bugRoot.canSubmit
onClicked: {
bugRoot.submitting = true;
bugRoot.resultMessage = "";
submitProc.issueTitle = titleField.text.trim();
submitProc.issueDesc = descInput.text.trim();
submitProc.running = true;
}
}
}
