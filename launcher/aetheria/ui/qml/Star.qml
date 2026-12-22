import QtQuick
import QtQuick.Shapes

// The four-pointed star from the Aetheria mark.
Item {
    id: s
    property color color: Theme.lamp
    implicitWidth: 10; implicitHeight: 10
    Shape {
        width: 20; height: 20
        anchors.centerIn: parent
        scale: s.width / 20
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: -1
            fillColor: s.color
            PathSvg { path: "M10 0 Q11.2 8.8 20 10 Q11.2 11.2 10 20 Q8.8 11.2 0 10 Q8.8 8.8 10 0 Z" }
        }
    }
}
