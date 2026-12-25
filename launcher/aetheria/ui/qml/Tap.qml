import QtQuick
import Aetheria.Core

// Hover, press, keyboard and screen reader behaviour shared by everything that can be clicked.
FocusScope {
    id: t
    property bool hovered: hover.hovered && enabled
    property bool pressed: tap.pressed && enabled
    property string label: ""
    property real focusRadius: Theme.radius
    property bool ringInside: false
    signal clicked()
    signal doubleClicked()
    activeFocusOnTab: enabled && visible
    Accessible.role: Accessible.Button
    Accessible.name: label
    Accessible.focusable: true
    Accessible.onPressAction: t.clicked()
    Keys.onReturnPressed: t.clicked()
    Keys.onEnterPressed: t.clicked()
    Keys.onSpacePressed: t.clicked()
    HoverHandler { id: hover }
    TapHandler {
        id: tap
        gesturePolicy: TapHandler.ReleaseWithinBounds
        onTapped: t.clicked()
        onDoubleTapped: t.doubleClicked()
    }
    Rectangle { // focus ring, only while the keyboard is in use
        z: 10
        anchors { fill: parent; margins: t.ringInside ? 0 : -3 }
        radius: t.focusRadius + (t.ringInside ? 0 : 3)
        color: "transparent"
        border { width: 3; color: Qt.alpha(Theme.accent, 0.6) }
        visible: t.activeFocus && Shell.keyboardNavigation
    }
}
