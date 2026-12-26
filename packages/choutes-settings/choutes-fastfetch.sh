# ChoutesOS: the system information (Fastfetch) when a text console or another login shell
# opens (see /usr/lib/choutes/fastfetch-greeting; to turn it off: echo off > ~/.config/choutes-fastfetch).
case "$-" in
  *i*)
    # On a text console, fastfetch typed by hand shows the text logo too (no pictures there).
    if [ "${TERM:-}" = linux ]; then
      alias fastfetch='fastfetch -c /usr/share/choutes/fastfetch/tty.jsonc'
    fi
    if [ -z "${CHOUTES_FASTFETCH_SHOWN:-}" ] && [ -x /usr/lib/choutes/fastfetch-greeting ]; then
      /usr/lib/choutes/fastfetch-greeting && CHOUTES_FASTFETCH_SHOWN=1 && export CHOUTES_FASTFETCH_SHOWN
    fi
    ;;
esac
