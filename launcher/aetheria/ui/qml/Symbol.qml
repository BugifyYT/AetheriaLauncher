import QtQuick
import QtQuick.Shapes

// Icons on a 16 unit grid, drawn with one pen.
Item {
    id: s
    property string name: ""
    property color color: Theme.text
    property real weight: 1.3
    readonly property bool solid: name === "play" || name === "stop"
    readonly property var paths: ({
        "play": "M5.2 3.6 Q5.2 2.7 6 3.2 L12.4 7.4 Q13.2 8 12.4 8.6 L6 12.8 Q5.2 13.3 5.2 12.4 Z",
        "stop": "M5.2 4 L10.8 4 Q12 4 12 5.2 L12 10.8 Q12 12 10.8 12 L5.2 12 Q4 12 4 10.8 L4 5.2 Q4 4 5.2 4 Z",
        "worlds": "M8 2.25 A5.75 5.75 0 1 1 7.99 2.25 Z M2.3 8 L13.7 8 M8 2.25 C5 5.2 5 10.8 8 13.75 M8 2.25 C11 5.2 11 10.8 8 13.75",
        "screenshots": "M4 3 L12 3 Q13.75 3 13.75 4.75 L13.75 11.25 Q13.75 13 12 13 L4 13 Q2.25 13 2.25 11.25 L2.25 4.75 Q2.25 3 4 3 Z M2.6 11.4 L5.7 8.3 Q6.2 7.8 6.7 8.3 L11.2 12.8 M8.9 10.5 L10.3 9.1 Q10.8 8.6 11.3 9.1 L13.6 11.4 M10.4 5.4 A0.7 0.7 0 1 1 10.39 5.4 Z",
        "modpack": "M7.4 2.3 Q8 2 8.6 2.3 L12.7 4.5 Q13.25 4.8 13.25 5.5 L13.25 10.5 Q13.25 11.2 12.7 11.5 L8.6 13.7 Q8 14 7.4 13.7 L3.3 11.5 Q2.75 11.2 2.75 10.5 L2.75 5.5 Q2.75 4.8 3.3 4.5 Z M3 4.9 L8 7.7 L13 4.9 M8 7.7 L8 13.8",
        "settings": "M2.5 5 L8.4 5 M12 5 L13.5 5 M10.2 3.2 A1.8 1.8 0 1 1 10.19 3.2 Z M2.5 11 L4 11 M7.6 11 L13.5 11 M5.8 9.2 A1.8 1.8 0 1 1 5.79 9.2 Z",
        "folder": "M2.25 5 Q2.25 3.5 3.75 3.5 L5.9 3.5 Q6.4 3.5 6.8 3.9 L7.7 4.8 L12.25 4.8 Q13.75 4.8 13.75 6.3 L13.75 11 Q13.75 12.5 12.25 12.5 L3.75 12.5 Q2.25 12.5 2.25 11 Z",
        "search": "M7 2.75 A4.25 4.25 0 1 1 6.99 2.75 Z M10.1 10.1 L13.2 13.2",
        "updown": "M5.3 6.2 L8 3.6 L10.7 6.2 M5.3 9.8 L8 12.4 L10.7 9.8",
        "left": "M9.8 3.8 L5.6 8 L9.8 12.2",
        "right": "M6.2 3.8 L10.4 8 L6.2 12.2",
        "check": "M3.6 8.4 L6.6 11.4 L12.4 4.8",
        "plus": "M8 3.4 L8 12.6 M3.4 8 L12.6 8",
        "close": "M4 4 L12 12 M12 4 L4 12",
        "minimize": "M3.5 8 L12.5 8",
        "maximize": "M5 3.75 L11 3.75 Q12.25 3.75 12.25 5 L12.25 11 Q12.25 12.25 11 12.25 L5 12.25 Q3.75 12.25 3.75 11 L3.75 5 Q3.75 3.75 5 3.75 Z",
        "restore": "M4.4 5.75 L9.1 5.75 Q10.25 5.75 10.25 6.9 L10.25 11.6 Q10.25 12.75 9.1 12.75 L4.4 12.75 Q3.25 12.75 3.25 11.6 L3.25 6.9 Q3.25 5.75 4.4 5.75 Z M5.75 5.6 L5.75 4.4 Q5.75 3.25 6.9 3.25 L11.6 3.25 Q12.75 3.25 12.75 4.4 L12.75 9.1 Q12.75 10.25 11.6 10.25 L10.4 10.25",
        "copy": "M7 5.75 L12 5.75 Q13.25 5.75 13.25 7 L13.25 12 Q13.25 13.25 12 13.25 L7 13.25 Q5.75 13.25 5.75 12 L5.75 7 Q5.75 5.75 7 5.75 Z M3.9 10.25 Q2.75 10.25 2.75 9 L2.75 4 Q2.75 2.75 4 2.75 L9 2.75 Q10.25 2.75 10.25 3.9",
        "out": "M6.5 4 L12 4 L12 9.5 M11.8 4.2 L4.2 11.8",
        "download": "M8 2.75 L8 9.8 M4.9 6.9 L8 10 L11.1 6.9 M3.25 13 L12.75 13"
    })
    implicitWidth: 16; implicitHeight: 16
    Shape {
        anchors.centerIn: parent
        width: 16; height: 16
        scale: Math.min(s.width, s.height) / 16
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: s.solid ? "transparent" : s.color
            strokeWidth: s.solid ? -1 : s.weight
            fillColor: s.solid ? s.color : "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathSvg { path: s.paths[s.name] ?? "" }
        }
    }
}
