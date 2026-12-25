import QtQuick
import QtQuick.Shapes

// How far along something is, small enough for the sidebar.
Item {
    id: r
    property real progress: 0
    implicitWidth: 14; implicitHeight: 14
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath { strokeWidth: 2; strokeColor: Theme.control; fillColor: "transparent"; PathAngleArc { centerX: 7; centerY: 7; radiusX: 6; radiusY: 6; startAngle: 0; sweepAngle: 360 } }
        ShapePath { strokeWidth: 2; strokeColor: Theme.accent; fillColor: "transparent"; capStyle: ShapePath.RoundCap; PathAngleArc { centerX: 7; centerY: 7; radiusX: 6; radiusY: 6; startAngle: -90; sweepAngle: 360 * Math.max(0.02, Math.min(1, r.progress)) } }
    }
}
