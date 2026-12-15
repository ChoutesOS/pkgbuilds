/*
    ChoutesOS Setup: after the update, people who installed 2026.11.14 choose what the computer
    is for (Gaming, Daily Use, or both) and its look (dark or light). Accounts, files, and settings are
    not touched; no new account is made. The look follows the installer: dark, cards with soft borders,
    the ChoutesOS purple. Opened at login after the update until it is done: full screen, above
    every other window, and it cannot be skipped or closed (like the first start of a new computer).
    When it is done, the desktop comes back as it was, and What's New opens.
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import QtQuick.Window
import QtQuick.Controls as Controls

Window {
    id: root
    width: 1100
    height: 760
    minimumWidth: 820
    minimumHeight: 620
    visible: true
    visibility: Window.FullScreen
    flags: Qt.Window | Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint
    color: "#15131F"
    title: qsTr("ChoutesOS Setup")

    // The colours of the installer.
    readonly property color card: "#1A1726"
    readonly property color cardHover: "#221D33"
    readonly property color line: "#2E2843"
    readonly property color text: "#FFFFFF"
    readonly property color muted: "#B4AFC8"
    readonly property color faint: "#8C86A3"
    readonly property color accent: "#9660F8"
    readonly property color accentDeep: "#5B18E5"
    readonly property color soft: "#CDB8FF"

    property int page: 0                 // 0 welcome, 1 usage, 2 look, 3 working, 4 done
    property string profile: backend.currentProfile || "both"
    property string look: "dark"
    Component.onCompleted: look = backend.colourScheme === "light" ? "light" : "dark"
    readonly property bool busy: backend.task === "profile"
    readonly property bool failed: backend.taskResult.indexOf("error: ") === 0
    readonly property var summary: JSON.parse(backend.profileSummary(root.profile))

    onBusyChanged: if (!busy && page === 3) page = 4
    // Only "Go to Desktop" at the end closes it (or "Continue Later" when something went wrong).
    property bool finished: false
    onClosing: (close) => {
        if (!finished) { close.accepted = false; return; }
        backend.openWhatsNew();
    }
    function leave() {
        root.finished = true;
        root.close();
    }

    readonly property var profiles: [
        { id: "gaming", title: qsTr("Gaming"), icon: "choutes-profile-gaming",
          line: qsTr("Steam, game launchers, and the tools that make games run best."),
          items: [qsTr("Steam"), qsTr("Faugus Launcher"), qsTr("ProtonPlus"), qsTr("Prism Launcher"), qsTr("Sober"), qsTr("GameMode, MangoHud, Gamescope")] },
        { id: "daily", title: qsTr("Daily Use"), icon: "choutes-profile-daily",
          line: qsTr("Work, study, browsing, and Windows programs, without the games."),
          items: [qsTr("ONLYOFFICE"), qsTr("Windows App Support"), qsTr("Helium, Showtime, Gwenview"), qsTr("Printing and scanning")] },
        { id: "both", title: qsTr("Both"), icon: "choutes-profile-both",
          line: qsTr("Everything: games and daily work. Nothing is left out."),
          items: [qsTr("Everything of Gaming"), qsTr("Everything of Daily Use")], recommended: true }
    ]

    // Background glow, as in the installer.
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#1B1433" }
            GradientStop { position: 0.6; color: "#15131F" }
        }
    }

    // Steps.
    Row {
        id: steps
        anchors.top: parent.top
        anchors.topMargin: 28
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 10
        Repeater {
            model: [qsTr("Welcome"), qsTr("Usage"), qsTr("Look"), qsTr("Setting up"), qsTr("Done")]
            Rectangle {
                required property int index
                required property string modelData
                height: 32
                width: stepText.implicitWidth + 28
                radius: 16
                color: index === root.page ? root.accent : (index < root.page ? "#2A1F4A" : root.card)
                border.width: 1
                border.color: index === root.page ? root.accent : root.line
                Text {
                    id: stepText
                    anchors.centerIn: parent
                    text: modelData
                    color: index <= root.page ? root.text : root.faint
                    font.family: "Inter"
                    font.pixelSize: 13
                    font.weight: index === root.page ? Font.DemiBold : Font.Normal
                }
            }
        }
    }

    component Button: Rectangle {
        id: btn
        property string label
        property bool primary: false
        property bool active: true
        signal activated()
        width: btnText.implicitWidth + 48
        height: 46
        radius: 12
        opacity: active ? 1 : 0.45
        color: primary ? (hover.hovered ? "#A97BFF" : root.accent) : (hover.hovered ? root.cardHover : root.card)
        border.width: primary ? 0 : 1
        border.color: root.line
        Text {
            id: btnText
            anchors.centerIn: parent
            text: btn.label
            color: root.text
            font.family: "Inter"
            font.pixelSize: 15
            font.weight: Font.DemiBold
        }
        HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
        TapHandler { enabled: btn.active; onTapped: btn.activated() }
    }

    Item {
        id: body
        anchors.top: steps.bottom
        anchors.topMargin: 24
        anchors.bottom: footer.top
        anchors.left: parent.left
        anchors.right: parent.right

        // 0: Welcome back.
        Column {
            visible: root.page === 0
            anchors.centerIn: parent
            width: Math.min(parent.width - 80, 720)
            spacing: 18
            Image {
                anchors.horizontalCenter: parent.horizontalCenter
                source: "file:///usr/share/choutes/logo/choutes-project-lockup-white.svg"
                sourceSize.width: 360
                width: 360
                fillMode: Image.PreserveAspectFit
            }
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: qsTr("Welcome to the new ChoutesOS")
                color: root.text
                font.family: "Inter"
                font.pixelSize: 34
                font.weight: Font.Bold
                wrapMode: Text.WordWrap
            }
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: qsTr("Your computer is up to date. Two short questions make it yours: what you use it for, and how it looks. Your account, files, and settings stay exactly as they are.")
                color: root.muted
                font.family: "Inter"
                font.pixelSize: 16
                lineHeight: 1.35
                wrapMode: Text.WordWrap
            }
        }

        // 1: Usage profile.
        Column {
            visible: root.page === 1
            anchors.centerIn: parent
            width: Math.min(parent.width - 80, 1040)
            spacing: 22
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: qsTr("What do you want to do with this computer?")
                color: root.text
                font.family: "Inter"
                font.pixelSize: 30
                font.weight: Font.Bold
                wrapMode: Text.WordWrap
            }
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: qsTr("ChoutesOS installs what you need and keeps the rest out of your way. This is for the whole computer, for every account.")
                color: root.muted
                font.family: "Inter"
                font.pixelSize: 15
                wrapMode: Text.WordWrap
            }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 18
                Repeater {
                    model: root.profiles
                    Rectangle {
                        id: pcard
                        required property var modelData
                        readonly property bool chosen: root.profile === modelData.id
                        width: Math.min(320, (body.width - 140) / 3)
                        height: 360
                        radius: 20
                        color: chosen ? "#221A3D" : (cardHover.hovered ? root.cardHover : root.card)
                        border.width: chosen ? 2 : 1
                        border.color: chosen ? root.accent : root.line
                        Behavior on border.color { ColorAnimation { duration: 140 } }
                        Column {
                            x: 24
                            y: 24
                            width: parent.width - 48
                            spacing: 12
                            Image {
                                source: "file:///usr/share/icons/hicolor/scalable/apps/" + pcard.modelData.icon + ".svg"
                                sourceSize.width: 160
                                width: 80
                                height: 80
                            }
                            Row {
                                spacing: 10
                                Text {
                                    text: pcard.modelData.title
                                    color: root.text
                                    font.family: "Inter"
                                    font.pixelSize: 22
                                    font.weight: Font.Bold
                                }
                                Rectangle {
                                    visible: pcard.modelData.recommended === true
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: rec.implicitWidth + 16
                                    height: 24
                                    radius: 12
                                    color: "#2A1F4A"
                                    Text { id: rec; anchors.centerIn: parent; text: qsTr("Recommended"); color: root.soft; font.family: "Inter"; font.pixelSize: 12 }
                                }
                            }
                            Text {
                                width: parent.width
                                text: pcard.modelData.line
                                color: root.muted
                                font.family: "Inter"
                                font.pixelSize: 14
                                wrapMode: Text.WordWrap
                            }
                            Repeater {
                                model: pcard.modelData.items
                                Row {
                                    required property string modelData
                                    spacing: 8
                                    Rectangle { width: 6; height: 6; radius: 3; color: root.accent; anchors.verticalCenter: parent.verticalCenter }
                                    Text { text: modelData; color: root.text; font.family: "Inter"; font.pixelSize: 13 }
                                }
                            }
                        }
                        HoverHandler { id: cardHover; cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: root.profile = pcard.modelData.id }
                    }
                }
            }
            // What will change.
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                color: root.faint
                font.family: "Inter"
                font.pixelSize: 13
                wrapMode: Text.WordWrap
                text: {
                    var add = root.summary.install || [], drop = root.summary.remove || [];
                    var parts = [];
                    if (add.length) parts.push(qsTr("Installs: %1").arg(add.join(", ")));
                    if (drop.length) parts.push(qsTr("Removes: %1 (your saves and files stay)").arg(drop.join(", ")));
                    return parts.length ? parts.join("   ·   ") : qsTr("Nothing to install or remove.");
                }
            }
        }

        // 2: Look.
        Column {
            visible: root.page === 2
            anchors.centerIn: parent
            width: Math.min(parent.width - 80, 900)
            spacing: 22
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: qsTr("Choose your look")
                color: root.text
                font.family: "Inter"
                font.pixelSize: 30
                font.weight: Font.Bold
            }
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: qsTr("You can change it later in System Settings > Colors & Themes.")
                color: root.muted
                font.family: "Inter"
                font.pixelSize: 15
            }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 22
                Repeater {
                    model: [{ id: "dark", title: qsTr("Dark"), bg: "#15131F", panel: "#1E1A2C", fg: "#FFFFFF" },
                            { id: "light", title: qsTr("Light"), bg: "#F4F1FA", panel: "#FFFFFF", fg: "#1E1B2A" }]
                    Rectangle {
                        id: lcard
                        required property var modelData
                        readonly property bool chosen: root.look === modelData.id
                        width: 340
                        height: 260
                        radius: 20
                        color: root.card
                        border.width: chosen ? 2 : 1
                        border.color: chosen ? root.accent : root.line
                        Rectangle {
                            x: 20; y: 20
                            width: parent.width - 40
                            height: 170
                            radius: 12
                            color: lcard.modelData.bg
                            Rectangle { x: 16; y: 16; width: 120; height: 80; radius: 10; color: lcard.modelData.panel }
                            Rectangle { x: 150; y: 16; width: 104; height: 80; radius: 10; color: lcard.modelData.panel }
                            Rectangle { x: 16; y: 108; width: 238; height: 14; radius: 7; color: root.accent; opacity: 0.85 }
                            Rectangle { x: 0; y: parent.height - 26; width: parent.width; height: 26; radius: 12; color: lcard.modelData.panel }
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 204
                            text: lcard.modelData.title
                            color: root.text
                            font.family: "Inter"
                            font.pixelSize: 18
                            font.weight: Font.DemiBold
                        }
                        HoverHandler { cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: { root.look = lcard.modelData.id; backend.setColourScheme(lcard.modelData.id); } }
                    }
                }
            }
        }

        // 3: Setting up, with the mascot.
        Column {
            visible: root.page === 3
            anchors.centerIn: parent
            width: Math.min(parent.width - 80, 680)
            spacing: 20
            Item {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 160
                height: 150
                // The mascot: the ">_" of the logo, hopping while it works.
                Rectangle {
                    id: mascot
                    width: 110
                    height: 110
                    radius: 34
                    x: 25
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: "#B05AEA" }
                        GradientStop { position: 1.0; color: "#5B18E5" }
                    }
                    Text {
                        anchors.centerIn: parent
                        text: ">_"
                        color: "#FFFFFF"
                        font.family: "Inter"
                        font.pixelSize: 44
                        font.weight: Font.Bold
                    }
                    SequentialAnimation on y {
                        running: root.page === 3
                        loops: Animation.Infinite
                        NumberAnimation { from: 30; to: 0; duration: 380; easing.type: Easing.OutQuad }
                        NumberAnimation { from: 0; to: 30; duration: 380; easing.type: Easing.InQuad }
                    }
                }
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 144
                    width: 90 - (30 - mascot.y)
                    height: 6
                    radius: 3
                    color: "#000000"
                    opacity: 0.35
                }
            }
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: qsTr("Please wait, we are setting things up for you")
                color: root.text
                font.family: "Inter"
                font.pixelSize: 26
                font.weight: Font.Bold
                wrapMode: Text.WordWrap
            }
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: backend.taskStatus || qsTr("Getting ready…")
                color: root.muted
                font.family: "Inter"
                font.pixelSize: 15
                wrapMode: Text.WordWrap
            }
            Controls.ProgressBar { anchors.horizontalCenter: parent.horizontalCenter; width: 420; indeterminate: true }
        }

        // 4: Done.
        Column {
            visible: root.page === 4
            anchors.centerIn: parent
            width: Math.min(parent.width - 80, 680)
            spacing: 18
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 96
                height: 96
                radius: 48
                color: root.failed ? "#6B3340" : "#1F4D36"
                Text {
                    anchors.centerIn: parent
                    text: root.failed ? "!" : "✓"
                    color: root.failed ? "#FF9AA8" : "#43C57A"
                    font.pixelSize: 46
                    font.weight: Font.Bold
                }
            }
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: root.failed ? qsTr("Not everything could be set up") : qsTr("All set")
                color: root.text
                font.family: "Inter"
                font.pixelSize: 30
                font.weight: Font.Bold
            }
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: root.failed
                      ? qsTr("Your computer works as before. Check the internet connection and try again. If you continue later, this setup opens again at the next login.")
                      : qsTr("Your files, accounts, and settings are all here. Enjoy ChoutesOS.")
                color: root.muted
                font.family: "Inter"
                font.pixelSize: 16
                wrapMode: Text.WordWrap
            }
        }
    }

    // Buttons.
    Rectangle {
        id: footer
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 88
        color: "#120F1B"
        border.width: 1
        border.color: root.line
        Button {
            anchors.left: parent.left
            anchors.leftMargin: 32
            anchors.verticalCenter: parent.verticalCenter
            visible: (root.page > 0 && root.page < 3) || (root.page === 4 && root.failed)
            label: root.page === 4 ? qsTr("Continue Later") : qsTr("Back")
            onActivated: {
                if (root.page === 4) { root.leave(); return; }
                root.page -= 1;
            }
        }
        Button {
            anchors.right: parent.right
            anchors.rightMargin: 32
            anchors.verticalCenter: parent.verticalCenter
            visible: root.page !== 3
            primary: true
            label: root.page === 4 ? (root.failed ? qsTr("Try Again") : qsTr("Go to Desktop"))
                 : (root.page === 2 ? qsTr("Set Up My Computer") : qsTr("Continue"))
            onActivated: {
                if (root.page === 4 && root.failed) { root.page = 3; backend.applyProfile(root.profile); return; }
                if (root.page === 4) { root.leave(); return; }
                if (root.page === 2) { root.page = 3; backend.applyProfile(root.profile); return; }
                root.page += 1;
            }
        }
    }
}
