/*
    Caps Lock for the ChoutesOS lock screen, from the keyboard indicator of Plasma (as used by
    Plasma's own lock screen). Loaded by ChoutesLock.qml; when it cannot be loaded, the lock
    screen simply shows no Caps Lock warning.
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import org.kde.plasma.private.keyboardindicator as KeyboardIndicator

Item {
    readonly property bool locked: capsLockState.locked
    KeyboardIndicator.KeyState {
        id: capsLockState
        key: Qt.Key_CapsLock
    }
}
