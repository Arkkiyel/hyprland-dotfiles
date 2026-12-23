// Flickable with natural scrolling: the touchpad moves the content 1:1 and it
// glides on only if the fingers were still moving when lifted. Mouse wheel
// steps are animated.
import QtQuick

Flickable {
    id: root

    readonly property real maxY: Math.max(0, contentHeight - height)
    property real targetY // end of the running wheel or key animation
    property var samples: [] // recent [time, distance] pairs of the touchpad

    function bounded(y: real): real {
        return Math.max(0, Math.min(maxY, y));
    }

    function stop(): void {
        glide.stop();
        stepAnimation.stop();
    }

    function jumpToTop(): void {
        stop();
        contentY = 0;
    }

    // Animated step, for the mouse wheel and keyboard
    function scrollBy(distance: real): void {
        glide.stop();
        targetY = bounded((stepAnimation.running ? targetY : contentY) + distance);
        stepAnimation.to = targetY;
        stepAnimation.restart();
    }

    // Follow the fingers
    function drag(distance: real): void {
        const now = Date.now();
        samples = samples.filter(sample => now - sample[0] < 80).concat([[now, distance]]);
        contentY = bounded(contentY + distance);
    }

    // Fingers lifted: keep moving at the last speed
    function release(): void {
        const recent = samples;
        samples = [];
        if (recent.length < 3)
            return;
        const first = recent[0][0];
        const last = recent[recent.length - 1][0];
        if (Date.now() - last > 45)
            return; // the fingers rested first
        const distance = recent.slice(1).reduce((sum, sample) => sum + sample[1], 0);
        const speed = distance / Math.max(8, last - first) * 1000;
        glide.velocity = Math.max(-3500, Math.min(3500, speed));
        if (Math.abs(glide.velocity) > 60)
            glide.start();
    }

    clip: true
    interactive: false // scrolling is handled by the WheelHandler below

    FrameAnimation {
        id: glide

        property real velocity // pixels per second

        onTriggered: {
            const elapsed = Math.min(frameTime, 0.05);
            const y = root.contentY + velocity * elapsed;
            root.contentY = root.bounded(y);
            velocity *= Math.exp(-elapsed / 0.32);
            if (Math.abs(velocity) < 12 || y <= 0 || y >= root.maxY)
                stop();
        }
    }

    NumberAnimation {
        id: stepAnimation

        target: root
        property: "contentY"
        duration: 180
        easing.type: Easing.OutCubic
    }

    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            glide.stop();
            if (event.phase === Qt.NoScrollPhase) {
                root.scrollBy(-event.angleDelta.y * 0.6); // mouse wheel
            } else if (event.phase === Qt.ScrollEnd) {
                root.release();
            } else {
                stepAnimation.stop();
                root.drag(-event.angleDelta.y / 12); // 12 units are one pixel
            }
        }
    }
}
