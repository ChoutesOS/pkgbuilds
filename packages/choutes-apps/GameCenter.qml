/*
    Game Center: one place for games. The Steam games of this computer (Play), the game launchers
    (open or get them in Software), the Proton versions, the performance overlay (MangoHud),
    and launch options for Steam in one click.
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import QtQuick.Window
import QtQuick.Controls as Controls
import org.kde.kirigami as Kirigami

Window {
    id: root
    width: 1060
    height: 760
    minimumWidth: 820
    minimumHeight: 580
    visible: true
    color: theme.c.bg
    title: qsTr("Game Center")

    ChoutesBackdrop { }

    readonly property var info: JSON.parse(backend.gamesInfo || "{}")
    readonly property var games: info.steamGames || []
    readonly property var launchers: info.launchers || []
    readonly property var mango: info.mangohud || ({})
    property string copied: ""

    Component.onCompleted: backend.refreshGames()

    function sizeText(n) {
        if (n >= 1073741824) return (n / 1073741824).toFixed(1) + " GB";
        if (n >= 1048576) return Math.round(n / 1048576) + " MB";
        return "";
    }

    component Card: Rectangle {
        width: parent ? parent.width : 0
        radius: 18
        color: theme.c.surface
        border.width: 1
        border.color: theme.c.border
    }
    component Title: Column {
        property string title
        property string text
        width: parent ? parent.width : 0
        spacing: 3
        Text {
            text: parent.title
            color: theme.c.text
            font.family: "Inter"
            font.pixelSize: 18
            font.weight: Font.Bold
        }
        Text {
            width: parent.width
            visible: parent.text !== ""
            text: parent.text
            color: theme.c.textMuted
            font.family: "Inter"
            font.pixelSize: 13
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
            spacing: 20

            // Pack 283: the settings of this application, at the top right as in Software.
            Item {
                width: parent.width
                height: 40
                ChoutesSettingsButton {
                    anchors.right: parent.right
                    appTitle: qsTr("Game Center")
                }
            }

            Rectangle {
                width: parent.width
                height: 150
                radius: 24
                clip: true
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: "#7A1F5C" }
                    GradientStop { position: 1.0; color: "#F05A3C" }
                }
                Rectangle { x: parent.width - 220; y: -90; width: 300; height: 300; radius: 150; color: "#FFFFFF"; opacity: 0.07 }
                // The stick figure plays.
                ChoutesMascot {
                    anchors.right: parent.right
                    anchors.rightMargin: 24
                    anchors.verticalCenter: parent.verticalCenter
                    visible: parent.width >= 640
                    scene: "gamer"
                    size: 122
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
                        ChoutesGlyph { anchors.centerIn: parent; name: "gamepad"; size: 40; color: "#FFFFFF" }
                    }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 6
                        Text {
                            text: qsTr("Game Center")
                            color: "#FFFFFF"
                            font.family: "Inter"
                            font.pixelSize: 26
                            font.weight: Font.Bold
                        }
                        Text {
                            text: root.games.length > 0 ? qsTr("%n Steam game(s) on this computer", "", root.games.length)
                                                        : qsTr("Your games, launchers, and performance tools")
                            color: "#FFE3DA"
                            font.family: "Inter"
                            font.pixelSize: 14
                        }
                    }
                }
            }

            // Steam games.
            Card {
                height: gamesCol.implicitHeight + 40
                Column {
                    id: gamesCol
                    x: 20
                    y: 20
                    width: parent.width - 40
                    spacing: 14
                    Title {
                        title: qsTr("Your Steam games")
                        text: root.games.length > 0 ? qsTr("Play starts the game through Steam.")
                                                    : qsTr("No Steam games yet. Install Steam (below), sign in, and install a game; it shows here.")
                    }
                    Flow {
                        width: parent.width
                        spacing: 12
                        Repeater {
                            model: root.games
                            Rectangle {
                                id: gameTile
                                required property var modelData
                                width: Math.floor((gamesCol.width - 36) / 4)
                                height: 120
                                radius: 14
                                clip: true
                                color: theme.c.surfaceAlt
                                border.width: 1
                                border.color: gameArea.containsMouse ? theme.c.accentSoftBorder : theme.c.border
                                Rectangle {
                                    anchors.fill: parent
                                    gradient: Gradient {
                                        GradientStop { position: 0.0; color: theme.c.accentSoft }
                                        GradientStop { position: 1.0; color: theme.c.surfaceAlt }
                                    }
                                }
                                Text {
                                    x: 14
                                    y: 14
                                    width: parent.width - 28
                                    text: gameTile.modelData.name
                                    color: theme.c.text
                                    font.family: "Inter"
                                    font.pixelSize: 14
                                    font.weight: Font.DemiBold
                                    wrapMode: Text.WordWrap
                                    maximumLineCount: 2
                                    elide: Text.ElideRight
                                }
                                Text {
                                    x: 14
                                    anchors.bottom: parent.bottom
                                    anchors.bottomMargin: 18
                                    text: root.sizeText(gameTile.modelData.size)
                                    color: theme.c.textFaint
                                    font.family: "Inter"
                                    font.pixelSize: 11
                                }
                                ChoutesButton {
                                    anchors.right: parent.right
                                    anchors.rightMargin: 10
                                    anchors.bottom: parent.bottom
                                    anchors.bottomMargin: 10
                                    compact: true
                                    primary: true
                                    glyph: "rocket"
                                    label: qsTr("Play")
                                    onActivated: backend.playSteamGame(gameTile.modelData.appid)
                                }
                                MouseArea {
                                    id: gameArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    acceptedButtons: Qt.NoButton
                                }
                            }
                        }
                    }
                }
            }

            // Launchers.
            Card {
                height: launchCol.implicitHeight + 40
                Column {
                    id: launchCol
                    x: 20
                    y: 20
                    width: parent.width - 40
                    spacing: 14
                    Title {
                        title: qsTr("Game launchers")
                        text: qsTr("Open a launcher, or get it in Software.")
                    }
                    Flow {
                        width: parent.width
                        spacing: 12
                        Repeater {
                            model: root.launchers
                            Rectangle {
                                id: lt
                                required property var modelData
                                width: Math.floor((launchCol.width - 24) / 3)
                                height: 84
                                radius: 14
                                color: theme.c.surfaceAlt
                                border.width: 1
                                border.color: theme.c.border
                                Kirigami.Icon {
                                    id: ltIcon
                                    x: 14
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 44
                                    height: 44
                                    // The icon of the application itself (or of Flathub), not one of the icon theme.
                                    source: lt.modelData.iconFile || lt.modelData.icon
                                    fallback: "applications-games"
                                }
                                Column {
                                    anchors.left: ltIcon.right
                                    anchors.leftMargin: 12
                                    anchors.right: ltButton.left
                                    anchors.rightMargin: 10
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 2
                                    Text {
                                        width: parent.width
                                        text: lt.modelData.name
                                        color: theme.c.text
                                        font.family: "Inter"
                                        font.pixelSize: 14
                                        font.weight: Font.DemiBold
                                        elide: Text.ElideRight
                                    }
                                    Text {
                                        width: parent.width
                                        text: lt.modelData.text
                                        color: theme.c.textMuted
                                        font.family: "Inter"
                                        font.pixelSize: 11
                                        wrapMode: Text.WordWrap
                                        maximumLineCount: 2
                                        elide: Text.ElideRight
                                    }
                                }
                                ChoutesButton {
                                    id: ltButton
                                    anchors.right: parent.right
                                    anchors.rightMargin: 12
                                    anchors.verticalCenter: parent.verticalCenter
                                    compact: true
                                    primary: !lt.modelData.installed
                                    label: lt.modelData.installed ? qsTr("Open") : qsTr("Get")
                                    onActivated: {
                                        if (lt.modelData.installed)
                                            backend.launch(lt.modelData.desktop);
                                        else
                                            backend.openStorePage(lt.modelData.store, lt.modelData.name);
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Performance overlay.
            Card {
                height: mangoCol.implicitHeight + 40
                Column {
                    id: mangoCol
                    x: 20
                    y: 20
                    width: parent.width - 40
                    spacing: 14
                    Title {
                        title: qsTr("Performance overlay")
                        text: root.mango.installed ? qsTr("MangoHud shows the frame rate and more in the corner of a game. Choose what it shows; Shift+F12 hides it while you play.")
                                                   : qsTr("MangoHud is not installed. Get it with the Gaming profile or in Software.")
                    }
                    Row {
                        spacing: 10
                        visible: !!root.mango.installed
                        Repeater {
                            model: [{ id: "none", label: qsTr("Default") }, { id: "fps", label: qsTr("Frame rate only") },
                                    { id: "basic", label: qsTr("Frame rate, CPU, GPU") }, { id: "full", label: qsTr("Everything") }]
                            Rectangle {
                                id: preset
                                required property var modelData
                                readonly property bool current: root.mango.preset === preset.modelData.id
                                width: presetText.implicitWidth + 32
                                height: 38
                                radius: 19
                                color: preset.current ? theme.c.accent : presetArea.containsMouse ? theme.c.surfaceHover : theme.c.surfaceAlt
                                border.width: 1
                                border.color: preset.current ? theme.c.accent : theme.c.border
                                Text {
                                    id: presetText
                                    anchors.centerIn: parent
                                    text: preset.modelData.label
                                    color: preset.current ? theme.c.onAccent : theme.c.text
                                    font.family: "Inter"
                                    font.pixelSize: 13
                                    font.weight: Font.DemiBold
                                }
                                MouseArea {
                                    id: presetArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: backend.setMangoHudPreset(preset.modelData.id)
                                }
                            }
                        }
                    }
                    Text {
                        visible: root.mango.preset === "custom"
                        width: parent.width
                        text: qsTr("You have your own MangoHud settings; choosing one here keeps a copy of them.")
                        color: theme.c.textFaint
                        font.family: "Inter"
                        font.pixelSize: 12
                        wrapMode: Text.WordWrap
                    }
                    ChoutesCheck {
                        visible: !!root.mango.installed
                        label: qsTr("Show the overlay in every game (from the next sign in)")
                        checked: !!root.mango.everywhere
                        onToggled: function (value) { backend.setMangoHudEverywhere(value); }
                    }
                }
            }

            // Discord activity: "Playing ..." on the profile.
            Card {
                height: discordCol.implicitHeight + 40
                Column {
                    id: discordCol
                    x: 20
                    y: 20
                    width: parent.width - 40
                    spacing: 10
                    Title {
                        title: qsTr("Discord activity")
                        text: root.info.discordInstalled ? qsTr("Discord shows \"Playing\" with the game you play, as on Windows. Discord finds most games by itself, also Windows games with Proton and Wine.")
                                                         : qsTr("Discord is not installed. When you install it, the games you play show on your Discord profile.")
                    }
                    ChoutesCheck {
                        label: qsTr("Let Sober, Prism Launcher, Faugus Launcher, Heroic, Lutris, and Bottles tell Discord what you play")
                        checked: root.info.discord !== false
                        onToggled: function (value) { backend.setDiscordStatus(value); }
                    }
                    Repeater {
                        model: [
                            qsTr("A game Discord does not know: Discord > User Settings > Registered Games > Add it, and choose the game."),
                            qsTr("To hide what you play: Discord > User Settings > Activity Privacy > Share your detected activities with others: off."),
                            qsTr("ChoutesOS sends nothing anywhere: the game and Discord talk only on this computer.")
                        ]
                        Text {
                            required property string modelData
                            width: discordCol.width
                            text: "•  " + modelData
                            color: theme.c.textMuted
                            font.family: "Inter"
                            font.pixelSize: 12
                            wrapMode: Text.WordWrap
                        }
                    }
                }
            }

            // Steam launch options.
            Card {
                height: optCol.implicitHeight + 40
                Column {
                    id: optCol
                    x: 20
                    y: 20
                    width: parent.width - 40
                    spacing: 12
                    Title {
                        title: qsTr("Steam launch options")
                        text: qsTr("In Steam: right-click a game, Properties, General, Launch Options. Copy one of these and paste it there.")
                    }
                    Repeater {
                        model: [
                            { text: "gamemoderun %command%", note: qsTr("GameMode: full speed for the processor while you play") },
                            { text: "mangohud %command%", note: qsTr("The performance overlay in this game") },
                            { text: "gamemoderun mangohud %command%", note: qsTr("Both") },
                            { text: "gamescope -f -- %command%", note: qsTr("Gamescope: full screen with its own scaling (for games with problems)") },
                            { text: "PROTON_ENABLE_WAYLAND=1 %command%", note: qsTr("Proton on Wayland directly (newer Proton versions)") }
                        ]
                        Rectangle {
                            id: opt
                            required property var modelData
                            width: optCol.width
                            height: 54
                            radius: 12
                            color: theme.c.surfaceAlt
                            border.width: 1
                            border.color: theme.c.border
                            Column {
                                x: 14
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width - 140
                                spacing: 2
                                Text {
                                    text: opt.modelData.text
                                    color: theme.c.codeText
                                    font.family: "JetBrains Mono"
                                    font.pixelSize: 13
                                }
                                Text {
                                    width: parent.width
                                    text: opt.modelData.note
                                    color: theme.c.textMuted
                                    font.family: "Inter"
                                    font.pixelSize: 11
                                    elide: Text.ElideRight
                                }
                            }
                            ChoutesButton {
                                anchors.right: parent.right
                                anchors.rightMargin: 10
                                anchors.verticalCenter: parent.verticalCenter
                                compact: true
                                glyph: root.copied === opt.modelData.text ? "check" : ""
                                label: root.copied === opt.modelData.text ? qsTr("Copied") : qsTr("Copy")
                                onActivated: {
                                    backend.copyText(opt.modelData.text);
                                    root.copied = opt.modelData.text;
                                }
                            }
                        }
                    }
                }
            }

            // Proton.
            Card {
                height: protonCol.implicitHeight + 40
                Column {
                    id: protonCol
                    x: 20
                    y: 20
                    width: parent.width - 40
                    spacing: 10
                    Title {
                        title: qsTr("Proton versions")
                        text: (root.info.protons || []).length > 0 ? qsTr("Installed for Steam. Choose one per game in Steam: Properties, Compatibility.")
                                                                   : qsTr("Steam downloads Proton by itself the first time you start a Windows game. ProtonPlus installs other versions, such as GE-Proton.")
                    }
                    Flow {
                        width: parent.width
                        spacing: 8
                        Repeater {
                            model: root.info.protons || []
                            Rectangle {
                                id: pchip
                                required property string modelData
                                width: ptext.implicitWidth + 24
                                height: 32
                                radius: 16
                                color: theme.c.surfaceAlt
                                border.width: 1
                                border.color: theme.c.border
                                Text {
                                    id: ptext
                                    anchors.centerIn: parent
                                    text: pchip.modelData
                                    color: theme.c.text
                                    font.family: "Inter"
                                    font.pixelSize: 12
                                }
                            }
                        }
                    }
                    Row {
                        spacing: 16
                        Text {
                            text: root.info.gamemode ? qsTr("GameMode: ready") : qsTr("GameMode: not installed")
                            color: root.info.gamemode ? theme.c.successText : theme.c.textFaint
                            font.family: "Inter"
                            font.pixelSize: 12
                        }
                        Text {
                            text: root.info.gamescope ? qsTr("Gamescope: ready") : qsTr("Gamescope: not installed")
                            color: root.info.gamescope ? theme.c.successText : theme.c.textFaint
                            font.family: "Inter"
                            font.pixelSize: 12
                        }
                    }
                }
            }
        }
    }
}
