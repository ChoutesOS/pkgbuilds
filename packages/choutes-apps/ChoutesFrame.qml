/*
    The frame of the ChoutesOS applications since 5.5.14, in the ChoutesOS Settings and Task
    Manager layout, with the glass and motion of rust-glass
    (github.com/MasterKPG/rust-glass), on the background of the ChoutesOS login screen:
    - a navigation pane on the left: the application's icon and name, its parts, and Settings at
      the bottom. The selection is a pane of glass that slides to the chosen part with a spring
      and stretches while it moves; the ChoutesOS accent pill rides on it.
    - the page on the right: the title of the part in view (as the breadcrumb of ChoutesOS
      Settings), its line, and the page (the scrolling area "page", found by the package check).
      A part chosen in the pane glides into view; scrolling moves the selection with it.
    - an optional bar of actions, floating at the bottom of the page (footer).
    sections: [{label, glyph, target}] where target is the item that starts that part.
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import QtQuick.Controls as Controls

Item {
    id: frame
    anchors.fill: parent

    property string appName
    property url appIcon
    property string appGlyph: "apps"
    property string subtitle
    property var sections: []
    property bool settings: true          // the Settings sheet of the application (pack 283)
    property real contentMax: 1000
    property real footerHeight: 0         // room kept for a bar of actions at the bottom
    // A page of Settings (since 5.5.20): no navigation pane; the parts are chips under the line.
    readonly property bool embedded: backend.embedded
    readonly property real paneWidth: embedded ? 0 : pane.width + 20
    default property alias content: column.data
    property alias footer: footerHost.data
    property alias page: flick
    property alias headerExtra: headerExtraHost.data
    readonly property int current: {
        flick.contentY;     // follows the scrolling
        var best = 0;
        for (var i = 0; i < sections.length; i++) {
            var t = sections[i].target;
            if (t && t.visible && t.y - flick.contentY <= flick.height * 0.3)
                best = i;
        }
        if (flick.contentHeight > flick.height + 2 && flick.contentY >= flick.contentHeight - flick.height - 2 && sections.length > 0)
            best = sections.length - 1;
        return best;
    }

    function go(index) {
        var t = sections[index] ? sections[index].target : null;
        if (!t) return;
        glide.to = Math.max(0, Math.min(t.y - 8, flick.contentHeight - flick.height));
        glide.restart();
    }

    // --- Navigation pane -----------------------------------------------------------------------
    ChoutesNavPane {
        id: pane
        visible: !frame.embedded
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.margins: 10
        width: frame.width < 900 ? 220 : 264
        appName: frame.appName
        appIcon: frame.appIcon
        appGlyph: frame.appGlyph
        sections: frame.sections
        current: frame.current
        settings: frame.settings
        onChosen: (index) => frame.go(index)
    }

    // --- The page --------------------------------------------------------------------------------
    Item {
        id: pageArea
        anchors.left: frame.embedded ? parent.left : pane.right
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.leftMargin: frame.embedded ? 0 : 10

        Item {
            id: header
            x: frame.embedded ? 0 : 28
            y: frame.embedded ? 0 : 22
            width: Math.min(pageArea.width - (frame.embedded ? 0 : 56), frame.contentMax)
            height: titleColumn.height
            Column {
                id: titleColumn
                width: parent.width - headerExtraHost.width - 12
                spacing: 4
                // The breadcrumb of ChoutesOS Settings: the application, then the part in view.
                Row {
                    visible: !frame.embedded      // Settings shows the title
                    spacing: 8
                    Text {
                        visible: frame.sections.length > 1
                        text: frame.appName
                        color: theme.c.textMuted
                        font.family: "Inter Display"
                        font.pixelSize: 26
                        font.weight: Font.DemiBold
                    }
                    Text {
                        visible: frame.sections.length > 1
                        text: "\u203A"
                        color: theme.c.textMuted
                        font.family: "Inter Display"
                        font.pixelSize: 26
                    }
                    Text {
                        id: crumb
                        text: frame.sections.length > 1 ? frame.sections[frame.current].label : frame.appName
                        color: theme.c.text
                        font.family: "Inter Display"
                        font.pixelSize: 26
                        font.weight: Font.DemiBold
                        Behavior on text {
                            SequentialAnimation {
                                NumberAnimation { target: crumb; property: "opacity"; to: 0; duration: 90 }
                                PropertyAction { }
                                NumberAnimation { target: crumb; property: "opacity"; to: 1; duration: 167; easing.type: Easing.OutCubic }
                            }
                        }
                    }
                }
                Text {
                    width: parent.width
                    visible: text !== ""
                    text: frame.subtitle
                    color: theme.c.textMuted
                    font.family: "Inter"
                    font.pixelSize: 13
                    wrapMode: Text.WordWrap
                }
                ChoutesChips {
                    visible: frame.embedded && frame.sections.length > 1
                    width: parent.width
                    topPadding: 8
                    sections: frame.sections
                    current: frame.current
                    onChosen: (index) => frame.go(index)
                }
            }
            Row {
                id: headerExtraHost
                anchors.right: parent.right
                anchors.verticalCenter: titleColumn.verticalCenter
                spacing: 8
            }
        }

        Flickable {
            id: flick
            objectName: "page"    // found by the package check
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: header.bottom
            anchors.bottom: parent.bottom
            anchors.topMargin: 16
            anchors.bottomMargin: frame.footerHeight > 0 ? frame.footerHeight + 20 : 0
            contentHeight: column.height + 32
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            Controls.ScrollBar.vertical: Controls.ScrollBar { }
            NumberAnimation on contentY {
                id: glide
                running: false
                duration: 420
                easing.type: Easing.OutQuint
            }

            Column {
                id: column
                x: frame.embedded ? 0 : 28
                width: Math.min(flick.width - (frame.embedded ? 12 : 56), frame.contentMax)
                spacing: 6
            }
        }

        // The bar of actions, floating glass at the bottom of the page.
        Rectangle {
            visible: frame.footerHeight > 0 && footerHost.children.length > 0
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: 10
            anchors.leftMargin: 0
            height: frame.footerHeight
            radius: 18
            color: theme.c.bar
            border.width: 1
            border.color: theme.c.border
            Item {
                id: footerHost
                anchors.fill: parent
                anchors.leftMargin: 18
                anchors.rightMargin: 14
            }
        }
    }
}
