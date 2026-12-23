#!/usr/bin/python3 -I
"""Focus the window of the app whose notification was clicked.

Only the app name and process ID are used; notification contents are neither
stored nor sent anywhere.
"""

import json
import subprocess
import time

INTERFACE = "org.freedesktop.Notifications"
MAX_REMEMBERED = 300


def hyprctl(*arguments):
    return subprocess.run(["hyprctl", *arguments], capture_output=True, text=True, timeout=3).stdout


def short_name(name):
    """Last part of a reverse-DNS name: org.kde.dolphin -> dolphin."""
    return name.rsplit(".", 1)[-1]


def focus(app_names, pid):
    """Focus the most recently used window that belongs to the app."""
    names = {name.lower().removesuffix(".desktop") for name in app_names if name}
    names |= {short_name(name) for name in names}

    time.sleep(0.25)  # let the app open the right tab first
    windows = json.loads(hyprctl("clients", "-j"))
    matches = [window for window in windows if pid and window["pid"] == pid]
    if not matches:
        for window in windows:
            window_class = window["class"].lower()
            if {window_class, short_name(window_class)} & names:
                matches.append(window)
    if not matches:
        return

    target = min(matches, key=lambda window: window["focusHistoryID"])
    if target["focusHistoryID"] != 0:  # 0 is the focused window
        hyprctl("dispatch", f'hl.dsp.focus({{ window = "address:{target["address"]}" }})')


class NotificationTracker:
    def __init__(self):
        self.pending = {}  # (sender, cookie) -> app; waiting for the notification ID
        self.shown = {}  # notification ID -> app

    def handle(self, message):
        body = message.get("payload", {}).get("data", [])
        kind, member = message["type"], message.get("member")

        if kind == "method_call" and member == "Notify":
            hints = body[6]
            names = (hints.get("desktop-entry", {}).get("data"), body[0])
            pid = hints.get("sender-pid", {}).get("data")
            self.pending[(message["sender"], message["cookie"])] = (names, pid)
        elif kind == "method_return":
            app = self.pending.pop((message.get("destination"), message.get("reply_cookie")), None)
            if app and body:
                self.shown[body[0]] = app
        elif member == "ActionInvoked" and body[1] == "default" and body[0] in self.shown:
            focus(*self.shown[body[0]])
        # NotificationClosed may arrive before ActionInvoked, so it is ignored
        # and old entries are dropped by count instead.
        for entries in (self.pending, self.shown):
            while len(entries) > MAX_REMEMBERED:
                entries.pop(next(iter(entries)))


def main():
    command = [
        "busctl",
        "--user",
        "--json=short",
        "monitor",
        f"--match=type='method_call',interface='{INTERFACE}',member='Notify'",
        f"--match=type='method_return',sender='{INTERFACE}'",
        f"--match=type='signal',interface='{INTERFACE}'",
    ]
    tracker = NotificationTracker()
    with subprocess.Popen(command, stdout=subprocess.PIPE, text=True) as monitor:
        for line in monitor.stdout:
            try:
                tracker.handle(json.loads(line))
            except Exception as error:  # one odd message must not stop the script
                print("notification-focus:", repr(error), flush=True)


if __name__ == "__main__":
    main()
