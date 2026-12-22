import QtQuick
import "util.js" as Util

// The speed of one transfer over time: an area in the accent colour, a line on top, and a dashed
// line at the current speed with its value, like the copy window of Windows.
Item {
    id: graph

    property var pal
    property var history: []    // bytes per second, oldest first, one point every half second
    property real speed: 0
    property bool paused: false
    property int span: 90       // points across the width (45 seconds)

    implicitHeight: 84

    readonly property real peakTop: {
        let peak = Math.max(speed, 1)
        for (let i = 0; i < history.length; ++i)
            peak = Math.max(peak, history[i])
        return peak * 1.2
    }

    Rectangle {
        anchors.fill: parent
        radius: 8
        color: Qt.rgba(graph.pal.text.r, graph.pal.text.g, graph.pal.text.b, 0.035)
        border.width: 1
        border.color: Qt.rgba(graph.pal.text.r, graph.pal.text.g, graph.pal.text.b, 0.08)
    }

    Canvas {
        id: canvas
        anchors.fill: parent
        anchors.margins: 1
        property color accent: graph.paused ? graph.pal.neutral : graph.pal.accent
        onAccentChanged: requestPaint()
        onWidthChanged: requestPaint()
        Connections {
            target: graph
            function onHistoryChanged() { canvas.requestPaint() }
            function onPeakTopChanged() { canvas.requestPaint() }
        }
        onPaint: {
            const ctx = getContext("2d")
            ctx.reset()
            const h = graph.history
            const n = h.length
            if (n < 2)
                return
            const step = width / (graph.span - 1)
            const first = Math.max(0, n - graph.span)
            const x0 = width - (n - 1 - first) * step
            const y = v => height - 2 - (v / graph.peakTop) * (height - 10)

            ctx.save()
            ctx.beginPath()
            ctx.roundedRect(0, 0, width, height, 7, 7)
            ctx.clip()

            ctx.beginPath()
            ctx.moveTo(x0, height)
            for (let i = first; i < n; ++i)
                ctx.lineTo(x0 + (i - first) * step, y(h[i]))
            ctx.lineTo(x0 + (n - 1 - first) * step, height)
            ctx.closePath()
            const g = ctx.createLinearGradient(0, 0, 0, height)
            g.addColorStop(0, Qt.rgba(accent.r, accent.g, accent.b, 0.42))
            g.addColorStop(1, Qt.rgba(accent.r, accent.g, accent.b, 0.04))
            ctx.fillStyle = g
            ctx.fill()

            ctx.beginPath()
            for (let i = first; i < n; ++i) {
                const px = x0 + (i - first) * step
                if (i === first)
                    ctx.moveTo(px, y(h[i]))
                else
                    ctx.lineTo(px, y(h[i]))
            }
            ctx.strokeStyle = accent
            ctx.lineWidth = 2
            ctx.lineJoin = "round"
            ctx.stroke()
            ctx.restore()
        }
    }

    // the current speed: a dashed line across and its value above it
    Item {
        id: now
        visible: graph.speed > 0 && graph.history.length > 1
        width: parent.width
        height: 1
        y: Math.round(graph.height - 2 - (graph.speed / graph.peakTop) * (graph.height - 10))
        Behavior on y { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
        Row {
            anchors.verticalCenter: parent.verticalCenter
            x: 1
            spacing: 3
            Repeater {
                model: Math.max(0, Math.floor((graph.width - 2) / 7))
                Rectangle {
                    width: 4
                    height: 1
                    color: Qt.rgba(graph.pal.text.r, graph.pal.text.g, graph.pal.text.b, 0.45)
                }
            }
        }
        Text {
            anchors.right: parent.right
            anchors.rightMargin: 8
            y: parent.y < height + 6 ? 4 : -height - 3
            text: qsTr("Speed: %1").arg(Util.speed(graph.speed))
            textFormat: Text.PlainText
            font.pixelSize: 12
            color: graph.pal.text
        }
    }
}
