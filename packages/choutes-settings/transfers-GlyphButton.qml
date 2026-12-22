import QtQuick

// A small round button with a drawn glyph, in the style of Windows 11: no frame, a soft fill on
// hover, a spring on press. The glyphs are drawn, so they look the same with every icon theme.
Item {
    id: button

    property string glyph: "close"     // pause, play, cancel, close, minimize, up, down
    property var pal
    property color ink: pal.text
    property color hoverFill: Qt.rgba(ink.r, ink.g, ink.b, 0.09)
    property bool danger: false
    property string tip: ""
    signal clicked()

    implicitWidth: 32
    implicitHeight: 32
    Accessible.role: Accessible.Button
    Accessible.name: tip
    Accessible.onPressAction: button.clicked()

    Rectangle {
        id: fill
        anchors.fill: parent
        radius: button.glyph === "close" || button.glyph === "minimize" ? 6 : width / 2
        color: mouse.containsMouse
               ? (button.danger ? button.pal.negative : button.hoverFill)
               : "transparent"
        Behavior on color { ColorAnimation { duration: 120 } }
        scale: mouse.pressed ? 0.88 : 1
        Behavior on scale { SpringAnimation { spring: 6; damping: 0.35; epsilon: 0.005 } }

        Canvas {
            id: canvas
            anchors.centerIn: parent
            width: 16
            height: 16
            property color c: mouse.containsMouse && button.danger ? "white" : button.ink
            onCChanged: requestPaint()
            Connections {
                target: button
                function onGlyphChanged() { canvas.requestPaint() }
            }
            onPaint: {
                const ctx = getContext("2d")
                ctx.reset()
                ctx.strokeStyle = c
                ctx.fillStyle = c
                ctx.lineWidth = 1.5
                ctx.lineCap = "round"
                ctx.lineJoin = "round"
                switch (button.glyph) {
                case "pause":
                    ctx.fillRect(4, 3, 2.5, 10)
                    ctx.fillRect(9.5, 3, 2.5, 10)
                    break
                case "play":
                    ctx.beginPath()
                    ctx.moveTo(5, 3); ctx.lineTo(13, 8); ctx.lineTo(5, 13); ctx.closePath()
                    ctx.fill()
                    break
                case "cancel":
                case "close":
                    ctx.beginPath()
                    ctx.moveTo(4, 4); ctx.lineTo(12, 12)
                    ctx.moveTo(12, 4); ctx.lineTo(4, 12)
                    ctx.stroke()
                    break
                case "minimize":
                    ctx.beginPath()
                    ctx.moveTo(3.5, 8); ctx.lineTo(12.5, 8)
                    ctx.stroke()
                    break
                case "up":
                    ctx.beginPath()
                    ctx.moveTo(4, 10); ctx.lineTo(8, 6); ctx.lineTo(12, 10)
                    ctx.stroke()
                    break
                case "down":
                    ctx.beginPath()
                    ctx.moveTo(4, 6); ctx.lineTo(8, 10); ctx.lineTo(12, 6)
                    ctx.stroke()
                    break
                }
            }
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        onClicked: button.clicked()
    }
}
