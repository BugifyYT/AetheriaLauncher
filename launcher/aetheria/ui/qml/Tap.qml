import QtQuick

// Shared press / hover / keyboard behaviour for everything clickable.
FocusScope {
    id: t
    property bool hovered: hover.hovered && enabled
    property bool pressed: tap.pressed && enabled
    property alias cursor: hover.cursorShape
    property string label: ""
    property real focusRadius: 8
    property real focusInset: -4
    signal clicked()
    activeFocusOnTab: enabled && visible
    Accessible.role: Accessible.Button
    Accessible.name: label
    Accessible.onPressAction: t.clicked()
    Keys.onReturnPressed: t.clicked()
    Keys.onEnterPressed: t.clicked()
    Keys.onSpacePressed: t.clicked()
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler {
        id: tap
        gesturePolicy: TapHandler.ReleaseWithinBounds
        onTapped: t.clicked()
    }
    Rectangle {
        z: 10
        anchors.fill: parent
        anchors.margins: t.focusInset
        radius: t.focusRadius
        color: "transparent"
        border { width: 2; color: Theme.lamp }
        visible: t.activeFocus && Shell.keyboardNavigation
    }
}
