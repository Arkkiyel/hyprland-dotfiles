// Searchable list of keyboard shortcuts (Super+F1).
// The shortcuts themselves are defined in modules/keybinds.lua and modules/tabs.lua.
import QtQuick
import QtQuick.Controls.Basic
import Quickshell
import Quickshell.Wayland

ShellRoot {
    PanelWindow {
        id: window

        // [group, [[keys, description], ...]]
        readonly property var groups: [
            ["Apps", [
                ["Super", "Open app menu"],
                ["Ctrl+Alt+T", "Terminal"],
                ["Super+E", "File manager"],
                ["Super+B", "Firefox"],
                ["Alt+F2", "Run a command"]
            ]],
            ["Windows", [
                ["Super+Q", "Close window"],
                ["Alt+Tab", "Next window"],
                ["Super+Tab", "List all windows"],
                ["Super+arrows", "Move focus"],
                ["Super+Shift+arrows", "Move window"],
                ["Super+F", "Fullscreen"],
                ["Super+T", "Floating window"],
                ["Super+left drag", "Move window"],
                ["Super+right drag", "Resize window"]
            ]],
            ["Tabs", [
                ["Super+G", "Windows as tabs (on / off)"],
                ["Alt+`", "Next tab"],
                ["Alt+Shift+`", "Previous tab"]
            ]],
            ["Workspaces", [
                ["Super+1 to 9", "Go to a workspace"],
                ["Super+Shift+1 to 9", "Send window to workspace"],
                ["Ctrl+Alt+Left / Right", "Switch workspace"],
                ["3-finger swipe", "Switch workspace"]
            ]],
            ["Desktop", [
                ["Super+D", "Dashboard"],
                ["Super+N", "Notifications"],
                ["Super+V", "Clipboard history"],
                ["Super+W", "Choose wallpaper"],
                ["Super+Shift+W", "Adjust wallpaper position"],
                ["Super+P", "Theme: pink / follow wallpaper"],
                ["Super+F1", "This list"]
            ]],
            ["Screenshots", [
                ["Print", "Select an area"],
                ["Super+Shift+S", "Select an area"],
                ["Shift+Print", "Full screen"],
                ["Super+Print", "Active window"]
            ]],
            ["Screen recording", [
                ["Super+Shift+R", "Record an area / stop"],
                ["Super+Alt+R", "Record full screen / stop"]
            ]],
            ["System", [
                ["Super+L", "Lock screen"],
                ["Super+Escape", "Power menu"],
                ["Super+M", "Exit Hyprland"]
            ]]
        ]

        readonly property var filteredGroups: {
            const query = search.text.trim().toLowerCase();
            const matches = (group, row) => `${group} ${row[0]} ${row[1]}`.toLowerCase().includes(query);
            return groups.map(([name, rows]) => [name, rows.filter(row => matches(name, row))]).filter(([, rows]) => rows.length);
        }

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        WlrLayershell.namespace: "shortcuts"
        color: "transparent"

        component Label: Text {
            color: Theme.color("onSurface")
            font.family: "Rubik"
            font.pixelSize: 15
        }

        // Clicking outside the card closes the list
        Rectangle {
            anchors.fill: parent
            color: "#000000"
            opacity: 0.18 * card.opacity

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
                onClicked: Qt.quit()
            }
        }

        Rectangle {
            id: card

            anchors.centerIn: parent
            width: 680
            height: 640
            radius: 26
            color: Theme.color("surface")
            border.color: Theme.color("primaryContainer")
            border.width: 2
            opacity: 0
            scale: 0.96
            Component.onCompleted: {
                opacity = 1;
                scale = 1;
            }

            Behavior on opacity {
                NumberAnimation {
                    duration: 140
                }
            }

            Behavior on scale {
                NumberAnimation {
                    duration: 180
                    easing.type: Easing.OutCubic
                }
            }

            // Clicks inside must not reach the background
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
            }

            // Search field
            Rectangle {
                x: 20
                y: 20
                width: 640
                height: 46
                radius: 23
                color: Theme.color("secondaryContainer")

                TextInput {
                    id: search

                    anchors {
                        fill: parent
                        leftMargin: 20
                        rightMargin: 20
                    }
                    verticalAlignment: TextInput.AlignVCenter
                    focus: true
                    clip: true
                    color: Theme.color("onSurface")
                    selectionColor: Theme.color("primaryContainer")
                    font.family: "Rubik"
                    font.pixelSize: 16
                    onTextChanged: list.jumpToTop()
                    Keys.onEscapePressed: text ? text = "" : Qt.quit()
                    Keys.onDownPressed: list.scrollBy(80)
                    Keys.onUpPressed: list.scrollBy(-80)
                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_PageDown)
                            list.scrollBy(420);
                        else if (event.key === Qt.Key_PageUp)
                            list.scrollBy(-420);
                        else
                            return;
                        event.accepted = true;
                    }

                    Text {
                        anchors.fill: parent
                        verticalAlignment: Text.AlignVCenter
                        visible: !search.text
                        text: "Search shortcuts..."
                        color: Theme.color("outline")
                        font: search.font
                    }
                }
            }

            SmoothFlickable {
                id: list

                x: 20
                y: 78
                width: 640
                height: 544
                contentHeight: content.height

                ScrollBar.vertical: ScrollBar {
                    width: 10
                    policy: list.contentHeight > list.height ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff
                    onPressedChanged: {
                        if (pressed)
                            list.stop();
                    }

                    contentItem: Rectangle {
                        radius: 4
                        color: Theme.color(parent.pressed || parent.hovered ? "primary" : "primaryContainer")
                    }

                    background: Rectangle {
                        radius: 5
                        color: Theme.color("surfaceContainer")
                    }
                }

                Column {
                    id: content

                    width: 618
                    spacing: 14
                    bottomPadding: 8

                    Label {
                        visible: !window.filteredGroups.length
                        text: "No shortcuts found"
                        color: Theme.color("outline")
                    }

                    Repeater {
                        model: window.filteredGroups

                        Column {
                            id: group

                            required property var modelData

                            width: content.width
                            spacing: 6

                            Label {
                                leftPadding: 6
                                text: group.modelData[0]
                                color: Theme.color("primary")
                                font.weight: 600
                            }

                            Rectangle {
                                width: parent.width
                                height: rows.height + 12
                                radius: 18
                                color: Theme.color("surfaceContainer")

                                Column {
                                    id: rows

                                    y: 6
                                    width: parent.width

                                    Repeater {
                                        model: group.modelData[1]

                                        Item {
                                            id: row

                                            required property var modelData

                                            width: rows.width
                                            height: 40

                                            // Key cap
                                            Rectangle {
                                                anchors.verticalCenter: parent.verticalCenter
                                                x: 12
                                                width: keys.width + 22
                                                height: 28
                                                radius: 9
                                                color: Theme.color("surfaceContainerLowest")
                                                border.color: Theme.color("outlineVariant")
                                                border.width: 1

                                                Label {
                                                    id: keys

                                                    anchors.centerIn: parent
                                                    text: row.modelData[0].replace(/\+/g, " + ")
                                                    color: Theme.color("onSecondaryContainer")
                                                    font.pixelSize: 14
                                                    font.weight: 500
                                                }
                                            }

                                            Label {
                                                anchors.verticalCenter: parent.verticalCenter
                                                x: 270
                                                text: row.modelData[1]
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
