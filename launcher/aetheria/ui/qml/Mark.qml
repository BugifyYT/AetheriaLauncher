import QtQuick
import QtQuick.Shapes

Item {
    id: m
    property color color: Theme.cream
    property color starColor: Theme.lamp
    implicitWidth: 22; implicitHeight: 22
    Shape {
        width: 256; height: 256
        anchors.centerIn: parent
        scale: m.width / 256
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: -1; fillColor: m.color
            PathSvg { path: "M128 0 L256 243 L179 204 L128 96 L77 204 L0 243 Z" }
        }
        ShapePath {
            strokeWidth: -1; fillColor: m.starColor
            PathSvg { path: "M128 153 Q134 199 180 205 Q134 211 128 256 Q122 211 76 205 Q122 199 128 153 Z" }
        }
    }
}
