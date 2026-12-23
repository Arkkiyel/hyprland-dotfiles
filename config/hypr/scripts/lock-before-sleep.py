#!/usr/bin/python3 -I
"""Lock the screen before the laptop goes to sleep.

Holds a logind "delay" inhibitor. When the system is about to sleep, the desktop
blurs, the screen fades to black and the session is locked behind it, so the
desktop is never visible after waking up.

Fallback: Caelestia lock screen -> hyprlock. logind waits five seconds at most.
Run with --test to play the sequence once without sleeping.
"""

import json
import os
import socket
import subprocess
import sys
import syslog
import time

from gi.repository import Gio, GLib

WIDGET = os.path.expanduser("~/.config/hypr/quickshell/desktop-widget.qml")
BLUR_SECONDS = 0.75  # blur on its own before the screen starts to fade
FADE_SECONDS = 0.75  # slightly longer than fadeDpms in modules/appearance.lua
HYPRLOCK_AFTER = 1.2  # seconds without a lock before trying hyprlock
LOCK_TIMEOUT = 2.6

LOGIND = "org.freedesktop.login1"
LOGIND_PATH = "/org/freedesktop/login1"
LOGIND_MANAGER = "org.freedesktop.login1.Manager"


def run(*command):
    """Run a command and return its output, or None if it failed to run."""
    try:
        return subprocess.run(command, capture_output=True, text=True, timeout=1).stdout
    except (subprocess.SubprocessError, OSError):
        return None


def is_locked():
    try:
        return json.loads(run("hyprctl", "-j", "locked") or "")["locked"] is True
    except (ValueError, KeyError):
        return False


def set_screen(on):
    run("hyprctl", "dispatch", 'hl.dsp.dpms({ action = "%s" })' % ("on" if on else "off"))


def blur(action):
    """Start or stop the blur overlay of the desktop widget."""
    run("qs", "-p", WIDGET, "ipc", "call", "sleepBlur", action)


def fade_out():
    blur("start")
    time.sleep(BLUR_SECONDS)
    set_screen(False)
    time.sleep(FADE_SECONDS)


def lock():
    """Lock the session and return a message for the log."""
    if is_locked():
        return "already locked"

    start = time.monotonic()
    fallback = False
    while time.monotonic() - start < LOCK_TIMEOUT:
        if not fallback:
            run("qs", "-c", "caelestia", "ipc", "call", "lock", "lock")
        locked = is_locked()
        elapsed = time.monotonic() - start
        if locked:
            time.sleep(0.2)  # let the lock screen finish drawing
            return f"locked in {elapsed:.1f} s" + (" (hyprlock)" if fallback else "")
        if not fallback and elapsed > HYPRLOCK_AFTER:
            fallback = True
            subprocess.Popen(
                ["hyprlock"],
                start_new_session=True,
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
            )
        time.sleep(0.05)
    return "FAILED to lock before sleep"


class SleepGuard:
    """Delays sleep until the session is locked."""

    def __init__(self):
        self.inhibitor = None
        self.bus = Gio.bus_get_sync(Gio.BusType.SYSTEM)
        self.bus.signal_subscribe(
            LOGIND, LOGIND_MANAGER, "PrepareForSleep", LOGIND_PATH, None, 0, self.on_prepare_for_sleep
        )
        self.inhibit()

    def inhibit(self):
        arguments = GLib.Variant("(ssss)", ("sleep", "Hyprland", "Lock the screen first", "delay"))
        result, descriptors = self.bus.call_with_unix_fd_list_sync(
            LOGIND, LOGIND_PATH, LOGIND_MANAGER, "Inhibit", arguments, GLib.VariantType("(h)"), 0, 3000, None, None
        )
        self.inhibitor = descriptors.get(result.unpack()[0])

    def release(self):
        if self.inhibitor is not None:
            os.close(self.inhibitor)
            self.inhibitor = None

    def on_prepare_for_sleep(self, _bus, _sender, _path, _interface, _signal, parameters):
        going_to_sleep = parameters.unpack()[0]
        if going_to_sleep:
            try:
                fade_out()
                syslog.syslog(lock())
                blur("stop")
            finally:
                self.release()
        else:
            set_screen(True)
            if self.inhibitor is None:
                self.inhibit()


def quit_with_hyprland(loop):
    """Stop the main loop when Hyprland closes its event socket."""
    events = socket.socket(socket.AF_UNIX)
    runtime_dir = os.environ["XDG_RUNTIME_DIR"]
    instance = os.environ["HYPRLAND_INSTANCE_SIGNATURE"]
    events.connect(f"{runtime_dir}/hypr/{instance}/.socket2.sock")

    def on_event(*_):
        if events.recv(65536):
            return True
        loop.quit()
        return False

    GLib.io_add_watch(events.fileno(), GLib.IO_IN | GLib.IO_HUP, on_event)
    return events


def test():
    fade_out()
    print(lock(), flush=True)
    blur("stop")
    time.sleep(1.5)
    set_screen(True)


def main():
    syslog.openlog("lock-before-sleep")
    if sys.argv[1:] == ["--test"]:
        test()
        return
    guard = SleepGuard()  # noqa: F841 (keeps the inhibitor alive)
    loop = GLib.MainLoop()
    events = quit_with_hyprland(loop)  # noqa: F841 (keeps the socket open)
    loop.run()


if __name__ == "__main__":
    main()
