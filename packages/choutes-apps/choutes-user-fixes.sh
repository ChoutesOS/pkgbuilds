# ChoutesOS: small changes for every account before Plasma starts (once per version; see
# /usr/lib/choutes/user-fixes).
if [ -x /usr/lib/choutes/user-fixes ]; then
    /usr/lib/choutes/user-fixes >/dev/null 2>&1 || true
fi
