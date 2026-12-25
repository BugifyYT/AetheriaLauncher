import QtQuick
import QtQuick.Shapes

// The Aetheria mark: a peak with the evening star in it.
Item {
    id: m
    implicitWidth: 18; implicitHeight: 18
    Shape {
        width: 256; height: 256
        anchors.centerIn: parent
        scale: m.width / 256
        preferredRendererType: Shape.CurveRenderer
        ShapePath { strokeWidth: -1; fillColor: Theme.text; PathSvg { path: "M128 0 L256 243 L179 204 L128 96 L77 204 L0 243 Z" } }
        ShapePath { strokeWidth: -1; fillColor: Theme.accent; PathSvg { path: "M128 153 Q134 199 180 205 Q134 211 128 256 Q122 211 76 205 Q122 199 128 153 Z" } }
    }
}
