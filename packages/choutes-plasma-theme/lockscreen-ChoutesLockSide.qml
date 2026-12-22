/*
    ChoutesOS lock screen, middle: the music that plays now (ChoutesLockMedia.qml) and the
    latest notifications, each one a glass card that enters as on rust-glass. Plasma's lock
    screen cannot see notifications, so the service of the user choutes-lock-notify keeps the
    latest ones in ~/.cache/choutes/lock-notifications/Notifications.qml (data only, written as
    JSON). Shown are the notifications of the last 15 minutes before the screen was locked and
    all that come while it is locked; as many as there is room for, the newest first.
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import QtCore
import Qt.labs.folderlistmodel
import "@SDDM@" as Login

Item {
    id: side
    property var theme: null
    property Item frost: null
    property real available: 100000      // the height there is room for
    readonly property real lockedAt: Date.now()
    // As many notifications as there is room for (about 84 pixels each), at most 4.
    readonly property int maxShown: Math.max(0, Math.min(4, Math.floor((available - (hasMedia ? mediaLoader.height + px(12) : 0)
                                                                     - (notes.length > 4 ? px(30) : 0)) / px(84))))

    function px(n) { return theme ? theme.px(n) : n; }

    readonly property bool hasMedia: mediaLoader.item !== null && mediaLoader.item.shown === true
    readonly property var notes: {
        var all = notesLoader.item && notesLoader.item.items ? notesLoader.item.items : [];
        var since = side.lockedAt - 15 * 60 * 1000;
        var list = [];
        for (var i = 0; i < all.length; i++) {
            if (all[i] && all[i].time >= since)
                list.push(all[i]);
        }
        return list;
    }
    readonly property bool hasNotes: notes.length > 0

    implicitHeight: column.implicitHeight

    // --- The notes of choutes-lock-notify: read again when the file changes ----------------
    readonly property string folder: String(StandardPaths.writableLocation(StandardPaths.GenericCacheLocation))
                                     + "/choutes/lock-notifications"
    property string stamp: ""
    FolderListModel {
        id: watch
        folder: side.folder
        nameFilters: ["Notifications.qml"]
        showDirs: false
        onCountChanged: side.reload()
        onStatusChanged: side.reload()
    }
    Connections {
        target: watch
        function onDataChanged() { side.reload(); }
        function onRowsInserted() { side.reload(); }
    }
    function reload() {
        var changed = watch.count > 0 ? String(watch.get(0, "fileModified")) : "";
        if (changed === side.stamp && notesLoader.status === Loader.Ready)
            return;
        side.stamp = changed;
        notesLoader.source = watch.count > 0
            ? side.folder + "/Notifications.qml?v=" + encodeURIComponent(changed) : "";
    }
    // When the folder did not exist yet (the service starts with the session).
    Timer {
        interval: 30000
        repeat: true
        running: watch.count === 0
        onTriggered: {
            watch.folder = "";
            watch.folder = side.folder;
        }
    }
    // The times ("2 min") stay right.
    property real now: Date.now()
    Timer {
        interval: 30000
        repeat: true
        running: side.hasNotes
        onTriggered: side.now = Date.now()
    }
    Loader {
        id: notesLoader
        visible: false
    }

    function ago(time) {
        var minutes = Math.floor((side.now - time) / 60000);
        if (minutes < 1)
            return qsTr("now");
        if (minutes < 60)
            return qsTr("%1 min").arg(minutes);
        return Qt.formatTime(new Date(time), theme && theme.twelveHours ? "h:mm AP" : "HH:mm");
    }

    Column {
        id: column
        width: parent.width
        spacing: side.px(12)

        Loader {
            id: mediaLoader
            width: parent.width
            visible: side.hasMedia
            source: "ChoutesLockMedia.qml"
            onLoaded: {
                item.theme = Qt.binding(function () { return side.theme; });
                item.frost = Qt.binding(function () { return side.frost; });
            }
        }

        // --- Notifications: one glass card each ---------------------------------------------
        Repeater {
            model: side.notes.slice(0, side.maxShown)
            Login.GlassCard {
                id: note
                required property var modelData
                required property int index
                width: parent.width
                theme: side.theme
                frost: side.frost
                order: 2 + index
                padding: side.px(14)
                radius: side.px(18)

                Row {
                    width: parent.width
                    spacing: side.px(12)
                    // The first letter of the app, in the accent colour.
                    Rectangle {
                        width: side.px(38)
                        height: width
                        radius: side.px(11)
                        gradient: Gradient {
                            GradientStop { position: 0; color: side.theme ? Qt.lighter(side.theme.accent, 1.15) : "#A97BFF" }
                            GradientStop { position: 1; color: side.theme ? Qt.darker(side.theme.accent, 1.25) : "#7746D6" }
                        }
                        Text {
                            anchors.centerIn: parent
                            text: String(note.modelData.app || "?").charAt(0).toUpperCase()
                            color: "#FFFFFF"
                            font.family: "Inter"
                            font.pixelSize: side.px(17)
                            font.weight: Font.Bold
                            textFormat: Text.PlainText
                        }
                    }
                    Column {
                        width: parent.width - side.px(38) - parent.spacing
                        spacing: side.px(2)
                        Item {
                            width: parent.width
                            height: titleText.implicitHeight
                            Text {
                                id: titleText
                                width: parent.width - when.implicitWidth - side.px(10)
                                text: note.modelData.title || note.modelData.app || ""
                                color: side.theme ? side.theme.text : "#FFFFFF"
                                font.family: "Inter"
                                font.pixelSize: side.px(14)
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                                textFormat: Text.PlainText
                            }
                            Text {
                                id: when
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                text: (note.modelData.app ? note.modelData.app + "  ·  " : "") + side.ago(note.modelData.time)
                                color: side.theme ? side.theme.textFaint : "#9B95B0"
                                font.family: "Inter"
                                font.pixelSize: side.px(12)
                                textFormat: Text.PlainText
                            }
                        }
                        Text {
                            width: parent.width
                            visible: text !== ""
                            text: note.modelData.text || ""
                            color: side.theme ? side.theme.textMuted : "#D9D5E6"
                            font.family: "Inter"
                            font.pixelSize: side.px(13)
                            elide: Text.ElideRight
                            textFormat: Text.PlainText
                        }
                    }
                }
            }
        }

        // More than fit: how many more, as a small glass pill.
        Login.GlassCard {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: side.notes.length > side.maxShown && side.maxShown > 0
            theme: side.theme
            frost: side.frost
            order: 6
            padding: side.px(7)
            radius: height / 2
            width: moreText.implicitWidth + 2 * padding + side.px(16)
            Text {
                id: moreText
                x: side.px(8)
                text: qsTr("%1 more notifications").arg(side.notes.length - side.maxShown)
                color: side.theme ? side.theme.textMuted : "#D9D5E6"
                font.family: "Inter"
                font.pixelSize: side.px(12)
                font.weight: Font.Medium
            }
        }
    }
}
