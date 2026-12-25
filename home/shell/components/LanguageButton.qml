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
        color: area.containsMouse ? Tokens.muted : Tokens.ink
        font.pixelSize: Tokens.textCaption

        Behavior on color { ColorAnimation { duration: Tokens.animFast } }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        anchors.margins: -6
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        Accessible.role: Accessible.Button
        Accessible.name: KeyboardLayout.label
        Accessible.onPressAction: KeyboardLayout.next()
        onClicked: KeyboardLayout.next()
    }
}
