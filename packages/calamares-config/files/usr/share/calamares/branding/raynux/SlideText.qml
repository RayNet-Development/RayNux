import QtQuick 2.0

Column {
    property alias title: titleText.text
    property alias body: bodyText.text

    anchors.centerIn: parent
    width: parent.width * 0.75
    spacing: 16

    Text {
        id: titleText
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
        color: "#FFFFFF"
        font.pixelSize: 30
        font.bold: true
    }

    Text {
        id: bodyText
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
        color: "#FFFFFF"
        font.pixelSize: 18
    }
}
