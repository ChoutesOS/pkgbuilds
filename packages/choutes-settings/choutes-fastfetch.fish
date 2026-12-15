# ChoutesOS: the system information (Fastfetch) when a terminal opens
# (see /usr/lib/choutes/fastfetch-greeting; to turn it off: echo off > ~/.config/choutes-fastfetch).
if status is-interactive; and not set -q CHOUTES_FASTFETCH_SHOWN; and test -x /usr/lib/choutes/fastfetch-greeting
    /usr/lib/choutes/fastfetch-greeting; and set -gx CHOUTES_FASTFETCH_SHOWN 1
end
