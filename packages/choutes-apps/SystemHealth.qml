/*
    System Health: a check-up of the computer in plain words, not a monitor (System Monitor and the
    Task Manager show what runs now). Every check says what it found, why it matters, and what
    helps: disks, updates, background services, programs that stopped, error messages, kernel,
    restore points, memory, temperature, battery, clock, internet, firmware, and the start. What
    needs attention comes first. Nothing is changed without a question first, and no program is
    ended here. Also: programs that start with the desktop, and safe settings for slow computers.
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import QtQuick.Window
import QtQuick.Controls as Controls

Window {
    id: root
    width: 1000
    height: 760
    minimumWidth: 800
    minimumHeight: 580
    visible: true
    color: theme.c.bg
    title: qsTr("System Health")

    ChoutesBackdrop { }

    readonly property var info: JSON.parse(backend.healthInfo || "{}")
    readonly property bool loaded: info.checks !== undefined
    readonly property var checks: info.checks || []
    readonly property var attention: checks.filter(function (c) { return c.state === "problem" || c.state === "warning"; })
    readonly property var fine: checks.filter(function (c) { return c.state === "good" || c.state === "info"; })
    readonly property bool working: backend.task === "health"
    property bool checking: false
    // The check whose action waits for "Yes" (its id), and the checks shown with their details.
    property string asking: ""
    property bool showFine: false

    Component.onCompleted: { root.checking = true; backend.refreshHealth(); }
    Connections {
        target: backend
        function onExtraChanged() { root.checking = false; }
    }
    function again() {
        root.checking = true;
        root.asking = "";
        backend.refreshHealth();
    }
    function tone(state) {
        return state === "problem" ? "danger" : state === "warning" ? "warning" : state === "good" ? "success" : "neutral";
    }
    function verdict() {
        if (!root.loaded)
            return qsTr("Checking your computer…");
        if ((root.info.problems || 0) > 0)
            return qsTr("%n thing(s) need care", "", root.info.problems + (root.info.warnings || 0));
        if ((root.info.warnings || 0) > 0)
            return qsTr("%n thing(s) need attention", "", root.info.warnings);
        return qsTr("Your computer is healthy");
    }

    component Section: Rectangle {
        width: parent ? parent.width : 0
        radius: 18
        color: theme.c.surface
        border.width: 1
        border.color: theme.c.border
    }
    component SectionHead: Column {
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

    // One check: what was found, why it matters, and what helps (asked first when it changes something).
    component CheckCard: Rectangle {
        id: card
        required property var modelData
        // The window (inline components do not see its ids).
        property var host
        readonly property bool asked: !!card.host && card.host.asking === card.modelData.id
        readonly property var act: card.modelData.action || ({})
        width: parent ? parent.width : 0
        height: cardCol.implicitHeight + 32
        radius: 16
        color: theme.c.surface
        border.width: card.asked ? 2 : 1
        border.color: card.asked ? theme.c.accent : card.modelData.state === "problem" ? theme.c.dangerBorder
                    : card.modelData.state === "warning" ? theme.c.warningBorder : theme.c.border
        ChoutesIconTile {
            id: cardIcon
            x: 18
            y: 16
            size: 44
            glyph: card.modelData.glyph || "info"
            tone: card.host ? card.host.tone(card.modelData.state) : "neutral"
        }
        Column {
            id: cardCol
            anchors.left: cardIcon.right
            anchors.leftMargin: 14
            anchors.right: cardButton.visible ? cardButton.left : parent.right
            anchors.rightMargin: 16
            y: 16
            spacing: 5
            Row {
                spacing: 8
                Text {
                    text: card.modelData.title
                    color: theme.c.text
                    font.family: "Inter"
                    font.pixelSize: 15
                    font.weight: Font.DemiBold
                }
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    height: 20
                    width: badge.implicitWidth + 16
                    radius: 10
                    color: card.modelData.state === "problem" ? theme.c.dangerSoft : card.modelData.state === "warning" ? theme.c.warningSoft
                         : card.modelData.state === "good" ? theme.c.successSoft : theme.c.surfaceAlt
                    Text {
                        id: badge
                        anchors.centerIn: parent
                        text: card.modelData.state === "problem" ? qsTr("Needs care") : card.modelData.state === "warning" ? qsTr("Attention")
                            : card.modelData.state === "good" ? qsTr("Good") : qsTr("Note")
                        color: card.modelData.state === "problem" ? theme.c.dangerText : card.modelData.state === "warning" ? theme.c.warningText
                             : card.modelData.state === "good" ? theme.c.successText : theme.c.textMuted
                        font.family: "Inter"
                        font.pixelSize: 11
                        font.weight: Font.DemiBold
                    }
                }
            }
            Text {
                width: parent.width
                text: card.modelData.text
                color: theme.c.textMuted
                font.family: "Inter"
                font.pixelSize: 13
                wrapMode: Text.WordWrap
            }
            Repeater {
                model: card.modelData.state === "good" ? [] : (card.modelData.details || [])
                Text {
                    required property string modelData
                    width: cardCol.width
                    text: "•  " + modelData
                    color: theme.c.textFaint
                    font.family: "JetBrains Mono"
                    font.pixelSize: 11
                    elide: Text.ElideRight
                }
            }
            // The question before anything is changed.
            Column {
                visible: card.asked
                width: parent.width
                spacing: 10
                topPadding: 6
                Text {
                    width: parent.width
                    text: card.act.confirm || ""
                    color: theme.c.text
                    font.family: "Inter"
                    font.pixelSize: 13
                    wrapMode: Text.WordWrap
                }
                Row {
                    spacing: 10
                    ChoutesButton {
                        primary: true
                        label: card.act.label || qsTr("Yes")
                        active: backend.task === ""
                        onActivated: {
                            card.host.asking = "";
                            backend.healthAction(card.act.id);
                        }
                    }
                    ChoutesButton {
                        label: qsTr("Cancel")
                        onActivated: card.host.asking = ""
                    }
                }
            }
        }
        ChoutesButton {
            id: cardButton
            visible: !!card.act.id && !card.asked
            anchors.right: parent.right
            anchors.rightMargin: 16
            y: 20
            compact: true
            label: card.act.label || ""
            active: backend.task === "" || (card.act.confirm || "") === ""
            onActivated: {
                if ((card.act.confirm || "") !== "")
                    card.host.asking = card.modelData.id;
                else
                    backend.healthAction(card.act.id);
            }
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
            spacing: 16

            // Pack 283: the settings of this application, at the top right as in Software.
            Item {
                width: parent.width
                height: 40
                ChoutesSettingsButton {
                    anchors.right: parent.right
                    appTitle: qsTr("System Health")
                }
            }

            // The result of the check-up: a score and what it means.
            Rectangle {
                width: parent.width
                height: 184
                radius: 24
                clip: true
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: "#0F5132" }
                    GradientStop { position: 1.0; color: "#14866D" }
                }
                Rectangle { x: parent.width - 240; y: -110; width: 320; height: 320; radius: 160; color: "#FFFFFF"; opacity: 0.06 }
                // The stick figure: happy when all is well, at work when something needs care.
                ChoutesMascot {
                    id: heroMascot
                    anchors.right: parent.right
                    anchors.rightMargin: 24
                    anchors.verticalCenter: parent.verticalCenter
                    visible: content.width >= 760
                    scene: !root.loaded ? "explorer" : (root.info.score || 0) >= 90 ? "party" : "repair"
                    size: 140
                }
                Item {
                    id: ring
                    x: 30
                    anchors.verticalCenter: parent.verticalCenter
                    width: 124
                    height: 124
                    readonly property real level: root.loaded ? (root.info.score || 0) / 100 : 0
                    Canvas {
                        id: ringCanvas
                        anchors.fill: parent
                        property real level: ring.level
                        Behavior on level { NumberAnimation { duration: 700; easing.type: Easing.OutCubic } }
                        onLevelChanged: requestPaint()
                        onPaint: {
                            var c = getContext("2d");
                            c.reset();
                            c.lineWidth = 12;
                            c.lineCap = "round";
                            c.strokeStyle = "rgba(255,255,255,0.18)";
                            c.beginPath();
                            c.arc(width / 2, height / 2, width / 2 - 8, 0, 2 * Math.PI);
                            c.stroke();
                            if (level > 0) {
                                c.strokeStyle = level >= 0.9 ? "#A7F3D0" : level >= 0.7 ? "#FDE68A" : "#FCA5A5";
                                c.beginPath();
                                c.arc(width / 2, height / 2, width / 2 - 8, -Math.PI / 2, -Math.PI / 2 + 2 * Math.PI * level);
                                c.stroke();
                            }
                        }
                    }
                    Column {
                        anchors.centerIn: parent
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: root.loaded ? String(root.info.score || 0) : "…"
                            color: "#FFFFFF"
                            font.family: "Inter"
                            font.pixelSize: 34
                            font.weight: Font.Bold
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: qsTr("of 100")
                            color: "#D1FAE5"
                            font.family: "Inter"
                            font.pixelSize: 11
                        }
                    }
                }
                Column {
                    anchors.left: ring.right
                    anchors.leftMargin: 26
                    anchors.right: parent.right
                    anchors.rightMargin: 28 + (heroMascot.visible ? heroMascot.width + 20 : 0)
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 8
                    Text {
                        width: parent.width
                        text: root.verdict()
                        color: "#FFFFFF"
                        font.family: "Inter"
                        font.pixelSize: 26
                        font.weight: Font.Bold
                        wrapMode: Text.WordWrap
                    }
                    Text {
                        width: parent.width
                        text: root.checking ? qsTr("Looking at the disks, updates, services, error messages, and more…")
                              : root.loaded ? qsTr("%1 checks at %2. What needs attention is first, with what helps.").arg(root.checks.length).arg(root.info.checkedAt || "")
                              : ""
                        color: "#D1FAE5"
                        font.family: "Inter"
                        font.pixelSize: 13
                        wrapMode: Text.WordWrap
                    }
                    Row {
                        spacing: 10
                        ChoutesButton {
                            primary: true
                            glyph: "refresh"
                            label: root.checking ? qsTr("Checking…") : qsTr("Check again")
                            active: !root.checking
                            onActivated: root.again()
                        }
                        ChoutesButton {
                            glyph: "info"
                            label: qsTr("Copy report")
                            active: root.loaded
                            onActivated: backend.healthAction("copy:report")
                        }
                    }
                }
            }

            // A task of a check (the clock, a service) and its result, or "Copied".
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
                }
            }

            Text {
                visible: root.loaded && root.attention.length > 0
                text: qsTr("Needs attention")
                color: theme.c.text
                font.family: "Inter"
                font.pixelSize: 17
                font.weight: Font.Bold
            }
            Repeater {
                model: root.attention
                CheckCard { host: root }
            }

            // Everything that is fine: one line each; the full cards when opened.
            Section {
                visible: root.loaded && root.fine.length > 0
                height: visible ? fineCol.implicitHeight + 36 : 0
                Column {
                    id: fineCol
                    x: 20
                    y: 18
                    width: parent.width - 40
                    spacing: 10
                    Row {
                        width: parent.width
                        spacing: 12
                        SectionHead {
                            width: parent.width - fineButton.width - 12
                            title: root.attention.length > 0 ? qsTr("In good shape") : qsTr("Everything is in good shape")
                            text: qsTr("%n check(s) found nothing to do.", "", root.fine.length)
                        }
                        ChoutesButton {
                            id: fineButton
                            compact: true
                            label: root.showFine ? qsTr("Less") : qsTr("Details")
                            onActivated: root.showFine = !root.showFine
                        }
                    }
                    Flow {
                        visible: !root.showFine
                        width: parent.width
                        spacing: 8
                        Repeater {
                            model: root.fine
                            Rectangle {
                                id: chip
                                required property var modelData
                                height: 32
                                width: chipRow.implicitWidth + 24
                                radius: 16
                                color: chip.modelData.state === "good" ? theme.c.successSoft : theme.c.surfaceAlt
                                border.width: 1
                                border.color: chip.modelData.state === "good" ? theme.c.successBorder : theme.c.border
                                Row {
                                    id: chipRow
                                    anchors.centerIn: parent
                                    spacing: 6
                                    ChoutesGlyph {
                                        anchors.verticalCenter: parent.verticalCenter
                                        size: 15
                                        name: chip.modelData.state === "good" ? "check" : "info"
                                        color: chip.modelData.state === "good" ? theme.c.successText : theme.c.textMuted
                                    }
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: chip.modelData.title
                                        color: chip.modelData.state === "good" ? theme.c.successText : theme.c.textMuted
                                        font.family: "Inter"
                                        font.pixelSize: 12
                                        font.weight: Font.DemiBold
                                    }
                                }
                            }
                        }
                    }
                }
            }
            Repeater {
                model: root.showFine ? root.fine : []
                CheckCard { host: root }
            }

            // Programs that start with the desktop.
            Section {
                height: autoCol.implicitHeight + 36
                Column {
                    id: autoCol
                    x: 20
                    y: 18
                    width: parent.width - 40
                    spacing: 4
                    SectionHead {
                        title: qsTr("Start with the desktop")
                        text: qsTr("Fewer programs here make the desktop ready sooner. ChoutesOS and KDE parts are not shown.")
                    }
                    Repeater {
                        model: root.info.autostart || []
                        ChoutesCheck {
                            required property var modelData
                            label: modelData.name
                            checked: modelData.enabled
                            onToggled: function (value) { backend.setAutostart(modelData.file, value); }
                        }
                    }
                    Text {
                        visible: (root.info.autostart || []).length === 0
                        text: qsTr("No other programs start with the desktop.")
                        color: theme.c.textFaint
                        font.family: "Inter"
                        font.pixelSize: 12
                    }
                }
            }

            // Safe settings for slower computers.
            Section {
                height: fastCol.implicitHeight + 36
                Column {
                    id: fastCol
                    x: 20
                    y: 18
                    width: parent.width - 40
                    spacing: 8
                    SectionHead {
                        title: qsTr("Faster on older computers")
                        text: qsTr("Safe to change at any time, and back again.")
                    }
                    ChoutesCheck {
                        label: qsTr("Shorter animations")
                        checked: !!root.info.reduceAnimations
                        onToggled: function (value) { backend.setReduceAnimations(value); }
                    }
                    ChoutesCheck {
                        visible: !!root.info.indexingAvailable
                        label: qsTr("Search inside files (file indexing)")
                        checked: !!root.info.indexing
                        onToggled: function (value) { backend.setSearchIndexing(value); }
                    }
                    Row {
                        spacing: 10
                        ChoutesButton {
                            compact: true
                            glyph: "broom"
                            label: qsTr("Open Cleaner")
                            onActivated: backend.openApp("cleaner")
                        }
                        ChoutesButton {
                            compact: true
                            glyph: "bolt"
                            label: qsTr("Performance mode in Welcome")
                            onActivated: backend.openApp("welcome")
                        }
                    }
                }
            }
        }
    }
}
