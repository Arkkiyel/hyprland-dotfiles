// Soundwave shown in the dashboard instead of the dancing cat.
// Follows whatever is currently playing.
pragma ComponentBehavior: Bound

import QtQuick
import Caelestia.Components
import Caelestia.Config
import Caelestia.Services
import qs.components
import qs.services

Item {
    id: root

    readonly property int barCount: 15
    readonly property int center: (barCount - 1) / 2
    readonly property real barWidth: Math.min(7, width / (barCount * 2 - 1))

    // Bar level from 0 to 1: low notes in the center, high notes at the edges.
    function level(distance: int): real {
        const values = Audio.cava.values;
        const perBar = values.length / (center + 1);
        let peak = 0;
        for (let i = Math.floor(distance * perBar); i < Math.floor((distance + 1) * perBar); i++)
            peak = Math.max(peak, values[i] || 0);
        return Math.min(1, peak) * (1 - distance * 0.045);
    }

    ServiceRef {
        service: Audio.cava
    }

    Row {
        anchors.centerIn: parent
        height: parent.height
        spacing: root.barWidth

        Repeater {
            model: root.barCount

            Rectangle {
                required property int index
                readonly property int distance: Math.abs(index - root.center)

                anchors.verticalCenter: parent.verticalCenter
                width: root.barWidth
                height: Math.max(width, root.level(distance) * Math.min(root.height, 84))
                radius: width / 2
                color: distance % 2 ? Colours.palette.m3tertiary : Colours.palette.m3primary

                Behavior on height {
                    NumberAnimation {
                        duration: 90
                        easing.type: Easing.OutQuad
                    }
                }
            }
        }
    }
}
