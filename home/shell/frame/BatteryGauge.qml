import QtQuick
import qs.theme
import qs.config
import qs.services
import qs.components

Item {
    id: root

    readonly property int percent: Math.round(Battery.level * 100)

    implicitWidth: 24
    implicitHeight: 24

    Ico {
        anchors.centerIn: parent
        glyph: Icons.battery(Battery.level, Battery.charging, Battery.full)
        font.pixelSize: 18
        color: Battery.low ? Tokens.interrupt : Tokens.ink
    }

    Rectangle {
        anchors.left: parent.right
        anchors.leftMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        width: tip.implicitWidth + 12
        height: tip.implicitHeight + 8
        radius: Tokens.radiusSmall
        color: Tokens.surface
        border.width: 1
        border.color: Tokens.line
        opacity: pointer.containsMouse ? 1 : 0
        visible: opacity > 0

        Behavior on opacity { NumberAnimation { duration: Tokens.animFast } }

        Label {
            id: tip
            anchors.centerIn: parent
            text: Lang.percent.arg(root.percent)
            color: Tokens.ink
        }
    }

    MouseArea {
        id: pointer
        anchors.fill: parent
        anchors.margins: -6
        hoverEnabled: true
        Accessible.role: Accessible.StaticText
        Accessible.name: Lang.batteryApp + " " + Lang.percent.arg(root.percent)
    }
}
