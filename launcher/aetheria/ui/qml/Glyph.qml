import QtQuick
import QtQuick.Shapes

// Hand-drawn 16-unit icons, stroked to one weight.
Item {
    id: g
    property string name: ""
    property color color: Theme.cream
    property real weight: 1.5
    implicitWidth: 16; implicitHeight: 16
    readonly property var paths: ({
        "close": "M3.5 3.5 L12.5 12.5 M12.5 3.5 L3.5 12.5",
        "min": "M3 8.5 L13 8.5",
        "max": "M3.5 3.5 L12.5 3.5 L12.5 12.5 L3.5 12.5 Z",
        "restore": "M3 5.5 L10.5 5.5 L10.5 13 L3 13 Z M5.5 5.5 L5.5 3 L13 3 L13 10.5 L10.5 10.5",
        "chevron": "M4.5 6.5 L8 10 L11.5 6.5",
        "right": "M6.5 4.5 L10 8 L6.5 11.5",
        "plus": "M8 3.5 L8 12.5 M3.5 8 L12.5 8",
        "check": "M3.5 8.5 L6.6 11.5 L12.5 4.8",
        "search": "M7 3 A4 4 0 1 1 6.99 3 Z M10 10 L13 13",
        "copy": "M5.5 5.5 L12.5 5.5 L12.5 12.5 L5.5 12.5 Z M3.5 10.5 L3.5 3.5 L10.5 3.5",
        "out": "M6 4 L12 4 L12 10 M12 4 L4.5 11.5",
        "folder": "M2.5 4 L6.5 4 L8 5.7 L13.5 5.7 L13.5 12.5 L2.5 12.5 Z",
        "down": "M8 3 L8 11 M4.6 7.8 L8 11.2 L11.4 7.8 M3.5 13.5 L12.5 13.5",
        "more": "M4 8 L4.01 8 M8 8 L8.01 8 M12 8 L12.01 8"
    })
    Shape {
        anchors.centerIn: parent
        width: 16; height: 16
        scale: Math.min(g.width, g.height) / 16
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: g.color
            strokeWidth: g.weight
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.MiterJoin
            PathSvg { path: g.paths[g.name] ?? "" }
        }
    }
}
