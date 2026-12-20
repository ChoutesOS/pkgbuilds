// SPDX-License-Identifier: GPL-3.0-or-later
// Shared by the ChoutesOS sign out screens of every monitor (one QML engine): which words they
// show, and which window asks the session (only the first one).
.pragma library

var bus = null;       // QtObject { property string phase }, made by the first window
var asked = false;

function claim() {
    if (asked)
        return false;
    asked = true;
    return true;
}
