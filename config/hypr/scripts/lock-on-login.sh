#!/usr/bin/env bash
# Lock the session right after autologin.
#
# modules/autostart.lua turns the screen off at startup. This script turns it
# back on once the session is locked, so the desktop is never visible.
# Fallbacks: Caelestia lock screen -> hyprlock -> end the session.
# A normal login through the greeter is not locked a second time.

readonly TIMEOUT=${LOCK_TIMEOUT:-8} # seconds to wait for Caelestia

screen() { hyprctl dispatch "hl.dsp.dpms({ action = \"$1\" })" >/dev/null 2>&1; }
screen_is_on() { hyprctl -j monitors | jq -e 'any(.dpmsStatus)' >/dev/null 2>&1; }
is_locked() { hyprctl -j locked 2>/dev/null | jq -e '.locked == true' >/dev/null 2>&1; }
log() { logger -t lock-on-login "$1"; }

show_screen() {
    : >"$XDG_RUNTIME_DIR/hypr-started" # the black startup background is no longer needed
    # Reloading turns the screen on, so the title bar plugin is loaded only now.
    # The reload also restores the fade animation disabled at startup.
    hyprctl plugin load /usr/lib/libhyprbars.so >/dev/null 2>&1
    hyprctl reload >/dev/null 2>&1
    screen on
}
trap show_screen EXIT # never leave the screen off, whatever happens

service=${LOCK_TEST_SERVICE:-$(loginctl show-session "$XDG_SESSION_ID" -p Service --value 2>/dev/null)}
[ "$service" = plasmalogin ] && exit 0

deadline=$((SECONDS + TIMEOUT))
while [ "$SECONDS" -lt "$deadline" ]; do
    screen_is_on && screen off # something else turned it on before the lock
    if is_locked; then
        log "locked by Caelestia"
        sleep 0.8 # let the lock screen finish drawing
        exit 0
    fi
    timeout 1 qs -c caelestia ipc call lock lock >/dev/null 2>&1
    sleep 0.1
done
is_locked && exit 0

log "Caelestia did not lock, using hyprlock"
setsid -f hyprlock >/dev/null 2>&1
for _ in $(seq 25); do
    if is_locked; then
        sleep 0.5
        exit 0
    fi
    sleep 0.2
done

log "hyprlock failed too, ending the session"
trap - EXIT
hyprctl dispatch 'hl.dsp.exit()'
