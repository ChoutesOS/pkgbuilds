// Places: the column on the right of the ChoutesOS Start. The everyday
// folders, one row each (a round tile of the accent with the folder's
// own glyph, and its name); a click opens it in Files. Up and down move,
// Return opens.
import QtQuick
import QtQuick.Templates as T
import org.choutes.ui
import org.choutes.shell

import "../menulogic.js" as Menu

FocusScope {
    id: column

    property var backend: null
    property var keys: ["personal", "documents", "downloads", "pictures", "music", "videos"]
    property int currentIndex: 0
    property bool keysUsed: false
    readonly property int rowHeight: 44

    implicitHeight: header.height + 8 + keys.length * rowHeight

    function folderName(key) {
        switch (key) {
        case "documents": return i18nd("choutes_shell_start", "Documents")
        case "downloads": return i18nd("choutes_shell_start", "Downloads")
        case "music": return i18nd("choutes_shell_start", "Music")
        case "pictures": return i18nd("choutes_shell_start", "Pictures")
        case "videos": return i18nd("choutes_shell_start", "Videos")
        case "personal": return i18nd("choutes_shell_start", "Home")
        }
        return key
    }

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Up && currentIndex > 0) {
            currentIndex--; keysUsed = true
        } else if (event.key === Qt.Key_Down && currentIndex < keys.length - 1) {
            currentIndex++; keysUsed = true
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            column.backend.openFolder(keys[currentIndex])
        } else {
            event.accepted = false
            return
        }
        event.accepted = true
    }

    SectionHeader {
        id: header
        width: parent.width
        title: i18nd("choutes_shell_start", "Places")
    }

    Column {
        anchors { top: header.bottom; topMargin: 8; left: parent.left; right: parent.right }
        Repeater {
            model: column.keys
            delegate: T.AbstractButton {
                id: row
                required property string modelData
                required property int index
                objectName: "placeRow"
                width: parent.width
                height: column.rowHeight
                hoverEnabled: true
                focusPolicy: Qt.NoFocus
                Accessible.name: column.folderName(modelData)
                readonly property bool current: column.activeFocus && column.keysUsed && column.currentIndex === index
                onClicked: column.backend.openFolder(modelData)

                background: Rectangle {
                    radius: Tokens.radiusControl
                    color: row.down ? ShellTokens.pressFill
                         : (row.hovered || row.current) ? ShellTokens.hoverFill : "transparent"
                    border.width: row.current ? 2 : 0
                    border.color: ShellTokens.accent
                }
                contentItem: Item {
                    Rectangle {
                        id: chip
                        x: 6
                        anchors.verticalCenter: parent.verticalCenter
                        width: 30
                        height: 30
                        radius: 10
                        color: Qt.alpha(ShellTokens.accent, Tokens.night ? 0.28 : 0.18)
                        border.width: 1
                        border.color: Qt.alpha(ShellTokens.accent, 0.45)
                        FolderGlyph {
                            anchors.centerIn: parent
                            width: 18
                            height: 18
                            kind: Menu.folderGlyph(row.modelData)
                            color: ShellTokens.text
                        }
                    }
                    Text {
                        anchors { left: chip.right; leftMargin: 12; right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
                        text: column.folderName(row.modelData)
                        font: Tokens.body
                        color: ShellTokens.text
                        elide: Text.ElideRight
                    }
                }
            }
        }
    }
}
