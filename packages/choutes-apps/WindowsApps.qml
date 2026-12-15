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
    color: theme.c.bg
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
        radius: 18
        color: theme.c.surface
        border.width: 1
        border.color: theme.c.border
    }
    component Head: Column {
        id: head
        property string title
        property string text
        width: parent ? parent.width : 0
        spacing: 3
        Text {
            text: head.title
            color: theme.c.text
            font.family: "Inter"
            font.pixelSize: 17
            font.weight: Font.Bold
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
            y: 32
            width: flick.width - 72
            spacing: 18

            // Pack 283: the settings of this application, at the top right as in Software.
            Item {
                width: parent.width
                height: 40
                ChoutesSettingsButton {
                    anchors.right: parent.right
                    appTitle: qsTr("Windows App Support")
                }
            }

            Rectangle {
                width: parent.width
                height: 170
                radius: 24
                clip: true
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: "#1E3A8A" }
                    GradientStop { position: 1.0; color: "#0EA5E9" }
                }
                Rectangle { x: parent.width - 220; y: -90; width: 300; height: 300; radius: 150; color: "#FFFFFF"; opacity: 0.06 }
                // The stick figure at the computer.
                ChoutesMascot {
                    id: heroMascot
                    anchors.right: parent.right
                    anchors.rightMargin: 24
                    anchors.verticalCenter: parent.verticalCenter
                    visible: content.width >= 760
                    scene: "coder"
                    size: 132
                }
                Row {
                    x: 28
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 20
                    Rectangle {
                        width: 76
                        height: 76
                        radius: 22
                        color: "#26FFFFFF"
                        ChoutesGlyph { anchors.centerIn: parent; name: "apps"; size: 40; color: "#FFFFFF" }
                    }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 8
                        width: content.width - 160 - (heroMascot.visible ? 160 : 0)
                        Text {
                            text: qsTr("Windows App Support")
                            color: "#FFFFFF"
                            font.family: "Inter"
                            font.pixelSize: 26
                            font.weight: Font.Bold
                        }
                        Text {
                            width: parent.width
                            text: !root.loaded ? qsTr("Looking at Wine…")
                                  : !root.info.wine ? qsTr("Wine is not installed. Get it in Software (search for Wine).")
                                  : root.info.ready ? qsTr("Ready. %1. Double-click a .exe in Dolphin, or choose one here.").arg(root.info.version)
                                  : qsTr("%1 is installed. Windows App Support gets ready the first time (about a minute).").arg(root.info.version)
                            color: "#E0F2FE"
                            font.family: "Inter"
                            font.pixelSize: 14
                            wrapMode: Text.WordWrap
                        }
                        Row {
                            spacing: 10
                            ChoutesButton {
                                primary: true
                                glyph: "rocket"
                                label: qsTr("Open a Windows program")
                                active: !!root.info.wine
                                onActivated: root.choose(false)
                            }
                            ChoutesButton {
                                glyph: "gamepad"
                                label: qsTr("Play a Windows game")
                                active: !!root.info.faugus
                                onActivated: root.choose(true)
                            }
                            ChoutesButton {
                                visible: !!root.info.wine && !root.info.ready
                                glyph: "sparkles"
                                label: qsTr("Get ready now")
                                active: backend.task === ""
                                onActivated: backend.prepareWindows()
                            }
                        }
                    }
                }
            }

            Rectangle {
                width: parent.width
                visible: root.working || (backend.taskResult !== "" && backend.taskStatus === "")
                height: visible ? taskCol.implicitHeight + 32 : 0
                radius: 16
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

            // Installed Windows programs.
            Card {
                height: progCol.implicitHeight + 40
                Column {
                    id: progCol
                    x: 20
                    y: 20
                    width: parent.width - 40
                    spacing: 12
                    Head {
                        title: qsTr("Your Windows programs")
                        text: (root.info.programs || []).length > 0 ? qsTr("Installed with Windows App Support. They are in the application menu too.")
                                                                    : qsTr("Programs you install from a .exe or .msi appear here and in the application menu.")
                    }
                    Flow {
                        width: parent.width
                        spacing: 10
                        Repeater {
                            model: root.info.programs || []
                            Rectangle {
                                id: prog
                                required property var modelData
                                width: Math.floor((progCol.width - 20) / 3)
                                height: 60
                                radius: 12
                                color: progArea.containsMouse ? theme.c.surfaceHover : theme.c.surfaceAlt
                                border.width: 1
                                border.color: theme.c.border
                                Kirigami.Icon {
                                    id: progIcon
                                    x: 12
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 34
                                    height: 34
                                    source: prog.modelData.icon
                                    fallback: "application-x-ms-dos-executable"
                                }
                                Text {
                                    anchors.left: progIcon.right
                                    anchors.leftMargin: 10
                                    anchors.right: parent.right
                                    anchors.rightMargin: 12
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: prog.modelData.name
                                    color: theme.c.text
                                    font.family: "Inter"
                                    font.pixelSize: 13
                                    font.weight: Font.DemiBold
                                    elide: Text.ElideRight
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
                    }
                }
            }

            // Parts that many programs need.
            Card {
                height: partsCol.implicitHeight + 40
                Column {
                    id: partsCol
                    x: 20
                    y: 20
                    width: parent.width - 40
                    spacing: 12
                    Head {
                        title: qsTr("Parts that Windows programs need")
                        text: root.info.winetricks ? qsTr("Many programs need these. They are downloaded from Microsoft once; install them when a program asks for them or does not start.")
                                                   : qsTr("winetricks is not installed, so these parts cannot be added here. Get winetricks in Software.")
                    }
                    Flow {
                        width: parent.width
                        spacing: 10
                        Repeater {
                            model: [{ id: "vcrun", label: qsTr("Visual C++ runtimes") }, { id: "fonts", label: qsTr("Microsoft fonts") },
                                    { id: "dotnet", label: qsTr(".NET Framework 4.8") }]
                            ChoutesButton {
                                required property var modelData
                                glyph: "download"
                                label: modelData.label
                                active: !!root.info.winetricks && !!root.info.wine && backend.task === ""
                                onActivated: backend.installWindowsParts(modelData.id)
                            }
                        }
                    }
                }
            }

            // Settings.
            Card {
                height: setCol.implicitHeight + 40
                Column {
                    id: setCol
                    x: 20
                    y: 20
                    width: parent.width - 40
                    spacing: 12
                    Head {
                        title: qsTr("Settings")
                        text: qsTr("Windows version, screen size (DPI), and sound of the Windows programs are in the Wine settings.")
                    }
                    Flow {
                        width: parent.width
                        spacing: 10
                        ChoutesButton { glyph: "settings"; label: qsTr("Wine settings"); active: !!root.info.wine; onActivated: backend.wineSettings() }
                        ChoutesButton { glyph: "package"; label: qsTr("Open the C: drive"); active: !!root.info.ready; onActivated: backend.openWindowsDrive() }
                        ChoutesButton { glyph: "info"; label: qsTr("Show the log"); onActivated: backend.openWindowsLog() }
                        ChoutesButton { glyph: "refresh"; label: qsTr("Fresh start…"); active: backend.task === "" && !!root.info.wine; onActivated: root.askReset = true }
                    }
                    Rectangle {
                        width: parent.width
                        visible: root.askReset
                        height: visible ? resetCol.implicitHeight + 28 : 0
                        radius: 14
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
            Card {
                height: noteCol.implicitHeight + 40
                Column {
                    id: noteCol
                    x: 20
                    y: 20
                    width: parent.width - 40
                    spacing: 8
                    Head { title: qsTr("What works") }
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
