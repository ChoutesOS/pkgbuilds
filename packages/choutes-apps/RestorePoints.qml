/*
    Restore Points: the snapshots of the system in plain words. Make one before a big change,
    and go back to one when something stopped working (at the next start, before anyone logs in;
    a restore point of now is made first, so it can be undone). Home folders do not change.
    Updates make one restore point by themselves; only the newest of those stays (5.5.7).
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import QtQuick.Window
import QtQuick.Controls as Controls

Window {
    id: root
    width: 960
    height: 720
    minimumWidth: 780
    minimumHeight: 560
    visible: true
    color: theme.c.bg
    title: qsTr("Restore Points")

    ChoutesBackdrop { }

    readonly property var info: JSON.parse(backend.restoreInfo || "{}")
    readonly property bool loaded: info.points !== undefined
    // Newest first; the "after" half of an update pair is shown with its "before" half.
    readonly property var points: {
        var list = (info.points || []).filter(function (p) { return p.kind !== "post"; });
        return list.slice().reverse();
    }
    readonly property bool working: backend.task === "restore"
    property int asking: 0
    property string askKind: ""

    Component.onCompleted: backend.refreshRestore()

    function describe(p) {
        var d = p.description || "";
        if (p.auto || p.kind === "pre" || /^pacman|^paru|^-S|^-U|^-R/.test(d))
            return qsTr("Before an update or an installation");
        if (d.indexOf("Before the usage profile") === 0)
            return qsTr("Before the usage profile changed");
        if (d.indexOf("Before going back to restore point") === 0)
            return qsTr("Before going back to an earlier point (undo)");
        if (d === "" || d === "timeline")
            return qsTr("Saved automatically");
        return d;
    }
    function when(p) {
        var date = new Date((p.date || "").replace(" ", "T"));
        if (isNaN(date.getTime()))
            return p.date || "";
        return date.toLocaleString(Qt.locale(), "d MMMM yyyy, HH:mm");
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
                    appTitle: qsTr("Restore Points")
                }
            }

            Rectangle {
                width: parent.width
                height: 170
                radius: 24
                clip: true
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: "#0B5E4A" }
                    GradientStop { position: 1.0; color: "#14B8A6" }
                }
                Rectangle { x: parent.width - 220; y: -90; width: 300; height: 300; radius: 150; color: "#FFFFFF"; opacity: 0.06 }
                // The stick figure keeps the system safe.
                ChoutesMascot {
                    id: heroMascot
                    anchors.right: parent.right
                    anchors.rightMargin: 24
                    anchors.verticalCenter: parent.verticalCenter
                    visible: content.width >= 760
                    scene: "guard"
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
                        ChoutesGlyph { anchors.centerIn: parent; name: "history"; size: 40; color: "#FFFFFF" }
                    }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 8
                        width: content.width - 160 - (heroMascot.visible ? 160 : 0)
                        Text {
                            text: qsTr("Restore Points")
                            color: "#FFFFFF"
                            font.family: "Inter"
                            font.pixelSize: 26
                            font.weight: Font.Bold
                        }
                        Text {
                            width: parent.width
                            text: qsTr("Go back to how the system was before a change. Your files in your home folder never change.")
                            color: "#D8FFF6"
                            font.family: "Inter"
                            font.pixelSize: 14
                            wrapMode: Text.WordWrap
                        }
                        Row {
                            spacing: 10
                            Rectangle {
                                width: 300
                                height: 40
                                radius: 12
                                color: "#26FFFFFF"
                                TextInput {
                                    id: nameField
                                    anchors.fill: parent
                                    anchors.leftMargin: 14
                                    anchors.rightMargin: 14
                                    verticalAlignment: TextInput.AlignVCenter
                                    color: "#FFFFFF"
                                    font.family: "Inter"
                                    font.pixelSize: 13
                                    maximumLength: 60
                                    clip: true
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        visible: nameField.text === ""
                                        text: qsTr("Name, for example: Before new drivers")
                                        color: "#B3FFFFFF"
                                        font: nameField.font
                                    }
                                }
                            }
                            ChoutesButton {
                                primary: true
                                glyph: "sparkles"
                                label: qsTr("Make a restore point")
                                active: backend.task === "" && root.loaded && !root.info.error
                                onActivated: {
                                    backend.createRestorePoint(nameField.text);
                                    nameField.text = "";
                                }
                            }
                        }
                    }
                }
            }

            Rectangle {
                width: parent.width
                visible: (root.info.armed || 0) > 0
                height: visible ? armedRow.implicitHeight + 32 : 0
                radius: 16
                color: theme.c.warningSoft
                border.width: 1
                border.color: theme.c.warningBorder
                Row {
                    id: armedRow
                    x: 18
                    y: 16
                    width: parent.width - 36
                    spacing: 12
                    Text {
                        width: parent.width - 260
                        anchors.verticalCenter: parent.verticalCenter
                        text: qsTr("At the next start, the system goes back to restore point %1.").arg(root.info.armed || 0)
                        color: theme.c.warningText
                        font.family: "Inter"
                        font.pixelSize: 13
                        wrapMode: Text.WordWrap
                    }
                    ChoutesButton {
                        primary: true
                        glyph: "power"
                        label: qsTr("Restart now")
                        onActivated: backend.restartComputer()
                    }
                    ChoutesButton {
                        label: qsTr("Do not")
                        active: backend.task === ""
                        onActivated: backend.cancelRestore()
                    }
                }
            }

            Rectangle {
                width: parent.width
                visible: root.working || backend.taskResult !== ""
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
                visible: !!root.info.error
                width: parent.width
                text: root.info.error || ""
                color: theme.c.dangerText
                font.family: "Inter"
                font.pixelSize: 13
                wrapMode: Text.WordWrap
            }
            Text {
                visible: !root.loaded
                text: qsTr("Reading the restore points…")
                color: theme.c.textMuted
                font.family: "Inter"
                font.pixelSize: 13
            }
            Text {
                visible: root.loaded && root.points.length === 0 && !root.info.error
                text: qsTr("No restore points yet. Updates make them by themselves, or make one above.")
                color: theme.c.textMuted
                font.family: "Inter"
                font.pixelSize: 13
            }

            Repeater {
                model: root.points
                Rectangle {
                    id: point
                    required property var modelData
                    required property int index
                    readonly property bool open: root.asking === point.modelData.number
                    width: content.width
                    height: pointCol.implicitHeight + 32
                    radius: 18
                    color: theme.c.surface
                    border.width: point.open ? 2 : 1
                    border.color: point.open ? theme.c.accent : theme.c.border
                    ChoutesIconTile {
                        id: pointIcon
                        x: 18
                        y: 16
                        size: 46
                        glyph: point.modelData.user ? "sparkles" : point.modelData.kind === "pre" ? "download" : "history"
                        tone: point.index === 0 ? "accent" : "neutral"
                    }
                    Column {
                        id: pointCol
                        anchors.left: pointIcon.right
                        anchors.leftMargin: 14
                        anchors.right: pointButtons.left
                        anchors.rightMargin: 14
                        y: 16
                        spacing: 4
                        Text {
                            width: parent.width
                            text: root.describe(point.modelData)
                            color: theme.c.text
                            font.family: "Inter"
                            font.pixelSize: 15
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                        }
                        Text {
                            text: root.when(point.modelData) + "  ·  " + qsTr("No. %1").arg(point.modelData.number)
                            color: theme.c.textMuted
                            font.family: "Inter"
                            font.pixelSize: 12
                        }
                        Column {
                            visible: point.open
                            width: parent.width
                            spacing: 10
                            topPadding: 6
                            Text {
                                width: parent.width
                                text: root.askKind === "restore"
                                      ? qsTr("At the next start, the system files go back to this point (programs, drivers, settings of the system). A restore point of now is made first, so you can undo it. Your home folder does not change. This asks for your password.")
                                      : qsTr("Delete this restore point? This cannot be undone.")
                                color: theme.c.text
                                font.family: "Inter"
                                font.pixelSize: 13
                                wrapMode: Text.WordWrap
                            }
                            Row {
                                spacing: 10
                                ChoutesButton {
                                    primary: true
                                    label: root.askKind === "restore" ? qsTr("Go back to this point") : qsTr("Delete")
                                    onActivated: {
                                        if (root.askKind === "restore")
                                            backend.restoreTo(point.modelData.number);
                                        else
                                            backend.deleteRestorePoint(point.modelData.number);
                                        root.asking = 0;
                                    }
                                }
                                ChoutesButton {
                                    label: qsTr("Cancel")
                                    onActivated: root.asking = 0
                                }
                            }
                        }
                    }
                    Row {
                        id: pointButtons
                        anchors.right: parent.right
                        anchors.rightMargin: 16
                        y: 20
                        spacing: 8
                        visible: !point.open
                        ChoutesButton {
                            compact: true
                            glyph: "history"
                            label: qsTr("Go back")
                            active: backend.task === "" && !(root.info.armed > 0)
                            onActivated: {
                                root.askKind = "restore";
                                root.asking = point.modelData.number;
                            }
                        }
                        ChoutesButton {
                            compact: true
                            glyph: "trash"
                            label: qsTr("Delete")
                            active: backend.task === ""
                            onActivated: {
                                root.askKind = "delete";
                                root.asking = point.modelData.number;
                            }
                        }
                    }
                }
            }
        }
    }
}
