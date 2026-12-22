/*
    Cleaner: frees space that the system and this user no longer need (old versions of
    packages, unused Flatpak runtimes, old logs, old thumbnails, AUR build files, packages no
    longer needed, the Trash). Cleans by itself once a week; follows the light or dark colours.
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import QtQuick.Window
import QtQuick.Controls as Controls

Window {
    id: root
    width: 980
    height: 720
    minimumWidth: 780
    minimumHeight: 560
    visible: true
    // As in Raye Linux (Fluent): a darker window with lighter cards on it.
    color: theme.c.sidebar
    title: qsTr("Cleaner")

    ChoutesBackdrop { }

    readonly property var items: JSON.parse(backend.cleanerItems)
    readonly property var result: backend.cleanerResult !== "" ? JSON.parse(backend.cleanerResult) : null
    readonly property var summary: JSON.parse(backend.cleanerSummary)
    readonly property var storage: JSON.parse(backend.storageInfo)
    readonly property bool busy: backend.cleanerState === "scanning" || backend.cleanerState === "cleaning"
    // The items that are ticked (id -> true); filled from the defaults of every scan.
    property var picked: ({})
    property int pickedRevision: 0

    function sizeText(n) {
        if (n < 0) return qsTr("Shown after cleaning");
        if (n >= 1073741824) return (n / 1073741824).toFixed(1) + " GB";
        if (n >= 1048576) return (n / 1048576).toFixed(1) + " MB";
        if (n >= 1024) return (n / 1024).toFixed(0) + " KB";
        return n > 0 ? n + " B" : qsTr("Nothing to clean");
    }
    function pickedIds() {
        var ids = [];
        for (var i = 0; i < items.length; i++)
            if (picked[items[i].id] && items[i].bytes !== 0) ids.push(items[i].id);
        return ids;
    }
    function pickedBytes() {
        var total = 0;
        pickedRevision;
        for (var i = 0; i < items.length; i++)
            if (picked[items[i].id] && items[i].bytes > 0) total += items[i].bytes;
        return total;
    }
    // A new list after every scan and cleaning: the ticks start again from its defaults.
    property string seenItems: ""
    Connections {
        target: backend
        function onCleanerChanged() {
            if (backend.cleanerState === "ready" && backend.cleanerItems !== root.seenItems) {
                root.seenItems = backend.cleanerItems;
                root.resetPicked();
            }
        }
    }
    function resetPicked() {
        var p = {};
        for (var i = 0; i < items.length; i++) p[items[i].id] = items[i].checked && items[i].bytes !== 0;
        picked = p;
        pickedRevision += 1;
    }
    Component.onCompleted: {
        if (backend.cleanerState === "ready") {
            seenItems = backend.cleanerItems;
            resetPicked();
        }
    }

    Flickable {
        id: flick
        objectName: "page"    // found by the package check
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
                height: 56
                Image {
                    id: titleIcon
                    anchors.verticalCenter: parent.verticalCenter
                    width: 36
                    height: 36
                    source: "file://" + backend.dataDir + "/choutes-cleaner.svg"
                    sourceSize.width: 72
                    sourceSize.height: 72
                    smooth: true
                }
                Column {
                    anchors.left: titleIcon.right
                    anchors.leftMargin: 14
                    anchors.right: settingsButton.left
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2
                    Text {
                        text: qsTr("Cleaner")
                        color: theme.c.text
                        font.family: "Inter"
                        font.pixelSize: 28
                        font.weight: Font.DemiBold
                    }
                    Text {
                        width: parent.width
                        text: qsTr("Free space that the system no longer needs.")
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
                    appTitle: qsTr("Cleaner")
                }
            }

            // The disk: how full it is, what can be freed, and Clean Now.
            Rectangle {
                id: hero
                width: parent.width
                height: 212
                radius: 8
                clip: true
                color: theme.c.surface
                border.width: 1
                border.color: theme.c.border
                ChoutesSheen {
                    radius: hero.radius
                    hovered: heroHover.hovered
                    pointerX: heroHover.point.position.x
                    pointerY: heroHover.point.position.y
                }
                HoverHandler { id: heroHover }
                Canvas {
                    id: gauge
                    x: 30
                    anchors.verticalCenter: parent.verticalCenter
                    width: 168
                    height: 168
                    readonly property real used: root.storage.total > 0 ? (root.storage.total - root.storage.free) / root.storage.total : 0
                    readonly property real freeable: root.storage.total > 0 ? Math.min(gauge.used, root.pickedBytes() / root.storage.total) : 0
                    readonly property string inks: theme.c.track + theme.c.accent + theme.c.warning
                    onUsedChanged: requestPaint()
                    onFreeableChanged: requestPaint()
                    onInksChanged: requestPaint()
                    onPaint: {
                        var c = getContext("2d");
                        c.reset();
                        var r = width / 2 - 10, cx = width / 2, cy = height / 2, start = -Math.PI / 2;
                        c.lineWidth = 12;
                        c.lineCap = "round";
                        c.strokeStyle = String(theme.c.track);
                        c.beginPath(); c.arc(cx, cy, r, 0, Math.PI * 2); c.stroke();
                        if (gauge.used > 0) {
                            c.strokeStyle = String(theme.c.accent);
                            c.beginPath(); c.arc(cx, cy, r, start, start + Math.PI * 2 * gauge.used); c.stroke();
                        }
                        if (gauge.freeable > 0.002) {
                            c.strokeStyle = String(theme.c.warning);
                            c.beginPath();
                            c.arc(cx, cy, r, start + Math.PI * 2 * (gauge.used - gauge.freeable), start + Math.PI * 2 * gauge.used);
                            c.stroke();
                        }
                    }
                    Column {
                        anchors.centerIn: parent
                        spacing: 0
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: root.storage.total > 0 ? Math.round(gauge.used * 100) + "%" : "–"
                            color: theme.c.text
                            font.family: "Inter"
                            font.pixelSize: 32
                            font.weight: Font.DemiBold
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: qsTr("used")
                            color: theme.c.textMuted
                            font.family: "Inter"
                            font.pixelSize: 13
                        }
                    }
                }
                Column {
                    anchors.left: gauge.right
                    anchors.leftMargin: 32
                    anchors.right: parent.right
                    anchors.rightMargin: 30
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 8
                    Text {
                        width: parent.width
                        text: backend.cleanerState === "scanning" ? qsTr("Searching for leftovers…")
                              : backend.cleanerState === "cleaning" ? qsTr("Tidying up…")
                              : root.pickedBytes() > 0 ? qsTr("%1 can be freed").arg(root.sizeText(root.pickedBytes()))
                              : qsTr("Spotless! Nothing to clear")
                        color: theme.c.text
                        font.family: "Inter"
                        font.pixelSize: 26
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }
                    Text {
                        width: parent.width
                        text: backend.cleanerState === "cleaning" ? backend.cleanerStatus
                              : root.storage.total > 0
                                ? qsTr("%1 free of %2. Your own files are never touched.").arg(backend.sizeText(root.storage.free)).arg(backend.sizeText(root.storage.total))
                                : qsTr("Your own files are never touched.")
                        color: theme.c.textMuted
                        font.family: "Inter"
                        font.pixelSize: 13
                        wrapMode: Text.WordWrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                    }
                    Item { width: 1; height: 6 }
                    Row {
                        spacing: 8
                        ChoutesButton {
                            id: cleanButton
                            primary: true
                            glyph: "broom"
                            label: qsTr("Clean Now")
                            active: !root.busy && root.pickedIds().length > 0
                            onActivated: backend.cleanNow(JSON.stringify(root.pickedIds()))
                        }
                        ChoutesButton {
                            glyph: "refresh"
                            label: qsTr("Scan Again")
                            active: !root.busy
                            onActivated: backend.scanCleaner()
                        }
                    }
                }
                ChoutesProgress {
                    visible: root.busy
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.margins: 16
                    value: -1
                }
            }

            // The result of the last cleaning.
            Rectangle {
                visible: root.result !== null && !root.busy
                width: parent.width
                height: visible ? resultRow.implicitHeight + 30 : 0
                radius: 8
                color: root.result && root.result.errors.length > 0 ? theme.c.warningSoft : theme.c.successSoft
                border.width: 1
                border.color: root.result && root.result.errors.length > 0 ? theme.c.warningBorder : theme.c.successBorder
                Row {
                    id: resultRow
                    x: 18
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 36
                    spacing: 14
                    ChoutesIconTile {
                        anchors.verticalCenter: parent.verticalCenter
                        size: 40
                        glyph: root.result && root.result.errors.length > 0 ? "alert" : "check"
                        tone: root.result && root.result.errors.length > 0 ? "warning" : "success"
                    }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 54
                        spacing: 3
                        Text {
                            width: parent.width
                            text: root.result ? qsTr("%1 freed").arg(root.sizeText(root.result.freed)) : ""
                            color: theme.c.text
                            font.family: "Inter"
                            font.pixelSize: 16
                            font.weight: Font.Bold
                        }
                        Text {
                            width: parent.width
                            visible: text !== ""
                            text: root.result ? root.result.errors.join(" ") : ""
                            color: theme.c.textMuted
                            font.family: "Inter"
                            font.pixelSize: 13
                            wrapMode: Text.WordWrap
                        }
                    }
                }
            }

            // What can be cleaned: one tile each; a click chooses it.
            Text {
                topPadding: 6
                text: qsTr("What to clear")
                color: theme.c.text
                font.family: "Inter"
                font.pixelSize: 14
                font.weight: Font.DemiBold
            }
            // One row each, full width, as in Raye Linux Settings; a click chooses it.
            Column {
                id: list
                width: parent.width
                spacing: 4
                Repeater {
                    model: root.items
                    Rectangle {
                        id: row
                        required property var modelData
                        required property int index
                        readonly property bool empty: row.modelData.bytes === 0
                        readonly property bool on: { root.pickedRevision; return root.picked[row.modelData.id] === true; }
                        width: list.width
                        height: 68
                        radius: 6
                        opacity: row.empty ? 0.6 : 1
                        color: rowArea.containsMouse && !row.empty ? theme.c.surfaceHover : theme.c.surface
                        border.width: 1
                        border.color: theme.c.border
                        scale: rowArea.pressed ? 0.99 : 1
                        Behavior on scale { SpringAnimation { spring: 6; damping: 0.38; epsilon: 0.002 } }
                        ChoutesSheen {
                            radius: parent.radius
                            hovered: rowArea.containsMouse
                            pointerX: rowArea.mouseX
                            pointerY: rowArea.mouseY
                            rim: false
                        }
                        function flip() {
                            if (root.busy || row.empty)
                                return;
                            var p = root.picked;
                            p[row.modelData.id] = !row.on;
                            root.picked = p;
                            root.pickedRevision += 1;
                        }
                        MouseArea {
                            id: rowArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: row.empty ? Qt.ArrowCursor : Qt.PointingHandCursor
                            onClicked: row.flip()
                        }
                        ChoutesIconTile {
                            id: rowTile
                            x: 16
                            anchors.verticalCenter: parent.verticalCenter
                            size: 36
                            glyph: row.modelData.glyph
                            tone: row.empty ? "neutral" : "accent"
                        }
                        // Chosen or not (the whole tile is the switch).
                        Rectangle {
                            id: rowCheck
                            anchors.right: parent.right
                            anchors.rightMargin: 18
                            anchors.verticalCenter: parent.verticalCenter
                            visible: !row.empty
                            width: 22
                            height: 22
                            radius: 11
                            color: row.on ? theme.c.accent : "transparent"
                            border.width: row.on ? 0 : 1.5
                            border.color: theme.c.checkBorder
                            ChoutesGlyph {
                                anchors.centerIn: parent
                                visible: row.on
                                name: "check"
                                size: 12
                                lineWidth: 2.4
                                color: "#FFFFFF"
                            }
                        }
                        Column {
                            anchors.left: rowTile.right
                            anchors.leftMargin: 14
                            anchors.right: rowSize.left
                            anchors.rightMargin: 16
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 2
                            Row {
                                spacing: 8
                                Text {
                                    text: row.modelData.title
                                    color: theme.c.text
                                    font.family: "Inter"
                                    font.pixelSize: 14
                                    font.weight: Font.Medium
                                }
                                ChoutesBadge {
                                    visible: row.modelData.weekly
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: qsTr("Weekly")
                                    tone: "neutral"
                                }
                            }
                            Text {
                                width: parent.width
                                text: row.modelData.detail
                                color: theme.c.textMuted
                                font.family: "Inter"
                                font.pixelSize: 12
                                elide: Text.ElideRight
                            }
                        }
                        Text {
                            id: rowSize
                            anchors.right: rowCheck.left
                            anchors.rightMargin: 18
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.sizeText(row.modelData.bytes)
                            color: row.modelData.bytes > 0 ? theme.c.text : theme.c.textFaint
                            font.family: "Inter"
                            font.pixelSize: row.modelData.bytes > 0 ? 14 : 12
                            font.weight: row.modelData.bytes > 0 ? Font.DemiBold : Font.Normal
                        }
                    }
                }
                Rectangle {
                    visible: root.items.length === 0
                    width: list.width
                    height: visible ? 120 : 0
                    radius: 6
                    color: theme.c.surface
                    border.width: 1
                    border.color: theme.c.border
                    Text {
                        anchors.centerIn: parent
                        text: qsTr("Searching for leftovers…")
                        color: theme.c.textMuted
                        font.family: "Inter"
                        font.pixelSize: 14
                    }
                }
            }

            // Cleaning by itself once a week.
            Rectangle {
                width: parent.width
                height: weeklyColumn.implicitHeight + 36
                radius: 8
                color: theme.c.surface
                border.width: 1
                border.color: theme.c.border
                Column {
                    id: weeklyColumn
                    x: 20
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 40
                    spacing: 8
                    ChoutesCheck {
                        label: qsTr("Clean by itself once a week")
                        checked: backend.cleanerAuto
                        active: !root.busy
                        onToggled: function (value) { backend.setCleanerAuto(value); }
                    }
                    Text {
                        width: parent.width
                        text: qsTr("Once a week, old versions of packages, unused runtimes, old logs, old thumbnails, and AUR build files are removed in the background, and a notification tells how much space was freed. Packages no longer needed and the Trash are only cleaned when you choose them here.")
                        color: theme.c.textMuted
                        font.family: "Inter"
                        font.pixelSize: 12
                        wrapMode: Text.WordWrap
                    }
                    Text {
                        width: parent.width
                        visible: text !== ""
                        text: root.summary.text
                        color: theme.c.textMuted
                        font.family: "Inter"
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                        wrapMode: Text.WordWrap
                    }
                }
            }
        }
    }
}
