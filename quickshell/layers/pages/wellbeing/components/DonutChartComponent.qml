// M3/DonutChartComponent.qml
import QtQuick
import QtQuick.Shapes
import "../../../.."
import "../../../../config"
import "../../../../M3"

Item {
    id: root

    // Array of segments: [{ label: "YouTube", value: 230, color: Colors.primary }, ...]
    property var segments: []
    property string centerOverline: "Today"
    property string centerValue: "0 min"

    property real ringDiameter: 210
    property real strokeWidth: 26
    property real gapDegrees: 2.5
    property real labelOffset: Properties.sys.grid.lg
    property color emptyTrackColor: Colors.surfaceContainerHighest

    implicitWidth: Math.max(360, ringDiameter + 170)
    implicitHeight: ringDiameter + 56

    readonly property real totalValue: {
        const segs = root.segments || [];
        let sum = 0;
        for (let i = 0; i < segs.length; i++) {
            sum += Math.max(0, Number(segs[i].value || 0));
        }
        return sum;
    }

    readonly property var computedSlices: {
        const segs = root.segments || [];
        const list = [];
        const total = totalValue;
        if (total <= 0 || segs.length === 0) return list;

        const nonZero = segs.filter(s => Number(s.value || 0) > 0);
        const gap = nonZero.length > 1 ? gapDegrees : 0;
        let currentAngle = -90.0;

        for (let i = 0; i < nonZero.length; i++) {
            const seg = nonZero[i];
            const val = Number(seg.value);
            const rawSpan = (val / total) * 360.0;
            const span = Math.max(0.5, rawSpan - gap);
            const start = currentAngle + (gap * 0.5);
            const mid = start + (span * 0.5);

            list.push({
                label: seg.label || "",
                value: val,
                color: seg.color || Colors.primary,
                startAngle: start,
                sweepAngle: span,
                midAngleRad: (mid * Math.PI) / 180.0
            });

            currentAngle += rawSpan;
        }
        return list;
    }

    Item {
        id: ringArea
        width: root.ringDiameter
        height: root.ringDiameter
        anchors.centerIn: parent

        readonly property real radius: (root.ringDiameter - root.strokeWidth) * 0.5
        readonly property real cx: width * 0.5
        readonly property real cy: height * 0.5

        // Multisampled vector container for crisp antialiased arcs
        Item {
            anchors.fill: parent
            layer.enabled: root.visible
            layer.samples: 4
            layer.smooth: true

            // Fallback ring when totalValue is 0
            Shape {
                anchors.fill: parent
                visible: root.computedSlices.length === 0
                preferredRendererType: Shape.CurveRenderer

                ShapePath {
                    strokeWidth: root.strokeWidth
                    strokeColor: root.emptyTrackColor
                    fillColor: "transparent"
                    capStyle: ShapePath.FlatCap

                    PathAngleArc {
                        centerX: ringArea.cx
                        centerY: ringArea.cy
                        radiusX: ringArea.radius
                        radiusY: ringArea.radius
                        startAngle: 0
                        sweepAngle: 360
                    }
                }
            }

            // Colored donut segments
            Repeater {
                model: root.computedSlices

                Shape {
                    required property var modelData
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer

                    ShapePath {
                        strokeWidth: root.strokeWidth
                        strokeColor: modelData.color
                        fillColor: "transparent"
                        capStyle: ShapePath.FlatCap

                        PathAngleArc {
                            centerX: ringArea.cx
                            centerY: ringArea.cy
                            radiusX: ringArea.radius
                            radiusY: ringArea.radius
                            startAngle: modelData.startAngle
                            sweepAngle: modelData.sweepAngle
                        }
                    }
                }
            }
        }

        // Center overline and primary value
        Column {
            anchors.centerIn: parent
            width: root.ringDiameter - (root.strokeWidth * 2) - Properties.sys.grid.lg
            spacing: Properties.sys.grid.xs

            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: root.centerOverline
                color: Colors.surfaceVariantOn
                font.pixelSize: Properties.fontBodyMedium
                elide: Text.ElideRight
            }

            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: root.centerValue
                color: Colors.surfaceOn
                font.pixelSize: 25
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }
        }

        // Radial outer labels positioned around the ring
        Repeater {
            model: root.computedSlices

            Text {
                required property var modelData
                readonly property real outerR: (root.ringDiameter * 0.5) + root.labelOffset
                readonly property real cosA: Math.cos(modelData.midAngleRad)
                readonly property real sinA: Math.sin(modelData.midAngleRad)
                readonly property real anchorX: ringArea.cx + (outerR * cosA)
                readonly property real anchorY: ringArea.cy + (outerR * sinA)

                text: modelData.label
                visible: text.length > 0 && modelData.sweepAngle >= 10
                color: Colors.surfaceVariantOn
                font.pixelSize: Properties.fontBodySmall

                x: {
                    if (cosA > 0.25) return anchorX;
                    if (cosA < -0.25) return anchorX - width;
                    return anchorX - (width * 0.5);
                }

                y: {
                    if (sinA > 0.35) return anchorY - (height * 0.25);
                    if (sinA < -0.35) return anchorY - (height * 0.75);
                    return anchorY - (height * 0.5);
                }
            }
        }
    }
}
