/*
    ChoutesOS lock screen: the music that plays now (the same players as Plasma's own lock
    screen, through MPRIS), with previous, play or pause, and next. Shown on the right of the
    lock screen by ChoutesLockSide.qml; nothing is shown when no player has a song.
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import QtQuick.Effects
import QtCore
import org.kde.plasma.private.mpris as Mpris
import "@SDDM@" as Login

Item {
    id: media
    property var theme: null
    property Item frost: null
    readonly property bool shown: players.count > 0 && players.itemAt(0) !== null && players.itemAt(0).hasSong

    implicitHeight: shown ? players.itemAt(0).implicitHeight : 0
    visible: shown

    function px(n) { return theme ? theme.px(n) : n; }
    // A picture on the web: the copy of choutes-lock-notify (file name: md5 of the address).
    readonly property string artCache: String(StandardPaths.writableLocation(StandardPaths.GenericCacheLocation))
                                       + "/choutes/lock-art/"
    function artSource(url) {
        url = String(url || "");
        return /^https?:\/\//.test(url) ? media.artCache + Qt.md5(url) : url;
    }
    function clock(us) {
        var s = Math.max(0, Math.floor(us / 1000000));
        var m = Math.floor(s / 60);
        s = s % 60;
        return m + ":" + (s < 10 ? "0" : "") + s;
    }

    Repeater {
        id: players
        // Plasma's choice of the player of the moment (the same as the media controls of
        // Plasma's lock screen and panel).
        model: Mpris.MultiplexerModel { }

        Login.GlassCard {
            id: box
            required property var model
            readonly property var player: model.container
            readonly property bool hasSong: String(model.track || "") !== ""
            readonly property bool playing: model.playbackStatus === Mpris.PlaybackStatus.Playing
            property real position: 0

            width: media.width
            theme: media.theme
            frost: media.frost
            order: 1

            // MPRIS sends the position only when asked.
            Timer {
                interval: 1000
                repeat: true
                running: box.playing && media.visible
                triggeredOnStart: true
                onTriggered: {
                    if (box.player) {
                        box.player.updatePosition();
                        box.position = box.player.position;
                    }
                }
            }

            Column {
                id: content
                width: parent.width
                spacing: media.px(14)

                Row {
                    width: parent.width
                    spacing: media.px(14)

                    // Album art with round corners, or a note when the player has none.
                    Item {
                        id: art
                        width: media.px(84)
                        height: width
                        RectangularShadow {
                            anchors.fill: parent
                            visible: artImage.status === Image.Ready && GraphicsInfo.api !== GraphicsInfo.Software
                            radius: media.px(14)
                            blur: media.px(20)
                            offset.y: media.px(6)
                            color: "#59000000"
                        }
                        Rectangle {
                            anchors.fill: parent
                            radius: media.px(14)
                            color: media.theme ? media.theme.surfaceHover : "#26FFFFFF"
                            visible: artImage.status !== Image.Ready
                            Login.Glyph {
                                anchors.centerIn: parent
                                name: "music"
                                size: media.px(30)
                                color: media.theme ? media.theme.textMuted : "#D9D5E6"
                            }
                        }
                        Image {
                            id: artImage
                            anchors.fill: parent
                            // The copy may still be on its way when a new song starts: look again
                            // (a new address each time, so the picture is read again).
                            readonly property string wanted: media.artSource(box.model.artUrl)
                            property int tries: 0
                            onWantedChanged: tries = 0
                            source: wanted === "" ? "" : tries > 0 ? wanted + "?try=" + tries : wanted
                            cache: false
                            Timer {
                                interval: 2000
                                running: artImage.status === Image.Error && artImage.tries < 15
                                onTriggered: artImage.tries++
                            }
                            sourceSize.width: width * 2
                            sourceSize.height: height * 2
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            // The software renderer has no effects: show the square picture there.
                            visible: status === Image.Ready && GraphicsInfo.api === GraphicsInfo.Software
                        }
                        Rectangle {
                            id: artMask
                            anchors.fill: parent
                            radius: media.px(14)
                            visible: false
                            layer.enabled: true
                        }
                        // The picture with round corners.
                        MultiEffect {
                            anchors.fill: parent
                            source: artImage
                            visible: artImage.status === Image.Ready && GraphicsInfo.api !== GraphicsInfo.Software
                            maskEnabled: true
                            maskSource: artMask
                            maskThresholdMin: 0.5
                            maskSpreadAtMin: 1.0
                        }
                    }

                    Column {
                        width: parent.width - art.width - parent.spacing
                        anchors.verticalCenter: art.verticalCenter
                        spacing: media.px(3)
                        Text {
                            width: parent.width
                            text: box.model.identity || ""
                            color: media.theme ? media.theme.accentText : "#C9B3FF"
                            font.family: "Inter"
                            font.pixelSize: media.px(12)
                            font.weight: Font.DemiBold
                            font.capitalization: Font.AllUppercase
                            font.letterSpacing: media.px(1)
                            elide: Text.ElideRight
                            textFormat: Text.PlainText
                        }
                        Text {
                            width: parent.width
                            text: box.model.track || ""
                            color: media.theme ? media.theme.text : "#FFFFFF"
                            font.family: "Inter"
                            font.pixelSize: media.px(18)
                            font.weight: Font.Bold
                            elide: Text.ElideRight
                            textFormat: Text.PlainText
                        }
                        Text {
                            width: parent.width
                            visible: text !== ""
                            text: box.model.artist || ""
                            color: media.theme ? media.theme.textMuted : "#D9D5E6"
                            font.family: "Inter"
                            font.pixelSize: media.px(14)
                            elide: Text.ElideRight
                            textFormat: Text.PlainText
                        }
                    }
                }

                // Progress of the song.
                Column {
                    width: parent.width
                    spacing: media.px(5)
                    visible: box.player && box.player.length > 0
                    Rectangle {
                        width: parent.width
                        height: media.px(4)
                        radius: height / 2
                        color: media.theme ? media.theme.line : "#24FFFFFF"
                        Rectangle {
                            height: parent.height
                            radius: parent.radius
                            width: box.player && box.player.length > 0
                                   ? Math.min(1, box.position / box.player.length) * parent.width : 0
                            color: media.theme ? media.theme.accent : "#9660F8"
                            Behavior on width { NumberAnimation { duration: 900 } }
                        }
                    }
                    Item {
                        width: parent.width
                        height: elapsed.implicitHeight
                        Text {
                            id: elapsed
                            text: media.clock(box.position)
                            color: media.theme ? media.theme.textFaint : "#9B95B0"
                            font.family: "Inter"
                            font.pixelSize: media.px(12)
                        }
                        Text {
                            anchors.right: parent.right
                            text: box.player ? media.clock(box.player.length) : ""
                            color: media.theme ? media.theme.textFaint : "#9B95B0"
                            font.family: "Inter"
                            font.pixelSize: media.px(12)
                        }
                    }
                }

                // Previous, play or pause, next.
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: media.px(18)
                    enabled: box.model.canControl === true

                    MediaButton {
                        glyph: "previous"
                        enabled: box.model.canGoPrevious === true
                        onClicked: box.player.Previous()
                    }
                    MediaButton {
                        glyph: box.playing ? "pause" : "play"
                        main: true
                        onClicked: box.player.PlayPause()
                    }
                    MediaButton {
                        glyph: "next"
                        enabled: box.model.canGoNext === true
                        onClicked: box.player.Next()
                    }
                }
            }
        }
    }

    component MediaButton: Rectangle {
        id: button
        property string glyph: "play"
        property bool main: false
        signal clicked()

        width: media.px(main ? 48 : 40)
        height: width
        radius: width / 2
        opacity: enabled ? 1 : 0.4
        color: main ? (media.theme ? (area.pressed ? media.theme.accentPressed : area.containsMouse ? media.theme.accentHover : media.theme.accent) : "#9660F8")
                    : (area.pressed ? (media.theme ? media.theme.surfacePressed : "#38FFFFFF")
                                    : area.containsMouse ? (media.theme ? media.theme.surfaceHover : "#26FFFFFF") : "transparent")
        // Springs, as on rust-glass: the button gives under the finger and comes back.
        scale: area.pressed ? 0.88 : area.containsMouse ? 1.06 : 1
        Behavior on color { ColorAnimation { duration: 120 } }
        Behavior on scale { SpringAnimation { spring: 6; damping: 0.32; epsilon: 0.002 } }
        // A halo around the main button.
        Rectangle {
            visible: button.main
            anchors.centerIn: parent
            width: parent.width + media.px(10)
            height: width
            radius: width / 2
            color: "transparent"
            border.width: media.px(4)
            border.color: media.theme ? Qt.rgba(media.theme.accent.r, media.theme.accent.g, media.theme.accent.b, 0.25) : "#409660F8"
        }

        Login.Glyph {
            anchors.centerIn: parent
            name: button.glyph
            size: media.px(button.main ? 20 : 18)
            color: button.main ? "#FFFFFF" : (media.theme ? media.theme.text : "#FFFFFF")
        }
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                button.clicked();
                if (media.theme) {
                    media.theme.wake();
                    media.theme.focusPassword();
                }
            }
        }
    }
}
