import QtQuick
import "../../.."
import "../../../config"

LKClockBase {
    id: root
    outlineTarget: defaultTimeText
    FontLoader { id: googleSansFlex; source: "../../../fonts/GoogleSansFlex.ttf" }
    Text {
        id: defaultTimeText
        text: root.timeString
        font.family: googleSansFlex.name
        font.pixelSize: Math.max(84, 140 - root.effectiveReveal * 48)
        font.variableAxes: ({"wdth": 72 + root.effectiveReveal * 52, "wght": 760 - root.effectiveReveal * 280, "ROND": 100})
        color: root.accentColor
    }
}
