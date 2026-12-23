#!/usr/bin/env python3
"""Build a patched copy of the Caelestia shell in ~/.config/quickshell/caelestia.

The installed package is never modified. The copy is rebuilt at every login, so
Caelestia updates are picked up automatically. A patch that no longer fits a new
version is skipped on its own; if none fits, the original shell is used.
"""

import os
import re
import shutil
import sys
from pathlib import Path

PATCHES = Path(__file__).resolve().parent
SOURCE = Path("/etc/xdg/quickshell/caelestia")
CONFIG = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config")
TARGET = CONFIG / "quickshell/caelestia"
STAGING = TARGET.with_name(".caelestia-new")
MARKER = ".generated-by-patches"  # only folders with this file are ever deleted


class PatchError(Exception):
    """The original file no longer looks the way the patch expects."""


def remove(folder):
    """Delete a folder, but only if this script created it."""
    if not folder.exists():
        return
    if not (folder / MARKER).exists():
        sys.exit(f"{folder} was not created by this script, leaving it alone")
    shutil.rmtree(folder)


def replace(name, *replacements):
    """Apply (old, new) text replacements; each old text must occur exactly once."""
    path = STAGING / name
    text = path.read_text()
    for old, new in replacements:
        if text.count(old) != 1:
            raise PatchError(f"{name} has changed")
        text = text.replace(old, new)
    return path, text


# --- Patches ---------------------------------------------------------------
# Each patch returns a list of (path, new text). Files are written only when the
# whole patch fits.


def lyrics():
    """Fix lyrics stuck on "Loading lyrics...".

    Players such as Firefox can send the same track twice. Caelestia then selects
    the lyrics that are already selected and returns before showing them. Clearing
    the selection first makes it load them every time.
    """
    old = "    readonly property real fadeAmount: 0.1\n"
    new = """    readonly property real fadeAmount: 0.1
    property lyricCandidate noCandidate

    Connections {
        target: Lyrics

        function onTrackChanged(): void {
            Lyrics.selectedCandidate = root.noCandidate;
        }

        function onPreferredBackendChanged(): void {
            Lyrics.selectedCandidate = root.noCandidate;
        }
    }
"""
    return [replace("modules/dashboard/media/LyricList.qml", (old, new))]


def centered_visualiser():
    """Shape the desktop visualiser as one hill with the bass in the center."""
    old = "                    values: Audio.cava.values\n"
    new = """                    values: {
                        const input = Audio.cava.values;
                        const count = input.length;
                        const output = [];
                        // Smooth each bar towards its neighbours
                        for (let i = 0; i < count; i++) {
                            let level = 0;
                            for (let j = 0; j < count; j++)
                                level = Math.max(level, input[j] / Math.pow(1.35, Math.abs(i - j)));
                            output.push(level);
                        }
                        // Avoid a dip right in the center
                        for (let i = Math.min(3, count - 2); i >= 0; i--)
                            output[i] = Math.max(output[i], output[i + 1]);
                        return output;
                    }
"""
    return [replace("modules/background/Visualiser.qml", (old, new))]


def soundwave():
    """Show a soundwave in the dashboard instead of the dancing cat."""
    path = STAGING / "modules/dashboard/dash/Media.qml"
    text, count = re.subn(
        r"    AnimatedImage \{\n        id: bongocat\n(.*?)\n\n        playing:.*?\n    \}\n",
        r"    Soundwave {\n        id: soundwave\n\1\n    }\n",
        path.read_text(),
        flags=re.DOTALL,
    )
    if count != 1:
        raise PatchError("Media.qml has changed")
    return [(path, text), (path.with_name("Soundwave.qml"), (PATCHES / "Soundwave.qml").read_text())]


def lock_clock_colon():
    """Show the lock screen clock as 09:45 instead of 0945."""
    old_width = "implicitWidth: hours.implicitWidth + minutes.implicitWidth + Tokens.spacing.small"
    new_width = """implicitWidth: hours.implicitWidth + minutes.implicitWidth + colon.width + colonMargin * 2
    readonly property real colonMargin: 14 * centerScale"""
    old_minutes = "    StyledText {\n        id: minutes\n"
    new_minutes = """    Column {
        id: colon

        readonly property real dotSize: hourMetrics.tightBoundingRect.height * 0.13

        x: hours.implicitWidth + root.colonMargin
        anchors.verticalCenter: parent.verticalCenter
        spacing: dotSize * 1.6

        Repeater {
            model: 2

            StyledRect {
                implicitWidth: colon.dotSize
                implicitHeight: colon.dotSize
                radius: colon.dotSize / 2
                color: Colours.palette.m3primary
            }
        }
    }

    StyledText {
        id: minutes
"""
    return [replace("modules/lock/center/Clock.qml", (old_width, new_width), (old_minutes, new_minutes))]


def lock_media_card():
    """Make room for the whole media card on the lock screen of small displays."""
    surface = replace(
        "modules/lock/LockSurface.qml",
        (
            "to: (root.screen?.height ?? 0) * lockContent.Tokens.sizes.lock.heightMult\n",
            "to: (root.screen?.height ?? 0) * lockContent.Tokens.sizes.lock.heightMult * 1.08\n",
        ),
        (
            "height: (root.screen?.height ?? 0) * Tokens.sizes.lock.heightMult - ",
            "height: (root.screen?.height ?? 0) * Tokens.sizes.lock.heightMult * 1.08 - ",
        ),
    )
    # The row of color dots is hidden when there is little space
    fetch = replace(
        "modules/lock/Fetch.qml",
        (
            "active: root.rootHeight > Tokens.sizes.lock.showColourBoxRowHeight",
            "active: root.rootHeight > Math.max(720, Tokens.sizes.lock.showColourBoxRowHeight)",
        ),
    )
    return [surface, fetch]


def unlock_kwallet():
    """Open KWallet with the first password accepted after autologin (unlock-kwallet.py)."""
    keep_password = (
        """            respond(root.buffer);
            root.buffer = "";
""",
        """            kwallet.password = kwallet.done ? "" : root.buffer;
            respond(root.buffer);
            root.buffer = "";
""",
    )
    forward_password = (
        """        onCompleted: res => {
            if (res === PamResult.Success)
                return SessionManager.unlockRequested();

            root.clearTransientState();
""",
        """        onCompleted: res => {
            if (res === PamResult.Success) {
                kwallet.forward();
                return SessionManager.unlockRequested();
            }

            kwallet.password = "";
            root.clearTransientState();
""",
    )
    process = (
        "    Timer {\n        id: pwdStateReset\n",
        """    Process {
        id: kwallet

        property string password
        property bool done

        function forward(): void {
            if (done || !password)
                return;
            done = true;
            running = true;
        }

        command: [Quickshell.env("HOME") + "/.config/caelestia/patches/unlock-kwallet.py"]
        stdinEnabled: true
        onStarted: {
            write(password + "\\n");
            password = "";
            stdinEnabled = false;
        }
    }

    Timer {
        id: pwdStateReset
""",
    )
    return [replace("modules/lock/Pam.qml", keep_password, forward_password, process)]


ALL_PATCHES = [lyrics, centered_visualiser, soundwave, lock_clock_colon, lock_media_card, unlock_kwallet]


# --- Build -----------------------------------------------------------------


def apply(patch):
    try:
        for path, text in patch():
            path.write_text(text)
    except (PatchError, OSError) as error:
        print(f"skipped patch '{patch.__name__}': {error}", file=sys.stderr)
        return False
    return True


def main():
    remove(STAGING)
    STAGING.mkdir(parents=True)
    (STAGING / MARKER).touch()
    try:
        shutil.copytree(SOURCE, STAGING, symlinks=True, dirs_exist_ok=True)
        applied = [patch.__name__ for patch in ALL_PATCHES if apply(patch)]
    except (shutil.Error, OSError) as error:
        print(f"could not copy Caelestia: {error}", file=sys.stderr)
        applied = []

    if not applied:
        print("no patch applied, using the original Caelestia shell", file=sys.stderr)
        remove(STAGING)
        remove(TARGET)
        return
    remove(TARGET)
    STAGING.rename(TARGET)


if __name__ == "__main__":
    main()
