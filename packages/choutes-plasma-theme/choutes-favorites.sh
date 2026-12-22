# ChoutesOS: before Plasma starts, the favourites of the application menu name Helium and
# Dolphin by their own launchers (once for every user; see /usr/lib/choutes/favorites-fix).
if [ -x /usr/lib/choutes/favorites-fix ]; then
    /usr/lib/choutes/favorites-fix >/dev/null 2>&1 || true
fi
