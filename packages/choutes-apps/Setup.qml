/*
    ChoutesOS Setup: after the update, people who installed 2026.11.14 choose what the computer
    is for (Gaming, Daily Use, or both) and its look (dark or light). Accounts, files, and settings are
    not touched; no new account is made. Since 5.5.14 it is laid out in the ChoutesOS Setup layout: the steps at
    the top, one pane of glass with a picture and the step. Opened at login after the update until it is done: full screen, above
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
    color: "#0B0912"
    title: qsTr("ChoutesOS Setup")

    // The night glass of the ChoutesOS applications (5.5.14): see-through cards on the aurora.
    readonly property color card: "#14FFFFFF"
    readonly property color cardHover: "#1FFFFFFF"
    readonly property color line: "#2EFFFFFF"
    readonly property color text: "#F1F0F4"
    readonly property color muted: "#B5B3BC"
    readonly property color faint: "#97949F"
    readonly property color accent: "#9660F8"
    readonly property color accentDeep: "#8550EA"
    readonly property color soft: "#C4A8FF"
    readonly property color softBg: "#2E9660F8"

    ChoutesBackdrop { dark: true }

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
          items: [qsTr("Steam"), qsTr("Choutes Play"), qsTr("ProtonPlus"), qsTr("Prism Launcher"), qsTr("Sober"), qsTr("GameMode, MangoHud, Gamescope")] },
        { id: "daily", title: qsTr("Daily Use"), icon: "choutes-profile-daily",
          line: qsTr("Work, study, browsing, and Windows programs, without the games."),
          items: [qsTr("ONLYOFFICE"), qsTr("Windows App Support"), qsTr("Helium, Showtime, Gwenview"), qsTr("Printing and scanning")] },
        { id: "both", title: qsTr("Both"), icon: "choutes-profile-both",
          line: qsTr("Everything: games and daily work. Nothing is left out."),
          items: [qsTr("Everything of Gaming"), qsTr("Everything of Daily Use")], recommended: true }
    ]


    readonly property var stepNames: [qsTr("Welcome"), qsTr("Usage"), qsTr("Look"), qsTr("Setting up"), qsTr("Done")]
    readonly property var chosenProfile: {
        for (var i = 0; i < profiles.length; i++) if (profiles[i].id === profile) return profiles[i];
        return profiles[2];
    }

    // The top of Setup: the name on the left, the steps on the right.
    Item {
        id: topBar
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.leftMargin: card.x
        anchors.rightMargin: card.x
        height: 72
        Row {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            spacing: 12
            Image {
                anchors.verticalCenter: parent.verticalCenter
                source: "file://" + backend.dataDir + "/choutes-setup.svg"
                sourceSize.width: 56
                sourceSize.height: 56
                width: 28
                height: 28
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: qsTr("ChoutesOS Setup")
                color: root.text
                font.family: "Inter"
                font.pixelSize: 15
                font.weight: Font.DemiBold
            }
        }
        Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10
            Repeater {
                model: root.stepNames
                Row {
                    required property int index
                    required property string modelData
                    spacing: 10
                    Rectangle {
                        visible: index > 0
                        anchors.verticalCenter: parent.verticalCenter
                        width: 22
                        height: 1
                        color: index <= root.page ? root.accent : root.line
                        Behavior on color { ColorAnimation { duration: 250 } }
                    }
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: index === root.page ? 10 : 7
                        height: width
                        radius: width / 2
                        color: index <= root.page ? root.accent : root.faint
                        Behavior on width { SpringAnimation { spring: theme.glass ? 4 : 30; damping: theme.glass ? 0.3 : 1; epsilon: 0.05 } }
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData
                        color: index === root.page ? root.text : index < root.page ? root.muted : root.faint
                        font.family: "Inter"
                        font.pixelSize: 14
                        font.weight: index === root.page ? Font.DemiBold : Font.Normal
                    }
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
        height: 38
        radius: height / 2
        opacity: active ? 1 : 0.45
        transform: Scale {
            origin.x: btn.width / 2; origin.y: btn.height / 2
            xScale: tap.pressed ? 1.05 : 1; yScale: tap.pressed ? 0.9 : 1
            Behavior on xScale { SpringAnimation { spring: theme.glass ? 5 : 30; damping: theme.glass ? 0.28 : 1; epsilon: 0.002 } }
            Behavior on yScale { SpringAnimation { spring: theme.glass ? 5 : 30; damping: theme.glass ? 0.28 : 1; epsilon: 0.002 } }
        }
        color: primary ? (hover.hovered ? "#A475FA" : root.accent) : (hover.hovered ? root.cardHover : root.card)
        border.width: 1
        border.color: primary ? Qt.lighter(root.accent, 1.25) : root.line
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
        TapHandler { id: tap; enabled: btn.active; onTapped: btn.activated() }
    }

    // One pane of glass, split in two: a picture on the left, the step on the right.
    Rectangle {
        id: card
        x: Math.max(32, (root.width - 1180) / 2)
        anchors.top: topBar.bottom
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 48
        width: root.width - 2 * x
        radius: theme.windows10 ? 0 : 24
        clip: true
        color: root.card
        border.width: 1
        border.color: root.line
        // The rim of rust-glass: brightest at the top.
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: "transparent"
            border.width: 1
            border.color: "#26FFFFFF"
            opacity: 0.8
            gradient: Gradient {
                GradientStop { position: 0; color: "#0FFFFFFF" }
                GradientStop { position: 0.35; color: "#00FFFFFF" }
            }
        }

        // The picture of the step.
        Rectangle {
            id: picture
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: Math.round(parent.width * 0.42)
            color: "#0AFFFFFF"
            Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: root.line }

            Item {
                id: art
                anchors.centerIn: parent
                width: Math.min(parent.width - 64, 360)
                height: 300

                // 0: the ChoutesOS lockup.
                Image {
                    visible: root.page === 0
                    anchors.centerIn: parent
                    source: "file:///usr/share/choutes/logo/choutesos-lockup-white.svg"
                    sourceSize.width: 640
                    width: parent.width
                    fillMode: Image.PreserveAspectFit
                }
                // 1: the use chosen.
                Column {
                    visible: root.page === 1
                    anchors.centerIn: parent
                    spacing: 18
                    Image {
                        anchors.horizontalCenter: parent.horizontalCenter
                        source: "file:///usr/share/icons/hicolor/scalable/apps/" + root.chosenProfile.icon + ".svg"
                        sourceSize.width: 320
                        width: 160
                        height: 160
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root.chosenProfile.title
                        color: root.text
                        font.family: "Inter"
                        font.pixelSize: 22
                        font.weight: Font.DemiBold
                    }
                }
                // 2: the look chosen, as a small desktop.
                Rectangle {
                    visible: root.page === 2
                    anchors.centerIn: parent
                    width: parent.width
                    height: 220
                    radius: theme.windows10 ? 0 : 14
                    color: root.look === "light" ? "#F9F9FB" : "#1B1A1F"
                    border.width: 1
                    border.color: root.line
                    Behavior on color { ColorAnimation { duration: 300 } }
                    readonly property color panel: root.look === "light" ? "#FFFFFF" : "#232228"
                    Rectangle { x: 18; y: 18; width: parent.width * 0.45; height: 110; radius: 10; color: parent.panel }
                    Rectangle { x: parent.width * 0.45 + 30; y: 18; width: parent.width * 0.55 - 48; height: 110; radius: 10; color: parent.panel }
                    Rectangle { x: 18; y: 142; width: parent.width - 36; height: 14; radius: 7; color: root.accent; opacity: 0.85 }
                    Rectangle { x: 0; y: parent.height - 30; width: parent.width; height: 30; radius: 14; color: parent.panel }
                }
                // 3: the mascot, the ">_" of the logo, hopping while it works.
                Item {
                    visible: root.page === 3
                    anchors.centerIn: parent
                    width: 160
                    height: 170
                    Rectangle {
                        id: mascot
                        width: 120
                        height: 120
                        radius: theme.windows10 ? 0 : 24
                        x: 20
                        color: root.softBg
                        border.width: 1
                        border.color: "#669660F8"
                        Text {
                            anchors.centerIn: parent
                            text: ">_"
                            color: root.soft
                            font.family: "Inter"
                            font.pixelSize: 48
                            font.weight: Font.Bold
                        }
                        SequentialAnimation on y {
                            running: root.page === 3
                            loops: Animation.Infinite
                            NumberAnimation { from: 34; to: 0; duration: 380; easing.type: Easing.OutQuad }
                            NumberAnimation { from: 0; to: 34; duration: 380; easing.type: Easing.InQuad }
                        }
                    }
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 162
                        width: 96 - (34 - mascot.y)
                        height: 6
                        radius: 3
                        color: "#000000"
                        opacity: 0.35
                    }
                }
                // 4: done, the ring and check.
                Rectangle {
                    visible: root.page === 4
                    anchors.centerIn: parent
                    width: 156
                    height: 156
                    radius: theme.windows10 ? 0 : 78
                    color: "#14FFFFFF"
                    border.width: 3
                    border.color: root.failed ? "#FF9AA8" : "#D9D6E0"
                    scale: root.page === 4 ? 1 : 0.6
                    Behavior on scale { SpringAnimation { spring: theme.glass ? 3.5 : 30; damping: theme.glass ? 0.3 : 1; epsilon: 0.002 } }
                    ChoutesGlyph {
                        visible: !root.failed
                        anchors.centerIn: parent
                        name: "check"
                        size: 72
                        lineWidth: 4
                        color: root.soft
                    }
                    Text {
                        visible: root.failed
                        anchors.centerIn: parent
                        text: "!"
                        color: "#FF9AA8"
                        font.family: "Inter"
                        font.pixelSize: 64
                        font.weight: Font.Bold
                    }
                }
            }
        }

        // The step.
        Item {
            id: body
            anchors.left: picture.right
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.margins: 48

            // Each step comes in from the right, as the panes of rust-glass.
            Item {
                id: stepPane
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.bottom: buttons.top
                anchors.bottomMargin: 20
                transform: Translate { id: stepShift }
                ParallelAnimation {
                    id: stepIn
                    NumberAnimation { target: stepPane; property: "opacity"; from: 0; to: 1; duration: 260; easing.type: Easing.OutQuint }
                    NumberAnimation { target: stepShift; property: "x"; from: 28; to: 0; duration: 420; easing.type: Easing.OutBack; easing.overshoot: 1.2 }
                }
                Connections {
                    target: root
                    function onPageChanged() { stepIn.restart(); }
                }

                Column {
                    id: stepText
                    width: parent.width
                    spacing: 10
                    Text {
                        width: parent.width
                        text: [qsTr("Welcome to the new ChoutesOS"),
                               qsTr("What do you want to do with this computer?"),
                               qsTr("Choose your look"),
                               qsTr("Please wait, we are setting things up for you"),
                               root.failed ? qsTr("Not everything could be set up") : qsTr("All set")][root.page]
                        color: root.text
                        font.family: "Inter Display"
                        font.pixelSize: 30
                        font.weight: Font.DemiBold
                        wrapMode: Text.WordWrap
                    }
                    Text {
                        width: parent.width
                        text: [qsTr("Your computer is up to date. Two short questions make it yours: what you use it for, and how it looks. Your account, files, and settings stay exactly as they are."),
                               qsTr("ChoutesOS installs what you need and keeps the rest out of your way. This is for the whole computer, for every account."),
                               qsTr("You can change it later in System Settings > Colors & Themes."),
                               backend.taskStatus || qsTr("Getting ready…"),
                               root.failed
                                   ? qsTr("Your computer works as before. Check the internet connection and try again. If you continue later, this setup opens again at the next login.")
                                   : qsTr("Your files, accounts, and settings are all here. Enjoy ChoutesOS.")][root.page]
                        color: root.muted
                        font.family: "Inter"
                        font.pixelSize: 15
                        lineHeight: 1.3
                        wrapMode: Text.WordWrap
                    }
                }

                // 1: the uses, one row each.
                Column {
                    visible: root.page === 1
                    anchors.top: stepText.bottom
                    anchors.topMargin: 24
                    width: parent.width
                    spacing: 10
                    Repeater {
                        model: root.profiles
                        Rectangle {
                            id: prow
                            required property var modelData
                            readonly property bool chosen: root.profile === modelData.id
                            width: parent.width
                            height: 84
                            radius: theme.windows10 ? 0 : 16
                            color: chosen ? root.softBg : (rowHover.hovered ? root.cardHover : root.card)
                            border.width: 1
                            border.color: chosen ? root.accent : root.line
                            Behavior on color { ColorAnimation { duration: 140 } }
                            Image {
                                x: 16
                                anchors.verticalCenter: parent.verticalCenter
                                source: "file:///usr/share/icons/hicolor/scalable/apps/" + prow.modelData.icon + ".svg"
                                sourceSize.width: 96
                                width: 48
                                height: 48
                            }
                            Column {
                                x: 80
                                width: parent.width - 80 - 56
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 4
                                Row {
                                    spacing: 10
                                    Text {
                                        text: prow.modelData.title
                                        color: root.text
                                        font.family: "Inter"
                                        font.pixelSize: 16
                                        font.weight: Font.DemiBold
                                    }
                                    Rectangle {
                                        visible: prow.modelData.recommended === true
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: rec.implicitWidth + 16
                                        height: 22
                                        radius: theme.windows10 ? 0 : 11
                                        color: root.softBg
                                        Text { id: rec; anchors.centerIn: parent; text: qsTr("Recommended"); color: root.soft; font.family: "Inter"; font.pixelSize: 12 }
                                    }
                                }
                                Text {
                                    width: parent.width
                                    text: prow.modelData.line
                                    color: root.muted
                                    font.family: "Inter"
                                    font.pixelSize: 13
                                    elide: Text.ElideRight
                                }
                                Text {
                                    width: parent.width
                                    text: prow.modelData.items.join(" · ")
                                    color: root.faint
                                    font.family: "Inter"
                                    font.pixelSize: 12
                                    elide: Text.ElideRight
                                }
                            }
                            // The choice: a ring that fills.
                            Rectangle {
                                anchors.right: parent.right
                                anchors.rightMargin: 20
                                anchors.verticalCenter: parent.verticalCenter
                                width: 20
                                height: 20
                                radius: theme.windows10 ? 0 : 10
                                color: "transparent"
                                border.width: 2
                                border.color: prow.chosen ? root.accent : root.faint
                                Rectangle {
                                    anchors.centerIn: parent
                                    width: prow.chosen ? 10 : 0
                                    height: width
                                    radius: width / 2
                                    color: root.accent
                                    Behavior on width { SpringAnimation { spring: theme.glass ? 5 : 30; damping: theme.glass ? 0.3 : 1; epsilon: 0.05 } }
                                }
                            }
                            HoverHandler { id: rowHover; cursorShape: Qt.PointingHandCursor }
                            TapHandler { onTapped: root.profile = prow.modelData.id }
                        }
                    }
                    // What will change.
                    Text {
                        width: parent.width
                        topPadding: 6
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

                // 2: dark or light.
                Column {
                    visible: root.page === 2
                    anchors.top: stepText.bottom
                    anchors.topMargin: 24
                    width: parent.width
                    spacing: 10
                    Repeater {
                        model: [{ id: "dark", title: qsTr("Dark"), line: qsTr("Easy on the eyes, the look of ChoutesOS."), bg: "#1B1A1F", panel: "#232228" },
                                { id: "light", title: qsTr("Light"), line: qsTr("Bright and clear, for well-lit rooms."), bg: "#F9F9FB", panel: "#FFFFFF" }]
                        Rectangle {
                            id: lrow
                            required property var modelData
                            readonly property bool chosen: root.look === modelData.id
                            width: parent.width
                            height: 76
                            radius: theme.windows10 ? 0 : 16
                            color: chosen ? root.softBg : (lookHover.hovered ? root.cardHover : root.card)
                            border.width: 1
                            border.color: chosen ? root.accent : root.line
                            Behavior on color { ColorAnimation { duration: 140 } }
                            Rectangle {
                                x: 16
                                anchors.verticalCenter: parent.verticalCenter
                                width: 64
                                height: 44
                                radius: 8
                                color: lrow.modelData.bg
                                border.width: 1
                                border.color: root.line
                                Rectangle { x: 6; y: 6; width: 24; height: 18; radius: 4; color: lrow.modelData.panel }
                                Rectangle { x: 34; y: 6; width: 24; height: 18; radius: 4; color: lrow.modelData.panel }
                                Rectangle { x: 6; y: 30; width: 52; height: 5; radius: 2.5; color: root.accent }
                            }
                            Column {
                                x: 96
                                width: parent.width - 96 - 56
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 3
                                Text { text: lrow.modelData.title; color: root.text; font.family: "Inter"; font.pixelSize: 16; font.weight: Font.DemiBold }
                                Text { width: parent.width; text: lrow.modelData.line; color: root.muted; font.family: "Inter"; font.pixelSize: 13; elide: Text.ElideRight }
                            }
                            Rectangle {
                                anchors.right: parent.right
                                anchors.rightMargin: 20
                                anchors.verticalCenter: parent.verticalCenter
                                width: 20
                                height: 20
                                radius: theme.windows10 ? 0 : 10
                                color: "transparent"
                                border.width: 2
                                border.color: lrow.chosen ? root.accent : root.faint
                                Rectangle {
                                    anchors.centerIn: parent
                                    width: lrow.chosen ? 10 : 0
                                    height: width
                                    radius: width / 2
                                    color: root.accent
                                    Behavior on width { SpringAnimation { spring: theme.glass ? 5 : 30; damping: theme.glass ? 0.3 : 1; epsilon: 0.05 } }
                                }
                            }
                            HoverHandler { id: lookHover; cursorShape: Qt.PointingHandCursor }
                            TapHandler { onTapped: { root.look = lrow.modelData.id; backend.setColourScheme(lrow.modelData.id); } }
                        }
                    }
                }

                // 3: working.
                Controls.ProgressBar {
                    visible: root.page === 3
                    anchors.top: stepText.bottom
                    anchors.topMargin: 28
                    width: Math.min(parent.width, 420)
                    indeterminate: true
                }
            }

            // The buttons, at the bottom of the step.
            Item {
                id: buttons
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: 40
                Button {
                    anchors.left: parent.left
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
    }
}
