// Round toolbar button in the Caelestia style. It widens to show its label on
// hover, and its corners tighten while pressed.
import QtQuick

Rectangle {
    id: root

    property string icon
    property string label
    property bool primary // always wide, in the accent color
    property bool shown // starts the entrance animation
    property int order // later buttons appear later

    readonly property var enterCurve: [0.38, 1.21, 0.22, 1, 1, 1]
    readonly property var fastCurve: [0.42, 1.67, 0.21, 0.9, 1, 1]
    readonly property bool expanded: primary || (mouse.containsMouse && label !== "")
    readonly property color foreground: Theme.color(primary ? "onPrimary" : "onSecondaryContainer")

    signal clicked

    width: expanded ? 48 + labelText.implicitWidth + 16 : 48
    height: 48
    radius: mouse.pressed ? 12 : mouse.containsMouse ? 18 : 24
    color: {
        if (primary)
            return Theme.color("primary");
        return Theme.color(mouse.containsMouse ? "primaryContainer" : "secondaryContainer");
    }
    scale: 0
    clip: true

    SequentialAnimation {
        running: root.shown

        PauseAnimation {
            duration: 90 + root.order * 45
        }
        NumberAnimation {
            target: root
            property: "scale"
            to: 1
            duration: 420
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root.fastCurve
        }
    }

    Behavior on color {
        ColorAnimation {
            duration: 180
        }
    }

    Behavior on width {
        NumberAnimation {
            duration: 380
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root.enterCurve
        }
    }

    Behavior on radius {
        NumberAnimation {
            duration: 300
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root.fastCurve
        }
    }

    // Highlight on hover and press
    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: "#ffffff"
        opacity: mouse.pressed ? 0.3 : mouse.containsMouse && root.primary ? 0.14 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: 150
            }
        }
    }

    Text {
        id: iconText

        anchors.verticalCenter: parent.verticalCenter
        x: root.primary ? 16 : 12
        width: 24
        horizontalAlignment: Text.AlignHCenter
        text: root.icon
        color: root.foreground
        font.family: Theme.iconFamily
        font.pixelSize: 24
        font.variableAxes: ({
                FILL: 0
            })
    }

    Text {
        id: labelText

        anchors.verticalCenter: parent.verticalCenter
        x: iconText.x + 32
        text: root.label
        color: root.foreground
        opacity: root.expanded ? 1 : 0
        font.family: Theme.fontFamily
        font.pixelSize: 15
        font.weight: 500

        Behavior on opacity {
            NumberAnimation {
                duration: 180
            }
        }
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
