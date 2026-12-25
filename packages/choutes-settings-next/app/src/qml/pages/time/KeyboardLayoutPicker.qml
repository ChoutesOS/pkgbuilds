// SPDX-License-Identifier: GPL-3.0-or-later
// Every keyboard layout and variant of the XKB list, under a search box
// that finds one by its name or its code ("fr", "bepo"). Opens over the
// "Add a keyboard" button; Up/Down move, Enter adds, Esc closes.
import QtQuick
import QtQuick.Templates as T
import org.choutes.settings

Flyout {
    id: picker

    // [{ layout, variant, name }]: what the list offers
    property var all: []
    // the layouts already in use, skipped
    property var used: []
    property Item anchorItem

    signal picked(string layout, string variant)

    parent: T.Overlay.overlay
    modal: true
    focus: true
    dim: false
    closePolicy: T.Popup.CloseOnEscape | T.Popup.CloseOnPressOutside
    width: Math.min(440, parent ? parent.width - 2 * Theme.s5 : 440)
    height: Math.min(460, parent ? parent.height - 2 * Theme.s5 : 460)
    padding: Theme.s2
    x: {
        if (!anchorItem || !parent)
            return 0
        const p = anchorItem.mapToItem(parent, 0, 0)
        return Math.max(Theme.s5, Math.min(p.x + anchorItem.width - width, parent.width - width - Theme.s5))
    }
    y: {
        if (!anchorItem || !parent)
            return 0
        const p = anchorItem.mapToItem(parent, 0, 0)
        const below = p.y + anchorItem.height + 4
        return below + height <= parent.height - Theme.s5 ? below : Math.max(Theme.s5, p.y - height - 4)
    }

    property string filter: ""
    readonly property var shown: {
        const f = filter.trim().toLowerCase()
        const usedKeys = used.map((l) => l.layout + "/" + l.variant)
        return all.filter((l) => usedKeys.indexOf(l.layout + "/" + l.variant) < 0
                          && (f === "" || l.name.toLowerCase().indexOf(f) >= 0
                              || l.layout === f || l.variant.toLowerCase() === f))
    }

    onAboutToShow: {
        search.text = ""
        filter = ""
        list.currentIndex = 0
        list.positionViewAtBeginning()
        search.forceActiveFocus()
    }

    function choose(row) {
        if (row < 0 || row >= shown.length)
            return
        const entry = shown[row]
        picker.close()
        picker.picked(entry.layout, entry.variant)
    }

    Timer {
        id: searchDelay
        interval: 120
        onTriggered: { picker.filter = search.text; list.currentIndex = 0; list.positionViewAtBeginning() }
    }

    contentItem: Column {
        spacing: Theme.s2
        Accessible.role: Accessible.Dialog
        Accessible.name: i18n("Add a keyboard")

        TextField {
            id: search
            width: parent.width
            placeholderText: i18n("Search for a language or a layout")
            Accessible.name: i18n("Search for a language or a layout")
            onTextEdited: searchDelay.restart()
            Keys.onDownPressed: list.incrementCurrentIndex()
            Keys.onUpPressed: list.decrementCurrentIndex()
            Keys.onReturnPressed: { searchDelay.stop(); picker.filter = search.text; picker.choose(Math.max(0, list.currentIndex)) }
            Keys.onEnterPressed: { searchDelay.stop(); picker.filter = search.text; picker.choose(Math.max(0, list.currentIndex)) }
        }

        Item {
            width: parent.width
            height: parent.height - search.height - parent.spacing

            ListView {
                id: list
                anchors.fill: parent
                clip: true
                model: picker.shown
                boundsBehavior: Flickable.StopAtBounds
                highlightMoveDuration: 0
                keyNavigationEnabled: true
                T.ScrollBar.vertical: ThinScrollBar {}
                Accessible.role: Accessible.List
                Accessible.name: i18n("Keyboard layouts")

                delegate: T.ItemDelegate {
                    id: row
                    required property int index
                    required property var modelData
                    width: ListView.view.width
                    implicitHeight: 52
                    leftPadding: Theme.s4
                    rightPadding: Theme.s3
                    hoverEnabled: true
                    highlighted: ListView.isCurrentItem
                    Accessible.role: Accessible.ListItem
                    Accessible.name: modelData.name
                    onClicked: picker.choose(index)

                    contentItem: Column {
                        spacing: 2
                        Text {
                            width: parent.width
                            text: row.modelData.name
                            font: Theme.body
                            color: Theme.text
                            elide: Text.ElideRight
                            Accessible.ignored: true
                        }
                        Text {
                            width: parent.width
                            text: row.modelData.variant !== "" ? row.modelData.layout + " · " + row.modelData.variant
                                                               : row.modelData.layout
                            font: Theme.caption
                            color: Theme.textSecondary
                            elide: Text.ElideRight
                            Accessible.ignored: true
                        }
                    }
                    background: Rectangle {
                        anchors.fill: parent
                        anchors.margins: 2
                        radius: 4
                        color: row.down ? Theme.subtlePressed
                             : row.highlighted || row.hovered ? Theme.subtleHover : "transparent"
                    }
                }
            }
            Text {
                anchors.centerIn: parent
                visible: picker.shown.length === 0
                text: i18n("No layout has that name")
                font: Theme.body
                color: Theme.textSecondary
            }
        }
    }
}
