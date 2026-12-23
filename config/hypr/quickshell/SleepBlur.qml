// Blurs the desktop before the laptop goes to sleep.
// Controlled by scripts/lock-before-sleep.py: ipc call sleepBlur start|stop
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

Scope {
    IpcHandler {
        target: "sleepBlur"

        function start(): void {
            overlay.active = true;
        }

        function stop(): void {
            overlay.active = false;
        }
    }

    LazyLoader {
        id: overlay

        PanelWindow {
            id: window

            property real progress: 0

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "sleep-blur"
            color: "transparent"

            ScreencopyView {
                id: capture

                anchors.fill: parent
                captureSource: window.screen
                visible: false
                onHasContentChanged: {
                    if (hasContent)
                        blurAnimation.start();
                }
            }

            MultiEffect {
                anchors.fill: parent
                source: capture
                visible: capture.hasContent
                autoPaddingEnabled: false
                blurEnabled: true
                blurMax: 64
                blurMultiplier: 1.5
                blur: window.progress
                saturation: -0.15 * window.progress
                scale: 1 + 0.04 * window.progress
            }

            NumberAnimation {
                id: blurAnimation

                target: window
                property: "progress"
                from: 0
                to: 1
                duration: 1000
                easing.type: Easing.InOutCubic
            }

            // Safety net: never leave the overlay on the screen
            Timer {
                interval: 8000
                running: true
                onTriggered: overlay.active = false
            }
        }
    }
}
