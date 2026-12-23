/*
    The heading of a group of rows (Brightness & colour, Scale & layout, ...).
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick

Text {
    width: parent ? parent.width : 600
    topPadding: 14
    bottomPadding: 2
    color: theme.c.text
    font.pixelSize: 14
    font.weight: Font.DemiBold
}
