# ChoutesOS: before Plasma starts, settings that still name the earlier package names
# (choutesos) get the current ones, once for every user (/usr/lib/choutes/rename-migrate).
[ -x /usr/lib/choutes/rename-migrate ] && /usr/lib/choutes/rename-migrate --user >/dev/null 2>&1
true
