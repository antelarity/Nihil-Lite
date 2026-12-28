import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import qs.theme
import qs.config
import qs.components

Column {
    id: root

    property bool expanded: false

    readonly property int gap: 10
    // steam's glyph occupies 39/48 of its canvas; scale it to match padded symbolic icons.
    readonly property var opticalSizes: ({
        steam: 16,
    })

    spacing: 0
    visible: items.count > 0

    function hidden(item): bool {
        const name = `${item.id} ${item.title}`.toLowerCase();
        return Config.trayHidden.some(pattern => name.indexOf(pattern.toLowerCase()) >= 0);
    }

    function iconSize(item): int {
        const name = `${item.id} ${item.title} ${item.icon}`.toLowerCase();
        for (const pattern in root.opticalSizes) {
            if (name.indexOf(pattern) >= 0)
                return root.opticalSizes[pattern];
        }
        return 14;
    }

    Item {
        id: reveal

        anchors.horizontalCenter: parent.horizontalCenter
        width: 18
        height: root.expanded ? icons.implicitHeight + root.gap : 0
        clip: true
        enabled: root.expanded

        Behavior on height { NumberAnimation { duration: Tokens.animFast; easing.type: Easing.OutCubic } }

        Column {
            id: icons

            anchors.bottom: parent.bottom
            anchors.bottomMargin: root.gap
            width: parent.width
            spacing: root.gap

            Repeater {
                id: items

                model: SystemTray.items.values.filter(item => !root.hidden(item))

                Item {
                    id: entry

                    required property SystemTrayItem modelData

                    width: 18
                    height: 18

                    AppIcon {
                        anchors.centerIn: parent
                        size: root.iconSize(entry.modelData)
                        icon: entry.modelData.icon
                        colored: area.containsMouse
                    }

                    MouseArea {
                        id: area
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        cursorShape: Qt.PointingHandCursor
                        Accessible.role: Accessible.Button
                        Accessible.name: entry.modelData.tooltipTitle || entry.modelData.title || entry.modelData.id
                        Accessible.onPressAction: entry.modelData.activate()
                        onClicked: mouse => {
                            if (mouse.button === Qt.LeftButton && !entry.modelData.onlyMenu) {
                                entry.modelData.activate();
                            } else if (entry.modelData.hasMenu) {
                                const p = entry.mapToItem(null, entry.width + 10, 0);
                                entry.modelData.display(QsWindow.window, p.x, p.y);
                            }
                        }
                    }
                }
            }
        }
    }

    Item {
        anchors.horizontalCenter: parent.horizontalCenter
        width: 27
        height: 18

        CircleButton {
            anchors.centerIn: parent
            size: 27
            glyphSize: 21
            ghost: true
            glyph: Icons.chevron
            glyphRotation: root.expanded ? 90 : -90
            label: root.expanded ? Lang.trayHide : Lang.trayShow
            tooltip: false
            lit: root.expanded
            onClicked: root.expanded = !root.expanded
        }
    }
}
