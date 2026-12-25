#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later
# In 1.0 the standard kernel is removed once the ChoutesOS kernel is kept:
# Drivers must not tell people it stays installed as a fallback.
set -u
SOURCE_DIR=${SOURCE_DIR:-$(cd "$(dirname "$0")/.." && pwd)}
cd "$SOURCE_DIR" || exit 1
fail=0
page=src/qml/pages/update/DriversPage.qml
if grep -q "stays installed as a fallback" "$page" po/fr/choutes-settings.po; then
    echo "FAIL: Drivers still says the standard kernel stays installed"; fail=1
fi
if ! grep -q 'i18n("In use. ChoutesOS uses its own kernel, signed for Secure Boot.")' "$page"; then
    echo "FAIL: Drivers does not say the ChoutesOS kernel is in use"; fail=1
fi
if ! grep -q 'msgid "In use. ChoutesOS uses its own kernel, signed for Secure Boot."' po/fr/choutes-settings.po; then
    echo "FAIL: the French catalogue misses the new sentence"; fail=1
fi
[ "$fail" = 0 ] && echo "Drivers says the ChoutesOS kernel is in use"
exit "$fail"
