// Choose which part of an image is used as the wallpaper.
// Drag to move, scroll or pinch to zoom. Started by scripts/wallpaper.sh --adjust.
import QtQuick
import Quickshell

ShellRoot {
    id: root

    readonly property string image: Quickshell.env("WALLPAPER_IMAGE")

    FloatingWindow {
        title: "Adjust wallpaper" // matched by a rule in modules/rules.lua
        implicitWidth: 1000
        implicitHeight: 656
        minimumSize: Qt.size(1000, 656)
        maximumSize: Qt.size(1000, 656)
        color: Theme.color("surface")
        onClosed: Qt.quit()

        component Button: Rectangle {
            id: button

            property string label
            property bool primary

            signal clicked

            width: 120
            height: 42
            radius: 21
            color: {
                if (primary)
                    return mouse.containsMouse ? Qt.darker(Theme.color("primary"), 1.12) : Theme.color("primary");
                return Theme.color(mouse.containsMouse ? "primaryContainer" : "secondaryContainer");
            }

            Text {
                anchors.centerIn: parent
                text: button.label
                color: Theme.color(button.primary ? "onPrimary" : "onSecondaryContainer")
                font.family: "Rubik"
                font.pixelSize: 15
                font.weight: 500
            }

            MouseArea {
                id: mouse

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: button.clicked()
            }
        }

        // Preview with the proportions of the screen
        Item {
            id: frame

            readonly property real maxZoom: 5
            property real zoom: 1

            // Scale at which the image just covers the frame
            readonly property real coverScale: Math.max(width / Math.max(1, photo.implicitWidth), height / Math.max(1, photo.implicitHeight))

            function moveTo(x: real, y: real): void {
                photo.x = Math.min(0, Math.max(width - photo.width, x));
                photo.y = Math.min(0, Math.max(height - photo.height, y));
            }

            // Zoom while keeping the given point in place
            function zoomBy(factor: real, x: real, y: real): void {
                const newZoom = Math.min(maxZoom, Math.max(1, zoom * factor));
                const ratio = newZoom / zoom;
                const newX = x - (x - photo.x) * ratio;
                const newY = y - (y - photo.y) * ratio;
                zoom = newZoom;
                moveTo(newX, newY);
            }

            function zoomCentered(factor: real): void {
                zoomBy(factor, width / 2, height / 2);
            }

            function reset(): void {
                zoom = 1;
                moveTo((width - photo.width) / 2, (height - photo.height) / 2);
            }

            function apply(): void {
                if (photo.status !== Image.Ready)
                    return;
                const area = [-photo.x / photo.width, -photo.y / photo.height, width / photo.width, height / photo.height];
                const script = Quickshell.env("HOME") + "/.config/hypr/scripts/wallpaper.sh";
                Quickshell.execDetached([script, root.image, ...area].map(String));
                Qt.quit();
            }

            x: 20
            y: 20
            width: 960
            height: 540
            clip: true
            focus: true
            Keys.onPressed: event => {
                switch (event.key) {
                case Qt.Key_Left:
                    return moveTo(photo.x + 20, photo.y);
                case Qt.Key_Right:
                    return moveTo(photo.x - 20, photo.y);
                case Qt.Key_Up:
                    return moveTo(photo.x, photo.y + 20);
                case Qt.Key_Down:
                    return moveTo(photo.x, photo.y - 20);
                case Qt.Key_Plus:
                case Qt.Key_Equal:
                    return zoomCentered(1.1);
                case Qt.Key_Minus:
                    return zoomCentered(1 / 1.1);
                case Qt.Key_Return:
                case Qt.Key_Enter:
                    return apply();
                case Qt.Key_Escape:
                    return Qt.quit();
                }
            }

            Image {
                id: photo

                source: "file://" + encodeURI(root.image).replace(/#/g, "%23").replace(/\?/g, "%3F")
                autoTransform: true
                smooth: true
                mipmap: true
                width: implicitWidth * frame.coverScale * frame.zoom
                height: implicitHeight * frame.coverScale * frame.zoom
                onStatusChanged: {
                    if (status === Image.Ready)
                        Qt.callLater(frame.reset);
                }
            }

            MouseArea {
                property point grab // pointer position within the image

                anchors.fill: parent
                cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                onPressed: event => grab = Qt.point(event.x - photo.x, event.y - photo.y)
                onPositionChanged: event => frame.moveTo(event.x - grab.x, event.y - grab.y)
                onWheel: event => {
                    // Some touchpads only send pixelDelta, or only horizontal movement
                    const delta = event.angleDelta.y || event.pixelDelta.y * 8 || event.angleDelta.x || event.pixelDelta.x * 8;
                    if (delta)
                        frame.zoomBy(Math.pow(1.0006, delta), event.x, event.y);
                    event.accepted = true;
                }
            }

            PinchHandler {
                target: null
                onScaleChanged: delta => frame.zoomBy(delta, centroid.position.x, centroid.position.y)
            }
        }

        // Zoom controls
        Row {
            x: 20
            y: 584
            spacing: 10

            Button {
                width: 42
                label: "−"
                onClicked: frame.zoomCentered(1 / 1.1)
            }

            // Logarithmic, so each step feels the same
            Item {
                id: slider

                readonly property real value: Math.log(frame.zoom) / Math.log(frame.maxZoom)

                width: 220
                height: 42

                Rectangle {
                    y: 18
                    width: parent.width
                    height: 6
                    radius: 3
                    color: Theme.color("secondaryContainer")
                }

                Rectangle {
                    y: 18
                    width: knob.x + 10
                    height: 6
                    radius: 3
                    color: Theme.color("primary")
                }

                Rectangle {
                    id: knob

                    x: slider.value * (slider.width - width)
                    y: 11
                    width: 20
                    height: 20
                    radius: 10
                    color: Theme.color("primary")
                }

                MouseArea {
                    function setFrom(x: real): void {
                        const value = Math.min(1, Math.max(0, (x - 10) / (width - 20)));
                        frame.zoomCentered(Math.pow(frame.maxZoom, value) / frame.zoom);
                    }

                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onPressed: event => setFrom(event.x)
                    onPositionChanged: event => setFrom(event.x)
                }
            }

            Button {
                width: 42
                label: "+"
                onClicked: frame.zoomCentered(1.1)
            }

            Text {
                height: 42
                verticalAlignment: Text.AlignVCenter
                text: Math.round(frame.zoom * 100) + "%"
                color: Theme.color("onSurfaceVariant")
                font.family: "Rubik"
                font.pixelSize: 15
            }
        }

        Row {
            anchors {
                right: parent.right
                rightMargin: 20
            }
            y: 584
            spacing: 10

            Button {
                label: "Cancel"
                onClicked: Qt.quit()
            }

            Button {
                label: "Reset"
                onClicked: frame.reset()
            }

            Button {
                label: "Apply"
                primary: true
                onClicked: frame.apply()
            }
        }
    }
}
