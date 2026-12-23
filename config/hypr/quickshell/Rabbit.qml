// Rabbit that peeks out from behind the date card.
// It breathes, blinks and hops, sways to music and sleeps at night.
import QtQuick

Item {
    id: root

    required property bool active // animations run only while visible
    required property bool dancing
    required property bool sleeping
    required property bool tired // low battery: drooping ears
    required property real phase // seconds, drives the slow movements

    property real gaze: 0 // -1 left, 1 right
    property real eyelids: 1 // 0 closed, 1 open
    property real earTwitch: 0
    property real hop: 0
    readonly property real breath: 0.5 + 0.5 * Math.sin(phase * 2.1)
    readonly property bool earsDown: tired || sleeping

    // Vertical movement, applied by the parent
    readonly property real lift: hop + breath * 2.5 - (sleeping ? 6 : 0)

    width: 96
    height: 110
    transformOrigin: Item.Bottom

    Behavior on gaze {
        NumberAnimation {
            duration: 260
            easing.type: Easing.OutCubic
        }
    }

    SequentialAnimation on rotation {
        running: root.active && root.dancing
        loops: Animation.Infinite
        alwaysRunToEnd: true

        NumberAnimation {
            to: 7
            duration: 300
            easing.type: Easing.InOutSine
        }
        NumberAnimation {
            to: -7
            duration: 600
            easing.type: Easing.InOutSine
        }
        NumberAnimation {
            to: 0
            duration: 300
            easing.type: Easing.InOutSine
        }
    }

    SequentialAnimation {
        id: blinkAnimation

        loops: 2

        NumberAnimation {
            target: root
            property: "eyelids"
            to: 0
            duration: 70
        }
        NumberAnimation {
            target: root
            property: "eyelids"
            to: 1
            duration: 110
        }
    }

    SequentialAnimation {
        id: earAnimation

        loops: 2

        NumberAnimation {
            target: root
            property: "earTwitch"
            to: 14
            duration: 90
        }
        NumberAnimation {
            target: root
            property: "earTwitch"
            to: 0
            duration: 160
            easing.type: Easing.OutBack
        }
    }

    SequentialAnimation {
        id: hopAnimation

        NumberAnimation {
            target: root
            property: "hop"
            to: 26
            duration: 170
            easing.type: Easing.OutQuad
        }
        NumberAnimation {
            target: root
            property: "hop"
            to: 0
            duration: 380
            easing.type: Easing.OutBounce
        }
    }

    // Random idle movements
    Timer {
        running: root.active
        repeat: true
        interval: 2600
        onTriggered: {
            interval = 2000 + Math.random() * 2600;
            const chance = Math.random();
            if (root.sleeping) {
                if (chance < 0.3)
                    earAnimation.restart();
            } else if (chance < 0.45) {
                blinkAnimation.restart();
            } else if (chance < 0.65) {
                earAnimation.restart();
            } else if (chance < 0.95) {
                root.gaze = root.gaze ? 0 : (Math.random() < 0.5 ? -1 : 1);
            } else {
                hopAnimation.restart();
            }
        }
    }

    component Ear: Rectangle {
        property real tilt

        y: -4
        width: 22
        height: 58
        radius: 11
        color: Theme.color("surface")
        border.color: Theme.color("primary")
        border.width: 2.5
        transformOrigin: Item.Bottom
        rotation: tilt

        Behavior on rotation {
            enabled: !earAnimation.running

            NumberAnimation {
                duration: 400
                easing.type: Easing.OutBack
            }
        }

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 10
            width: 9
            height: 32
            radius: 4.5
            color: Theme.color("primary")
            opacity: 0.55
        }
    }

    Ear {
        x: 20
        tilt: (root.earsDown ? -58 : -9) - root.earTwitch
    }

    Ear {
        x: 54
        tilt: (root.earsDown ? 58 : 9) + root.earTwitch * 0.5
    }

    // Head
    Rectangle {
        y: 38
        width: 96
        height: 72
        radius: 34
        color: Theme.color("surface")
        border.color: Theme.color("primary")
        border.width: 2.5

        // Face, shifted in the direction of the gaze
        Item {
            x: root.gaze * 7
            width: parent.width
            height: parent.height

            // Eyes
            Repeater {
                model: [27, 60]

                Rectangle {
                    required property int modelData

                    x: modelData
                    y: 22 - height / 2
                    width: 9
                    height: 2.5 + 6.5 * (root.sleeping ? 0 : root.eyelids)
                    radius: height / 2
                    color: Theme.color("onPrimaryContainer")
                }
            }

            // Cheeks
            Repeater {
                model: [14, 70]

                Rectangle {
                    required property int modelData

                    x: modelData
                    y: 28
                    width: 13
                    height: 7
                    radius: 3.5
                    color: Theme.color("primary")
                    opacity: 0.4
                }
            }

            // Nose
            Rectangle {
                x: 45
                y: 26
                width: 7
                height: 5
                radius: 2.5
                color: Theme.color("primary")
            }
        }
    }

    // Floating "z" while asleep
    Text {
        readonly property real progress: (root.phase / 2.8) % 1

        x: 100 + progress * 14
        y: -12 - progress * 22
        visible: root.sleeping
        opacity: progress < 0.2 ? progress * 5 : 1 - (progress - 0.2) / 0.8
        scale: 0.7 + progress * 0.6
        text: "z"
        color: Theme.color("primary")
        font.family: Theme.fontFamily
        font.pixelSize: 22
        font.weight: 700
    }

    MouseArea {
        width: 96
        height: 60
        cursorShape: Qt.PointingHandCursor
        onClicked: hopAnimation.restart()
    }
}
