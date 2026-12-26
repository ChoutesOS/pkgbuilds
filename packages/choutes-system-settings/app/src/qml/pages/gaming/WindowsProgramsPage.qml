// SPDX-License-Identifier: GPL-3.0-or-later
// Gaming > Windows App Support: Windows programs and games on ChoutesOS.
// Open a .exe or .msi as a program (Wine) or as a game (Choutes Play with
// Proton), open the programs installed, add the parts many programs need,
// the C: drive, the log, and a fresh start.
import QtQuick
import QtQuick.Layouts
import org.choutes.settings

PageScaffold {
    id: page

    crumbs: [{ text: i18nc("@title settings category", "Gaming"), target: "gaming" },
             { text: i18nc("@title settings page", "Windows App Support") }]

    WindowsSupport { id: win }

    readonly property var info: win.info
    readonly property bool hasWine: info.wine === true
    readonly property bool ready: info.ready === true
    readonly property var programs: info.programs || []
    readonly property bool working: win.busy !== ""

    function partName(which) {
        return which === "vcrun" ? i18nc("@info", "Visual C++ runtimes")
             : which === "fonts" ? i18nc("@info", "Microsoft fonts")
             : which === "dotnet" ? i18nc("@info", ".NET Framework 4.8")
             : which === "reset" ? i18nc("@info", "A fresh Windows environment")
             : i18nc("@info", "Windows App Support")
    }

    InfoBar {
        objectName: "noWine"
        Layout.fillWidth: true
        open: win.loaded && !page.hasWine
        closable: false
        severity: "warning"
        title: i18nc("@title", "Wine is not installed")
        message: i18nc("@info", "Install Wine from Software to run Windows programs.")
    }

    InfoBar {
        objectName: "windowsResult"
        Layout.fillWidth: true
        open: win.result !== ""
        severity: win.result.startsWith("done:") ? "success" : "error"
        title: win.result.startsWith("done:") ? i18nc("@title", "Done") : i18nc("@title", "It didn't work")
        message: win.result.startsWith("done:")
                 ? i18nc("@info %1 is a part such as Microsoft fonts", "%1 is ready.", page.partName(win.result.slice(5)))
                 : i18nc("@info", "Open the log to see what happened, then try again.")
    }

    Card {
        Layout.fillWidth: true
        iconName: "org.choutes.settings-windows-programs"
        iconFallback: "wine"
        title: i18nc("@title", "Windows environment")
        description: !win.loaded ? i18nc("@info", "Checking…")
                     : page.working ? i18nc("@info %1 is a part", "Installing %1… This can take a while.", page.partName(win.busy))
                     : page.ready ? i18nc("@info %1 is a Wine version", "Ready · %1", page.info.version || "Wine")
                     : page.info.version ? i18nc("@info %1 is a Wine version", "Not set up yet · %1", page.info.version)
                     : i18nc("@info", "Not set up yet")
        Button {
            visible: win.loaded && page.hasWine && !page.ready
            enabled: !page.working
            accent: true
            text: i18nc("@action:button", "Set up")
            onClicked: win.prepare()
        }
    }

    SectionHeader { text: i18nc("@title:group", "Open a Windows file") }
    ButtonCard {
        searchId: "windows-open-program"
        Layout.fillWidth: true
        iconName: "application-x-ms-dos-executable"
        title: i18nc("@title", "Windows program")
        description: page.info.choutes === true ? i18nc("@info", "A .exe or .msi file, with Choutes Wine")
                                             : i18nc("@info", "A .exe or .msi file, with Wine")
        enabled: page.hasWine
        buttonText: i18nc("@action:button", "Choose file")
        onButtonClicked: win.chooseFile(false)
    }
    ButtonCard {
        searchId: "windows-open-game"
        Layout.fillWidth: true
        iconName: "input-gaming"
        title: i18nc("@title", "Windows game")
        description: page.info.play === true ? i18nc("@info", "With Choutes Play and Choutes Proton")
                                             : i18nc("@info", "Install Choutes Play from Software first")
        enabled: page.info.play === true
        buttonText: i18nc("@action:button", "Choose file")
        onButtonClicked: win.chooseFile(true)
    }

    SectionHeader {
        visible: page.programs.length > 0
        text: i18nc("@title:group", "Installed Windows programs")
    }
    Repeater {
        model: page.programs
        delegate: ButtonCard {
            required property var modelData
            Layout.fillWidth: true
            iconName: modelData.icon || "application-x-ms-dos-executable"
            iconFallback: "application-x-ms-dos-executable"
            title: modelData.name
            enabled: modelData.path !== ""
            buttonText: i18nc("@action:button", "Open")
            onButtonClicked: win.openProgram(modelData.path)
        }
    }

    SectionHeader { text: i18nc("@title:group", "Parts many programs need") }
    Repeater {
        model: ["vcrun", "fonts", "dotnet"]
        delegate: ButtonCard {
            required property string modelData
            Layout.fillWidth: true
            searchId: "windows-parts-" + modelData
            iconName: "package-x-generic"
            title: page.partName(modelData)
            description: i18nc("@info", "Downloaded from Microsoft")
            enabled: page.ready && page.info.winetricks === true && !page.working
            buttonText: win.busy === modelData ? i18nc("@action:button", "Installing…") : i18nc("@action:button", "Install")
            onButtonClicked: win.installParts(modelData)
        }
    }

    SectionHeader { text: i18nc("@title:group", "More") }
    ButtonCard {
        Layout.fillWidth: true
        iconName: "configure"
        title: page.info.choutes === true ? i18nc("@title", "Choutes Wine settings") : i18nc("@title", "Wine settings")
        description: i18nc("@info", "Windows version, graphics and drives")
        enabled: page.ready
        buttonText: i18nc("@action:button", "Open")
        onButtonClicked: win.wineSettings()
    }
    ButtonCard {
        Layout.fillWidth: true
        iconName: "drive-harddisk"
        title: i18nc("@title", "C: drive")
        description: i18nc("@info", "The files of your Windows programs")
        enabled: page.ready
        buttonText: i18nc("@action:button", "Open")
        onButtonClicked: win.openDrive()
    }
    ButtonCard {
        Layout.fillWidth: true
        iconName: "text-x-log"
        title: i18nc("@title", "Log")
        description: i18nc("@info", "What happened when programs were set up")
        buttonText: i18nc("@action:button", "Open")
        onButtonClicked: win.openLog()
    }
    ButtonCard {
        searchId: "windows-reset"
        Layout.fillWidth: true
        iconName: "edit-reset"
        title: i18nc("@title", "Start fresh")
        description: i18nc("@info", "A new Windows environment. The old one is kept in your home folder.")
        enabled: page.hasWine && !page.working
        buttonText: i18nc("@action:button", "Start fresh")
        onButtonClicked: resetDialog.open()
    }

    ContentDialog {
        id: resetDialog
        title: i18nc("@title:window", "Start fresh?")
        text: i18n("Your Windows programs stop showing here. The old environment is kept as a folder named .wine-before-reset in your home folder.")
        primaryText: i18nc("@action:button", "Start fresh")
        onAccepted: win.reset()
    }
}
