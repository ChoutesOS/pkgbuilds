/*
    Welcome to ChoutesOS: the home of the computer, not a tour. The choices of the first start
    (Gaming, Daily Use, or both, and the look) are made once in the setup (plasma-setup on a new
    installation, ChoutesOS Setup after the update), so Welcome shows what matters every day:
    the state of the computer (updates, drivers, storage, performance), one click to every Choutes
    Project tool, the apps and games of this computer, the colours, and help from the community.
    Flat and light on the computer: no blur, no animated background.
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import QtQuick.Window
import QtQuick.Controls as Controls
import org.kde.kirigami as Kirigami

Window {
    id: root
    width: 1180
    height: 780
    minimumWidth: 900
    minimumHeight: 620
    visible: true
    color: theme.c.bg
    title: qsTr("Welcome to ChoutesOS")

    // Kept for the package check (it draws the window once per old step).
    property int page: 0

    readonly property var applications: JSON.parse(backend.applications)
    readonly property var info: JSON.parse(backend.systemInfo)
    readonly property var summary: JSON.parse(backend.updateSummary)
    readonly property var storage: JSON.parse(backend.storageInfo)
    readonly property int columns: Math.max(2, Math.min(4, Math.floor((content.width + 16) / 250)))
    readonly property real cell: (content.width - (columns - 1) * 16) / columns

    readonly property string greeting: {
        var h = new Date().getHours();
        return h < 5 ? qsTr("Good night") : h < 12 ? qsTr("Good morning") : h < 18 ? qsTr("Good afternoon") : qsTr("Good evening");
    }

    // A title above a group.
    component Heading: Column {
        id: heading
        property string title
        property string text
        width: parent ? parent.width : 0
        spacing: 3
        Text {
            text: heading.title
            color: theme.c.text
            font.family: "Inter"
            font.pixelSize: 19
            font.weight: Font.Bold
        }
        Text {
            width: parent.width
            visible: heading.text !== ""
            text: heading.text
            color: theme.c.textMuted
            font.family: "Inter"
            font.pixelSize: 13
            wrapMode: Text.WordWrap
        }
    }

    // A card of the state of the computer: a coloured icon, a label, a value, and an action.
    component StatusCard: Rectangle {
        id: status
        property string glyph
        property color c1
        property color c2
        property string label
        property string value
        property string note
        property string action
        signal activated()
        height: 168
        radius: 18
        color: statusArea.containsMouse && status.action !== "" ? theme.c.surfaceHover : theme.c.surface
        border.width: 1
        border.color: theme.c.border
        Rectangle {
            id: statusIcon
            x: 18
            y: 18
            width: 40
            height: 40
            radius: 12
            gradient: Gradient {
                GradientStop { position: 0.0; color: status.c1 }
                GradientStop { position: 1.0; color: status.c2 }
            }
            ChoutesGlyph {
                anchors.centerIn: parent
                name: status.glyph
                size: 20
                lineWidth: 2.2
                color: "#FFFFFF"
            }
        }
        Text {
            anchors.left: statusIcon.right
            anchors.leftMargin: 12
            anchors.right: parent.right
            anchors.rightMargin: 16
            anchors.verticalCenter: statusIcon.verticalCenter
            text: status.label
            color: theme.c.textMuted
            font.family: "Inter"
            font.pixelSize: 13
            font.weight: Font.DemiBold
            elide: Text.ElideRight
        }
        Column {
            x: 18
            y: 72
            width: parent.width - 36
            spacing: 2
            Text {
                width: parent.width
                text: status.value
                color: theme.c.text
                font.family: "Inter"
                font.pixelSize: 20
                font.weight: Font.Bold
                elide: Text.ElideRight
            }
            Text {
                width: parent.width
                text: status.note
                color: theme.c.textFaint
                font.family: "Inter"
                font.pixelSize: 12
                elide: Text.ElideRight
            }
        }
        Text {
            x: 18
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 16
            visible: status.action !== ""
            text: status.action + "  →"
            color: theme.c.accentText
            font.family: "Inter"
            font.pixelSize: 12
            font.weight: Font.DemiBold
        }
        MouseArea {
            id: statusArea
            anchors.fill: parent
            hoverEnabled: true
            enabled: status.action !== ""
            cursorShape: Qt.PointingHandCursor
            onClicked: status.activated()
        }
    }

    // A ChoutesOS tool: its illustrated icon, its name, and what it does.
    component ToolTile: Rectangle {
        id: tool
        property string icon
        property string fallback: "apps"
        property string name
        property string text
        signal activated()
        height: 96
        radius: 18
        color: toolArea.containsMouse ? theme.c.surfaceHover : theme.c.surface
        border.width: 1
        border.color: toolArea.containsMouse ? theme.c.accentSoftBorder : theme.c.border
        Item {
            id: toolIcon
            x: 16
            anchors.verticalCenter: parent.verticalCenter
            width: 60
            height: 60
            Image {
                id: toolPicture
                anchors.fill: parent
                source: "file:///usr/share/icons/hicolor/scalable/apps/" + tool.icon + ".svg"
                sourceSize.width: 120
                sourceSize.height: 120
                smooth: true
                visible: status === Image.Ready
            }
            ChoutesIconTile {
                anchors.centerIn: parent
                visible: toolPicture.status !== Image.Ready
                size: 52
                glyph: tool.fallback
                tone: "accent"
            }
        }
        Column {
            anchors.left: toolIcon.right
            anchors.leftMargin: 14
            anchors.right: parent.right
            anchors.rightMargin: 14
            anchors.verticalCenter: parent.verticalCenter
            spacing: 3
            Text {
                width: parent.width
                text: tool.name
                color: theme.c.text
                font.family: "Inter"
                font.pixelSize: 15
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }
            Text {
                width: parent.width
                text: tool.text
                color: theme.c.textMuted
                font.family: "Inter"
                font.pixelSize: 12
                wrapMode: Text.WordWrap
                maximumLineCount: 2
                elide: Text.ElideRight
            }
        }
        MouseArea {
            id: toolArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: tool.activated()
        }
    }

    // A link to the community: a round coloured icon and a name.
    component LinkChip: Rectangle {
        id: chip
        property string glyph
        property color tint
        property string label
        property string url
        width: chipRow.implicitWidth + 30
        height: 46
        radius: 23
        color: chipArea.containsMouse ? theme.c.surfaceHover : theme.c.surface
        border.width: 1
        border.color: theme.c.border
        Row {
            id: chipRow
            anchors.centerIn: parent
            spacing: 10
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: 28
                height: 28
                radius: 14
                color: chip.tint
                ChoutesGlyph {
                    anchors.centerIn: parent
                    name: chip.glyph
                    size: 15
                    lineWidth: 2.2
                    color: "#FFFFFF"
                }
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: chip.label
                color: theme.c.text
                font.family: "Inter"
                font.pixelSize: 13
                font.weight: Font.DemiBold
            }
        }
        MouseArea {
            id: chipArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: backend.openUrl(chip.url)
        }
    }

    // Content ------------------------------------------------------------------------------------
    Flickable {
        id: flick
        objectName: "page"    // found by the package check
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: footer.top
        contentHeight: content.height + 64
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        Controls.ScrollBar.vertical: Controls.ScrollBar { }

        Column {
            id: content
            x: Math.max(32, (flick.width - 1120) / 2)
            y: 28
            width: Math.min(1120, flick.width - 64)
            spacing: 28

            // Pack 283: the settings of this application, at the top right as in Software.
            Item {
                width: parent.width
                height: 40
                ChoutesSettingsButton {
                    anchors.right: parent.right
                    appTitle: qsTr("Welcome")
                }
            }

            // Hello: the logo, the greeting, the version, and the first actions.
            Rectangle {
                id: hero
                width: parent.width
                height: 236
                radius: 26
                clip: true
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: "#3B0FA0" }
                    GradientStop { position: 0.55; color: "#5B18E5" }
                    GradientStop { position: 1.0; color: "#9660F8" }
                }
                // Big rings of the mark, flat (no blur).
                Rectangle {
                    x: parent.width - 300
                    y: -120
                    width: 380
                    height: 380
                    radius: 190
                    color: "transparent"
                    border.width: 40
                    border.color: "#FFFFFF"
                    opacity: 0.07
                }
                Rectangle {
                    x: parent.width - 170
                    y: 120
                    width: 220
                    height: 220
                    radius: 110
                    color: "#FFFFFF"
                    opacity: 0.06
                }
                // The stick figure says hello.
                ChoutesMascot {
                    id: heroMascot
                    anchors.right: parent.right
                    anchors.rightMargin: 34
                    anchors.verticalCenter: parent.verticalCenter
                    visible: hero.width >= 760
                    scene: "hello"
                    size: 184
                }
                Column {
                    x: 36
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 72 - (heroMascot.visible ? heroMascot.width + 30 : 0)
                    spacing: 10
                    Image {
                        source: "file:///usr/share/choutes/logo/choutes-project-lockup-white.svg"
                        sourceSize.height: 64
                        height: 34
                        fillMode: Image.PreserveAspectFit
                        horizontalAlignment: Image.AlignLeft
                        width: 260
                    }
                    Text {
                        width: parent.width
                        text: root.greeting + ". " + qsTr("Everything for your computer, in one place.")
                        color: "#FFFFFF"
                        font.family: "Inter"
                        font.pixelSize: 26
                        font.weight: Font.Bold
                        wrapMode: Text.WordWrap
                    }
                    Text {
                        width: parent.width
                        text: [qsTr("Version %1").arg(root.info.version || ""), qsTr("Kernel %1").arg(root.info.kernel || ""),
                               qsTr("KDE Plasma %1").arg(root.info.plasma || "")].join("   ·   ")
                        color: "#E9DFFF"
                        font.family: "Inter"
                        font.pixelSize: 13
                        elide: Text.ElideRight
                    }
                    Item { width: 1; height: 4 }
                    Row {
                        spacing: 10
                        Rectangle {
                            width: heroUpdate.implicitWidth + 36
                            height: 42
                            radius: 12
                            color: heroUpdateArea.containsMouse ? "#F2ECFF" : "#FFFFFF"
                            Row {
                                id: heroUpdate
                                anchors.centerIn: parent
                                spacing: 8
                                ChoutesGlyph {
                                    anchors.verticalCenter: parent.verticalCenter
                                    name: "download"
                                    size: 16
                                    color: "#5B18E5"
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: root.summary.count > 0 ? qsTr("Install %n update(s)", "", root.summary.count) : qsTr("Check for updates")
                                    color: "#3B0FA0"
                                    font.family: "Inter"
                                    font.pixelSize: 13
                                    font.weight: Font.Bold
                                }
                            }
                            MouseArea {
                                id: heroUpdateArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: backend.openApp("update")
                            }
                        }
                        Rectangle {
                            width: heroProfile.implicitWidth + 36
                            height: 42
                            radius: 12
                            color: heroProfileArea.containsMouse ? "#40FFFFFF" : "#26FFFFFF"
                            border.width: 1
                            border.color: "#55FFFFFF"
                            Text {
                                id: heroProfile
                                anchors.centerIn: parent
                                text: qsTr("Get Apps and Games")
                                color: "#FFFFFF"
                                font.family: "Inter"
                                font.pixelSize: 13
                                font.weight: Font.DemiBold
                            }
                            MouseArea {
                                id: heroProfileArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: backend.openApp("store")
                            }
                        }
                    }
                }
            }

            // The state of the computer.
            Column {
                width: parent.width
                spacing: 14
                Heading {
                    title: qsTr("Your computer")
                    text: qsTr("What needs a look, at a glance.")
                }
                Flow {
                    width: parent.width
                    spacing: 16
                    StatusCard {
                        width: root.cell
                        glyph: "download"
                        c1: "#B98CFF"
                        c2: "#5B18E5"
                        label: qsTr("Updates")
                        value: root.summary.count > 0 ? qsTr("%n waiting", "", root.summary.count) : qsTr("Up to date")
                        note: root.summary.release !== "" ? qsTr("ChoutesOS %1 is ready").arg(root.summary.release)
                            : root.summary.checked !== "" ? qsTr("Checked %1").arg(root.summary.checked) : qsTr("Not checked yet")
                        action: root.summary.count > 0 ? qsTr("Install") : qsTr("Open Software")
                        onActivated: backend.openApp("update")
                    }
                    StatusCard {
                        width: root.cell
                        glyph: "gpu"
                        c1: "#5ED2FF"
                        c2: "#2361D6"
                        label: qsTr("Graphics")
                        value: root.info.gpu || qsTr("Unknown")
                        note: root.info.cpu || ""
                        action: qsTr("Check drivers")
                        onActivated: backend.openApp("drivers")
                    }
                    StatusCard {
                        width: root.cell
                        glyph: "layers"
                        c1: root.storage.percent >= 90 ? "#FF9AA8" : "#6EE7A1"
                        c2: root.storage.percent >= 90 ? "#D62F4B" : "#16804A"
                        label: qsTr("Storage")
                        value: root.storage.total > 0 ? qsTr("%1 free").arg(backend.sizeText(root.storage.free)) : qsTr("Unknown")
                        note: root.storage.total > 0 ? qsTr("%1% of %2 used").arg(root.storage.percent).arg(backend.sizeText(root.storage.total)) : ""
                        action: qsTr("Free up space")
                        onActivated: backend.openApp("cleaner")
                    }
                    StatusCard {
                        width: root.cell
                        glyph: "cpu"
                        c1: "#FFB15C"
                        c2: "#D9531E"
                        label: qsTr("Memory")
                        value: root.info.memory || qsTr("Unknown")
                        note: qsTr("Performance: %1").arg(backend.performanceMode === "gaming" ? qsTr("Gaming")
                                                           : backend.performanceMode === "everyday" ? qsTr("Everyday") : qsTr("Automatic"))
                        action: ""
                    }
                }
            }

            // Performance mode.
            Rectangle {
                width: parent.width
                height: perfRow.implicitHeight + 40
                radius: 18
                color: theme.c.surface
                border.width: 1
                border.color: theme.c.border
                Row {
                    id: perfRow
                    x: 20
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 40
                    spacing: 16
                    ChoutesIconTile {
                        anchors.verticalCenter: parent.verticalCenter
                        size: 48
                        glyph: "rocket"
                        tone: "accent"
                    }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 48 - 16 - perfChoice.width - 16
                        spacing: 3
                        Text {
                            text: qsTr("Performance")
                            color: theme.c.text
                            font.family: "Inter"
                            font.pixelSize: 16
                            font.weight: Font.Bold
                        }
                        Text {
                            width: parent.width
                            text: qsTr("Automatic gives games full speed while they run and saves power the rest of the time.")
                            color: theme.c.textMuted
                            font.family: "Inter"
                            font.pixelSize: 12
                            wrapMode: Text.WordWrap
                        }
                    }
                    Rectangle {
                        id: perfChoice
                        anchors.verticalCenter: parent.verticalCenter
                        width: perfButtons.width + 8
                        height: 42
                        radius: 14
                        color: theme.c.surfaceAlt
                        border.width: 1
                        border.color: theme.c.border
                        Row {
                            id: perfButtons
                            x: 4
                            anchors.verticalCenter: parent.verticalCenter
                            Repeater {
                                model: [
                                    { id: "automatic", label: qsTr("Automatic") },
                                    { id: "everyday", label: qsTr("Everyday") },
                                    { id: "gaming", label: qsTr("Gaming") }
                                ]
                                Rectangle {
                                    id: perfButton
                                    required property var modelData
                                    readonly property bool current: backend.performanceMode === perfButton.modelData.id
                                    width: perfText.implicitWidth + 28
                                    height: 34
                                    radius: 10
                                    color: perfButton.current ? theme.c.accent : perfArea.containsMouse ? theme.c.surfaceHover : "transparent"
                                    Text {
                                        id: perfText
                                        anchors.centerIn: parent
                                        text: perfButton.modelData.label
                                        color: perfButton.current ? theme.c.onAccent : theme.c.textMuted
                                        font.family: "Inter"
                                        font.pixelSize: 12
                                        font.weight: Font.DemiBold
                                    }
                                    MouseArea {
                                        id: perfArea
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: backend.setPerformanceMode(perfButton.modelData.id)
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // The ChoutesOS tools.
            Column {
                width: parent.width
                spacing: 14
                Heading {
                    title: qsTr("ChoutesOS tools")
                    text: qsTr("Everything to keep this computer fast, safe, and yours.")
                }
                Flow {
                    width: parent.width
                    spacing: 16
                    ToolTile {
                        width: (parent.width - 32) / 3
                        icon: "choutes-store"
                        fallback: "store"
                        name: qsTr("Software")
                        text: qsTr("Apps and games from Flathub and the AUR, and every update")
                        onActivated: backend.openApp("store")
                    }
                    ToolTile {
                        width: (parent.width - 32) / 3
                        icon: "choutes-drivers"
                        fallback: "chip"
                        name: qsTr("Drivers")
                        text: qsTr("Graphics, Wi-Fi, printers, and controllers")
                        onActivated: backend.openApp("drivers")
                    }
                    ToolTile {
                        width: (parent.width - 32) / 3
                        icon: "choutes-cleaner"
                        fallback: "broom"
                        name: qsTr("Cleaner")
                        text: qsTr("Free up space from caches and old packages")
                        onActivated: backend.openApp("cleaner")
                    }
                    ToolTile {
                        width: (parent.width - 32) / 3
                        icon: "systemsettings"
                        fallback: "settings"
                        name: qsTr("System Settings")
                        text: qsTr("Display, sound, network, printers, and more")
                        onActivated: backend.launch("systemsettings")
                    }
                    ToolTile {
                        width: (parent.width - 32) / 3
                        icon: "choutes-windows-apps"
                        fallback: "apps"
                        name: qsTr("Windows Programs")
                        text: qsTr("Open a .exe file with a double click; Wine is ready")
                        onActivated: backend.openUrl("https://help.choutes.com")
                    }
                    ToolTile {
                        width: (parent.width - 32) / 3
                        icon: "io.missioncenter.MissionCenter"
                        fallback: "apps"
                        name: qsTr("Task Manager")
                        text: qsTr("What runs now, and how busy the processor, memory, and graphics are")
                        onActivated: backend.launch("choutes-task-manager")
                    }
                    ToolTile {
                        width: (parent.width - 32) / 3
                        icon: "choutes-game-center"
                        fallback: "gamepad"
                        name: qsTr("Game Center")
                        text: qsTr("Your games and launchers, Proton, and the performance overlay")
                        onActivated: backend.openApp("games")
                    }
                    ToolTile {
                        width: (parent.width - 32) / 3
                        icon: "choutes-restore-points"
                        fallback: "history"
                        name: qsTr("Restore Points")
                        text: qsTr("Go back to how the system was before a change")
                        onActivated: backend.openApp("restore")
                    }
                    ToolTile {
                        width: (parent.width - 32) / 3
                        icon: "choutes-system-health"
                        fallback: "heart"
                        name: qsTr("System Health")
                        text: qsTr("Memory, temperature, disks, and what slows the computer")
                        onActivated: backend.openApp("health")
                    }
                    ToolTile {
                        width: (parent.width - 32) / 3
                        icon: "choutes-kernel-manager"
                        fallback: "kernel"
                        name: qsTr("Kernel Manager")
                        text: qsTr("The ChoutesOS kernel or the LTS kernel")
                        onActivated: backend.openApp("kernel")
                    }
                }
            }

            // The apps and games of this computer.
            Column {
                width: parent.width
                spacing: 14
                visible: root.applications.length > 0
                Heading {
                    title: qsTr("Apps and games")
                    text: qsTr("Ready on this computer. Click to open.")
                }
                Flow {
                    width: parent.width
                    spacing: 12
                    Repeater {
                        model: root.applications
                        Rectangle {
                            id: appTile
                            required property var modelData
                            width: 132
                            height: 132
                            radius: 18
                            color: appArea.containsMouse ? theme.c.surfaceHover : theme.c.surface
                            border.width: 1
                            border.color: appArea.containsMouse ? theme.c.accentSoftBorder : theme.c.border
                            Kirigami.Icon {
                                anchors.horizontalCenter: parent.horizontalCenter
                                y: 20
                                width: 56
                                height: 56
                                source: appTile.modelData.icon
                                fallback: "application-x-executable"
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                y: 88
                                width: parent.width - 16
                                horizontalAlignment: Text.AlignHCenter
                                text: appTile.modelData.name
                                color: theme.c.text
                                font.family: "Inter"
                                font.pixelSize: 13
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                y: 106
                                width: parent.width - 16
                                horizontalAlignment: Text.AlignHCenter
                                text: appTile.modelData.comment
                                color: theme.c.textFaint
                                font.family: "Inter"
                                font.pixelSize: 10
                                elide: Text.ElideRight
                            }
                            MouseArea {
                                id: appArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: backend.launch(appTile.modelData.id)
                            }
                        }
                    }
                }
            }

            // Sign in by itself.
            Rectangle {
                width: parent.width
                height: signColumn.implicitHeight + 40
                radius: 18
                color: theme.c.surface
                border.width: 1
                border.color: theme.c.border
                Column {
                    id: signColumn
                    x: 20
                    y: 20
                    width: parent.width - 40
                    spacing: 12
                    Heading {
                        title: qsTr("Sign in")
                        text: qsTr("With automatic login, this account opens without the password when the computer starts. The lock screen and the administrator password stay. Use it only on a computer that only you use.")
                    }
                    ChoutesCheck {
                        label: backend.autologinBusy ? qsTr("Changing…") : qsTr("Sign in automatically when the computer starts")
                        checked: backend.autologin
                        onToggled: function (value) { backend.setAutologin(value); }
                    }
                    Text {
                        width: parent.width
                        visible: backend.autologin
                        text: qsTr("Saved passwords (the wallet) may ask for your password once after an automatic login.")
                        color: theme.c.textFaint
                        font.family: "Inter"
                        font.pixelSize: 12
                        wrapMode: Text.WordWrap
                    }
                }
            }

            // Colours.
            Rectangle {
                width: parent.width
                height: lookColumn.implicitHeight + 40
                radius: 18
                color: theme.c.surface
                border.width: 1
                border.color: theme.c.border
                Column {
                    id: lookColumn
                    x: 20
                    y: 20
                    width: parent.width - 40
                    spacing: 14
                    Heading {
                        title: qsTr("Colours")
                        text: qsTr("Dark or light, and the colour of buttons and selections. Changed at once.")
                    }
                    Row {
                        spacing: 12
                        Repeater {
                            model: [{ id: "dark", label: qsTr("Dark"), bg: "#15131F", fg: "#2A2440" },
                                    { id: "light", label: qsTr("Light"), bg: "#F6F3FC", fg: "#FFFFFF" }]
                            Rectangle {
                                id: modeCard
                                required property var modelData
                                readonly property bool current: backend.colourScheme === modeCard.modelData.id
                                width: 150
                                height: 104
                                radius: 14
                                color: theme.c.surfaceAlt
                                border.width: modeCard.current ? 2 : 1
                                border.color: modeCard.current ? theme.c.accent : theme.c.border
                                Rectangle {
                                    x: 10
                                    y: 10
                                    width: parent.width - 20
                                    height: 58
                                    radius: 9
                                    color: modeCard.modelData.bg
                                    Rectangle { x: 8; y: 8; width: 54; height: 42; radius: 6; color: modeCard.modelData.fg }
                                    Rectangle { x: 68; y: 8; width: 54; height: 18; radius: 6; color: "#9660F8" }
                                    Rectangle { x: 68; y: 32; width: 40; height: 18; radius: 6; color: modeCard.modelData.fg }
                                }
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    y: 76
                                    text: modeCard.modelData.label
                                    color: theme.c.text
                                    font.family: "Inter"
                                    font.pixelSize: 13
                                    font.weight: Font.DemiBold
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: backend.setColourScheme(modeCard.modelData.id)
                                }
                            }
                        }
                        Item { width: 12; height: 1 }
                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 10
                            Text {
                                text: qsTr("Accent colour")
                                color: theme.c.textMuted
                                font.family: "Inter"
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                            }
                            Row {
                                spacing: 10
                                Repeater {
                                    model: ["#9660F8", "#3B82F6", "#10B981", "#F59E0B", "#EF4444", "#EC4899", "#14B8A6"]
                                    Rectangle {
                                        id: swatch
                                        required property string modelData
                                        required property int index
                                        readonly property bool current: backend.accentColour.toUpperCase() === swatch.modelData.toUpperCase()
                                        width: 34
                                        height: 34
                                        radius: 17
                                        color: swatch.modelData
                                        border.width: swatch.current ? 3 : 0
                                        border.color: theme.c.text
                                        ChoutesGlyph {
                                            anchors.centerIn: parent
                                            visible: swatch.current
                                            name: "check"
                                            size: 16
                                            lineWidth: 2.6
                                            color: "#FFFFFF"
                                        }
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                if (swatch.index === 0)
                                                    backend.resetLook();
                                                else
                                                    backend.setAccentColour(swatch.modelData);
                                            }
                                        }
                                    }
                                }
                            }
                            Text {
                                text: qsTr("More in System Settings")
                                color: moreLookArea.containsMouse ? theme.c.text : theme.c.accentText
                                font.family: "Inter"
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                                MouseArea {
                                    id: moreLookArea
                                    anchors.fill: parent
                                    anchors.margins: -6
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: backend.openSettings("kcm_lookandfeel")
                                }
                            }
                        }
                    }
                }
            }

            // Keyboard shortcuts: like Windows, or the original ones of KDE.
            Rectangle {
                width: parent.width
                height: keysColumn.implicitHeight + 40
                radius: 18
                color: theme.c.surface
                border.width: 1
                border.color: theme.c.border
                Column {
                    id: keysColumn
                    x: 20
                    y: 20
                    width: parent.width - 40
                    spacing: 16
                    Item {
                        width: parent.width
                        height: keysHead.implicitHeight
                        Heading {
                            id: keysHead
                            width: parent.width - keysChoice.width - 16
                            title: qsTr("Keyboard Shortcuts")
                            text: backend.shortcutsPending ? qsTr("Your choice is set the next time you sign in.")
                                                           : qsTr("The shortcuts you know from Windows work here too.")
                        }
                        Rectangle {
                            id: keysChoice
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            width: keysButtons.width + 8
                            height: 42
                            radius: 14
                            color: theme.c.surfaceAlt
                            border.width: 1
                            border.color: theme.c.border
                            Row {
                                id: keysButtons
                                x: 4
                                anchors.verticalCenter: parent.verticalCenter
                                Repeater {
                                    model: [{ id: "choutes", label: qsTr("ChoutesOS") }, { id: "kde", label: qsTr("Original KDE") }]
                                    Rectangle {
                                        id: keysButton
                                        required property var modelData
                                        readonly property bool current: backend.shortcutMode === keysButton.modelData.id
                                        width: keysText.implicitWidth + 28
                                        height: 34
                                        radius: 10
                                        color: keysButton.current ? theme.c.accent : keysArea.containsMouse ? theme.c.surfaceHover : "transparent"
                                        Text {
                                            id: keysText
                                            anchors.centerIn: parent
                                            text: keysButton.modelData.label
                                            color: keysButton.current ? theme.c.onAccent : theme.c.textMuted
                                            font.family: "Inter"
                                            font.pixelSize: 12
                                            font.weight: Font.DemiBold
                                        }
                                        MouseArea {
                                            id: keysArea
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: backend.setShortcutMode(keysButton.modelData.id)
                                        }
                                    }
                                }
                            }
                        }
                    }
                    Flow {
                        width: parent.width
                        spacing: 10
                        visible: backend.shortcutMode === "choutes"
                        Repeater {
                            model: [
                                { keys: ["Win"], text: qsTr("Start menu") },
                                { keys: ["Ctrl", "Shift", "Esc"], text: qsTr("Task Manager") },
                                { keys: ["Win", "E"], text: qsTr("Files") },
                                { keys: ["Win", "S"], text: qsTr("Search and run") },
                                { keys: ["Win", "I"], text: qsTr("Settings") },
                                { keys: ["Win", "L"], text: qsTr("Lock") },
                                { keys: ["Win", "D"], text: qsTr("Show the desktop") },
                                { keys: ["Win", "Tab"], text: qsTr("All windows") },
                                { keys: ["Alt", "Tab"], text: qsTr("Switch windows") },
                                { keys: ["Alt", "F4"], text: qsTr("Close") },
                                { keys: ["Win", "←  →"], text: qsTr("Snap left or right") },
                                { keys: ["Win", "↑"], text: qsTr("Maximize") },
                                { keys: ["Win", "↓"], text: qsTr("Minimize") },
                                { keys: ["Win", "V"], text: qsTr("Clipboard history") },
                                { keys: ["Win", "."], text: qsTr("Emoji") },
                                { keys: ["Win", "Shift", "S"], text: qsTr("Screenshot of an area") },
                                { keys: ["PrtSc"], text: qsTr("Screenshot") },
                                { keys: ["Ctrl", "Alt", "Del"], text: qsTr("Sign out or shut down") }
                            ]
                            Rectangle {
                                id: keyRow
                                required property var modelData
                                width: (keysColumn.width - 20) / 3
                                height: 44
                                radius: 12
                                color: theme.c.surfaceAlt
                                Row {
                                    id: keyCaps
                                    x: 12
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 4
                                    Repeater {
                                        model: keyRow.modelData.keys
                                        Rectangle {
                                            required property string modelData
                                            anchors.verticalCenter: parent.verticalCenter
                                            width: Math.max(26, capText.implicitWidth + 14)
                                            height: 26
                                            radius: 7
                                            color: theme.c.raised
                                            border.width: 1
                                            border.color: theme.c.borderStrong
                                            Text {
                                                id: capText
                                                anchors.centerIn: parent
                                                text: parent.modelData
                                                color: theme.c.text
                                                font.family: "Inter"
                                                font.pixelSize: 11
                                                font.weight: Font.DemiBold
                                            }
                                        }
                                    }
                                }
                                Text {
                                    anchors.left: keyCaps.right
                                    anchors.leftMargin: 10
                                    anchors.right: parent.right
                                    anchors.rightMargin: 10
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: keyRow.modelData.text
                                    color: theme.c.textMuted
                                    font.family: "Inter"
                                    font.pixelSize: 12
                                    elide: Text.ElideRight
                                }
                            }
                        }
                    }
                    Row {
                        visible: backend.shortcutsPending
                        spacing: 10
                        ChoutesButton {
                            label: qsTr("Sign Out Now")
                            glyph: "power"
                            onActivated: backend.signOut()
                        }
                    }
                }
            }

            // Help and the community.
            Column {
                width: parent.width
                spacing: 14
                Heading {
                    title: qsTr("Help and community")
                    text: qsTr("Questions, ideas, or a problem? People of ChoutesOS are there to help.")
                }
                Flow {
                    width: parent.width
                    spacing: 10
                    LinkChip { glyph: "users"; tint: "#5865F2"; label: qsTr("Discord"); url: "https://discord.gg/nYdsKv7Fra" }
                    LinkChip { glyph: "help"; tint: "#9660F8"; label: qsTr("Help"); url: "https://help.choutes.com" }
                    LinkChip { glyph: "globe"; tint: "#2361D6"; label: qsTr("Website"); url: "https://choutes.com" }
                    LinkChip { glyph: "info"; tint: "#16804A"; label: qsTr("Email"); url: "mailto:admin@choutes.com" }
                    LinkChip { glyph: "heart"; tint: "#D62F4B"; label: qsTr("Donate"); url: "https://sociabuzz.com/choutesproject/tribe" }
                }
            }
        }
    }

    // Footer: show at login, and close.
    Rectangle {
        id: footer
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 68
        color: theme.c.sidebar
        Rectangle { width: parent.width; height: 1; color: theme.c.divider }
        ChoutesCheck {
            x: Math.max(32, (parent.width - 1120) / 2)
            anchors.verticalCenter: parent.verticalCenter
            label: qsTr("Show Welcome when I log in")
            checked: backend.showAtLogin
            onToggled: (value) => backend.showAtLogin = value
        }
        ChoutesButton {
            anchors.right: parent.right
            anchors.rightMargin: Math.max(32, (parent.width - 1120) / 2)
            anchors.verticalCenter: parent.verticalCenter
            primary: true
            label: qsTr("Close")
            onActivated: root.close()
        }
    }
}
