import QtQuick
import qs.theme

Surface {
    id: root

    property string glyph: ""
    // what it does, in words: its name for a screen reader; a glyph alone says too little.
    required property string label
    // 36, or 28 beside a list's title, in a row or on a card.
    property int size: 36
    property int glyphSize: Math.round(size * 0.45)
    property real glyphRotation: 0
    // armed: a second click does it. ringed in red then, and never at rest.
    property bool danger: false
    property bool filled: false
    // on, as the launcher's logo while it's open: the glyph in ink.
    property bool lit: false
    // no ring at rest, only under the pointer: a close, a card's tools, the bar's.
    property bool bare: false
    // no fill or ring, even under the pointer: the bar's tray chevron.
    property bool ghost: false
    readonly property alias hovered: area.containsMouse

    signal clicked()

    function press(event: var): void {
        if (!event.isAutoRepeat)
            root.clicked();
    }

    implicitWidth: size
    implicitHeight: size
    activeFocusOnTab: true
    radius: size / 2
    color: filled ? Tokens.ink : (area.containsMouse && !root.ghost ? Tokens.raised : "transparent")
    border.width: filled || root.ghost || (bare && !danger && !area.containsMouse) ? 0 : 1
    border.color: danger ? Tokens.interrupt : Tokens.line

    Accessible.role: Accessible.Button
    Accessible.name: root.label
    Accessible.onPressAction: root.clicked()
    Keys.onReturnPressed: event => root.press(event)
    Keys.onEnterPressed: event => root.press(event)
    Keys.onSpacePressed: event => root.press(event)

    Behavior on color { ColorAnimation { duration: Tokens.animFast } }

    Ico {
        anchors.centerIn: parent
        glyph: root.glyph
        font.pixelSize: root.glyphSize
        color: root.filled ? Tokens.black : root.danger || root.lit || area.containsMouse ? Tokens.ink : Tokens.dim
        rotation: root.glyphRotation

        Behavior on rotation { NumberAnimation { duration: Tokens.animFast; easing.type: Easing.OutCubic } }
    }

    FocusRing {
        round: root.radius
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
