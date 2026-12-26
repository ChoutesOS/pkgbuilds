// The top of the ChoutesOS Start: the person first. On the left their picture,
// a greeting for the time of day and their name (its menu: account settings in
// ChoutesOS Settings, Lock, Sign out, Switch user); on the right the folder
// buttons of Settings and the power button (Sleep, Shut down, Restart; "Update
// and ..." when updates are ready, and a dot on the button then). The menus
// open downwards. A soft band of the accent colour runs behind it.
import QtQuick
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami
import org.choutes.ui
import org.choutes.shell

import "../menulogic.js" as Menu

Item {
    id: bar

    property var backend: null
    readonly property var user: backend ? backend.user : null
    readonly property var sessions: backend ? backend.sessions : null
    readonly property string fullName: user ? (user.fullName || user.loginName || "") : ""
    readonly property url face: user && user.faceIconUrl ? user.faceIconUrl : ""
    readonly property bool updatesReady: backend ? backend.updatesReady === true : false
    readonly property Item accountButton: account
    readonly property Item powerButton: power
    // room on the left and the right
    property int padding: 24
    // the greeting is chosen when Start opens
    property string greeting: ""
    function refresh() {
        const h = new Date().getHours()
        greeting = h < 5 ? i18nd("choutes_shell_start", "Good evening")
                 : h < 12 ? i18nd("choutes_shell_start", "Good morning")
                 : h < 18 ? i18nd("choutes_shell_start", "Good afternoon")
                 : i18nd("choutes_shell_start", "Good evening")
    }
    Component.onCompleted: refresh()

    implicitHeight: 76

    Rectangle {
        anchors.fill: parent
        // only the top corners follow the popup's rounding
        topLeftRadius: ShellTokens.radiusFlyout
        topRightRadius: ShellTokens.radiusFlyout
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Qt.alpha(ShellTokens.accent, Tokens.night ? 0.22 : 0.14) }
            GradientStop { position: 1; color: Qt.alpha(ShellTokens.accent, 0.0) }
        }
    }
    Rectangle {
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: bar.padding; rightMargin: bar.padding }
        height: 1
        color: Tokens.strokeDivider
    }

    T.AbstractButton {
        id: account
        objectName: "accountButton"
        anchors { left: parent.left; leftMargin: bar.padding - 8; verticalCenter: parent.verticalCenter }
        height: 56
        width: Math.min(implicitContentWidth + 24, folderRow.x - x - 8)
        hoverEnabled: true
        focusPolicy: Qt.TabFocus
        Accessible.name: bar.fullName
        Accessible.role: Accessible.ButtonMenu
        onClicked: accountMenu.popup(account, 0, account.height + 4)

        background: Rectangle {
            radius: Tokens.radiusControl
            color: account.down ? ShellTokens.pressFill : account.hovered ? ShellTokens.hoverFill : "transparent"
            FocusRing { radius: Tokens.radiusControl; target: account }
        }
        contentItem: Row {
            spacing: 12
            leftPadding: 8
            Item {
                width: 40
                height: 40
                anchors.verticalCenter: parent.verticalCenter
                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: Qt.alpha(ShellTokens.accent, 0.35)
                    visible: faceImage.status !== Image.Ready
                    Text {
                        anchors.centerIn: parent
                        text: bar.fullName.length > 0 ? bar.fullName.charAt(0).toUpperCase() : ""
                        font: Tokens.subtitle
                        color: ShellTokens.text
                    }
                }
                Kirigami.ShadowedImage {
                    id: faceImage
                    anchors.fill: parent
                    source: bar.face
                    radius: width / 2
                    sourceSize: Qt.size(80, 80)
                    fillMode: Image.PreserveAspectCrop
                    visible: status === Image.Ready
                }
            }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 1
                Text {
                    text: bar.greeting
                    font: Tokens.caption
                    color: ShellTokens.textSecondary
                    elide: Text.ElideRight
                    width: Math.min(implicitWidth, Math.max(40, account.width - 76))
                }
                Text {
                    text: bar.fullName
                    font: Tokens.subtitle
                    color: ShellTokens.text
                    elide: Text.ElideRight
                    width: Math.min(implicitWidth, Math.max(40, account.width - 76))
                }
            }
        }
    }

    AccountMenu {
        id: accountMenu
        backend: bar.backend
    }

    T.AbstractButton {
        id: power
        objectName: "powerButton"
        anchors { right: parent.right; rightMargin: bar.padding - 8; verticalCenter: parent.verticalCenter }
        width: 40
        height: 40
        hoverEnabled: true
        focusPolicy: Qt.TabFocus
        Accessible.name: i18nd("choutes_shell_start", "Power")
        Accessible.role: Accessible.ButtonMenu
        onClicked: powerMenu.popup(power, power.width - powerMenu.implicitWidth, power.height + 4)

        background: Rectangle {
            radius: Tokens.radiusControl
            color: power.down ? ShellTokens.pressFill : power.hovered ? ShellTokens.hoverFill : "transparent"
            FocusRing { radius: Tokens.radiusControl; target: power }
        }
        contentItem: Item {
            Kirigami.Icon {
                anchors.centerIn: parent
                width: 20
                height: 20
                source: "system-shutdown"
                color: ShellTokens.text
                isMask: true
            }
            // updates are ready, or something asked for a restart: a dot in the accent
            Rectangle {
                objectName: "updateDot"
                visible: bar.updatesReady || ShellSettings.restartNeeded !== ""
                x: parent.width - 12
                y: 6
                width: 8
                height: 8
                radius: 4
                color: ShellTokens.accent
            }
        }
        ChoutesTooltip {
            text: i18nd("choutes_shell_start", "Power")
            visible: power.hovered && !powerMenu.visible
        }
    }

    PowerMenu {
        id: powerMenu
        backend: bar.backend
    }

    // [Start] Folders: a button each, before power
    Row {
        id: folderRow
        objectName: "folderRow"
        anchors { right: power.left; rightMargin: 4; verticalCenter: parent.verticalCenter }
        spacing: 4
        Repeater {
            id: folderButtons
            model: Menu.folderButtons(ShellSettings.startFolders)
            delegate: T.AbstractButton {
                id: folder
                required property string modelData
                objectName: "folderButton"
                width: 40
                height: 40
                hoverEnabled: true
                focusPolicy: Qt.TabFocus
                Accessible.name: bar.folderName(modelData)
                onClicked: bar.backend.openFolder(modelData)
                Keys.onReturnPressed: clicked()
                background: Rectangle {
                    radius: Tokens.radiusControl
                    color: folder.down ? ShellTokens.pressFill : folder.hovered ? ShellTokens.hoverFill : "transparent"
                    FocusRing { radius: Tokens.radiusControl; target: folder }
                }
                contentItem: Item {
                    Kirigami.Icon {
                        anchors.centerIn: parent
                        width: 20
                        height: 20
                        visible: Menu.folderGlyph(folder.modelData) === ""
                        source: Menu.folderIcon(folder.modelData)
                        color: ShellTokens.text
                        isMask: true
                    }
                    FolderGlyph {
                        anchors.centerIn: parent
                        width: 20
                        height: 20
                        visible: kind !== ""
                        kind: Menu.folderGlyph(folder.modelData)
                        color: ShellTokens.text
                    }
                }
                ChoutesTooltip {
                    text: bar.folderName(folder.modelData)
                    visible: folder.hovered
                }
            }
        }
    }

    function folderName(key) {
        switch (key) {
        case "settings": return i18nd("choutes_shell_start", "Settings")
        case "files": return i18nd("choutes_shell_start", "Files")
        case "documents": return i18nd("choutes_shell_start", "Documents")
        case "downloads": return i18nd("choutes_shell_start", "Downloads")
        case "music": return i18nd("choutes_shell_start", "Music")
        case "pictures": return i18nd("choutes_shell_start", "Pictures")
        case "videos": return i18nd("choutes_shell_start", "Videos")
        case "network": return i18nd("choutes_shell_start", "Network")
        case "personal": return i18nd("choutes_shell_start", "Personal folder")
        }
        return ""
    }
    // for Tab, in order
    function folderItems() {
        const out = []
        for (let i = 0; i < folderButtons.count; ++i)
            out.push(folderButtons.itemAt(i))
        return out
    }

    function openPowerMenu() { power.clicked() }
    function openAccountMenu() { account.clicked() }
}
