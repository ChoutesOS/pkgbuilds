# ChoutesOS: before the first desktop of a new account starts, the look chosen in Plasma
# Setup (dark or light, and the accent colour; see /usr/lib/choutes/first-appearance).
if [ -x /usr/lib/choutes/first-appearance ]; then
    /usr/lib/choutes/first-appearance >/dev/null 2>&1 || true
fi
