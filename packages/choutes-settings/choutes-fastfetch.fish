# ChoutesOS: the system information (Fastfetch) when a terminal opens
# (see /usr/lib/choutes/fastfetch-greeting; to turn it off: echo off > ~/.config/choutes-fastfetch).
if status is-interactive; and not set -q CHOUTES_FASTFETCH_SHOWN; and test -x /usr/lib/choutes/fastfetch-greeting
    /usr/lib/choutes/fastfetch-greeting; and set -gx CHOUTES_FASTFETCH_SHOWN 1
end
# On a text console, fastfetch typed by hand shows the text logo too (no pictures there).
if status is-interactive; and test "$TERM" = linux
    function fastfetch --wraps fastfetch
        command fastfetch -c /usr/share/choutes/fastfetch/tty.jsonc $argv
    end
end
# Terminal shows the real picture with the kitty image protocol.
if status is-interactive; and test "$TERM" != linux; and set -q KONSOLE_VERSION
    function fastfetch --wraps fastfetch
        command fastfetch --logo-type kitty $argv
    end
end
