// Screenshot area picker, started by scripts/screenshot.sh.
//
// Works on a frozen image of the screen. Drag to select an area or click a
// window, then adjust the selection with its handles or the arrow keys.
// Enter or Ctrl+C copies, Ctrl+S saves, E edits, Esc cancels.
import QtQuick
import Quickshell
import Quickshell.Wayland

ShellRoot {
    id: root

    readonly property string image: Quickshell.env("SCREENSHOT_IMAGE")
    readonly property string monitor: Quickshell.env("SCREENSHOT_MONITOR") || ""
    readonly property string script: Quickshell.env("SCREENSHOT_SCRIPT")
    readonly property var windows: {
        try {
            return JSON.parse(Quickshell.env("SCREENSHOT_WINDOWS"));
        } catch (error) {
            return [];
        }
    }

    PanelWindow {
        id: window

        property rect selection: Qt.rect(0, 0, 0, 0)
        property var hoveredWindow: null
        readonly property bool hasSelection: selection.width >= 4 && selection.height >= 4

        // Image pixels per logical pixel
        readonly property real pixelRatio: photo.sourceSize.width / width

        // Lifecycle: ready (image and window size known) -> shown -> closing
        property bool ready: false
        property bool shown: false
        property bool closing: false

        // Expressive curves, also used by Caelestia
        readonly property var enterCurve: [0.38, 1.21, 0.22, 1, 1, 1]
        readonly property var fastCurve: [0.42, 1.67, 0.21, 0.9, 1, 1]

        // The bright area follows the selection and glides between windows
        readonly property bool hasHighlight: hasSelection || (!!hoveredWindow && !(pointer.pressed && pointer.mode === "new" && pointer.dragging))
        readonly property rect highlightTarget: {
            if (hasSelection)
                return selection;
            return hoveredWindow ? rectOf(hoveredWindow) : Qt.rect(0, 0, 0, 0);
        }

        property real dim: shown && !closing ? 0.45 : 0

        function rectOf(client: var): rect {
            return Qt.rect(client.x, client.y, client.w, client.h);
        }

        function clamp(value: real, low: real, high: real): real {
            return Math.max(low, Math.min(high, value));
        }

        // Wait for the image and the final window size, so the toolbar enters
        // from the bottom edge.
        function prepare(): void {
            if (ready || photo.status !== Image.Ready || width < 200 || height < 200)
                return;
            Qt.callLater(() => {
                ready = true;
                Qt.callLater(() => shown = true);
            });
        }

        function close(): void {
            closing = true;
            quitTimer.start();
        }

        function finish(action: string): void {
            if (closing)
                return;
            const area = hasSelection ? selection : Qt.rect(0, 0, width, height);
            const pixels = [area.x, area.y, area.width, area.height].map(v => Math.round(v * pixelRatio));
            Quickshell.execDetached([root.script, "finish", action, root.image, ...pixels].map(String));
            flash.opacity = 0.55;
            flashFade.start();
            close();
        }

        function cancel(): void {
            if (closing)
                return;
            Quickshell.execDetached(["rm", "-f", root.image]);
            close();
        }

        function nudge(dx: real, dy: real): void {
            selection.x = clamp(selection.x + dx, 0, width - selection.width);
            selection.y = clamp(selection.y + dy, 0, height - selection.height);
        }

        screen: Quickshell.screens.find(s => s.name === root.monitor) ?? Quickshell.screens[0]
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        WlrLayershell.namespace: "screenshot"
        color: "transparent"
        onWidthChanged: prepare()
        onHeightChanged: prepare()

        onHighlightTargetChanged: {
            const target = highlightTarget;
            if (!hasHighlight || !target.width)
                return;
            const direct = pointer.pressed && pointer.dragging; // stick to the pointer while dragging
            if (highlight.strength < 0.05 && !direct) {
                // Newly shown: grow slightly from the inside
                highlight.animated = false;
                highlight.x = target.x + target.width * 0.04;
                highlight.y = target.y + target.height * 0.04;
                highlight.width = target.width * 0.92;
                highlight.height = target.height * 0.92;
            }
            highlight.animated = !direct;
            highlight.x = target.x;
            highlight.y = target.y;
            highlight.width = target.width;
            highlight.height = target.height;
        }

        Behavior on dim {
            NumberAnimation {
                duration: window.closing ? 200 : 320
                easing.type: Easing.OutCubic
            }
        }

        Timer {
            id: quitTimer

            interval: 240
            onTriggered: Qt.quit()
        }

        Image {
            id: photo

            anchors.fill: parent
            source: "file://" + root.image
            cache: false
            smooth: false
            onStatusChanged: window.prepare()
        }

        // --- Bright area and dimmed surroundings ---

        Item {
            id: highlight

            property bool animated: false
            property real strength: window.hasHighlight ? 1 : 0
            readonly property real rightEdge: x + width
            readonly property real bottomEdge: y + height

            component Glide: NumberAnimation {
                duration: 420
                easing.type: Easing.BezierSpline
                easing.bezierCurve: window.enterCurve
            }

            Behavior on strength {
                NumberAnimation {
                    duration: 200
                    easing.type: Easing.OutCubic
                }
            }

            Behavior on x {
                enabled: highlight.animated

                Glide {}
            }

            Behavior on y {
                enabled: highlight.animated

                Glide {}
            }

            Behavior on width {
                enabled: highlight.animated

                Glide {}
            }

            Behavior on height {
                enabled: highlight.animated

                Glide {}
            }
        }

        component Shade: Rectangle {
            color: "#000000"
            opacity: window.dim
        }

        // Above
        Shade {
            width: window.width
            height: Math.max(0, highlight.y)
        }

        // Below
        Shade {
            y: highlight.bottomEdge
            width: window.width
            height: Math.max(0, window.height - y)
        }

        // Left
        Shade {
            y: Math.max(0, highlight.y)
            width: Math.max(0, highlight.x)
            height: highlight.bottomEdge - y
        }

        // Right
        Shade {
            x: highlight.rightEdge
            y: Math.max(0, highlight.y)
            width: Math.max(0, window.width - x)
            height: highlight.bottomEdge - y
        }

        // Inside, while the highlight fades in or out
        Shade {
            x: Math.max(0, highlight.x)
            y: Math.max(0, highlight.y)
            width: highlight.rightEdge - x
            height: highlight.bottomEdge - y
            opacity: window.dim * (1 - highlight.strength)
        }

        // Camera flash
        Rectangle {
            id: flash

            x: highlight.x
            y: highlight.y
            width: window.hasSelection ? highlight.width : window.width
            height: window.hasSelection ? highlight.height : window.height
            color: "#ffffff"
            opacity: 0

            NumberAnimation {
                id: flashFade

                target: flash
                property: "opacity"
                to: 0
                duration: 220
                easing.type: Easing.OutCubic
            }
        }

        // Selection border
        Rectangle {
            x: highlight.x - 2
            y: highlight.y - 2
            width: highlight.width + 4
            height: highlight.height + 4
            radius: 4
            color: "transparent"
            border.color: Theme.color("primary")
            border.width: 3
            opacity: window.closing ? 0 : highlight.strength

            Behavior on opacity {
                NumberAnimation {
                    duration: 180
                }
            }
        }

        // --- Input ---

        Item {
            anchors.fill: parent
            focus: true
            Keys.onPressed: event => {
                const control = event.modifiers & Qt.ControlModifier;
                const step = event.modifiers & Qt.ShiftModifier ? 10 : 1;
                const moves = {
                    [Qt.Key_Left]: [-step, 0],
                    [Qt.Key_Right]: [step, 0],
                    [Qt.Key_Up]: [0, -step],
                    [Qt.Key_Down]: [0, step]
                };

                if (event.key === Qt.Key_Escape)
                    window.cancel();
                else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || (event.key === Qt.Key_C && control))
                    window.finish("copy");
                else if (event.key === Qt.Key_S && control)
                    window.finish("save");
                else if (event.key === Qt.Key_E)
                    window.finish("edit");
                else if (window.hasSelection && moves[event.key])
                    window.nudge(...moves[event.key]);
                else
                    return;
                event.accepted = true;
            }
        }

        MouseArea {
            id: pointer

            // "new", "move", or the edges being resized: any of t, b, l, r
            property string mode: ""
            property bool dragging: false
            property point origin // where the button was pressed
            property rect initial // selection at that moment
            readonly property string hoverMode: modeAt(mouseX, mouseY)

            function modeAt(x: real, y: real): string {
                if (!window.hasSelection)
                    return "";
                const s = window.selection;
                const margin = 10;
                if (x < s.x - margin || x > s.x + s.width + margin || y < s.y - margin || y > s.y + s.height + margin)
                    return "";

                let edges = "";
                if (Math.abs(y - s.y) <= margin)
                    edges += "t";
                else if (Math.abs(y - s.y - s.height) <= margin)
                    edges += "b";
                if (Math.abs(x - s.x) <= margin)
                    edges += "l";
                else if (Math.abs(x - s.x - s.width) <= margin)
                    edges += "r";
                return edges || "move";
            }

            function resized(x: real, y: real): rect {
                const left = mode.includes("l") ? x : initial.x;
                const right = mode.includes("r") ? x : initial.x + initial.width;
                const top = mode.includes("t") ? y : initial.y;
                const bottom = mode.includes("b") ? y : initial.y + initial.height;
                return Qt.rect(Math.min(left, right), Math.min(top, bottom), Math.max(4, Math.abs(right - left)), Math.max(4, Math.abs(bottom - top)));
            }

            anchors.fill: parent
            enabled: !window.closing
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: {
                switch (pressed ? mode : hoverMode) {
                case "move":
                    return Qt.SizeAllCursor;
                case "tl":
                case "br":
                    return Qt.SizeFDiagCursor;
                case "tr":
                case "bl":
                    return Qt.SizeBDiagCursor;
                case "t":
                case "b":
                    return Qt.SizeVerCursor;
                case "l":
                case "r":
                    return Qt.SizeHorCursor;
                default:
                    return Qt.CrossCursor;
                }
            }
            onDraggingChanged: {
                if (dragging)
                    toolbar.hide();
            }

            onPressed: event => {
                if (event.button === Qt.RightButton) {
                    // Right click clears the selection, or cancels without one
                    mode = "";
                    if (window.hasSelection) {
                        window.selection = Qt.rect(0, 0, 0, 0);
                        toolbar.show();
                    } else {
                        window.cancel();
                    }
                    return;
                }
                dragging = false;
                origin = Qt.point(event.x, event.y);
                initial = window.selection;
                mode = modeAt(event.x, event.y) || "new";
            }

            onPositionChanged: event => {
                if (!pressed) {
                    window.hoveredWindow = root.windows.find(w => event.x >= w.x && event.x < w.x + w.w && event.y >= w.y && event.y < w.y + w.h) ?? null;
                    return;
                }
                if (!mode)
                    return;

                const x = window.clamp(event.x, 0, window.width);
                const y = window.clamp(event.y, 0, window.height);
                const dx = x - origin.x;
                const dy = y - origin.y;
                if (mode === "new" && !dragging && Math.abs(dx) + Math.abs(dy) < 5)
                    return; // still a click
                dragging = true;

                if (mode === "new")
                    window.selection = Qt.rect(Math.min(x, origin.x), Math.min(y, origin.y), Math.abs(dx), Math.abs(dy));
                else if (mode === "move")
                    window.selection = Qt.rect(window.clamp(initial.x + dx, 0, window.width - initial.width), window.clamp(initial.y + dy, 0, window.height - initial.height), initial.width, initial.height);
                else
                    window.selection = resized(x, y);
            }

            onReleased: {
                if (!mode)
                    return;
                const hadSelection = window.hasSelection;
                const wasDragging = dragging;
                if (mode === "new" && !dragging) {
                    // A plain click selects the window below, or clears the selection
                    const selectWindow = window.hoveredWindow && !initial.width;
                    window.selection = selectWindow ? window.rectOf(window.hoveredWindow) : Qt.rect(0, 0, 0, 0);
                }
                mode = "";
                dragging = false;
                if (wasDragging || hadSelection !== window.hasSelection)
                    toolbar.show();
            }

            onDoubleClicked: event => {
                if (event.button === Qt.LeftButton && modeAt(event.x, event.y) === "move")
                    window.finish("copy");
            }
        }

        // --- Selection decorations ---

        component Pop: NumberAnimation {
            duration: 350
            easing.type: Easing.BezierSpline
            easing.bezierCurve: window.fastCurve
        }

        // Resize handles: dots in the corners, bars on the edges
        Repeater {
            model: [[0, 0], [0.5, 0], [1, 0], [0, 0.5], [1, 0.5], [0, 1], [0.5, 1], [1, 1]]

            Rectangle {
                required property var modelData
                readonly property bool onHorizontalEdge: modelData[0] === 0.5
                readonly property bool onVerticalEdge: modelData[1] === 0.5

                x: highlight.x + highlight.width * modelData[0] - width / 2
                y: highlight.y + highlight.height * modelData[1] - height / 2
                width: onHorizontalEdge ? 28 : onVerticalEdge ? 8 : 14
                height: onVerticalEdge ? 28 : onHorizontalEdge ? 8 : 14
                radius: Math.min(width, height) / 2
                color: Theme.color("primary")
                scale: window.hasSelection && !window.closing ? 1 : 0
                visible: scale > 0

                Behavior on scale {
                    Pop {}
                }
            }
        }

        // Size of the selection in image pixels
        Rectangle {
            readonly property bool fitsAbove: highlight.y - height - 10 >= 8
            property real offset: fitsAbove ? -height - 10 : 12

            x: window.clamp(highlight.x, 8, window.width - width - 8)
            y: highlight.y + offset
            width: sizeText.implicitWidth + 24
            height: 30
            radius: 15
            color: Theme.color("tertiaryContainer")
            transformOrigin: Item.BottomLeft
            scale: window.hasSelection && !window.closing ? 1 : 0
            visible: scale > 0

            Behavior on scale {
                Pop {}
            }

            Behavior on offset {
                SpringAnimation {
                    spring: 4.2
                    damping: 0.36
                    mass: 1
                    epsilon: 0.2
                }
            }

            Text {
                id: sizeText

                anchors.centerIn: parent
                text: Math.round(window.selection.width * window.pixelRatio) + " × " + Math.round(window.selection.height * window.pixelRatio)
                color: Theme.color("onTertiaryContainer")
                font.family: Theme.fontFamily
                font.pixelSize: 13
                font.weight: 600
            }
        }

        // --- Toolbar ---
        // Slides out of the bottom edge of the screen, or out of an edge of the
        // selection once it stops moving.
        Item {
            id: toolbar

            property string side: "screen" // screen, below, above or inside the selection
            property bool forSelection: false // which labels the buttons show
            property rect box: Qt.rect(0, 0, 0, 0) // selection the toolbar is attached to
            property real hidden: 1 // 1 behind the edge, 0 fully visible

            readonly property bool slidesDown: side === "below"
            readonly property real gap: side === "screen" ? 40 : 12
            readonly property real edge: {
                switch (side) {
                case "above":
                    return box.y - 3;
                case "below":
                    return box.y + box.height + 3;
                case "inside":
                    return Math.min(window.height, box.y + box.height - 3);
                default:
                    return window.height;
                }
            }

            function show(): void {
                hideAnimation.stop();
                showAnimation.restart();
            }

            function hide(): void {
                showAnimation.stop();
                hideAnimation.restart();
            }

            function place(): void {
                forSelection = window.hasSelection;
                box = window.selection;
                const needed = bar.height + 26;
                if (!forSelection)
                    side = "screen";
                else if (box.y + box.height + needed <= window.height)
                    side = "below";
                else
                    side = box.y - needed >= 0 ? "above" : "inside";
            }

            x: forSelection ? window.clamp(box.x + box.width / 2 - width / 2, 8, window.width - width - 8) : (window.width - width) / 2
            y: slidesDown ? edge : edge - height
            width: bar.width
            height: bar.height + gap + 24
            clip: true

            Connections {
                target: window

                function onShownChanged(): void {
                    toolbar.show();
                }

                function onClosingChanged(): void {
                    toolbar.hide();
                }

                // Stay attached while the selection is moved
                function onSelectionChanged(): void {
                    if (window.hasSelection && toolbar.forSelection && pointer.mode !== "new")
                        toolbar.box = window.selection;
                }
            }

            NumberAnimation {
                id: hideAnimation

                target: toolbar
                property: "hidden"
                to: 1
                duration: window.closing ? 200 : 130
                easing.type: Easing.InCubic
            }

            SequentialAnimation {
                id: showAnimation

                NumberAnimation {
                    target: toolbar
                    property: "hidden"
                    to: 1
                    duration: 170 * (1 - window.clamp(toolbar.hidden, 0, 1))
                    easing.type: Easing.InCubic
                }
                ScriptAction {
                    script: toolbar.place()
                }
                NumberAnimation {
                    target: toolbar
                    property: "hidden"
                    from: 1
                    to: 0
                    duration: 480
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: window.enterCurve
                }
            }

            Rectangle {
                id: bar

                readonly property real travel: height + toolbar.gap + 4

                y: toolbar.slidesDown ? toolbar.gap - travel * toolbar.hidden : toolbar.height - height - toolbar.gap + travel * toolbar.hidden
                width: buttons.width + 20
                height: 68
                radius: 34
                color: Theme.color("surface")

                // Keep clicks between the buttons away from the selection
                MouseArea {
                    anchors.fill: parent
                }

                Row {
                    id: buttons

                    anchors.centerIn: parent
                    spacing: 6

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: !toolbar.forSelection
                        leftPadding: 14
                        rightPadding: 10
                        text: "Drag to select, or click a window"
                        color: Theme.color("onSurfaceVariant")
                        font.family: Theme.fontFamily
                        font.pixelSize: 15
                        font.weight: 500
                    }

                    ToolbarButton {
                        shown: window.shown
                        order: 0
                        primary: true
                        icon: "content_copy"
                        label: toolbar.forSelection ? "Copy" : "Copy full screen"
                        onClicked: window.finish("copy")
                    }

                    ToolbarButton {
                        shown: window.shown
                        order: 1
                        icon: "save"
                        label: toolbar.forSelection ? "Save" : "Save full screen"
                        onClicked: window.finish("save")
                    }

                    ToolbarButton {
                        shown: window.shown
                        order: 2
                        icon: "draw"
                        label: "Edit"
                        onClicked: window.finish("edit")
                    }

                    ToolbarButton {
                        shown: window.shown
                        order: 3
                        icon: "close"
                        label: "Cancel"
                        onClicked: window.cancel()
                    }
                }
            }
        }
    }
}
