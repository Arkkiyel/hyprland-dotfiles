// Clock, date, greeting and rabbit shown in the middle of empty workspaces.
// Also hosts the blur effect played before sleep, because it is always running.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Mpris
import Quickshell.Services.UPower
import Quickshell.Wayland
import M3Shapes

ShellRoot {
    SystemClock {
        id: clock

        precision: SystemClock.Minutes
    }

    SleepBlur {}

    PanelWindow {
        id: window

        readonly property bool workspaceEmpty: !Hyprland.focusedWorkspace || Hyprland.focusedWorkspace.toplevels.values.length === 0
        readonly property var player: Mpris.players.values.find(p => p.isPlaying) ?? null
        readonly property real batteryLevel: UPower.displayDevice.percentage
        readonly property bool batteryLow: UPower.onBattery && batteryLevel < 0.2

        // Set WIDGET_HOUR to preview another time of day
        readonly property int hour: parseInt(Quickshell.env("WIDGET_HOUR") ?? clock.hours)
        readonly property bool isEvening: hour < 5 || hour >= 19
        readonly property bool isBedtime: hour < 5 || hour >= 22
        readonly property string greeting: {
            if (isEvening)
                return "Good night";
            if (hour < 12)
                return "Good morning";
            return hour < 17 ? "Good afternoon" : "Good evening";
        }
        readonly property string greetingIcon: {
            if (isEvening)
                return "bedtime";
            return hour < 17 ? "sunny" : "wb_twilight";
        }

        implicitWidth: 640
        implicitHeight: 420
        color: "transparent"
        visible: workspaceEmpty || content.opacity > 0
        WlrLayershell.layer: WlrLayer.Bottom
        WlrLayershell.namespace: "desktop-widget"

        component Icon: Text {
            color: Theme.color("primary")
            font.family: Theme.iconFamily
            font.pixelSize: 20
        }

        component Label: Text {
            color: Theme.color("onSurface")
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: 16
            font.weight: 500
        }

        component Card: Rectangle {
            border.color: Theme.color("primary")
            border.width: 2
        }

        component ClockDigits: Text {
            anchors.horizontalCenter: parent.horizontalCenter
            font.family: Theme.fontFamily
            font.pixelSize: 88
            font.weight: 700
        }

        Item {
            id: content

            property real phase: 0

            anchors.centerIn: parent
            width: 560
            height: 256
            opacity: window.workspaceEmpty ? 1 : 0
            scale: window.workspaceEmpty ? 1 : 0.94

            Behavior on opacity {
                NumberAnimation {
                    duration: 220
                }
            }

            Behavior on scale {
                NumberAnimation {
                    duration: 320
                    easing.type: Easing.OutBack
                }
            }

            // Slow movements run at 20 frames per second, or 12 on battery
            Timer {
                running: window.workspaceEmpty
                repeat: true
                interval: UPower.onBattery ? 83 : 50
                onTriggered: content.phase += interval / 1000
            }

            // Clock; its shape changes every minute and when clicked
            Item {
                id: clockFace

                readonly property var shapes: [
                    MaterialShape.Cookie9Sided,
                    MaterialShape.Clover8Leaf,
                    MaterialShape.Cookie12Sided,
                    MaterialShape.Sunny,
                    MaterialShape.Cookie6Sided,
                    MaterialShape.Flower,
                    MaterialShape.Clover4Leaf,
                    MaterialShape.Cookie7Sided
                ]
                property int shapeIndex: 0

                width: 256
                height: 256

                Connections {
                    target: clock

                    function onMinutesChanged(): void {
                        if (window.workspaceEmpty)
                            clockFace.shapeIndex++;
                    }
                }

                // The shape sways while the digits stay upright
                MaterialShape {
                    width: 256
                    height: 256
                    implicitSize: 256
                    shape: clockFace.shapes[clockFace.shapeIndex % clockFace.shapes.length]
                    animationDuration: 700
                    color: Theme.color("surface")
                    strokeColor: Theme.color("primary")
                    strokeWidth: 2.5
                    rotation: 9 * Math.sin(content.phase * 0.75)
                }

                Column {
                    anchors.centerIn: parent
                    spacing: -22

                    ClockDigits {
                        text: Qt.formatDateTime(clock.date, "HH")
                        color: Theme.color("onPrimaryContainer")
                    }

                    ClockDigits {
                        text: Qt.formatDateTime(clock.date, "mm")
                        color: Theme.color("primary")
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: clockFace.shapeIndex++
                }
            }

            Rabbit {
                id: rabbit

                x: 424
                y: cards.y - 86 - lift
                active: window.workspaceEmpty
                dancing: !!window.player
                sleeping: window.isBedtime && !window.player
                tired: window.batteryLow
                phase: content.phase
            }

            Column {
                id: cards

                anchors {
                    left: clockFace.right
                    leftMargin: 16
                    right: parent.right
                    verticalCenter: parent.verticalCenter
                }
                spacing: 10

                // Date
                Card {
                    width: parent.width
                    height: 104
                    radius: 28
                    color: Theme.color("surface")

                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        x: 22
                        width: parent.width - 44
                        spacing: 2

                        Label {
                            width: parent.width
                            text: Qt.formatDateTime(clock.date, "dddd")
                            color: Theme.color("primary")
                            font.pixelSize: 26
                            font.weight: 600
                        }

                        Label {
                            width: parent.width
                            text: Qt.formatDateTime(clock.date, "d MMMM yyyy")
                            color: Theme.color("onSurfaceVariant")
                            font.pixelSize: 17
                        }
                    }
                }

                Row {
                    width: parent.width
                    spacing: 10

                    // Current track, or a greeting when nothing is playing
                    Card {
                        width: parent.width - 116
                        height: 60
                        radius: 30
                        color: Theme.color("secondaryContainer")

                        Row {
                            anchors {
                                fill: parent
                                leftMargin: 18
                                rightMargin: 14
                            }
                            spacing: 10

                            Icon {
                                anchors.verticalCenter: parent.verticalCenter
                                text: window.player ? "pause" : window.greetingIcon
                                color: Theme.color("onSecondaryContainer")
                            }

                            Label {
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width - 32
                                text: window.player ? window.player.trackTitle : window.greeting
                                color: Theme.color("onSecondaryContainer")
                                font.pixelSize: 15
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            enabled: !!window.player
                            cursorShape: Qt.PointingHandCursor
                            onClicked: window.player.togglePlaying()
                        }
                    }

                    // Battery
                    Card {
                        width: 106
                        height: 60
                        radius: 20
                        color: Theme.color("tertiaryContainer")

                        Row {
                            anchors.centerIn: parent
                            spacing: 6

                            Icon {
                                anchors.verticalCenter: parent.verticalCenter
                                text: {
                                    if (!UPower.onBattery)
                                        return "bolt";
                                    return window.batteryLow ? "battery_alert" : "battery_full";
                                }
                                color: Theme.color("onTertiaryContainer")
                            }

                            Label {
                                anchors.verticalCenter: parent.verticalCenter
                                text: Math.round(window.batteryLevel * 100) + "%"
                                color: Theme.color("onTertiaryContainer")
                                font.weight: 600
                            }
                        }
                    }
                }
            }

            // The rabbit's front paws, resting on the date card
            Repeater {
                model: [444, 482]

                Card {
                    required property int modelData

                    x: modelData
                    y: cards.y - 8 - Math.max(0, rabbit.hop * 0.8)
                    width: 20
                    height: 15
                    radius: 7.5
                    color: Theme.color("surface")
                    border.width: 2.5
                }
            }
        }
    }
}
