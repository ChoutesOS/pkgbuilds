import QtQuick
import org.kde.notificationmanager as NotificationManager
import "file:///usr/share/plasma/plasmoids/org.choutes.transfers/contents/ui"

// Test of the transfer window with the real notifications model: a real KIO copy reports to it.
// Takes pictures while it runs, while it is paused and when it is done, and checks each step.
QtObject {
    id: test

    property string out: Qt.application.arguments[Qt.application.arguments.length - 1]
    property int step: 0
    property real t0: Date.now()

    function log(s) {
        console.warn("TEST " + ((Date.now() - t0) / 1000).toFixed(1) + "s " + s)
    }
    function shot(name) {
        w.contentItem.grabToImage(function (r) {
            r.saveToFile(test.out + "/" + name + ".png")
            test.log("picture " + name)
        })
    }
    function card() {
        for (let i = 0; i < w.jobsModel.count; ++i) {
            const c = w.view.cardAt(i)
            if (c && (c.shown || c.done))
                return c
        }
        return null
    }

    property NotificationManager.Settings settings: NotificationManager.Settings {}

    property TransferWindow w: TransferWindow {
        apps: ["org.kde.dolphin"]
        onVisibleChanged: test.log("window visible=" + visible + " title=" + title)
    }

    property Timer driver: Timer {
        interval: 100
        repeat: true
        running: true
        property real at: 0
        onTriggered: {
            const now = Date.now()
            const c = test.card()
            switch (test.step) {
            case 0:
                test.log("popups hidden for: " + JSON.stringify(test.settings.popupBlacklistedApplications)
                         + " jobs in notifications: " + test.settings.jobsInNotifications)
                test.step = 1
                break
            case 1: // wait for the window
                if (w.visible && c) {
                    test.log("card: " + c.headline + " | " + c.fileName + " | " + c.percent + "%")
                    at = now
                    test.step = 2
                }
                break
            case 2: // let the speed graph fill, then picture it
                if (now - at > 7000) {
                    test.log("running: " + c.percent + "% speed " + c.speed + " left " + c.timeLeft + " items " + c.itemsLeft)
                    test.shot("running")
                    at = now
                    test.step = 3
                }
                break
            case 3: // pause with the window's own button action
                if (now - at > 800) {
                    w.view.pauseRequested(c.index)
                    at = now
                    test.step = 4
                }
                break
            case 4:
                if (c.paused && now - at > 2500) {
                    test.log("paused: state " + c.jobState + " at " + c.percent + "%")
                    test.shot("paused")
                    at = now
                    test.step = 5
                } else if (now - at > 15000) {
                    test.log("FAIL: pause did not take")
                    Qt.exit(3)
                }
                break
            case 5:
                if (now - at > 800) {
                    w.view.resumeRequested(c.index)
                    w.view.details = false
                    at = now
                    test.step = 6
                }
                break
            case 6:
                if (c.jobState === 1 && now - at > 2500) {
                    test.log("resumed, fewer details")
                    test.shot("fewer-details")
                    w.view.details = true
                    test.step = 7
                }
                break
            case 7: // wait for the end
                if (c.done) {
                    test.log("done: failed=" + c.failed)
                    at = now
                    test.step = 75
                }
                break
            case 75: // the picture once the card has settled
                if (now - at > 800) {
                    test.shot("done")
                    test.step = 8
                }
                break
            case 8: // the window closes by itself
                if (!w.visible) {
                    test.log("window closed by itself")
                    test.step = 9
                    Qt.callLater(Qt.quit)
                } else if (now - at > 10000) {
                    test.log("FAIL: window stayed open")
                    Qt.exit(4)
                }
                break
            }
        }
    }
}
