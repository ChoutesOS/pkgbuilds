// SPDX-License-Identifier: GPL-3.0-or-later
// Live wallpaper of ChoutesOS: a GIF or a video, looped and silent, chosen in
// Settings > Personalization > Background. It stops while a window covers the
// desktop or the computer runs on its battery (when Settings says so), so it
// costs nothing when nobody sees it.
import QtQuick
import QtMultimedia
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as P5Support
import org.kde.taskmanager as TaskManager

WallpaperItem {
    id: root

    readonly property string source: root.configuration.Source || ""
    readonly property string still: root.configuration.Still || ""
    readonly property bool gif: source.toLowerCase().endsWith(".gif")
    readonly property bool onBattery: {
        const ac = power.data["AC Adapter"]
        return ac !== undefined && ac["Plugged in"] === false
    }
    property int covering: 0
    readonly property bool paused: (root.configuration.PauseCovered && covering > 0)
                                   || (root.configuration.PauseOnBattery && onBattery)

    Rectangle {
        anchors.fill: parent
        color: "black"
    }

    // shown at once, and in place of the motion while it is paused
    Image {
        anchors.fill: parent
        source: root.still
        visible: root.still !== ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        sourceSize: Qt.size(root.width, root.height)
    }

    AnimatedImage {
        anchors.fill: parent
        visible: root.gif && status === AnimatedImage.Ready
        source: root.gif ? root.source : ""
        fillMode: Image.PreserveAspectCrop
        paused: root.paused
        cache: false
        asynchronous: true
    }

    Video {
        id: video
        anchors.fill: parent
        visible: !root.gif && root.source !== ""
        source: root.gif ? "" : root.source
        loops: MediaPlayer.Infinite
        muted: true
        fillMode: VideoOutput.PreserveAspectCrop
        onSourceChanged: if (source != "" && !root.paused) play()
        Component.onCompleted: if (source != "" && !root.paused) play()
    }

    onPausedChanged: {
        if (root.gif || root.source === "")
            return
        if (paused)
            video.pause()
        else
            video.play()
    }

    P5Support.DataSource {
        id: power
        engine: "powermanagement"
        connectedSources: ["AC Adapter"]
    }

    // windows that fill the screen on this desktop: the wallpaper is out of sight
    TaskManager.VirtualDesktopInfo { id: desktops }
    TaskManager.ActivityInfo { id: activities }
    TaskManager.TasksModel {
        id: tasks
        groupMode: TaskManager.TasksModel.GroupDisabled
        filterByVirtualDesktop: true
        virtualDesktop: desktops.currentDesktop
        filterByActivity: true
        activity: activities.currentActivity
        filterMinimized: true
    }
    Repeater {
        model: tasks
        delegate: Item {
            readonly property bool covers: model.IsMaximized === true || model.IsFullScreen === true
            onCoversChanged: root.covering += covers ? 1 : -1
            Component.onCompleted: if (covers) root.covering += 1
            Component.onDestruction: if (covers) root.covering -= 1
        }
    }
}
