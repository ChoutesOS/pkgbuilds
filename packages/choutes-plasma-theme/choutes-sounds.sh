# ChoutesOS: before Plasma starts, the system sounds are switched on again, once for every
# account (see /usr/lib/choutes/sounds-fix); the volume of the system sounds is checked in the
# background, once the sound server is up.
if [ -x /usr/lib/choutes/sounds-fix ]; then
    /usr/lib/choutes/sounds-fix >/dev/null 2>&1 || true
    (/usr/lib/choutes/sounds-fix --audio >/dev/null 2>&1 &)
fi
