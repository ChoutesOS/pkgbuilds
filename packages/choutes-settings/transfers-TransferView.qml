import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import QtQuick.Effects

// The look of the transfer window: a rounded glass panel in the ChoutesOS colours with a light
// along its rim and a soft glow that follows the pointer, a title row with minimize and close,
// one card per transfer, and "Fewer details / More details" at the bottom.
Item {
    id: view

    property var pal
    property alias model: repeater.model
    property bool details: true
    // desktop entries of the programs whose transfers show here; empty means every program
    property var apps: []
    readonly property int margin: 18

    signal pauseRequested(int index)
    signal resumeRequested(int index)
    signal cancelRequested(int index)
    signal minimizeRequested()
    signal closeRequested()
    signal moveRequested()

    // how many cards are on show, and how far they are together
    property int shownCount: 0
    property int runningCount: 0
    property int overall: 0
    function recount() {
        let shown = 0, sum = 0, running = 0
        for (let i = 0; i < repeater.count; ++i) {
            const c = repeater.itemAt(i)
            if (!c || !c.shown)
                continue
            ++shown
            if (!c.done) {
                sum += c.percent
                ++running
            }
        }
        shownCount = shown
        runningCount = running
        overall = running > 0 ? Math.floor(sum / running) : 100
    }
    Timer {
        interval: 250
        repeat: true
        running: true
        onTriggered: view.recount()
    }

    function cardAt(i) {
        return repeater.itemAt(i)
    }

    function popIn() {
        surface.opacity = 0
        surface.scale = 0.94
        surface.opacity = 1
        surface.scale = 1
    }

    implicitWidth: 480 + 2 * margin
    implicitHeight: surface.height + 2 * margin

    RectangularShadow {
        anchors.fill: surface
        radius: surface.radius
        blur: 22
        spread: 0
        offset.y: 6
        color: Qt.rgba(0, 0, 0, view.pal.dark ? 0.55 : 0.22)
        opacity: surface.opacity
        scale: surface.scale
    }

    Rectangle {
        id: surface
        x: view.margin
        y: view.margin
        width: 480
        height: content.implicitHeight + 2
        radius: 12
        transformOrigin: Item.Top
        Behavior on opacity { NumberAnimation { duration: 180 } }
        Behavior on scale { SpringAnimation { spring: 3.5; damping: 0.28; epsilon: 0.002 } }
        Behavior on height { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }

        // the rim: light at the top, almost nothing at the bottom
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.rgba(1, 1, 1, view.pal.dark ? 0.20 : 0.95) }
            GradientStop { position: 0.35; color: Qt.rgba(1, 1, 1, view.pal.dark ? 0.07 : 0.6) }
            GradientStop { position: 1; color: Qt.rgba(view.pal.text.r, view.pal.text.g, view.pal.text.b, view.pal.dark ? 0.06 : 0.14) }
        }

        Rectangle {
            id: body
            anchors.fill: parent
            anchors.margins: 1
            radius: parent.radius - 1
            clip: true
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.lighter(view.pal.window, view.pal.dark ? 1.18 : 1.02) }
                GradientStop { position: 1; color: view.pal.window }
            }

            // the inner glow of the accent colour in the top corner
            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeWidth: -1
                    fillGradient: RadialGradient {
                        centerX: 0; centerY: 0; focalX: 0; focalY: 0
                        centerRadius: 320
                        GradientStop { position: 0; color: Qt.rgba(view.pal.accent.r, view.pal.accent.g, view.pal.accent.b, view.pal.dark ? 0.16 : 0.09) }
                        GradientStop { position: 1; color: "transparent" }
                    }
                    PathRectangle { x: 0; y: 0; width: body.width; height: body.height }
                }
            }

            // the light that follows the pointer
            Shape {
                anchors.fill: parent
                opacity: hover.hovered ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 250 } }
                ShapePath {
                    strokeWidth: -1
                    fillGradient: RadialGradient {
                        centerX: hover.point.position.x; centerY: hover.point.position.y
                        focalX: centerX; focalY: centerY
                        centerRadius: 180
                        GradientStop { position: 0; color: Qt.rgba(1, 1, 1, view.pal.dark ? 0.06 : 0.35) }
                        GradientStop { position: 1; color: "transparent" }
                    }
                    PathRectangle { x: 0; y: 0; width: body.width; height: body.height }
                }
            }
            HoverHandler { id: hover }
        }

        ColumnLayout {
            id: content
            x: 1
            y: 1
            width: parent.width - 2
            spacing: 0

            // title row: drag it to move the window
            Item {
                Layout.fillWidth: true
                implicitHeight: 44

                DragHandler {
                    target: null
                    onActiveChanged: if (active) view.moveRequested()
                }

                // a small mark in the accent colour: two arrows, the sign of a transfer
                Rectangle {
                    id: mark
                    x: 16
                    anchors.verticalCenter: parent.verticalCenter
                    width: 22
                    height: 22
                    radius: 6
                    gradient: Gradient {
                        GradientStop { position: 0; color: Qt.lighter(view.pal.accent, 1.25) }
                        GradientStop { position: 1; color: view.pal.accent }
                    }
                    Canvas {
                        anchors.fill: parent
                        onPaint: {
                            const ctx = getContext("2d")
                            ctx.reset()
                            ctx.strokeStyle = "white"
                            ctx.lineWidth = 1.6
                            ctx.lineCap = "round"
                            ctx.lineJoin = "round"
                            ctx.beginPath()
                            ctx.moveTo(6, 8.5); ctx.lineTo(16, 8.5); ctx.moveTo(13, 5.5); ctx.lineTo(16, 8.5); ctx.lineTo(13, 11.5)
                            ctx.moveTo(16, 13.5); ctx.lineTo(6, 13.5); ctx.moveTo(9, 10.5); ctx.lineTo(6, 13.5); ctx.lineTo(9, 16.5)
                            ctx.stroke()
                        }
                    }
                }

                Text {
                    anchors.left: mark.right
                    anchors.leftMargin: 10
                    anchors.right: buttons.left
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    text: view.shownCount > 1
                          ? qsTr("%1 operations running").arg(view.shownCount)
                          : qsTr("%1% complete").arg(view.overall)
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    font.pixelSize: 13
                    color: view.pal.text
                }

                Row {
                    id: buttons
                    anchors.right: parent.right
                    anchors.rightMargin: 6
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2
                    GlyphButton {
                        width: 40
                        height: 30
                        pal: view.pal
                        glyph: "minimize"
                        tip: qsTr("Minimize")
                        onClicked: view.minimizeRequested()
                    }
                    GlyphButton {
                        width: 40
                        height: 30
                        pal: view.pal
                        glyph: "close"
                        danger: true
                        tip: qsTr("Close")
                        onClicked: view.closeRequested()
                    }
                }
            }

            Repeater {
                id: repeater
                delegate: TransferCard {
                    required property int index
                    required property var model
                    Layout.fillWidth: true
                    pal: view.pal
                    job: model.jobDetails !== undefined ? model.jobDetails : model.modelData
                    details: view.details
                    wanted: view.apps.length === 0 || view.apps.indexOf(String(model.desktopEntry || "")) >= 0
                    first: {
                        // the first card on show has no line above it
                        for (let i = 0; i < index; ++i) {
                            const c = repeater.itemAt(i)
                            if (c && c.shown)
                                return false
                        }
                        return true
                    }
                    onPauseRequested: view.pauseRequested(index)
                    onResumeRequested: view.resumeRequested(index)
                    onCancelRequested: view.cancelRequested(index)
                    onShownChanged: view.recount()
                }
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 1
                color: Qt.rgba(view.pal.text.r, view.pal.text.g, view.pal.text.b, 0.08)
            }

            // Fewer details / More details
            Item {
                Layout.fillWidth: true
                implicitHeight: 42
                Rectangle {
                    id: toggle
                    x: 10
                    anchors.verticalCenter: parent.verticalCenter
                    width: toggleRow.implicitWidth + 20
                    height: 30
                    radius: 6
                    color: toggleMouse.containsMouse ? Qt.rgba(view.pal.text.r, view.pal.text.g, view.pal.text.b, 0.07) : "transparent"
                    Behavior on color { ColorAnimation { duration: 120 } }
                    scale: toggleMouse.pressed ? 0.95 : 1
                    Behavior on scale { SpringAnimation { spring: 6; damping: 0.35; epsilon: 0.005 } }
                    Row {
                        id: toggleRow
                        anchors.centerIn: parent
                        spacing: 6
                        GlyphButton {
                            width: 16
                            height: 16
                            enabled: false
                            pal: view.pal
                            glyph: view.details ? "up" : "down"
                            anchors.verticalCenter: parent.verticalCenter
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: view.details ? qsTr("Fewer details") : qsTr("More details")
                            textFormat: Text.PlainText
                            font.pixelSize: 13
                            color: view.pal.text
                        }
                    }
                    MouseArea {
                        id: toggleMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: view.details = !view.details
                    }
                    Accessible.role: Accessible.Button
                    Accessible.name: view.details ? qsTr("Fewer details") : qsTr("More details")
                }
            }
        }
    }
}
