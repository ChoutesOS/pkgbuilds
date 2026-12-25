# ChoutesOS: before Plasma starts, the system sounds are switched on again, once for every
# account (see /usr/lib/choutes/sounds-fix).
if [ -x /usr/lib/choutes/sounds-fix ]; then
    /usr/lib/choutes/sounds-fix >/dev/null 2>&1 || true
fi
