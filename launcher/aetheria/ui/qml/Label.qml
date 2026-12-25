import QtQuick

Text {
    property bool strong: false
    color: Theme.text
    font.family: Theme.sans
    font.pixelSize: Theme.body
    font.weight: strong ? Font.DemiBold : Font.Normal
    font.hintingPreference: Font.PreferNoHinting
    textFormat: Text.PlainText
    elide: Text.ElideRight
}
