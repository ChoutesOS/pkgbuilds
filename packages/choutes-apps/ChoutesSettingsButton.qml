/*
    Settings of a ChoutesOS application (pack 283): the Settings button at the top right (as in
    Software) and its sheet. Every application has the look (follow the system, light, or dark, for all
    the ChoutesOS applications) and About; some have their own options (backend.appSettings:
    [{key, title, text, value}], changed with backend.setAppSetting(key, value)).
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import QtQuick.Controls as Controls

Item {
    id: sb
    objectName: "settingsButton"    // the package check opens the sheet through it
    property string appTitle
    property bool sheetOpen: false
    property var rows: []

    implicitWidth: btn.implicitWidth
    implicitHeight: btn.implicitHeight
    width: implicitWidth
    height: implicitHeight

    function reload() {
        try { rows = JSON.parse(backend.appSettings); } catch (e) { rows = []; }
    }
    onSheetOpenChanged: {
        if (sheetOpen) { reload(); sheet.open(); } else sheet.close();
    }

    ChoutesButton {
        id: btn
        glyph: "settings"
        label: qsTr("Settings")
        onActivated: sb.sheetOpen = true
    }

    Controls.Popup {
        id: sheet
        objectName: "settingsSheet"
        parent: Controls.Overlay.overlay
        modal: true
        focus: true
        padding: 0
        width: parent ? Math.min(560, parent.width - 48) : 560
        height: parent ? Math.min(body.implicitHeight + 48, parent.height - 48) : 600
        x: parent ? Math.round((parent.width - width) / 2) : 0
        y: parent ? Math.round((parent.height - height) / 2) : 0
        closePolicy: Controls.Popup.CloseOnEscape | Controls.Popup.CloseOnPressOutside
        onClosed: sb.sheetOpen = false

        Controls.Overlay.modal: Rectangle { color: theme.dark ? "#99000000" : "#66000000" }
        background: Rectangle {
            radius: theme.windows10 ? 0 : 18
            color: theme.c.bg
            border.width: 1
            border.color: theme.c.border
        }
        enter: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 140 } }
        exit: Transition { NumberAnimation { property: "opacity"; from: 1; to: 0; duration: 110 } }

        contentItem: Flickable {
            clip: true
            contentHeight: body.implicitHeight + 48
            boundsBehavior: Flickable.StopAtBounds
            Controls.ScrollBar.vertical: Controls.ScrollBar { }

            Column {
                id: body
                x: 24
                y: 24
                width: parent.width - 48
                spacing: 18

                // Title and Close.
                Item {
                    width: parent.width
                    height: Math.max(titleCol.implicitHeight, closeBtn.height)
                    Column {
                        id: titleCol
                        anchors.left: parent.left
                        anchors.right: closeBtn.left
                        anchors.rightMargin: 12
                        spacing: 4
                        Text {
                            width: parent.width
                            text: qsTr("Settings")
                            color: theme.c.text
                            font.family: "Inter"
                            font.pixelSize: 24
                            font.weight: Font.Bold
                        }
                        Text {
                            width: parent.width
                            text: sb.appTitle
                            color: theme.c.textMuted
                            font.family: "Inter"
                            font.pixelSize: 13
                            wrapMode: Text.WordWrap
                        }
                    }
                    ChoutesButton {
                        id: closeBtn
                        anchors.right: parent.right
                        anchors.top: parent.top
                        compact: true
                        label: qsTr("Close")
                        onActivated: sb.sheetOpen = false
                    }
                }

                // The options of this application.
                Rectangle {
                    width: parent.width
                    visible: sb.rows.length > 0
                    height: optCol.implicitHeight + 16
                    radius: theme.windows10 ? 0 : 16
                    color: theme.c.surface
                    border.width: 1
                    border.color: theme.c.border
                    Column {
                        id: optCol
                        x: 18
                        y: 8
                        width: parent.width - 36
                        Repeater {
                            model: sb.rows
                            delegate: Item {
                                id: optRow
                                required property var modelData
                                required property int index
                                width: optCol.width
                                height: Math.max(optText.implicitHeight, sw.height) + 24
                                Rectangle {
                                    visible: optRow.index > 0
                                    width: parent.width
                                    height: 1
                                    color: theme.c.divider
                                }
                                Column {
                                    id: optText
                                    anchors.left: parent.left
                                    anchors.right: sw.left
                                    anchors.rightMargin: 16
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 3
                                    Text {
                                        width: parent.width
                                        text: optRow.modelData.title
                                        color: theme.c.text
                                        font.family: "Inter"
                                        font.pixelSize: 14
                                        font.weight: Font.DemiBold
                                        wrapMode: Text.WordWrap
                                    }
                                    Text {
                                        width: parent.width
                                        visible: text !== ""
                                        text: optRow.modelData.text || ""
                                        color: theme.c.textMuted
                                        font.family: "Inter"
                                        font.pixelSize: 12
                                        wrapMode: Text.WordWrap
                                    }
                                }
                                ChoutesSwitch {
                                    id: sw
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    checked: !!optRow.modelData.value
                                    active: optRow.modelData.enabled !== false
                                    onToggled: function (value) {
                                        backend.setAppSetting(optRow.modelData.key, value);
                                        sb.reload();
                                    }
                                }
                            }
                        }
                    }
                }

                // The look of every ChoutesOS application.
                Rectangle {
                    width: parent.width
                    height: lookCol.implicitHeight + 36
                    radius: theme.windows10 ? 0 : 16
                    color: theme.c.surface
                    border.width: 1
                    border.color: theme.c.border
                    Column {
                        id: lookCol
                        x: 18
                        y: 18
                        width: parent.width - 36
                        spacing: 10
                        Text {
                            width: parent.width
                            text: qsTr("Look")
                            color: theme.c.text
                            font.family: "Inter"
                            font.pixelSize: 14
                            font.weight: Font.DemiBold
                        }
                        Text {
                            width: parent.width
                            text: qsTr("For every ChoutesOS application: Software, Drivers, Cleaner, Welcome, and the others.")
                            color: theme.c.textMuted
                            font.family: "Inter"
                            font.pixelSize: 12
                            wrapMode: Text.WordWrap
                        }
                        Flow {
                            width: parent.width
                            spacing: 8
                            Repeater {
                                model: [{ id: "system", label: qsTr("Follow the system") },
                                        { id: "light", label: qsTr("Light") },
                                        { id: "dark", label: qsTr("Dark") }]
                                delegate: ChoutesButton {
                                    required property var modelData
                                    compact: true
                                    primary: theme.preference === modelData.id
                                    label: modelData.label
                                    onActivated: theme.setPreference(modelData.id)
                                }
                            }
                        }
                    }
                }

                // About.
                Rectangle {
                    width: parent.width
                    height: aboutCol.implicitHeight + 36
                    radius: theme.windows10 ? 0 : 16
                    color: theme.c.surface
                    border.width: 1
                    border.color: theme.c.border
                    Column {
                        id: aboutCol
                        x: 18
                        y: 18
                        width: parent.width - 36
                        spacing: 10
                        Text {
                            width: parent.width
                            text: qsTr("About")
                            color: theme.c.text
                            font.family: "Inter"
                            font.pixelSize: 14
                            font.weight: Font.DemiBold
                        }
                        Text {
                            width: parent.width
                            text: qsTr("%1, version %2. Part of ChoutesOS: free and open source (GPL-3.0-or-later), without telemetry.").arg(sb.appTitle).arg(backend.appVersion || qsTr("unknown"))
                            color: theme.c.textMuted
                            font.family: "Inter"
                            font.pixelSize: 12
                            wrapMode: Text.WordWrap
                        }
                        Flow {
                            width: parent.width
                            spacing: 8
                            ChoutesButton {
                                compact: true
                                glyph: "help"
                                label: qsTr("Help Center")
                                onActivated: backend.openUrl("https://help.choutes.com/")
                            }
                            ChoutesButton {
                                compact: true
                                glyph: "alert"
                                label: qsTr("Report a problem")
                                onActivated: backend.openUrl("https://discord.gg/nYdsKv7Fra")
                            }
                        }
                    }
                }
            }
        }
    }
}
