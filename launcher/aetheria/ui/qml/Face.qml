import QtQuick

// The player's head, eight crisp pixels wide. Offline players have no skin and get their initial.
Rectangle {
    id: f
    property url source: ""
    property string name: ""
    radius: 4
    color: Theme.control
    Label {
        anchors.centerIn: parent
        visible: f.source.toString() === ""
        text: f.name.charAt(0).toUpperCase()
        font.weight: Font.Medium
        font.pixelSize: Math.round(f.height * 0.5)
        color: Theme.textSoft
    }
    RoundedImage { anchors.fill: parent; source: f.source; crisp: true; radius: f.radius; visible: f.source.toString() !== "" }
}
