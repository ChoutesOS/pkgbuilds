// The account menu of Start: account settings in Choutes Settings, Lock,
// Sign out, Switch user. Shared by both looks of Start.
import QtQuick
import org.choutes.shell

ChoutesMenu {
    id: menu

    property var backend: null
    readonly property var sessions: backend ? backend.sessions : null

    ChoutesMenuItem {
        text: i18nd("choutes_shell_start", "Change account settings")
        icon.name: "user-identity"
        onTriggered: menu.backend.power("account")
    }
    ChoutesMenuSeparator {}
    ChoutesMenuItem {
        text: i18nd("choutes_shell_start", "Lock")
        icon.name: "system-lock-screen"
        enabled: !menu.sessions || menu.sessions.canLock !== false
        onTriggered: menu.backend.power("lock")
    }
    ChoutesMenuItem {
        text: i18nd("choutes_shell_start", "Sign out")
        icon.name: "system-log-out"
        enabled: !menu.sessions || menu.sessions.canLogout !== false
        onTriggered: menu.backend.power("signout")
    }
    ChoutesMenuItem {
        objectName: "switchUser"
        text: i18nd("choutes_shell_start", "Switch user")
        icon.name: "system-switch-user"
        visible: menu.sessions ? menu.sessions.canSwitchUser === true : false
        height: visible ? implicitHeight : 0
        onTriggered: menu.backend.power("switch")
    }
}
