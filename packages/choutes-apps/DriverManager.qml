/*
    Drivers: scans the hardware, shows for every device whether its driver is
    installed, missing, or out of date, and installs or updates drivers, firmware, and processor
    microcode in one click. NVIDIA graphics cards are not supported by ChoutesOS, so no
    NVIDIA driver is offered. Follows the light or dark colours of the system.
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import QtQuick.Window
import QtQuick.Controls as Controls

Window {
    id: root
    width: 980
    height: 720
    minimumWidth: 820
    minimumHeight: 600
    visible: true
    color: theme.c.bg
    title: qsTr("Drivers")

    ChoutesBackdrop { }

    readonly property var devices: backend.devices === "" ? null : JSON.parse(backend.devices)
    readonly property bool scanning: root.devices === null
    readonly property bool online: backend.driverCheck === "online"
    readonly property bool offline: backend.driverCheck === "offline"
    // Online, but the package repositories did not answer: the installed drivers are shown.
    readonly property bool unreachable: backend.driverCheck === "unreachable"
    // A step of the scan failed or did not finish in time: Try Again, never an endless wait.
    readonly property bool checkFailed: backend.driverCheck === "failed"
    // Offline with no device list at all: the full offline page. With devices, they are shown.
    readonly property bool offlineOnly: root.offline && (root.devices === null || root.devices.length === 0)
    readonly property bool busy: backend.task !== ""
    readonly property bool done: backend.taskResult.indexOf("ok: ") === 0
    readonly property bool failed: backend.taskResult.indexOf("error: ") === 0

    function countState(name) {
        if (!devices) return 0;
        var n = 0;
        for (var i = 0; i < devices.length; i++) if (devices[i].state === name) n++;
        return n;
    }
    readonly property int missingCount: countState("missing")
    readonly property int outdatedCount: countState("outdated")
    readonly property int attentionCount: countState("attention")
    readonly property int okCount: countState("ok")
    readonly property int issueCount: missingCount + outdatedCount
    // The devices by kind, for the header: [{category, glyph, total, missing, outdated}].
    readonly property var hardwareGroups: {
        var groups = [], index = {};
        if (devices) {
            for (var i = 0; i < devices.length; i++) {
                var d = devices[i];
                if (index[d.category] === undefined) {
                    index[d.category] = groups.length;
                    groups.push({ category: d.category, glyph: d.glyph, total: 0, missing: 0, outdated: 0 });
                }
                var g = groups[index[d.category]];
                g.total++;
                if (d.state === "missing") g.missing++;
                if (d.state === "outdated") g.outdated++;
            }
        }
        return groups;
    }
    // Categories by kind of device: one click shows every driver of that kind.
    readonly property var shortcuts: [
        { label: qsTr("Graphics"), glyph: "gpu", term: "category:graphics" },
        { label: qsTr("Wi-Fi"), glyph: "wifi", term: "category:wi-fi" },
        { label: qsTr("Audio"), glyph: "audio", term: "category:audio" },
        { label: qsTr("Printers and scanners"), glyph: "printer", term: "category:printer,scanner" },
        { label: qsTr("Controllers"), glyph: "gamepad", term: "category:controllers" },
        { label: qsTr("Mice, tablets, and more"), glyph: "mouse", term: "category:accessories" },
        { label: qsTr("Cameras"), glyph: "camera", term: "category:camera" }
    ]
    // The words shown for a search: the name of a category instead of its code.
    function searchLabel(term) {
        for (var i = 0; i < shortcuts.length; i++)
            if (shortcuts[i].term === term) return shortcuts[i].label;
        return term;
    }

    // What "Fix all" does: the recommended drivers that can be installed here, and the updates.
    function fixPlan() {
        var install = [], firmware = [], aur = 0;
        if (devices) {
            for (var i = 0; i < devices.length; i++) {
                var d = devices[i];
                if (d.state !== "missing") continue;
                var o = d.options[d.recommendedIndex];
                if (o.aur.length > 0) { aur++; continue; }
                for (var a = 0; a < o.packages.length; a++) if (install.indexOf(o.packages[a]) < 0) install.push(o.packages[a]);
                for (var b = 0; b < o.firmware.length; b++) firmware.push(o.firmware[b]);
            }
        }
        return { install: install, firmware: firmware, aur: aur };
    }
    function fixAll() {
        var p = fixPlan();
        if (p.install.length > 0 || p.firmware.length > 0)
            backend.applyDrivers(p.install.join(" "), "", p.firmware.join(" "));   // also installs all updates
        else if (outdatedCount > 0)
            backend.updateDrivers();
    }
    function installDevice(d) {
        var o = d.options[d.recommendedIndex];
        if (o.aur.length > 0) {
            if (!backend.buildFromAur(o.aur.join(" "))) aurProblem = true;
            return;
        }
        backend.applyDrivers(o.packages.join(" "), "", o.firmware.join(" "));
    }
    property bool aurProblem: false

    // Search: drivers that the user looks for by name (a printer, a controller, graphics).
    readonly property var searchResults: JSON.parse(backend.driverResults || "[]")
    // A kind of device chosen with a shortcut ("category:graphics"), or "" (search by words).
    // Updates (pack 220): only the drivers that are missing or have a newer version.
    property bool onlyUpdates: false
    property string category: ""
    readonly property bool searching: driverSearch.text.trim().length >= 2 || root.category !== ""
    function chooseCategory(term) {
        driverSearchTimer.stop();
        if (root.category === term) {
            root.category = "";
            backend.searchDrivers("");
            return;
        }
        root.category = term;
        driverSearch.text = "";
        driverSearchTimer.stop();
        backend.searchDrivers(term);
    }

    // Choices of the expanded cards: by default the driver in use (or the recommended one).
    property var choices: ({})
    property int revision: 0
    onDevicesChanged: resetChoices()
    function resetChoices() {
        var c = {};
        if (devices) {
            for (var i = 0; i < devices.length; i++) {
                var d = devices[i];
                c[d.id] = d.current >= 0 ? d.current : d.recommendedIndex;
            }
        }
        choices = c;
        revision++;
        updatePending();
    }
    function revertChoices() {
        resetChoices();
    }
    function choose(deviceId, index) {
        choices[deviceId] = index;
        revision++;
        updatePending();
    }
    function plan() {
        var install = [], remove = [], firmware = [];
        if (!devices) return { install: install, remove: remove, firmware: firmware, count: 0 };
        for (var i = 0; i < devices.length; i++) {
            var d = devices[i];
            var sel = choices[d.id];
            if (sel === undefined || sel === d.current || (d.current < 0 && sel === d.recommendedIndex && !d.needsAction)) continue;
            var so = d.options[sel];
            if (so.aur.length > 0) continue;          // built from the AUR, with its own button
            var co = d.current >= 0 ? d.options[d.current] : null;
            for (var a = 0; a < so.packages.length; a++) install.push(so.packages[a]);
            for (var b = 0; b < so.firmware.length; b++) firmware.push(so.firmware[b]);
            if (co)
                for (var k = 0; k < co.remove.length; k++)
                    if (so.packages.indexOf(co.remove[k]) < 0) remove.push(co.remove[k]);
        }
        return { install: install, remove: remove, firmware: firmware,
                 count: install.length + remove.length + firmware.length };
    }
    // Updated whenever a choice changes (not a binding, which would loop through the list).
    property var pending: ({ install: [], remove: [], firmware: [], count: 0 })
    function updatePending() {
        pending = plan();
    }

    // Pack 283: the settings of Drivers, at the top right as in Software.
    ChoutesSettingsButton {
        id: settingsButton
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.topMargin: 16
        anchors.rightMargin: 24
        appTitle: qsTr("Drivers")
    }

    // Header: scan gauge, state, and the main actions -------------------------------------
    Rectangle {
        id: header
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: settingsButton.bottom
        anchors.leftMargin: 24
        anchors.rightMargin: 24
        anchors.topMargin: 12
        height: 184
        radius: 24
        clip: true
        // A blue banner (Drivers), with white text in the dark and in the light colours.
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: "#0F2E73" }
            GradientStop { position: 1.0; color: "#2F6FE4" }
        }

        // Ring: turns while the hardware and the repositories are checked, then shows the result.
        Item {
            id: gauge
            x: 36
            anchors.verticalCenter: parent.verticalCenter
            width: 116
            height: 116
            readonly property color tone: root.scanning || root.online ? theme.c.accent
                                        : root.offline ? "#B9CBF5"
                                        : root.missingCount > 0 ? theme.c.danger
                                        : root.outdatedCount > 0 ? theme.c.warning
                                        : theme.c.success
            onToneChanged: ring.requestPaint()

            Rectangle {
                anchors.centerIn: parent
                width: parent.width - 18
                height: width
                radius: width / 2
                color: "#1B3A86"
                border.width: 1
                border.color: "#3A5BB0"
            }
            Canvas {
                id: ring
                anchors.fill: parent
                property real sweep: root.scanning || root.online ? 0.28 : 1
                Behavior on sweep { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
                onSweepChanged: requestPaint()
                onPaint: {
                    var c = getContext("2d");
                    c.reset();
                    var r = width / 2 - 5;
                    c.lineWidth = 7;
                    c.lineCap = "round";
                    c.strokeStyle = "rgba(255,255,255,0.18)";
                    c.beginPath();
                    c.arc(width / 2, height / 2, r, 0, Math.PI * 2);
                    c.stroke();
                    c.strokeStyle = gauge.tone.toString();
                    c.beginPath();
                    c.arc(width / 2, height / 2, r, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * Math.max(0.01, sweep * 0.999));
                    c.stroke();
                }
                RotationAnimator on rotation {
                    from: 0
                    to: 360
                    duration: 1200
                    loops: Animation.Infinite
                    running: root.scanning || root.online
                }
                Connections {
                    target: theme
                    function onChanged() { ring.requestPaint(); }
                }
            }
            Column {
                anchors.centerIn: parent
                spacing: 0
                visible: !root.scanning
                ChoutesGlyph {
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: root.issueCount === 0
                    name: root.offline ? "wifi" : root.online ? "search" : "check"
                    size: 38
                    lineWidth: 2.4
                    color: gauge.tone
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: root.issueCount > 0
                    text: root.issueCount
                    color: "#FFFFFF"
                    font.family: "Inter"
                    font.pixelSize: 34
                    font.weight: Font.Bold
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: root.issueCount > 0
                    text: root.issueCount === 1 ? qsTr("issue") : qsTr("issues")
                    color: "#DCE7FF"
                    font.family: "Inter"
                    font.pixelSize: 12
                }
            }
            ChoutesGlyph {
                anchors.centerIn: parent
                visible: root.scanning
                name: "search"
                size: 34
                lineWidth: 2.4
                color: "#BFD4FF"
            }
        }

        // The kinds of hardware of this computer, each with its icon and a dot for its state
        // (green: up to date, amber: newer driver, red: driver missing).
        Row {
            id: hardware
            visible: root.width >= 900 && !root.scanning && !root.offline && root.hardwareGroups.length > 0
            anchors.right: actions.left
            anchors.rightMargin: 28
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10
            Repeater {
                model: root.hardwareGroups.slice(0, root.width >= 1080 ? 4 : 3)
                Column {
                    id: group
                    required property var modelData
                    width: 64
                    spacing: 6
                    Item {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 48
                        height: 48
                        ChoutesIconTile {
                            anchors.fill: parent
                            size: 48
                            glyph: group.modelData.glyph
                            tone: "accent"
                        }
                        Rectangle {
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: -3
                            width: 14
                            height: 14
                            radius: 7
                            border.width: 2
                            border.color: "#1B3A86"
                            color: group.modelData.missing > 0 ? theme.c.danger
                                 : group.modelData.outdated > 0 ? theme.c.warning : theme.c.success
                        }
                    }
                    Text {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: group.modelData.category
                        color: "#DCE7FF"
                        font.family: "Inter"
                        font.pixelSize: 11
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }
                }
            }
        }

        Column {
            anchors.left: gauge.right
            anchors.leftMargin: 26
            anchors.right: hardware.visible ? hardware.left : actions.left
            anchors.rightMargin: 24
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8
            Text {
                text: qsTr("Drivers")
                color: "#BFD4FF"
                font.family: "Inter"
                font.pixelSize: 12
                font.weight: Font.Bold
                font.letterSpacing: 1.2
                font.capitalization: Font.AllUppercase
            }
            Text {
                width: parent.width
                text: root.scanning ? qsTr("Getting to know your hardware…")
                      : root.checkFailed ? qsTr("Some checks did not finish")
                      : root.offline ? qsTr("You are offline")
                      : root.unreachable ? qsTr("Could not check for newer drivers")
                      : root.busy ? qsTr("Preparing your drivers…")
                      : root.missingCount > 0 ? qsTr("%n driver(s) to add", "", root.missingCount)
                      : root.outdatedCount > 0 ? qsTr("%n newer driver(s) ready", "", root.outdatedCount)
                      : root.online ? qsTr("Checking for newer drivers…")
                      : qsTr("Everything is running smoothly")
                color: "#FFFFFF"
                font.family: "Inter"
                font.pixelSize: 22
                font.weight: Font.Bold
                wrapMode: Text.WordWrap
                maximumLineCount: 2
                elide: Text.ElideRight
            }
            Text {
                width: parent.width
                text: root.scanning ? qsTr("Looking at the processor, graphics, network, sound, and every other device.")
                      : root.checkFailed ? qsTr("Drivers could not finish checking this computer. Try Again to check once more.")
                      : root.offline ? qsTr("Go online so Drivers can compare your drivers with the latest versions. Search still works with what is installed.")
                      : root.unreachable ? qsTr("The package repositories did not answer. Your installed drivers are shown below; Scan Again tries once more.")
                      : root.online ? qsTr("%n device(s) found. Comparing them with the latest drivers…", "", root.devices.length)
                      : qsTr("%n device(s) checked against the latest drivers. Search below for anything else you need.", "", root.devices.length)
                color: "#DCE7FF"
                font.family: "Inter"
                font.pixelSize: 13
                wrapMode: Text.WordWrap
                maximumLineCount: 2
                elide: Text.ElideRight
            }
            // Counters of the scan.
            Row {
                spacing: 8
                visible: !root.scanning && !root.offlineOnly && !root.checkFailed
                topPadding: 2
                ChoutesBadge { text: qsTr("%1 missing").arg(root.missingCount); tone: root.missingCount > 0 ? "danger" : "neutral" }
                ChoutesBadge { text: qsTr("%1 outdated").arg(root.outdatedCount); tone: root.outdatedCount > 0 ? "warning" : "neutral" }
                ChoutesBadge { text: qsTr("%1 up to date").arg(root.okCount); tone: "success" }
                ChoutesBadge { visible: root.attentionCount > 0; text: qsTr("%1 to check").arg(root.attentionCount); tone: "neutral" }
            }
        }

        Column {
            id: actions
            anchors.right: parent.right
            anchors.rightMargin: 36
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10
            ChoutesButton {
                anchors.right: parent.right
                primary: true
                visible: root.issueCount > 0
                label: root.missingCount > 0 ? qsTr("Fix All") : qsTr("Update All")
                glyph: root.missingCount > 0 ? "bolt" : "download"
                active: !root.busy && !root.scanning
                onActivated: root.fixAll()
            }
            ChoutesButton {
                anchors.right: parent.right
                label: qsTr("Scan Again")
                glyph: "refresh"
                active: !root.busy && !root.scanning && !root.online
                onActivated: backend.scanDrivers()
            }
        }
    }

    // Devices ----------------------------------------------------------------------------
    // Without the internet nothing is checked: a picture, what to do, and Try Again.
    // A scan that failed or did not finish: what happened, and Try Again.
    Item {
        id: failedPanel
        visible: root.checkFailed
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: header.bottom
        anchors.bottom: footer.top
        Column {
            anchors.centerIn: parent
            width: Math.min(parent.width - 64, 520)
            spacing: 14
            ChoutesIconTile {
                anchors.horizontalCenter: parent.horizontalCenter
                size: 88
                glyph: "alert"
                tone: "accent"
            }
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: qsTr("Some checks did not finish")
                color: theme.c.text
                font.family: "Inter"
                font.pixelSize: 20
                font.weight: Font.Bold
                wrapMode: Text.WordWrap
            }
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: qsTr("Your installed drivers keep working. Try Again to check this computer once more.")
                color: theme.c.textMuted
                font.family: "Inter"
                font.pixelSize: 13
                wrapMode: Text.WordWrap
            }
            ChoutesButton {
                anchors.horizontalCenter: parent.horizontalCenter
                primary: true
                label: qsTr("Try Again")
                glyph: "refresh"
                active: !root.busy
                onActivated: backend.scanDrivers()
            }
        }
    }

    Item {
        id: offlinePanel
        visible: root.offlineOnly && !root.checkFailed
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: header.bottom
        anchors.bottom: footer.top
        Column {
            anchors.centerIn: parent
            width: Math.min(parent.width - 64, 520)
            spacing: 14
            ChoutesIconTile {
                anchors.horizontalCenter: parent.horizontalCenter
                size: 88
                glyph: "wifi"
                tone: "accent"
            }
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: qsTr("Connect to the internet to check your drivers")
                color: theme.c.text
                font.family: "Inter"
                font.pixelSize: 20
                font.weight: Font.Bold
                wrapMode: Text.WordWrap
            }
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: qsTr("Missing and newer drivers are found by comparing this computer with the ChoutesOS and Arch repositories. Your installed drivers keep working in the meantime.")
                color: theme.c.textMuted
                font.family: "Inter"
                font.pixelSize: 13
                wrapMode: Text.WordWrap
            }
            ChoutesButton {
                anchors.horizontalCenter: parent.horizontalCenter
                primary: true
                label: qsTr("Try Again")
                glyph: "refresh"
                active: !root.busy
                onActivated: backend.scanDrivers()
            }
        }
    }

    Flickable {
        id: flick
        visible: !root.offlineOnly && !root.checkFailed
        objectName: "page"    // found by the package check
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: header.bottom
        anchors.bottom: footer.top
        contentHeight: searchArea.height + (root.searching ? 0 : (root.scanning ? skeleton.height : list.height)) + 80
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        Controls.ScrollBar.vertical: Controls.ScrollBar { }

        // Search: find a driver by name, a brand, or a kind of device.
        Column {
            id: searchArea
            x: 32
            y: 24
            width: flick.width - 64
            spacing: 12

            Rectangle {
                width: parent.width
                height: 46
                radius: 23
                color: theme.c.surface
                border.width: driverSearch.activeFocus ? 2 : 1
                border.color: driverSearch.activeFocus ? theme.c.accent : theme.c.border
                Behavior on border.color { ColorAnimation { duration: 140 } }
                ChoutesGlyph {
                    id: driverSearchGlyph
                    x: 16
                    anchors.verticalCenter: parent.verticalCenter
                    size: 18
                    name: "search"
                    color: theme.c.textFaint
                }
                TextInput {
                    id: driverSearch
                    anchors.left: driverSearchGlyph.right
                    anchors.leftMargin: 10
                    anchors.right: driverClear.left
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    color: theme.c.text
                    selectionColor: theme.c.accent
                    selectedTextColor: theme.c.onAccent
                    font.family: "Inter"
                    font.pixelSize: 14
                    clip: true
                    maximumLength: 60
                    onTextChanged: {
                        if (text !== "")
                            root.category = "";
                        driverSearchTimer.restart();
                    }
                    onAccepted: { driverSearchTimer.stop(); root.category = ""; backend.searchDrivers(text); }
                    Keys.onEscapePressed: { text = ""; root.category = ""; backend.searchDrivers(""); }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: driverSearch.text === ""
                        text: qsTr("Search for a driver: a printer, a controller, Wi-Fi, Bluetooth…")
                        color: theme.c.textFaint
                        font: driverSearch.font
                    }
                }
                ChoutesGlyph {
                    id: driverClear
                    anchors.right: parent.right
                    anchors.rightMargin: 16
                    anchors.verticalCenter: parent.verticalCenter
                    size: 16
                    name: "close"
                    color: driverClearArea.containsMouse ? theme.c.text : theme.c.textFaint
                    visible: driverSearch.text !== "" || root.category !== ""
                    MouseArea {
                        id: driverClearArea
                        anchors.fill: parent
                        anchors.margins: -8
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            driverSearch.text = "";
                            root.category = "";
                            driverSearchTimer.stop();
                            backend.searchDrivers("");
                        }
                    }
                }
                Timer {
                    id: driverSearchTimer
                    interval: 450
                    // Typing searches by words; a chosen kind of device is not replaced by an empty box.
                    onTriggered: if (root.category === "") backend.searchDrivers(driverSearch.text)
                }
            }

            // Shortcuts: one click shows every driver of a kind of device; a second click closes it.
            Flow {
                width: parent.width
                spacing: 8
                visible: driverSearch.text.trim().length < 2
                // Updates (pack 220): only the drivers that are missing or have a newer version.
                Rectangle {
                    id: updatesChip
                    visible: root.issueCount > 0 || root.onlyUpdates
                    width: updatesRow.implicitWidth + 26
                    height: 36
                    radius: 18
                    color: root.onlyUpdates ? theme.c.accent : updatesArea.containsMouse ? theme.c.accentSoft : theme.c.surface
                    border.width: 1
                    border.color: root.onlyUpdates || updatesArea.containsMouse ? theme.c.accent : theme.c.border
                    Row {
                        id: updatesRow
                        anchors.centerIn: parent
                        spacing: 8
                        ChoutesGlyph {
                            anchors.verticalCenter: parent.verticalCenter
                            size: 16
                            name: "download"
                            color: root.onlyUpdates ? theme.c.onAccent : theme.c.accentText
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: qsTr("Updates (%1)").arg(root.issueCount)
                            color: root.onlyUpdates ? theme.c.onAccent : theme.c.text
                            font.family: "Inter"
                            font.pixelSize: 13
                            font.weight: Font.Medium
                        }
                    }
                    MouseArea {
                        id: updatesArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.onlyUpdates = !root.onlyUpdates;
                            if (root.category !== "") root.chooseCategory(root.category);
                        }
                    }
                }
                Repeater {
                    model: root.shortcuts
                    Rectangle {
                        id: chip
                        required property var modelData
                        readonly property bool current: root.category === chip.modelData.term
                        width: chipRow.implicitWidth + 26
                        height: 36
                        radius: 18
                        color: chip.current ? theme.c.accent : chipArea.containsMouse ? theme.c.accentSoft : theme.c.surface
                        border.width: 1
                        border.color: chip.current || chipArea.containsMouse ? theme.c.accent : theme.c.border
                        Behavior on color { ColorAnimation { duration: 140 } }
                        Behavior on border.color { ColorAnimation { duration: 140 } }
                        Row {
                            id: chipRow
                            anchors.centerIn: parent
                            spacing: 8
                            ChoutesGlyph {
                                anchors.verticalCenter: parent.verticalCenter
                                size: 16
                                name: chip.modelData.glyph
                                color: chip.current ? theme.c.onAccent : theme.c.accentText
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: chip.modelData.label
                                color: chip.current ? theme.c.onAccent : theme.c.text
                                font.family: "Inter"
                                font.pixelSize: 13
                                font.weight: Font.Medium
                            }
                        }
                        MouseArea {
                            id: chipArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.chooseCategory(chip.modelData.term)
                        }
                    }
                }
            }

            Text {
                visible: !root.searching && !root.scanning
                topPadding: 10
                text: qsTr("This computer")
                color: theme.c.textFaint
                font.family: "Inter"
                font.pixelSize: 11
                font.weight: Font.Bold
                font.letterSpacing: 1.2
                font.capitalization: Font.AllUppercase
            }

            // State of the search.
            Text {
                width: parent.width
                visible: root.searching
                text: backend.driverSearching ? qsTr("Searching…")
                    : root.category !== "" && root.searchResults.length > 0
                      ? qsTr("%1: %n driver(s). Click the same button again to go back to this computer.", "", root.searchResults.length).arg(root.searchLabel(root.category))
                    : root.searchResults.length > 0
                      ? qsTr("%n driver(s) for “%1”", "", root.searchResults.length).arg(root.searchLabel(backend.driverSearchTerm))
                      : backend.driverSearchError !== "" ? backend.driverSearchError
                      : root.category !== "" ? qsTr("No driver of the kind %1 is needed or offered here.").arg(root.searchLabel(root.category))
                      : qsTr("No driver found for “%1”. Try the name of the brand or the kind of device, for example “Epson”, “Xbox”, or “Wi-Fi”.").arg(driverSearch.text.trim())
                color: theme.c.textMuted
                font.family: "Inter"
                font.pixelSize: 13
                wrapMode: Text.WordWrap
            }

            Repeater {
                model: root.searching && !backend.driverSearching ? root.searchResults : []
                Rectangle {
                    id: result
                    required property var modelData
                    readonly property var drv: modelData
                    width: searchArea.width
                    height: resultRow.implicitHeight + 28
                    radius: 16
                    color: theme.c.surface
                    border.width: 1
                    border.color: resultHover.hovered ? theme.c.borderStrong : theme.c.border
                    HoverHandler { id: resultHover }
                    Item {
                        id: resultRow
                        x: 18
                        y: 14
                        width: parent.width - 36
                        implicitHeight: Math.max(46, resultText.implicitHeight)
                        ChoutesIconTile {
                            id: resultIcon
                            size: 46
                            glyph: result.drv.glyph
                            tone: result.drv.installed ? "success" : "accent"
                        }
                        Column {
                            id: resultText
                            anchors.left: resultIcon.right
                            anchors.leftMargin: 14
                            anchors.right: resultButton.left
                            anchors.rightMargin: 14
                            spacing: 6
                            Flow {
                                width: parent.width
                                spacing: 8
                                Text {
                                    text: result.drv.title
                                    color: theme.c.text
                                    font.family: "Inter"
                                    font.pixelSize: 15
                                    font.weight: Font.DemiBold
                                }
                                ChoutesBadge { text: result.drv.category; tone: "neutral" }
                                ChoutesBadge { text: result.drv.source === "AUR" ? qsTr("AUR") : qsTr("Arch"); tone: "neutral" }
                                ChoutesBadge { visible: result.drv.size !== ""; text: result.drv.size; tone: "neutral" }
                            }
                            Text {
                                width: parent.width
                                text: result.drv.detail
                                color: theme.c.textMuted
                                font.family: "Inter"
                                font.pixelSize: 12
                                wrapMode: Text.WordWrap
                            }
                            Text {
                                width: parent.width
                                text: (result.drv.packages.concat(result.drv.aur)).join(", ")
                                color: theme.c.textFaint
                                font.family: "JetBrains Mono"
                                font.pixelSize: 11
                                elide: Text.ElideRight
                            }
                        }
                        ChoutesBadge {
                            anchors.right: parent.right
                            anchors.verticalCenter: resultIcon.verticalCenter
                            visible: result.drv.installed
                            text: qsTr("Installed")
                            tone: "success"
                        }
                        ChoutesButton {
                            id: resultButton
                            anchors.right: parent.right
                            anchors.verticalCenter: resultIcon.verticalCenter
                            visible: !result.drv.installed
                            primary: true
                            compact: true
                            label: qsTr("Install")
                            glyph: "download"
                            active: !root.busy
                            onActivated: backend.installDriver(result.drv.packages.join(" "), result.drv.aur.join(" "))
                        }
                    }
                }
            }
        }

        // While scanning: cards that shimmer where the devices will appear.
        Column {
            id: skeleton
            x: 32
            y: searchArea.y + searchArea.height + 16
            width: flick.width - 64
            spacing: 12
            visible: root.scanning && !root.searching
            Repeater {
                model: 4
                Rectangle {
                    required property int index
                    width: skeleton.width
                    height: 76
                    radius: 16
                    color: theme.c.surface
                    border.width: 1
                    border.color: theme.c.border
                    opacity: 0.5
                    SequentialAnimation on opacity {
                        running: skeleton.visible
                        loops: Animation.Infinite
                        PauseAnimation { duration: index * 120 }
                        NumberAnimation { from: 0.5; to: 1; duration: 600; easing.type: Easing.InOutSine }
                        NumberAnimation { from: 1; to: 0.5; duration: 600; easing.type: Easing.InOutSine }
                    }
                    Rectangle { x: 18; anchors.verticalCenter: parent.verticalCenter; width: 44; height: 44; radius: 13; color: theme.c.raised }
                    Rectangle { x: 78; y: 22; width: parent.width * 0.32; height: 12; radius: 6; color: theme.c.raised }
                    Rectangle { x: 78; y: 44; width: parent.width * 0.2; height: 10; radius: 5; color: theme.c.raised }
                }
            }
        }

        Column {
            id: list
            x: 32
            y: searchArea.y + searchArea.height + 16
            width: flick.width - 64
            spacing: 12
            visible: !root.scanning && !root.searching
            opacity: visible ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 260 } }

            Rectangle {
                width: parent.width
                visible: root.aurProblem
                height: aurText.implicitHeight + 24
                radius: 12
                color: theme.c.warningSoft
                border.width: 1
                border.color: theme.c.warningBorder
                Text {
                    id: aurText
                    x: 14
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 28
                    text: qsTr("The AUR helper paru was not found, or another installation is running. Install paru, then try again.")
                    color: theme.c.warningText
                    font.family: "Inter"
                    font.pixelSize: 12
                    wrapMode: Text.WordWrap
                }
            }

            Repeater {
                model: root.devices ? (root.onlyUpdates ? root.devices.filter(function (d) { return d.state === "outdated" || d.state === "missing"; }) : root.devices) : []
                Rectangle {
                    id: card
                    required property var modelData
                    required property int index
                    readonly property var dev: modelData
                    readonly property var rec: dev.options[dev.recommendedIndex]
                    readonly property bool aurFix: dev.state === "missing" && rec.aur.length > 0
                    property bool expanded: false
                    width: list.width
                    height: cardColumn.implicitHeight + 32
                    radius: 16
                    color: theme.c.surface
                    border.width: 1
                    border.color: dev.state === "missing" ? theme.c.dangerBorder
                                : dev.state === "outdated" ? theme.c.warningBorder
                                : cardHover.hovered ? theme.c.borderStrong : theme.c.border
                    Behavior on border.color { ColorAnimation { duration: 160 } }
                    HoverHandler { id: cardHover }

                    // Cards slide in one after the other after a scan.
                    opacity: 0
                    transform: Translate { id: slide; y: 12 }
                    Component.onCompleted: appear.start()
                    SequentialAnimation {
                        id: appear
                        PauseAnimation { duration: Math.min(card.index, 8) * 45 }
                        ParallelAnimation {
                            NumberAnimation { target: card; property: "opacity"; to: 1; duration: 260; easing.type: Easing.OutCubic }
                            NumberAnimation { target: slide; property: "y"; to: 0; duration: 260; easing.type: Easing.OutCubic }
                        }
                    }

                    Column {
                        id: cardColumn
                        x: 18
                        y: 16
                        width: parent.width - 36
                        spacing: 14

                        Item {
                            width: parent.width
                            height: 48
                            ChoutesIconTile {
                                id: devIcon
                                anchors.verticalCenter: parent.verticalCenter
                                size: 46
                                glyph: card.dev.glyph
                                tone: card.dev.state === "missing" ? "danger" : card.dev.state === "outdated" ? "warning"
                                    : card.dev.state === "ok" ? "accent" : "neutral"
                            }
                            Column {
                                anchors.left: devIcon.right
                                anchors.leftMargin: 14
                                anchors.right: cardRight.left
                                anchors.rightMargin: 12
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 4
                                Row {
                                    width: parent.width
                                    spacing: 8
                                    Text {
                                        id: devTitle
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: Math.min(implicitWidth, parent.width - category.width - 8)
                                        text: card.dev.title
                                        color: theme.c.text
                                        font.family: "Inter"
                                        font.pixelSize: 15
                                        font.weight: Font.DemiBold
                                        elide: Text.ElideRight
                                    }
                                    ChoutesBadge {
                                        id: category
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: card.dev.category
                                        tone: "neutral"
                                    }
                                }
                                Text {
                                    width: parent.width
                                    text: card.dev.subtitle + (card.dev.version !== "" ? "  ·  " + qsTr("version %1").arg(card.dev.version) : "")
                                    color: theme.c.textMuted
                                    font.family: "Inter"
                                    font.pixelSize: 12
                                    elide: Text.ElideRight
                                }
                            }
                            Row {
                                id: cardRight
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 10
                                // State of the driver.
                                Rectangle {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: stateRow.implicitWidth + 20
                                    height: 28
                                    radius: 14
                                    color: card.dev.state === "missing" ? theme.c.dangerSoft
                                         : card.dev.state === "outdated" ? theme.c.warningSoft
                                         : card.dev.state === "ok" ? theme.c.successSoft : theme.c.surfaceAlt
                                    Row {
                                        id: stateRow
                                        anchors.centerIn: parent
                                        spacing: 6
                                        ChoutesGlyph {
                                            anchors.verticalCenter: parent.verticalCenter
                                            size: 14
                                            lineWidth: 2.4
                                            name: card.dev.state === "missing" ? "alert" : card.dev.state === "outdated" ? "download"
                                                : card.dev.state === "ok" ? "check" : "info"
                                            color: stateText.color
                                        }
                                        Text {
                                            id: stateText
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: card.dev.state === "missing" ? qsTr("Driver missing")
                                                  : card.dev.state === "outdated" ? qsTr("Update available")
                                                  : card.dev.state === "ok" ? qsTr("Up to date") : qsTr("Check")
                                            color: card.dev.state === "missing" ? theme.c.dangerText
                                                 : card.dev.state === "outdated" ? theme.c.warningText
                                                 : card.dev.state === "ok" ? theme.c.successText : theme.c.textMuted
                                            font.family: "Inter"
                                            font.pixelSize: 12
                                            font.weight: Font.DemiBold
                                        }
                                    }
                                }
                                ChoutesButton {
                                    anchors.verticalCenter: parent.verticalCenter
                                    visible: card.dev.state === "missing" || card.dev.state === "outdated"
                                    compact: true
                                    primary: true
                                    label: card.aurFix ? qsTr("Build and Install")
                                         : card.dev.state === "missing" ? qsTr("Install") : qsTr("Update")
                                    glyph: card.dev.state === "missing" ? "download" : "refresh"
                                    active: !root.busy
                                    onActivated: card.dev.state === "missing" ? root.installDevice(card.dev) : backend.updateDrivers()
                                }
                                // Open or close the details.
                                Rectangle {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 32
                                    height: 32
                                    radius: 9
                                    color: moreArea.containsMouse ? theme.c.surfaceHover : "transparent"
                                    ChoutesGlyph {
                                        anchors.centerIn: parent
                                        size: 16
                                        name: "chevronDown"
                                        color: theme.c.textMuted
                                        rotation: card.expanded ? 180 : 0
                                        Behavior on rotation { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                                    }
                                    MouseArea {
                                        id: moreArea
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: card.expanded = !card.expanded
                                    }
                                }
                            }
                        }

                        Rectangle {
                            width: parent.width
                            visible: card.dev.note !== ""
                            height: noteText.implicitHeight + 20
                            radius: 10
                            color: theme.c.surfaceAlt
                            Text {
                                id: noteText
                                x: 12
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width - 24
                                text: card.dev.note
                                color: theme.c.textMuted
                                font.family: "Inter"
                                font.pixelSize: 12
                                wrapMode: Text.WordWrap
                            }
                        }

                        // Details: the newer versions and the driver choices.
                        Column {
                            width: parent.width
                            spacing: 8
                            visible: card.expanded

                            Repeater {
                                model: card.dev.updates
                                Item {
                                    required property var modelData
                                    width: cardColumn.width
                                    height: 26
                                    ChoutesGlyph {
                                        id: upGlyph
                                        anchors.verticalCenter: parent.verticalCenter
                                        size: 14
                                        name: "download"
                                        color: theme.c.warningText
                                    }
                                    Text {
                                        anchors.left: upGlyph.right
                                        anchors.leftMargin: 10
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: parent.modelData.name
                                        color: theme.c.text
                                        font.family: "Inter"
                                        font.pixelSize: 13
                                    }
                                    Text {
                                        anchors.right: parent.right
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: parent.modelData.old + "  →  " + parent.modelData.new
                                        color: theme.c.textMuted
                                        font.family: "JetBrains Mono"
                                        font.pixelSize: 12
                                    }
                                }
                            }

                            Text {
                                visible: card.dev.options.length > 1
                                topPadding: 4
                                text: qsTr("Choose a driver")
                                color: theme.c.textFaint
                                font.family: "Inter"
                                font.pixelSize: 11
                                font.weight: Font.Bold
                                font.letterSpacing: 0.8
                                font.capitalization: Font.AllUppercase
                            }
                            Repeater {
                                model: card.dev.options
                                Rectangle {
                                    id: choiceRow
                                    required property var modelData
                                    required property int index
                                    readonly property bool selected: { root.revision; return root.choices[card.dev.id] === index; }
                                    width: cardColumn.width
                                    height: Math.max(58, choiceText.implicitHeight + 22)
                                    radius: 12
                                    color: selected ? theme.c.accentSoft : (choiceArea.containsMouse ? theme.c.surfaceHover : theme.c.surfaceAlt)
                                    border.width: selected ? 1.5 : 1
                                    border.color: selected ? theme.c.accent : theme.c.border
                                    Behavior on color { ColorAnimation { duration: 140 } }
                                    Behavior on border.color { ColorAnimation { duration: 140 } }

                                    Rectangle {
                                        id: radio
                                        x: 16
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: 20
                                        height: 20
                                        radius: 10
                                        color: "transparent"
                                        border.width: 2
                                        border.color: choiceRow.selected ? theme.c.accent : theme.c.checkBorder
                                        Behavior on border.color { ColorAnimation { duration: 140 } }
                                        Rectangle {
                                            anchors.centerIn: parent
                                            width: 10
                                            height: 10
                                            radius: 5
                                            color: theme.c.accent
                                            scale: choiceRow.selected ? 1 : 0
                                            Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                                        }
                                    }
                                    Column {
                                        id: choiceText
                                        anchors.left: radio.right
                                        anchors.leftMargin: 14
                                        anchors.right: badges.left
                                        anchors.rightMargin: 12
                                        anchors.verticalCenter: parent.verticalCenter
                                        spacing: 3
                                        Text {
                                            width: parent.width
                                            text: choiceRow.modelData.label
                                            color: theme.c.text
                                            font.family: "Inter"
                                            font.pixelSize: 13
                                            font.weight: Font.DemiBold
                                            wrapMode: Text.WordWrap
                                        }
                                        Text {
                                            width: parent.width
                                            text: choiceRow.modelData.detail
                                            color: theme.c.textMuted
                                            font.family: "Inter"
                                            font.pixelSize: 12
                                            wrapMode: Text.WordWrap
                                        }
                                    }
                                    Row {
                                        id: badges
                                        anchors.right: parent.right
                                        anchors.rightMargin: 14
                                        anchors.verticalCenter: parent.verticalCenter
                                        spacing: 6
                                        ChoutesBadge {
                                            visible: choiceRow.modelData.aur.length > 0
                                            text: qsTr("AUR")
                                            tone: "neutral"
                                        }
                                        ChoutesBadge {
                                            visible: choiceRow.modelData.recommended
                                            text: qsTr("Recommended")
                                        }
                                        ChoutesBadge {
                                            visible: card.dev.current === choiceRow.index
                                            text: qsTr("In use")
                                            tone: "success"
                                        }
                                    }
                                    MouseArea {
                                        id: choiceArea
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        enabled: !root.busy && card.dev.options.length > 1
                                        cursorShape: card.dev.options.length > 1 ? Qt.PointingHandCursor : Qt.ArrowCursor
                                        onClicked: root.choose(card.dev.id, choiceRow.index)
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Secure Boot: shim signed by Microsoft starts GRUB and the kernels signed with this
            // computer's own key. Three steps: set up, enroll the key at the restart, turn it on.
            Rectangle {
                id: sbCard
                readonly property var sb: JSON.parse(backend.secureBootInfo || "{}")
                readonly property bool known: sb.uefi !== undefined
                readonly property bool isOn: sb.secureboot === "on"
                readonly property bool prepared: sb.prepared === "yes"
                readonly property bool enrolled: sb.key === "enrolled"
                readonly property bool pending: sb.key === "pending"
                // on: working; own: on with keys set up outside Drivers; blocked; enroll; turnOn; setup
                readonly property string stage: !known ? "" : sb.uefi !== "yes" ? "bios"
                    : (isOn && prepared && enrolled) ? "on"
                    : (isOn && !prepared) ? "own"
                    : (sb.blocker || "") !== "" ? "blocked"
                    : !prepared ? "setup"
                    : !enrolled ? "enroll" : "turnOn"
                width: list.width
                visible: known && stage !== "bios" && sb.missing !== "yes"
                height: visible ? sbColumn.implicitHeight + 36 : 0
                radius: 16
                color: theme.c.surface
                border.width: 1
                border.color: stage === "on" ? theme.c.successBorder : theme.c.border
                Component.onCompleted: backend.refreshSecureBoot()
                Connections {
                    target: backend
                    function onTaskChanged() { if (backend.task === "" && backend.taskResult !== "") backend.refreshSecureBoot(); }
                }

                Column {
                    id: sbColumn
                    x: 18
                    y: 18
                    width: parent.width - 36
                    spacing: 12
                    Row {
                        spacing: 14
                        width: parent.width
                        ChoutesIconTile { size: 44; glyph: "shield"; tone: sbCard.stage === "on" ? "success" : "neutral" }
                        Column {
                            width: parent.width - 58
                            spacing: 4
                            Row {
                                spacing: 10
                                Text {
                                    text: qsTr("Secure Boot")
                                    color: theme.c.text
                                    font.family: "Inter"
                                    font.pixelSize: 15
                                    font.weight: Font.DemiBold
                                }
                                ChoutesBadge {
                                    text: sbCard.stage === "on" ? qsTr("On")
                                        : sbCard.stage === "own" ? qsTr("On, own keys")
                                        : sbCard.stage === "enroll" ? qsTr("Step 2 of 3")
                                        : sbCard.stage === "turnOn" ? qsTr("Step 3 of 3")
                                        : qsTr("Off")
                                    tone: sbCard.stage === "on" || sbCard.stage === "own" ? "success" : "neutral"
                                }
                            }
                            Text {
                                width: parent.width
                                wrapMode: Text.WordWrap
                                color: theme.c.textMuted
                                font.family: "Inter"
                                font.pixelSize: 12
                                text: sbCard.stage === "on"
                                      ? qsTr("ChoutesOS starts with Secure Boot on. After every update the new kernels are signed with this computer's key, so they keep starting.")
                                    : sbCard.stage === "own"
                                      ? qsTr("Secure Boot is on with keys that were set up outside Drivers. Sign new kernels the way you set it up.")
                                    : sbCard.stage === "blocked"
                                      ? (sbCard.sb.blocker === "encrypted_boot"
                                         ? qsTr("The /boot folder is on an encrypted disk. The Secure Boot setup of Drivers does not handle that yet.")
                                         : sbCard.sb.blocker === "efi32"
                                           ? qsTr("This computer has 32-bit UEFI firmware, which Secure Boot of ChoutesOS does not support.")
                                           : qsTr("GRUB for UEFI is missing. Install the latest updates in Software first."))
                                    : sbCard.stage === "setup"
                                      ? qsTr("Some games and programs need Secure Boot. Set Up makes this computer's own signing key, signs GRUB and the kernels with it, and adds shim (signed by Microsoft) to start them. Your files and the current boot menu stay.")
                                    : sbCard.stage === "enroll"
                                      ? qsTr("Restart the computer. A blue screen (MokManager) appears: choose Enroll MOK, then Continue, then Yes, type the code below, and choose Reboot.")
                                      : qsTr("The key is enrolled. Restart into the firmware settings, turn Secure Boot on (often under Security or Boot), save, and exit.")
                            }
                        }
                    }

                    // The one-time code that MokManager asks for (shown only after Set Up in this window).
                    Rectangle {
                        visible: sbCard.stage === "enroll" && (sbCard.sb.code || "") !== ""
                        width: parent.width
                        height: visible ? codeColumn.implicitHeight + 24 : 0
                        radius: 12
                        color: theme.c.accentSoft
                        border.width: 1
                        border.color: theme.c.accentSoftBorder
                        Column {
                            id: codeColumn
                            x: 14
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - 28
                            spacing: 4
                            Text {
                                text: qsTr("Code for MokManager. Write it down before you restart.")
                                color: theme.c.accentText
                                font.family: "Inter"
                                font.pixelSize: 12
                                wrapMode: Text.WordWrap
                                width: parent.width
                            }
                            Text {
                                text: (sbCard.sb.code || "").replace(/(\d{4})(\d{4})/, "$1 $2")
                                color: theme.c.text
                                font.family: "JetBrains Mono"
                                font.pixelSize: 26
                                font.weight: Font.Bold
                                font.letterSpacing: 3
                            }
                            Text {
                                text: qsTr("Type it without the space.")
                                color: theme.c.textMuted
                                font.family: "Inter"
                                font.pixelSize: 11
                            }
                        }
                    }

                    Row {
                        spacing: 10
                        visible: sbCard.stage === "setup" || sbCard.stage === "enroll" || sbCard.stage === "turnOn"
                        ChoutesButton {
                            visible: sbCard.stage === "setup"
                            primary: true
                            label: qsTr("Set Up Secure Boot")
                            glyph: "shield"
                            active: !root.busy
                            onActivated: backend.setupSecureBoot()
                        }
                        ChoutesButton {
                            visible: sbCard.stage === "enroll" && (sbCard.sb.code || "") !== ""
                            primary: true
                            label: qsTr("Restart Now")
                            glyph: "power"
                            active: !root.busy
                            onActivated: backend.restartComputer()
                        }
                        ChoutesButton {
                            visible: sbCard.stage === "enroll"
                            primary: (sbCard.sb.code || "") === ""
                            label: (sbCard.sb.code || "") === "" ? qsTr("Get the Code") : qsTr("New Code")
                            glyph: "refresh"
                            active: !root.busy
                            onActivated: backend.newSecureBootCode()
                        }
                        ChoutesButton {
                            visible: sbCard.stage === "turnOn"
                            primary: true
                            label: qsTr("Open Firmware Settings")
                            glyph: "settings"
                            active: !root.busy
                            onActivated: backend.firmwareSettings()
                        }
                        ChoutesButton {
                            visible: sbCard.prepared && !sbCard.isOn
                            label: qsTr("Undo")
                            active: !root.busy
                            onActivated: backend.undoSecureBoot()
                        }
                    }
                }
            }

            Row {
                width: parent.width
                spacing: 10
                topPadding: 4
                ChoutesGlyph {
                    size: 16
                    name: "info"
                    color: theme.c.textFaint
                }
                Text {
                    width: parent.width - 26
                    text: qsTr("Drivers come from the Arch and ChoutesOS repositories and are updated together with the system.")
                    color: theme.c.textFaint
                    font.family: "Inter"
                    font.pixelSize: 12
                    wrapMode: Text.WordWrap
                }
            }
        }
    }

    // Footer: progress, result, and the chosen changes -----------------------------------
    Rectangle {
        id: footer
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 80
        color: theme.c.surface
        Rectangle { anchors.top: parent.top; width: parent.width; height: 1; color: theme.c.divider }

        Column {
            anchors.left: parent.left
            anchors.leftMargin: 32
            anchors.right: buttons.left
            anchors.rightMargin: 20
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8
            ChoutesProgress {
                width: parent.width
                height: 5
                visible: root.busy
            }
            Text {
                width: parent.width
                text: root.busy ? backend.taskStatus
                      : backend.taskResult !== ""
                        ? backend.taskResult.replace(/^(ok|error): /, "")
                          + (root.done && backend.restartNeeded ? " " + qsTr("Restart the computer to finish.") : "")
                        : root.pending.count > 0
                          ? qsTr("%n change(s) chosen. Apply Changes installs them; an internet connection is needed.", "", root.pending.count)
                          : qsTr("Open a device to see its driver choices.")
                color: root.busy ? theme.c.textMuted
                     : backend.taskResult === "" ? theme.c.textFaint
                     : (root.done ? theme.c.successText : theme.c.warningText)
                font.family: "Inter"
                font.pixelSize: 13
                wrapMode: Text.WordWrap
                maximumLineCount: 2
                elide: Text.ElideRight
            }
        }
        Row {
            id: buttons
            anchors.right: parent.right
            anchors.rightMargin: 32
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10
            ChoutesButton {
                visible: root.busy && backend.canCancel
                label: qsTr("Cancel")
                glyph: "close"
                onActivated: backend.cancelTask()
            }
            ChoutesButton {
                visible: backend.restartNeeded && !root.busy
                label: qsTr("Restart Later")
                onActivated: backend.restartLater()
            }
            ChoutesButton {
                visible: backend.restartNeeded && !root.busy
                primary: true
                label: qsTr("Restart Now")
                glyph: "power"
                onActivated: backend.restartComputer()
            }
            ChoutesButton {
                visible: root.pending.count > 0
                label: qsTr("Revert")
                active: !root.busy
                onActivated: root.revertChoices()
            }
            ChoutesButton {
                visible: root.pending.count > 0
                primary: true
                label: qsTr("Apply Changes")
                glyph: "check"
                active: !root.busy
                onActivated: backend.applyDrivers(root.pending.install.join(" "), root.pending.remove.join(" "),
                                                  root.pending.firmware.join(" "))
            }
            ChoutesButton {
                visible: root.pending.count === 0 && !(backend.restartNeeded && !root.busy)
                label: qsTr("Close")
                active: !root.busy
                onActivated: Qt.quit()
            }
        }
    }
}
