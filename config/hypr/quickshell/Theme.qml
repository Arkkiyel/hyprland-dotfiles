// Colors of the current Caelestia scheme and the fonts shared by all widgets.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string stateHome: Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state"
    readonly property string fontFamily: flexFont.status === FontLoader.Ready ? flexFont.name : "Rubik"
    readonly property string iconFamily: "Material Symbols Rounded"
    readonly property var colors: {
        try {
            return JSON.parse(scheme.text()).colours;
        } catch (error) {
            return {};
        }
    }

    function color(name: string): color {
        return "#" + (colors[name] || "cf4f82");
    }

    FileView {
        id: scheme

        path: root.stateHome + "/caelestia/scheme.json"
        blockLoading: true
        watchChanges: true
        onFileChanged: reload()
    }

    FontLoader {
        id: flexFont

        source: "file:///etc/xdg/quickshell/caelestia/assets/google-sans-flex/GoogleSansFlex-VariableFont_GRAD,ROND,opsz,slnt,wdth,wght.ttf"
    }
}
