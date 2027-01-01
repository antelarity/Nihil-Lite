import QtQuick
import qs.theme

// plain text unless a use asks for more: titles, names and networks come from
// outside, and as markup they could hide words or load a picture from anywhere.
Text {
    textFormat: Text.PlainText
    color: Tokens.ink
    font.family: Tokens.fontSans
    font.pixelSize: Tokens.textBody
    elide: Text.ElideRight
    verticalAlignment: Text.AlignVCenter
}
