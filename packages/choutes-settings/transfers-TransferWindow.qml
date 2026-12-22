import QtQuick
import QtQuick.Window
import org.kde.kirigami as Kirigami
import org.kde.notificationmanager as NotificationManager

// The ChoutesOS transfer window: copying, moving and deleting files in Dolphin show their progress
// here, in a window of its own that can be dragged anywhere, like on Windows, instead of in a
// notification in the corner. It opens shortly after a transfer starts and closes when the last one
// ends. Close hides it until the next transfer starts; the transfer itself goes on.
Window {
    id: win

    property alias apps: view.apps
    property alias view: view
    property alias jobsModel: jobs
    property bool closedByUser: false

    title: view.shownCount > 1 ? qsTr("%1 operations running").arg(view.shownCount)
                               : qsTr("%1% complete").arg(view.overall)
    flags: Qt.Window | Qt.FramelessWindowHint
    color: "transparent"
    transientParent: null
    width: view.implicitWidth
    height: view.implicitHeight
    minimumWidth: width
    maximumWidth: width
    visible: false

    // the colours of the colour scheme: ChoutesOS Dark or Light, with the chosen accent colour
    Item {
        id: theme
        Kirigami.Theme.colorSet: Kirigami.Theme.Window
        // keep the accent colour bright when another window has the focus
        Kirigami.Theme.colorGroup: Kirigami.Theme.Active
        Kirigami.Theme.inherit: false
    }
    QtObject {
        id: colours
        readonly property color window: theme.Kirigami.Theme.backgroundColor
        readonly property bool dark: (window.r * 0.299 + window.g * 0.587 + window.b * 0.114) < 0.5
        readonly property color text: theme.Kirigami.Theme.textColor
        readonly property color subtle: theme.Kirigami.Theme.disabledTextColor
        readonly property color accent: theme.Kirigami.Theme.highlightColor
        readonly property color positive: theme.Kirigami.Theme.positiveTextColor
        readonly property color neutral: theme.Kirigami.Theme.neutralTextColor
        readonly property color negative: theme.Kirigami.Theme.negativeTextColor
    }

    NotificationManager.Notifications {
        id: jobs
        showNotifications: false
        showJobs: true
        showExpired: true
        showDismissed: true
        groupMode: NotificationManager.Notifications.GroupDisabled
    }

    TransferView {
        id: view
        pal: colours
        model: jobs
        onPauseRequested: index => jobs.suspendJob(jobs.index(index, 0))
        onResumeRequested: index => jobs.resumeJob(jobs.index(index, 0))
        onCancelRequested: index => jobs.killJob(jobs.index(index, 0))
        onMinimizeRequested: win.showMinimized()
        onCloseRequested: {
            win.closedByUser = true
            win.hide()
        }
        onMoveRequested: win.startSystemMove()

        // a new transfer brings the window back, also after Close
        property int lastRunning: 0
        onRunningCountChanged: {
            if (runningCount > lastRunning)
                win.closedByUser = false
            lastRunning = runningCount
            win.refresh()
        }
        onShownCountChanged: win.refresh()
    }

    function refresh() {
        if (view.shownCount > 0 && !closedByUser) {
            hideTimer.stop()
            if (!visible && !showTimer.running)
                showTimer.start()
        } else {
            showTimer.stop()
            if (visible && !hideTimer.running)
                hideTimer.start()
        }
    }

    // short transfers end before the window would open: wait a moment, as Windows does
    Timer {
        id: showTimer
        interval: 450
        onTriggered: {
            if (view.shownCount === 0 || win.closedByUser)
                return
            if (win.screen) {
                win.x = win.screen.virtualX + (win.screen.width - win.width) / 2
                win.y = win.screen.virtualY + (win.screen.height - win.height) / 2
            }
            win.show()
            win.raise()
            view.popIn()
        }
    }
    Timer {
        id: hideTimer
        interval: 350
        onTriggered: if (view.shownCount === 0 || win.closedByUser) win.hide()
    }
}
