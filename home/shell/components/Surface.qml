import QtQuick
import qs.theme

Item {
    id: root

    property color color: "transparent"
    property real radius: 0
    property alias border: plain.border
    property bool pane: false

    Rectangle {
        id: plain

        anchors.fill: parent
        color: root.color
        radius: root.radius
    }
}
