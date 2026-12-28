import QtQuick
import qs.theme
import qs.services
import qs.components

Item {
    id: root

    visible: KeyboardLayout.enabled
    width: 24
    height: 14

    Label {
        anchors.centerIn: parent
        text: KeyboardLayout.label
        color: Tokens.ink
        font.pixelSize: Tokens.textCaption
    }

    MouseArea {
        id: area
        anchors.fill: parent
        anchors.margins: -6
        cursorShape: Qt.PointingHandCursor
        Accessible.role: Accessible.Button
        Accessible.name: KeyboardLayout.label
        Accessible.onPressAction: KeyboardLayout.next()
        onClicked: KeyboardLayout.next()
    }
}
