// SPDX-License-Identifier: GPL-3.0-or-later
// Gaming > Choutes Play: every setting of Choutes Play, which keeps only the
// games themselves (adding a game, its Proton). Each change is saved at once
// through choutes-play --settings-set; an open Choutes Play window follows it.
import QtQuick
import QtQuick.Dialogs
import QtQuick.Layouts
import org.choutes.settings

PageScaffold {
    id: page

    crumbs: [{ text: i18nc("@title settings category", "Gaming"), target: "gaming" },
             { text: i18nc("@title settings page", "Choutes Play") }]

    ChoutesPlaySettings { id: play }

    readonly property var s: play.state
    readonly property var v: s.values || ({})
    readonly property var available: s.available || ({})
    readonly property bool ready: play.loaded && !play.busy

    // a Proton downloaded in Choutes Play shows up when the window comes back
    Connections {
        target: page.Window.window
        function onActiveChanged() { if (page.Window.window && page.Window.window.active) play.refresh() }
    }

    // the choices of KEY as {value, text}, the default one marked
    function choicesOf(key) {
        const list = (s.choices && s.choices[key]) || []
        const fallback = (s.defaults && s.defaults[key]) || ""
        const words = {
            "default-runtime": { "umu-steamrt4": i18nc("@item:inlistbox", "Steam Linux Runtime 4"),
                                 "umu-steamrt3": i18nc("@item:inlistbox", "Steam Linux Runtime 3") },
            "startup-window-size": { "small": i18nc("@item:inlistbox window size", "Small"),
                                     "medium": i18nc("@item:inlistbox window size", "Medium"),
                                     "large": i18nc("@item:inlistbox window size", "Large"),
                                     "maximized": i18nc("@item:inlistbox window size", "Maximized"),
                                     "last": i18nc("@item:inlistbox window size", "As it was last time") }
        }
        return list.map((c) => {
            const label = (words[key] && words[key][c.id]) || c.label
            return { value: c.id, text: c.id === fallback && fallback !== "" ? i18nc("@item:inlistbox %1 is a choice", "%1 (Default)", label) : label }
        })
    }
    function save(key, value) { play.set(key, value) }

    InfoBar {
        Layout.fillWidth: true
        open: !play.installed
        severity: "informational"
        closable: false
        title: i18nc("@title", "Choutes Play is not installed")
        message: i18nc("@info", "Install Choutes Play from Software to play your games.")
    }
    InfoBar {
        Layout.fillWidth: true
        open: play.error !== ""
        severity: "error"
        title: i18nc("@title", "Not saved")
        message: play.error === "failed" ? i18nc("@info", "Choutes Play couldn't save that. Try again.") : play.error
    }

    // --- Games ----------------------------------------------------------
    SectionHeader { text: i18nc("@title:group", "Games"); visible: play.installed }
    ComboCard {
        searchId: "default-runner"
        Layout.fillWidth: true
        visible: play.installed
        enabled: page.ready
        iconName: "com.choutes.ChoutesPlay"
        iconFallback: "applications-games"
        title: i18nc("@label:listbox", "Proton for new games")
        textRole: "text"
        valueRole: "value"
        model: page.choicesOf("default-runner")
        currentIndex: indexOfValue(page.v["default-runner"])
        onActivated: (index) => page.save("default-runner", model[index].value)
    }
    ButtonCard {
        searchId: "proton-manager"
        Layout.fillWidth: true
        visible: play.installed
        iconName: "download"
        iconFallback: "folder-download"
        title: i18nc("@title", "Proton versions")
        description: i18nc("@info", "Download or remove Proton builds")
        buttonText: i18nc("@action:button", "Manage Proton versions")
        onButtonClicked: play.open("proton-manager")
    }
    ComboCard {
        searchId: "default-runtime"
        Layout.fillWidth: true
        visible: play.installed
        enabled: page.ready
        iconName: "run-build"
        iconFallback: "system-run"
        title: i18nc("@label:listbox", "Steam Linux Runtime")
        textRole: "text"
        valueRole: "value"
        model: page.choicesOf("default-runtime")
        currentIndex: indexOfValue(page.v["default-runtime"])
        onActivated: (index) => page.save("default-runtime", model[index].value)
    }
    ComboCard {
        searchId: "play-gpu"
        Layout.fillWidth: true
        visible: play.installed
        enabled: page.ready
        iconName: "org.choutes.settings-graphics"
        iconFallback: "video-display"
        title: i18nc("@label:listbox", "GPU")
        textRole: "text"
        valueRole: "value"
        model: page.choicesOf("gpu")
        currentIndex: Math.max(0, indexOfValue(page.v["gpu"]))
        onActivated: (index) => page.save("gpu", model[index].value)
    }
    ButtonCard {
        searchId: "default-prefix"
        Layout.fillWidth: true
        visible: play.installed
        enabled: page.ready
        iconName: "folder"
        iconFallback: "folder"
        title: i18nc("@title", "Prefix folder")
        description: page.v["default-prefix"] || ""
        buttonText: i18nc("@action:button", "Change")
        onButtonClicked: prefixDialog.open()
    }
    ButtonCard {
        searchId: "winetricks"
        Layout.fillWidth: true
        visible: play.installed
        iconName: "configure"
        iconFallback: "preferences-other"
        title: i18nc("@title", "Winetricks")
        description: i18nc("@info", "Add parts games need to the default prefix")
        buttonText: i18nc("@action:button", "Open")
        onButtonClicked: play.open("winetricks")
    }
    ButtonCard {
        searchId: "winecfg"
        Layout.fillWidth: true
        visible: play.installed
        iconName: "configure"
        iconFallback: "preferences-other"
        title: i18nc("@title", "Winecfg")
        description: i18nc("@info", "Wine settings of the default prefix")
        buttonText: i18nc("@action:button", "Open")
        onButtonClicked: play.open("winecfg")
    }

    // --- switches, one row each ------------------------------------------
    component PlaySwitch: ToggleCard {
        property string key
        property bool needs: true
        Layout.fillWidth: true
        visible: play.installed
        searchId: key
        enabled: page.ready && needs
        checked: page.v[key] === true
        onToggled: page.save(key, checked)
    }

    SectionHeader { text: i18nc("@title:group", "Game tools"); visible: play.installed }
    Text {
        Layout.fillWidth: true
        visible: play.installed
        text: i18nc("@info", "What new games start with. Each game can still change it in Choutes Play.")
        font: Theme.caption
        color: Theme.textSecondary
        wrapMode: Text.Wrap
    }
    PlaySwitch {
        key: "mangohud"
        needs: page.available.mangohud !== false
        title: i18nc("@option:check", "MangoHud overlay")
        description: needs ? "" : i18nc("@info", "MangoHud is not installed")
    }
    PlaySwitch {
        key: "gamemode"
        needs: page.available.gamemode !== false
        title: i18nc("@option:check", "GameMode")
        description: needs ? "" : i18nc("@info", "GameMode is not installed")
    }
    PlaySwitch { key: "discord-rpc-enabled"; title: i18nc("@option:check", "Show the game on Discord") }
    PlaySwitch { key: "no-sleep-enabled"; title: i18nc("@option:check", "Keep the computer awake while playing") }
    PlaySwitch { key: "cloud-saves"; title: i18nc("@option:check", "Cloud saves for Steam, GOG and Epic games") }
    PlaySwitch { key: "sdl-enabled"; title: i18nc("@option:check", "SDL input (can fix controller problems)") }
    PlaySwitch { key: "wayland"; title: i18nc("@option:check", "Wine Wayland driver") }
    PlaySwitch { key: "wow64"; title: i18nc("@option:check", "Run 32-bit games with the 64-bit driver (WOW64)") }

    SectionHeader { text: i18nc("@title:group", "Launching"); visible: play.installed }
    PlaySwitch { key: "splash-window-enabled"; title: i18nc("@option:check", "Show a splash window while a game starts") }
    PlaySwitch { key: "automatic-updates"; title: i18nc("@option:check", "Update Proton and the runtime when a game starts") }
    PlaySwitch { key: "auto-close-on-launch"; title: i18nc("@option:check", "Close Choutes Play when a game starts") }

    SectionHeader { text: i18nc("@title:group", "Choutes Play"); visible: play.installed }
    ComboCard {
        searchId: "play-language"
        Layout.fillWidth: true
        visible: play.installed
        enabled: page.ready
        iconName: "org.choutes.settings-language"
        iconFallback: "preferences-desktop-locale"
        title: i18nc("@label:listbox", "Language")
        description: i18nc("@info", "Applies the next time Choutes Play starts")
        textRole: "text"
        valueRole: "value"
        model: page.choicesOf("language")
        currentIndex: Math.max(0, indexOfValue(page.v["language"]))
        onActivated: (index) => page.save("language", model[index].value)
    }
    ComboCard {
        searchId: "startup-window-size"
        Layout.fillWidth: true
        visible: play.installed
        enabled: page.ready
        iconName: "window"
        iconFallback: "preferences-system-windows"
        title: i18nc("@label:listbox", "Window size at start")
        description: i18nc("@info", "Applies the next time Choutes Play starts")
        textRole: "text"
        valueRole: "value"
        model: page.choicesOf("startup-window-size")
        currentIndex: Math.max(0, indexOfValue(page.v["startup-window-size"]))
        onActivated: (index) => page.save("startup-window-size", model[index].value)
    }
    PlaySwitch { key: "gamepad-navigation"; title: i18nc("@option:check", "Use a controller to move around Choutes Play") }
    PlaySwitch { key: "autostart-enabled"; title: i18nc("@option:check", "Start Choutes Play when you sign in") }
    PlaySwitch { key: "system-tray"; title: i18nc("@option:check", "Icon in the system tray") }
    PlaySwitch {
        key: "minimized-startup-enabled"
        needs: page.v["system-tray"] === true
        title: i18nc("@option:check", "Start in the tray")
    }
    PlaySwitch {
        key: "mono-icon"
        needs: page.v["system-tray"] === true
        title: i18nc("@option:check", "Monochrome tray icon")
    }
    PlaySwitch { key: "auto-create-shortcuts"; title: i18nc("@option:check", "Make shortcuts for programs installed from the file manager") }
    PlaySwitch { key: "whats-new-enabled"; title: i18nc("@option:check", "Show what is new after a Choutes Play update") }

    SectionHeader { text: i18nc("@title:group", "Covers and art"); visible: play.installed }
    PlaySwitch { key: "steamgriddb-enabled"; title: i18nc("@option:check", "Get covers from SteamGridDB") }
    Card {
        Layout.fillWidth: true
        visible: play.installed
        enabled: page.ready && page.v["steamgriddb-enabled"] === true
        title: i18nc("@label", "SteamGridDB API key")
        TextField {
            id: keyField
            width: 260
            text: page.v["steamgriddb-api-key"] || ""
            onEditingFinished: if (text !== (page.v["steamgriddb-api-key"] || "")) page.save("steamgriddb-api-key", text.trim())
        }
    }
    HyperlinkButton {
        visible: play.installed
        text: i18nc("@action:button", "Get a key")
        url: "https://www.steamgriddb.com/profile/preferences/api"
    }

    SectionHeader { text: i18nc("@title:group", "Environment variables"); visible: play.installed }
    Text {
        Layout.fillWidth: true
        visible: play.installed
        text: i18nc("@info", "One NAME=value per line, for every game.")
        font: Theme.caption
        color: Theme.textSecondary
        wrapMode: Text.Wrap
    }
    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: Math.max(96, envText.contentHeight + 2 * Theme.s3)
        visible: play.installed
        radius: Theme.radiusControl
        color: Theme.backdropSolid
        border.width: 1
        border.color: envText.activeFocus ? Theme.accent : Theme.cardBorder
        TextEdit {
            id: envText
            anchors.fill: parent
            anchors.margins: Theme.s3
            enabled: page.ready
            text: (page.s.environment || []).join("\n")
            font.family: "monospace"
            font.pointSize: Theme.body.pointSize
            color: Theme.text
            selectByMouse: true
            wrapMode: TextEdit.NoWrap
        }
    }
    RowLayout {
        visible: play.installed
        Text {
            Layout.fillWidth: true
            visible: page.badLine !== ""
            text: i18nc("@info %1 is a line", "\"%1\" needs NAME= at the start.", page.badLine)
            font: Theme.caption
            color: Theme.critical
        }
        Button {
            text: i18nc("@action:button", "Save variables")
            enabled: page.ready && page.badLine === ""
            onClicked: page.save("environment", page.envLines)
        }
    }
    readonly property var envLines: envText.text.split("\n").map((l) => l.trim()).filter((l) => l !== "")
    readonly property string badLine: {
        for (const l of envLines) {
            if (!/^[A-Za-z_][A-Za-z0-9_]*=/.test(l))
                return l
        }
        return ""
    }

    SectionHeader { text: i18nc("@title:group", "Backup and logs"); visible: play.installed }
    ButtonCard {
        searchId: "play-backup"
        Layout.fillWidth: true
        visible: play.installed
        iconName: "document-save"
        iconFallback: "document-save"
        title: i18nc("@title", "Back up games and settings")
        buttonText: i18nc("@action:button", "Back up")
        onButtonClicked: play.open("backup")
    }
    ButtonCard {
        searchId: "play-restore"
        Layout.fillWidth: true
        visible: play.installed
        iconName: "document-revert"
        iconFallback: "edit-undo"
        title: i18nc("@title", "Restore a backup")
        buttonText: i18nc("@action:button", "Restore")
        onButtonClicked: play.open("restore")
    }
    ButtonCard {
        searchId: "play-logs"
        Layout.fillWidth: true
        visible: play.installed
        enabled: page.ready && (page.s.logs_size || 0) > 0
        iconName: "edit-clear-history"
        iconFallback: "edit-clear"
        title: i18nc("@title", "Game logs")
        description: (page.s.logs_size || 0) > 0 ? i18nc("@info %1 is a size", "%1 used", Qt.locale().formattedDataSize(page.s.logs_size))
                                                 : i18nc("@info", "No logs")
        buttonText: i18nc("@action:button", "Clear logs")
        onButtonClicked: play.clearLogs()
    }

    SectionHeader { text: i18nc("@title:group", "About"); visible: play.installed }
    Card {
        Layout.fillWidth: true
        visible: play.installed
        iconName: "com.choutes.ChoutesPlay"
        iconFallback: "applications-games"
        title: i18nc("@title", "Choutes Play")
        description: page.s.version ? i18nc("@info %1 is a version", "Version %1", page.s.version) : ""
    }
    RowLayout {
        visible: play.installed
        spacing: Theme.s2
        Text {
            text: i18nc("@info", "Based on Faugus Launcher (MIT).")
            font: Theme.caption
            color: Theme.textSecondary
        }
        HyperlinkButton {
            text: i18nc("@action:button", "Source")
            url: "https://github.com/Faugus/faugus-launcher"
        }
    }

    FolderDialog {
        id: prefixDialog
        title: i18nc("@title:window", "Choose the prefix folder")
        onAccepted: {
            const path = decodeURIComponent(selectedFolder.toString().replace(/^file:\/\//, ""))
            if (path !== "")
                page.save("default-prefix", path)
        }
    }
}
