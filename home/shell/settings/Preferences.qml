import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.theme
import qs.services
import qs.components

Scope {
    PanelWindow {
        id: win

        readonly property var target: {
            const screens = Quickshell.screens;
            for (let i = 0; i < screens.length; i++) {
                if (screens[i].name === Machine.screen)
                    return screens[i];
            }
            return screens.length > 0 ? screens[0] : null;
        }

        visible: Machine.shown && target !== null
        screen: target
        color: "transparent"
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        exclusionMode: ExclusionMode.Ignore

        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "nihil-settings"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

        HyprlandFocusGrab {
            windows: [win]
            active: win.visible
            onCleared: Machine.hide()
        }

        // the welcome has its own way back (welcomeview), and can't be hidden.
        Shortcut {
            sequence: "Escape"
            enabled: !Machine.welcoming
            onActivated: Machine.hide()
        }

        // what it's over goes under the frame's scrim, as under the launcher's; a click there closes it.
        MouseArea {
            anchors.fill: parent
            onClicked: Machine.hide()
        }

        Item {
            anchors.fill: parent

            Surface {
                anchors.centerIn: parent
                width: Math.min(1060, parent.width - 120)
                height: Math.min(720, parent.height - 120)
                pane: true
                radius: Tokens.drawerRadius
                color: Tokens.black
                border.width: 1
                border.color: Tokens.line

                MouseArea {
                    anchors.fill: parent
                }

                // hidden, preferences keeps nothing: a password typed and left, or a pairing still
                // open, goes with it.
                Loader {
                    anchors.fill: parent
                    active: win.visible
                    focus: true
                    sourceComponent: Machine.welcoming ? welcome : preferences
                }
            }
        }

        Component {
            id: preferences

            SettingsView {}
        }

        Component {
            id: welcome

            WelcomeView {}
        }
    }
}
