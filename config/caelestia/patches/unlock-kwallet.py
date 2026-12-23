#!/usr/bin/python3 -I
"""Open KWallet with the password that was just accepted by the lock screen.

With autologin there is no password at login, so KWallet stays closed. The lock
screen passes its password here once, through stdin. It is never stored, logged
or visible in the process list. The wallet itself is opened by KDE's own
pam_kwallet5 module, as in the KDE login screen.
"""

import ctypes
import os
import pwd
import resource
import socket
import subprocess
import sys
import syslog
from ctypes import CFUNCTYPE, POINTER, Structure, byref, c_char_p, c_int, c_size_t, c_void_p
from pathlib import Path

PR_SET_DUMPABLE = 4
PAM_PROMPT_ECHO_OFF, PAM_PROMPT_ECHO_ON = 1, 2
PAM_SERVICE = b"unlock-kwallet"
PAM_FOLDER = Path(__file__).with_name("pam")


class PamMessage(Structure):
    _fields_ = [("style", c_int), ("text", c_char_p)]


class PamResponse(Structure):
    _fields_ = [("text", c_void_p), ("code", c_int)]


CONVERSATION = CFUNCTYPE(c_int, c_int, POINTER(POINTER(PamMessage)), POINTER(POINTER(PamResponse)), c_void_p)


class PamConversation(Structure):
    _fields_ = [("function", CONVERSATION), ("data", c_void_p)]


libc = ctypes.CDLL(None)
libc.calloc.argtypes, libc.calloc.restype = [c_size_t, c_size_t], c_void_p
libc.strdup.argtypes, libc.strdup.restype = [c_char_p], c_void_p


def finish(message, code=0):
    syslog.openlog("unlock-kwallet")
    syslog.syslog(message)
    sys.exit(code)


def disable_core_dumps():
    """Keep the password out of crash dumps."""
    resource.setrlimit(resource.RLIMIT_CORE, (0, 0))
    libc.prctl(PR_SET_DUMPABLE, 0, 0, 0, 0)


def kwallet_is_running():
    bus = "org.freedesktop.DBus"
    command = ["busctl", "--user", "call", bus, "/org/freedesktop/DBus", bus]
    command += ["NameHasOwner", "s", "org.kde.secretservicecompat"]
    return "true" in subprocess.run(command, capture_output=True, text=True, timeout=5).stdout


def start_kwallet(password):
    """Run the PAM session and return the socket on which KWallet waits."""

    @CONVERSATION
    def converse(count, messages, responses, _data):
        answers = ctypes.cast(libc.calloc(count, ctypes.sizeof(PamResponse)), POINTER(PamResponse))
        for i in range(count):
            if messages[i].contents.style in (PAM_PROMPT_ECHO_OFF, PAM_PROMPT_ECHO_ON):
                answers[i].text = libc.strdup(bytes(password))
        responses[0] = answers
        return 0

    pam = ctypes.CDLL("libpam.so.0")
    pam.pam_getenv.restype = c_char_p
    handle = c_void_p()
    conversation = PamConversation(converse, None)
    user = pwd.getpwuid(os.getuid()).pw_name.encode()
    if pam.pam_start_confdir(PAM_SERVICE, user, byref(conversation), str(PAM_FOLDER).encode(), byref(handle)):
        finish("could not start PAM", 1)

    runtime_dir = os.environ.get("XDG_RUNTIME_DIR") or f"/run/user/{os.getuid()}"
    pam.pam_putenv(handle, f"XDG_RUNTIME_DIR={runtime_dir}".encode())
    auth = pam.pam_authenticate(handle, 0)
    password[:] = bytes(len(password))  # no longer needed
    session = pam.pam_open_session(handle, 0) if auth == 0 else -1
    address = pam.pam_getenv(handle, b"PAM_KWALLET5_LOGIN")
    if session or not address:
        finish(f"KWallet was not opened (auth {auth}, session {session})", 1)
    return address.decode()


def send_environment(address):
    """KWallet starts only after it receives the session environment."""
    lines = [f"{key}={value}\n" for key, value in os.environ.items() if "\n" not in value]
    with socket.socket(socket.AF_UNIX) as connection:
        connection.settimeout(5)
        connection.connect(address)
        connection.sendall("".join(lines).encode())


def main():
    disable_core_dumps()
    password = bytearray(sys.stdin.buffer.readline().rstrip(b"\n"))
    if not password:
        return
    if kwallet_is_running():
        finish("KWallet is already running, skipped")

    address = start_kwallet(password)
    try:
        send_environment(address)
    except OSError as error:
        finish(f"KWallet did not accept the session environment: {error}", 1)
    finish("password forwarded to KWallet")


if __name__ == "__main__":
    main()
