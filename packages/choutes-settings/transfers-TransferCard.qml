import QtQuick
import QtQuick.Layouts
import "util.js" as Util

// One copy, move or delete in the transfer window: what it does, how far it is, pause and cancel,
// the speed graph and the details. When it ends it shows a check mark, then folds away.
Item {
    id: card

    property var pal
    property var job                    // the job of the notifications model, or a stand-in
    property bool details: true
    property bool first: true
    signal pauseRequested()
    signal resumeRequested()
    signal cancelRequested()

    // 0 stopped (ended), 1 running, 2 paused, as in NotificationManager.Notifications.JobState
    readonly property int jobState: job ? job.state : 0
    readonly property bool paused: jobState === 2
    readonly property bool failed: jobState === 0 && job && job.error !== 0
    // a job that had already ended when the window started stays out of sight
    property bool seenRunning: false
    readonly property bool done: seenRunning && jobState === 0
    property bool gone: !seenRunning
    // only the programs the window is for (Dolphin); the rest keep their usual notification
    property bool wanted: true
    readonly property bool shown: !gone && wanted

    readonly property real percent: job ? Math.max(0, Math.min(100, job.percentage)) : 0
    readonly property real totalBytes: job ? Number(job.totalBytes) : 0
    readonly property real processedBytes: job ? Number(job.processedBytes) : 0
    readonly property real speed: job ? Number(job.speed) : 0
    readonly property int totalItems: job ? Math.max(Number(job.totalFiles) + Number(job.totalDirectories), Number(job.totalItems)) : 0
    readonly property int processedItems: job ? Math.max(Number(job.processedFiles) + Number(job.processedDirectories), Number(job.processedItems)) : 0

    readonly property string verb: job && job.summary ? job.summary : qsTr("Working")
    readonly property string source: job ? (job.descriptionValue1 || "") : ""
    readonly property string fileName: {
        if (!job)
            return ""
        const current = Util.lastPart(job.descriptionUrl)
        return current.length > 0 ? current : Util.lastPart(source)
    }
    readonly property string fromName: {
        if (source.length === 0)
            return ""
        // one file: its folder; several: the folder they are in, as KIO names it
        return totalItems <= 1 ? Util.parentPart(source) : Util.lastPart(source)
    }
    readonly property string toName: {
        if (!job)
            return ""
        const dest = String(job.destUrl || job.descriptionValue2 || "")
        // a file name at the end of the destination is the copy itself, not the folder
        if (fileName.length > 0 && Util.lastPart(dest) === fileName)
            return Util.parentPart(dest)
        return Util.lastPart(dest)
    }
    readonly property string headline: {
        const count = Math.max(totalItems, 1)
        const items = count === 1 ? qsTr("1 item") : qsTr("%1 items").arg(count)
        if (fromName.length > 0 && toName.length > 0)
            return qsTr("%1 %2 from %3 to %4").arg(verb).arg(items).arg(fromName).arg(toName)
        if (toName.length > 0)
            return qsTr("%1 %2 to %3").arg(verb).arg(items).arg(toName)
        if (fromName.length > 0)
            return qsTr("%1 %2 from %3").arg(verb).arg(items).arg(fromName)
        return qsTr("%1 %2").arg(verb).arg(items)
    }
    readonly property string timeLeft: {
        if (paused)
            return qsTr("Paused")
        if (totalBytes <= 0 || speed <= 0)
            return qsTr("Working it out…")
        return Util.remaining((totalBytes - processedBytes) / speed)
    }
    readonly property string itemsLeft: {
        const bytesLeft = Math.max(totalBytes - processedBytes, 0)
        // KIO counts a file as processed when it starts, so the file being copied counts as left
        const left = Math.max(totalItems - processedItems, bytesLeft > 0 ? 1 : 0)
        const size = Util.bytes(bytesLeft)
        return totalBytes > 0 ? qsTr("%1 (%2)").arg(left).arg(size) : String(left)
    }

    property var history: []
    Timer {
        interval: 500
        repeat: true
        running: card.jobState === 1 && !card.gone && card.wanted
        onTriggered: {
            // one point per half second, at most 400 (thinned evenly when a transfer runs long)
            let h = card.history
            if (h.length >= 400)
                h = h.filter((_, i) => i % 2 === 0)
            else
                h = h.slice()
            h.push([card.percent, card.speed])
            card.history = h
        }
    }
    Timer {
        id: foldTimer
        interval: card.failed ? 6000 : 2200
        onTriggered: card.gone = true
    }
    Component.onCompleted: if (jobState !== 0) { seenRunning = true; gone = false }
    onJobStateChanged: {
        if (jobState !== 0 && !seenRunning) {
            seenRunning = true
            gone = false
        } else if (jobState === 0 && seenRunning) {
            foldTimer.restart()
        }
    }

    implicitHeight: shown ? column.implicitHeight + 32 : 0
    height: implicitHeight
    clip: true
    opacity: shown ? 1 : 0
    Behavior on implicitHeight { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
    Behavior on opacity { NumberAnimation { duration: 200 } }

    Rectangle {
        visible: !card.first
        width: parent.width
        height: 1
        color: Qt.rgba(card.pal.text.r, card.pal.text.g, card.pal.text.b, 0.08)
    }

    ColumnLayout {
        id: column
        x: 20
        y: 16
        width: parent.width - 40
        spacing: 8

        Text {
            Layout.fillWidth: true
            text: card.headline
            textFormat: Text.PlainText
            elide: Text.ElideMiddle
            font.pixelSize: 13
            color: card.pal.subtle
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 4

            Text {
                Layout.fillWidth: true
                text: card.done
                      ? (card.failed ? qsTr("Couldn't finish") : qsTr("Done"))
                      : (card.paused ? qsTr("Paused at %1%").arg(Math.floor(card.percent))
                                     : qsTr("%1% complete").arg(Math.floor(card.percent)))
                textFormat: Text.PlainText
                elide: Text.ElideRight
                font.pixelSize: 20
                font.weight: Font.DemiBold
                color: card.failed ? card.pal.negative : card.pal.text
            }

            // the check mark once it is done
            Rectangle {
                visible: card.done && !card.failed
                width: 26
                height: 26
                radius: 13
                color: card.pal.positive
                scale: visible ? 1 : 0.4
                Behavior on scale { SpringAnimation { spring: 4; damping: 0.3; epsilon: 0.005 } }
                Canvas {
                    anchors.fill: parent
                    onPaint: {
                        const ctx = getContext("2d")
                        ctx.reset()
                        ctx.strokeStyle = "white"
                        ctx.lineWidth = 2.2
                        ctx.lineCap = "round"
                        ctx.lineJoin = "round"
                        ctx.beginPath()
                        ctx.moveTo(7.5, 13.5); ctx.lineTo(11.5, 17.5); ctx.lineTo(18.5, 9)
                        ctx.stroke()
                    }
                }
            }

            GlyphButton {
                visible: !card.done && card.job && card.job.suspendable
                pal: card.pal
                glyph: card.paused ? "play" : "pause"
                tip: card.paused ? qsTr("Resume") : qsTr("Pause")
                onClicked: card.paused ? card.resumeRequested() : card.pauseRequested()
            }
            GlyphButton {
                visible: !card.done && card.job && card.job.killable
                pal: card.pal
                glyph: "cancel"
                tip: qsTr("Cancel")
                onClicked: card.cancelRequested()
            }
        }

        // the progress bar: accent colour with a light that runs along it while it works
        Rectangle {
            id: track
            Layout.fillWidth: true
            Layout.topMargin: 2
            implicitHeight: 6
            radius: 3
            color: Qt.rgba(card.pal.text.r, card.pal.text.g, card.pal.text.b, 0.10)

            Rectangle {
                id: bar
                height: parent.height
                radius: 3
                width: Math.max(card.percent > 0 ? height : 0, track.width * (card.done && !card.failed ? 100 : card.percent) / 100)
                Behavior on width { NumberAnimation { duration: 450; easing.type: Easing.OutCubic } }
                clip: true
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: card.paused ? card.pal.neutral : (card.failed ? card.pal.negative : (card.done ? card.pal.positive : card.pal.accent)) }
                    GradientStop { position: 1; color: card.paused ? Qt.lighter(card.pal.neutral, 1.15) : (card.failed ? card.pal.negative : (card.done ? card.pal.positive : Qt.lighter(card.pal.accent, 1.3))) }
                }
                Rectangle {
                    id: sheen
                    width: 90
                    height: parent.height
                    visible: card.jobState === 1
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: "transparent" }
                        GradientStop { position: 0.5; color: Qt.rgba(1, 1, 1, 0.55) }
                        GradientStop { position: 1; color: "transparent" }
                    }
                    NumberAnimation on x {
                        running: sheen.visible
                        from: -sheen.width
                        to: Math.max(bar.width, 1)
                        duration: 1600
                        loops: Animation.Infinite
                        easing.type: Easing.InOutSine
                    }
                }
            }
        }

        SpeedGraph {
            visible: card.details && !card.done && card.history.length > 1
            Layout.fillWidth: true
            Layout.topMargin: 6
            pal: card.pal
            history: card.history
            speed: card.paused ? 0 : card.speed
            paused: card.paused
        }

        GridLayout {
            visible: card.details && !card.done
            Layout.fillWidth: true
            Layout.topMargin: 2
            columns: 2
            columnSpacing: 16
            rowSpacing: 4
            Text { text: qsTr("Name:"); textFormat: Text.PlainText; font.pixelSize: 13; color: card.pal.subtle }
            Text { Layout.fillWidth: true; text: card.fileName; textFormat: Text.PlainText; elide: Text.ElideMiddle; font.pixelSize: 13; color: card.pal.text }
            Text { text: qsTr("Time remaining:"); textFormat: Text.PlainText; font.pixelSize: 13; color: card.pal.subtle }
            Text { Layout.fillWidth: true; text: card.timeLeft; textFormat: Text.PlainText; font.pixelSize: 13; color: card.pal.text }
            Text { text: qsTr("Items remaining:"); textFormat: Text.PlainText; font.pixelSize: 13; color: card.pal.subtle }
            Text { Layout.fillWidth: true; text: card.itemsLeft; textFormat: Text.PlainText; font.pixelSize: 13; color: card.pal.text }
        }

        // what went wrong, in the words of the program that copied
        Text {
            visible: card.failed && card.job && String(card.job.text || "").length > 0
            Layout.fillWidth: true
            text: card.job ? String(card.job.text || "") : ""
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            font.pixelSize: 13
            color: card.pal.text
        }
    }
}
