import QtQuick

Text {
    property bool strong: false
    color: Theme.cream
    font.family: Theme.sans
    font.pixelSize: 14
    font.weight: strong ? Font.DemiBold : Font.Medium
    font.hintingPreference: Font.PreferNoHinting
    lineHeight: 1.0
    textFormat: Text.PlainText
    elide: Text.ElideRight
}
