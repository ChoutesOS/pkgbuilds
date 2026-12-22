# ChoutesOS: keyboard shortcuts like Windows (Ctrl+Shift+Esc Task Manager, Win+E, Win+R, ...),
# set before Plasma starts so that the shortcut service reads them; once for every user and choice
# (Welcome > Keyboard Shortcuts). A shortcut the user changed stays. See /usr/lib/choutes/shortcuts.
[ -x /usr/lib/choutes/shortcuts ] && /usr/lib/choutes/shortcuts >/dev/null 2>&1
true
