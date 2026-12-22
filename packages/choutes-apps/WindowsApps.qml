/*
    Windows App Support: Windows programs and games on ChoutesOS. Open a .exe or .msi as a
    program (Wine) or as a game (Faugus Launcher with Proton), open the Windows programs that are
    installed, install parts that many programs need (Visual C++, fonts, .NET), the Wine settings,
    the C: drive, the log, and a fresh start. Says plainly what works and what does not.
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import QtQuick.Window
import QtQuick.Dialogs
import QtQuick.Controls as Controls
import org.kde.kirigami as Kirigami

Window {
    id: root
    width: 1000
    height: 740
    minimumWidth: 800
    minimumHeight: 580
    visible: true
    // As in Raye Linux (Fluent): a darker window with lighter cards on it.
    color: theme.c.sidebar
    title: qsTr("Windows App Support")

    ChoutesBackdrop { }

    readonly property var info: JSON.parse(backend.windowsInfo || "{}")
    readonly property bool loaded: info.wine !== undefined
    readonly property bool working: backend.task === "windows"
    property bool asGame: false
    property bool askReset: false

    Component.onCompleted: backend.refreshWindows()

    // The file dialog of KDE (kdialog), as everywhere on the desktop; the dialog of Qt Quick only
    // when kdialog is missing.
    function choose(game) {
        root.asGame = game;
        if (backend.nativeFilePicker)
            backend.chooseWindowsFile(game);
        else
            picker.open();
    }
    FileDialog {
        id: picker
        title: root.asGame ? qsTr("Choose a Windows game") : qsTr("Choose a Windows program")
        nameFilters: [qsTr("Windows programs (*.exe *.msi *.bat *.lnk)"), qsTr("All files (*)")]
        onAccepted: backend.runWindowsFile(selectedFile.toString(), root.asGame)
    }

    component Card: Rectangle {
        width: parent ? parent.width : 0
        radius: 6
        color: theme.c.surface
        border.width: 1
        border.color: theme.c.border
    }
    component Head: Column {
        id: head
        property string title
        property string text
        width: parent ? parent.width : 0
        topPadding: 10
        bottomPadding: 2
        spacing: 2
        Text {
            text: head.title
            color: theme.c.text
            font.family: "Inter"
            font.pixelSize: 14
            font.weight: Font.DemiBold
        }
        Text {
            width: parent.width
            visible: head.text !== ""
            text: head.text
            color: theme.c.textMuted
            font.family: "Inter"
            font.pixelSize: 12
            wrapMode: Text.WordWrap
        }
    }

    component SettingRow: Rectangle {
        id: srow
        property string glyph
        property string title
        property string text
        property string action
        property string actionGlyph
        property bool primary: false
        property bool active: true
        signal activated()
        width: parent ? parent.width : 0
        height: 68
        radius: 6
        color: theme.c.surface
        border.width: 1
        border.color: theme.c.border
        ChoutesIconTile {
            id: srowIcon
            x: 16
            anchors.verticalCenter: parent.verticalCenter
            size: 36
            glyph: srow.glyph
            tone: srow.active ? "accent" : "neutral"
        }
        Column {
            anchors.left: srowIcon.right
            anchors.leftMargin: 14
            anchors.right: srowButton.left
            anchors.rightMargin: 16
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2
            Text {
                width: parent.width
                text: srow.title
                color: theme.c.text
                font.family: "Inter"
                font.pixelSize: 14
                font.weight: Font.Medium
                elide: Text.ElideRight
            }
            Text {
                width: parent.width
                visible: srow.text !== ""
                text: srow.text
                color: theme.c.textMuted
                font.family: "Inter"
                font.pixelSize: 12
                elide: Text.ElideRight
            }
        }
        ChoutesButton {
            id: srowButton
            anchors.right: parent.right
            anchors.rightMargin: 16
            anchors.verticalCenter: parent.verticalCenter
            compact: true
            primary: srow.primary
            glyph: srow.actionGlyph
            label: srow.action
            active: srow.active
            onActivated: srow.activated()
        }
    }

    Flickable {
        id: flick
        objectName: "page"
        anchors.fill: parent
        contentHeight: content.height + 56
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        Controls.ScrollBar.vertical: Controls.ScrollBar { }

        Column {
            id: content
            x: 36
            y: 24
            width: flick.width - 72
            spacing: 4
            // rust-glass: the page comes into focus as it appears (opacity and a small spring of
            // size; reduced motion of Plasma turns the animations of Qt off by itself).
            transformOrigin: Item.Top
            ParallelAnimation {
                id: focusIn
                NumberAnimation { target: content; property: "opacity"; from: 0; to: 1; duration: 250; easing.type: Easing.OutQuint }
                SpringAnimation { target: content; property: "scale"; from: 0.985; to: 1; spring: 4; damping: 0.45; epsilon: 0.0005 }
            }
            Component.onCompleted: focusIn.start()

            // The page title as in Raye Linux Settings, with the settings of this application
            // at the top right (pack 283).
            Item {
                width: parent.width
                height: 68
                ChoutesIconTile {
                    id: titleIcon
                    anchors.verticalCenter: parent.verticalCenter
                    size: 40
                    glyph: "apps"
                    tone: "accent"
                }
                Column {
                    anchors.left: titleIcon.right
                    anchors.leftMargin: 14
                    anchors.right: settingsButton.left
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2
                    Text {
                        text: qsTr("Windows App Support")
                        color: theme.c.text
                        font.family: "Inter"
                        font.pixelSize: 28
                        font.weight: Font.DemiBold
                    }
                    Text {
                        width: parent.width
                        text: !root.loaded ? qsTr("Looking at Wine…")
                              : !root.info.wine ? qsTr("Wine is not installed. Get it in Software (search for Wine).")
                              : root.info.ready ? qsTr("Ready. %1. Double-click a .exe in Dolphin, or choose one here.").arg(root.info.version)
                              : qsTr("%1 is installed. Windows App Support gets ready the first time (about a minute).").arg(root.info.version)
                        color: theme.c.textMuted
                        font.family: "Inter"
                        font.pixelSize: 13
                        elide: Text.ElideRight
                    }
                }
                ChoutesSettingsButton {
                    id: settingsButton
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    appTitle: qsTr("Windows App Support")
                }
            }

            Item { width: 1; height: 8 }
            SettingRow {
                id: heroCard
                glyph: "rocket"
                title: qsTr("Open a Windows program")
                text: qsTr("A .exe or .msi file runs with Wine.")
                primary: true
                actionGlyph: "rocket"
                action: qsTr("Open")
                active: !!root.info.wine
                onActivated: root.choose(false)
            }
            SettingRow {
                glyph: "gamepad"
                title: qsTr("Play a Windows game")
                text: qsTr("Faugus Launcher with Proton, DXVK, and VKD3D.")
                actionGlyph: "gamepad"
                action: qsTr("Play")
                active: !!root.info.faugus
                onActivated: root.choose(true)
            }
            SettingRow {
                visible: !!root.info.wine && !root.info.ready
                height: visible ? 68 : 0
                glyph: "sparkles"
                title: qsTr("Get ready now")
                text: qsTr("Windows App Support gets ready the first time (about a minute).")
                actionGlyph: "sparkles"
                action: qsTr("Get ready")
                active: backend.task === ""
                onActivated: backend.prepareWindows()
            }

            Rectangle {
                width: parent.width
                visible: root.working || (backend.taskResult !== "" && backend.taskStatus === "")
                height: visible ? taskCol.implicitHeight + 32 : 0
                radius: 8
                color: theme.c.surface
                border.width: 1
                border.color: theme.c.border
                Column {
                    id: taskCol
                    x: 18
                    y: 16
                    width: parent.width - 36
                    spacing: 10
                    Text {
                        width: parent.width
                        text: root.working ? backend.taskStatus : backend.taskResult.replace(/^(ok|error): /, "")
                        color: backend.taskResult.indexOf("error") === 0 && !root.working ? theme.c.dangerText : theme.c.text
                        font.family: "Inter"
                        font.pixelSize: 13
                        wrapMode: Text.WordWrap
                    }
                    ChoutesProgress {
                        visible: root.working
                        width: parent.width
                    }
                    ChoutesButton {
                        visible: root.working && backend.canCancel
                        compact: true
                        label: qsTr("Cancel")
                        onActivated: backend.cancelTask()
                    }
                }
            }

            // Installed Windows programs: one row each, a click opens it.
            Head {
                title: qsTr("Your Windows programs")
                text: (root.info.programs || []).length > 0 ? qsTr("Installed with Windows App Support. They are in the application menu too.")
                                                            : qsTr("Programs you install from a .exe or .msi appear here and in the application menu.")
            }
            Repeater {
                model: root.info.programs || []
                Rectangle {
                    id: prog
                    required property var modelData
                    width: content.width
                    height: 56
                    radius: 6
                    color: progArea.containsMouse ? theme.c.surfaceHover : theme.c.surface
                    border.width: 1
                    border.color: theme.c.border
                    scale: progArea.pressed ? 0.99 : 1
                    Behavior on scale { SpringAnimation { spring: 6; damping: 0.38; epsilon: 0.002 } }
                    Behavior on color { ColorAnimation { duration: 83 } }
                    Kirigami.Icon {
                        id: progIcon
                        x: 18
                        anchors.verticalCenter: parent.verticalCenter
                        width: 32
                        height: 32
                        source: prog.modelData.icon
                        fallback: "application-x-ms-dos-executable"
                    }
                    Text {
                        anchors.left: progIcon.right
                        anchors.leftMargin: 14
                        anchors.right: progChevron.left
                        anchors.rightMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        text: prog.modelData.name
                        color: theme.c.text
                        font.family: "Inter"
                        font.pixelSize: 14
                        font.weight: Font.Medium
                        elide: Text.ElideRight
                    }
                    ChoutesGlyph {
                        id: progChevron
                        anchors.right: parent.right
                        anchors.rightMargin: 18
                        anchors.verticalCenter: parent.verticalCenter
                        name: "chevronRight"
                        size: 16
                        color: theme.c.textMuted
                    }
                    MouseArea {
                        id: progArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: backend.openWindowsProgram(prog.modelData.path)
                    }
                }
            }

            // Parts that many programs need: one row each with Install at its end.
            Head {
                title: qsTr("Parts that Windows programs need")
                text: root.info.winetricks ? qsTr("Many programs need these. They are downloaded from Microsoft once; install them when a program asks for them or does not start.")
                                           : qsTr("winetricks is not installed, so these parts cannot be added here. Get winetricks in Software.")
            }
            Repeater {
                model: [{ id: "vcrun", label: qsTr("Visual C++ runtimes"), text: qsTr("Needed by most programs and games.") },
                        { id: "fonts", label: qsTr("Microsoft fonts"), text: qsTr("Arial, Times New Roman, and other fonts that documents use.") },
                        { id: "dotnet", label: qsTr(".NET Framework 4.8"), text: qsTr("For programs made with .NET.") }]
                SettingRow {
                    required property var modelData
                    width: content.width
                    glyph: "download"
                    title: modelData.label
                    text: modelData.text
                    actionGlyph: "download"
                    action: qsTr("Install")
                    active: !!root.info.winetricks && !!root.info.wine && backend.task === ""
                    onActivated: backend.installWindowsParts(modelData.id)
                }
            }

            // Settings: one row each, as in Raye Linux Settings.
            Head {
                title: qsTr("Settings")
                text: qsTr("Windows version, screen size (DPI), and sound of the Windows programs are in the Wine settings.")
            }
            SettingRow {
                width: content.width
                glyph: "settings"
                title: qsTr("Wine settings")
                text: qsTr("Windows version, screen size (DPI), and sound.")
                action: qsTr("Open")
                active: !!root.info.wine
                onActivated: backend.wineSettings()
            }
            SettingRow {
                width: content.width
                glyph: "package"
                title: qsTr("Open the C: drive")
                text: qsTr("The files of the Windows programs.")
                action: qsTr("Open")
                active: !!root.info.ready
                onActivated: backend.openWindowsDrive()
            }
            SettingRow {
                width: content.width
                glyph: "info"
                title: qsTr("Show the log")
                text: qsTr("What Wine said when a program stopped.")
                action: qsTr("Show")
                onActivated: backend.openWindowsLog()
            }
            SettingRow {
                width: content.width
                glyph: "refresh"
                title: qsTr("Fresh start")
                text: qsTr("A new Windows environment; the one of now is kept as a folder.")
                action: qsTr("Fresh start…")
                active: backend.task === "" && !!root.info.wine
                onActivated: root.askReset = true
            }
            Item {
                width: content.width
                height: resetBox.visible ? resetBox.height + 4 : 0
                Column {
                    id: setCol
                    width: parent.width
                    Rectangle {
                        id: resetBox
                        y: 4
                        width: parent.width
                        visible: root.askReset
                        height: visible ? resetCol.implicitHeight + 28 : 0
                        radius: 6
                        color: theme.c.warningSoft
                        border.width: 1
                        border.color: theme.c.warningBorder
                        Column {
                            id: resetCol
                            x: 16
                            y: 14
                            width: parent.width - 32
                            spacing: 10
                            Text {
                                width: parent.width
                                text: qsTr("A fresh Windows environment, as on the first day. The one of now is kept as a folder next to it (%1-before-reset-…), so nothing is lost; the Windows programs have to be installed again.").arg(root.info.prefix || "~/.wine")
                                color: theme.c.warningText
                                font.family: "Inter"
                                font.pixelSize: 13
                                wrapMode: Text.WordWrap
                            }
                            Row {
                                spacing: 10
                                ChoutesButton { primary: true; label: qsTr("Fresh start"); onActivated: { backend.resetWindows(); root.askReset = false; } }
                                ChoutesButton { label: qsTr("Cancel"); onActivated: root.askReset = false }
                            }
                        }
                    }
                }
            }

            // Honest notes.
            Head { title: qsTr("What works") }
            Card {
                height: noteCol.implicitHeight + 36
                Column {
                    id: noteCol
                    x: 18
                    y: 18
                    width: parent.width - 36
                    spacing: 8
                    Repeater {
                        model: [
                            qsTr("Most Windows programs and their installers run with Wine. Microsoft Office 2016 and older versions often work; Microsoft 365 and Adobe Creative Cloud do not (their sign-in and protection need Windows). ONLYOFFICE, LibreOffice, and the web versions of Office are good choices."),
                            qsTr("Games run best with Play a Windows game (Faugus Launcher with Proton, DXVK, and VKD3D) or through Steam."),
                            qsTr("Games with anti-cheat that blocks Linux (for example Valorant) do not run."),
                            qsTr("When a program stops, Show the log has what Wine said; send it on the ChoutesOS Discord server and we help.")
                        ]
                        Text {
                            required property string modelData
                            width: noteCol.width
                            text: "•  " + modelData
                            color: theme.c.textMuted
                            font.family: "Inter"
                            font.pixelSize: 12
                            wrapMode: Text.WordWrap
                        }
                    }
                }
            }
        }
    }
}
