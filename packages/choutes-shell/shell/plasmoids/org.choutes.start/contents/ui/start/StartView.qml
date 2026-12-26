// The ChoutesOS Start: the person on top (picture, greeting, name, the
// folder buttons and power), Pinned (with "All apps" to switch to the list
// of every app) and Recent on the left, Places on the right. It has no
// search box: the taskbar has the search, and typing anywhere in Start goes
// to it (the frame does that).
//
// The frame (StartFrame.qml) uses:
//   signal requestClose()            the view is done (an app started)
//   signal requestSearch(string)     search was asked for
//   property string pendingText      text typed before the view was ready
//   property var backend             Backend.qml, or a stand-in in tests
import QtQuick
import org.choutes.ui
import org.choutes.shell

import ".."
import "../menulogic.js" as Menu

FocusScope {
    id: view

    signal requestClose()
    signal requestSearch(string text)
    property string pendingText: ""
    property var backend: null

    // "pinned" or "all"
    property string page: "pinned"
    property bool allWanted: false
    readonly property string layout: ShellSettings.startLayout
    readonly property int extraTileHeight: grid.cellHeight - Menu.cellHeight
    readonly property int pinnedRows: Menu.pinnedRows(height - 4 * extraTileHeight, layout)
    // recent files, new apps and most used each have their own key; the
    // section goes when all three are off
    readonly property int recommendedCount: Menu.recommendedCount(height - pinnedRows * extraTileHeight, layout,
        ShellSettings.startRecommended || ShellSettings.startRecentApps || ShellSettings.startMostUsed)
    readonly property int sidePadding: 28
    // Places, on the right of Pinned and Recent
    readonly property int placesWidth: 184
    readonly property int leftWidth: body.width - placesWidth - 24
    readonly property int pinColumns: Math.max(3, Math.min(Menu.columns, Math.floor(leftWidth / 92)))

    // Start opens on Pinned, page one, every time
    function reset() {
        page = "pinned"
        grid.page = 0
        grid.currentIndex = 0
        grid.keysUsed = false
        if (allLoader.item)
            allLoader.item.reset()
        header.refresh()
        grid.forceActiveFocus()
    }

    function showMenu(id, inPinned, globalPoint) {
        const p = view.mapFromGlobal(globalPoint.x, globalPoint.y)
        appMenu.openFor(id, inPinned, p)
    }

    // Tab and Shift+Tab: account, pinned, recent, places, the folder buttons, power
    function focusChain() {
        const chain = [header.accountButton]
        if (page === "pinned") {
            chain.push(grid)
            if (recommended.visible)
                chain.push(recommended)
        } else if (allLoader.item) {
            chain.push(picker.currentButton, allLoader.item)
        }
        chain.push(places)
        return chain.concat(header.folderItems(), [header.powerButton])
    }
    function cycle(step) {
        const chain = focusChain()
        let i = chain.findIndex(it => it.activeFocus)
        i = (i + step + chain.length) % chain.length
        chain[i].forceActiveFocus(Qt.TabFocusReason)
    }
    Keys.onTabPressed: cycle(1)
    Keys.onBacktabPressed: cycle(-1)

    AppMenu {
        id: appMenu
        backend: view.backend
    }

    StartHeader {
        id: header
        objectName: "startHeader"
        anchors { left: parent.left; right: parent.right; top: parent.top }
        padding: view.sidePadding
        backend: view.backend
    }

    Item {
        id: body
        anchors { left: parent.left; right: parent.right; top: header.bottom; bottom: parent.bottom
                  leftMargin: view.sidePadding; rightMargin: view.sidePadding; topMargin: 18; bottomMargin: 18 }
        clip: true

        // Pinned and Recommended
        Item {
            id: pinnedPage
            width: view.leftWidth
            height: body.height
            x: view.page === "pinned" ? 0 : -view.leftWidth * 0.25
            opacity: view.page === "pinned" ? 1 : 0
            visible: opacity > 0
            Behavior on x { NumberAnimation { duration: ShellTokens.durationNormal; easing: Motion.entrance } }
            Behavior on opacity { NumberAnimation { duration: ShellTokens.durationFast; easing: Motion.pointToPoint } }

            SectionHeader {
                id: pinnedHeader
                width: parent.width
                title: i18nd("choutes_shell_start", "Pinned")
                buttonText: i18nd("choutes_shell_start", "All apps")
                onButtonClicked: view.page = "all"
            }

            PinnedGrid {
                id: grid
                objectName: "pinnedGrid"
                anchors { top: pinnedHeader.bottom; topMargin: 8; left: parent.left; right: parent.right }
                model: view.backend ? view.backend.pinnedModel : null
                rows: view.pinnedRows
                columns: view.pinColumns
                focus: true
                onLaunch: row => view.backend.trigger(view.backend.pinnedModel, row)
                onMoved: (from, to) => view.backend.movePin(from, to)
                onMenuRequested: (row, favoriteId, at) => view.showMenu(favoriteId, true, at)
                Keys.onDownPressed: event => {
                    if (recommended.visible) recommended.forceActiveFocus(Qt.TabFocusReason)
                }
                Keys.onUpPressed: event => header.accountButton.forceActiveFocus(Qt.TabFocusReason)

                Text {
                    objectName: "pinnedEmpty"
                    anchors { left: parent.left; leftMargin: 4; top: parent.top; topMargin: 12; right: parent.right }
                    visible: grid.count === 0
                    text: i18nd("choutes_shell_start", "Pin apps here: right-click an app in All apps and choose Pin to Start.")
                    wrapMode: Text.Wrap
                    font: Tokens.body
                    color: ShellTokens.textSecondary
                }
            }

            SectionHeader {
                id: recommendedHeader
                anchors { top: grid.bottom; topMargin: 16 }
                width: parent.width
                visible: view.recommendedCount > 0
                title: i18nd("choutes_shell_start", "Recent")
            }

            RecommendedList {
                id: recommended
                objectName: "recommended"
                anchors { top: recommendedHeader.bottom; topMargin: 8; left: parent.left; right: parent.right }
                visible: view.recommendedCount > 0
                backend: view.backend
                columns: view.leftWidth >= 480 ? 2 : 1
                count: view.recommendedCount
                showFiles: ShellSettings.startRecommended
                showNewApps: ShellSettings.startRecentApps
                showMostUsed: ShellSettings.startMostUsed
                Keys.onUpPressed: grid.forceActiveFocus(Qt.TabFocusReason)
            }
        }

        // All apps, made the first time it is shown
        Item {
            id: allPage
            width: view.leftWidth
            height: body.height
            x: view.page === "all" ? 0 : view.leftWidth * 0.25
            opacity: view.page === "all" ? 1 : 0
            visible: opacity > 0
            Behavior on x { NumberAnimation { duration: ShellTokens.durationNormal; easing: Motion.entrance } }
            Behavior on opacity { NumberAnimation { duration: ShellTokens.durationFast; easing: Motion.pointToPoint } }

            SectionHeader {
                id: allHeader
                width: parent.width
                title: i18nd("choutes_shell_start", "All apps")
                buttonText: i18nd("choutes_shell_start", "Back")
                buttonBack: true
                onButtonClicked: view.page = "pinned"
            }
            ViewPicker {
                id: picker
                anchors { right: allHeader.right; rightMargin: allHeader.button.width + 12; verticalCenter: allHeader.verticalCenter }
                current: ShellSettings.startAllView
                onPicked: kind => ShellSettings.startAllView = kind
            }
            Loader {
                id: allLoader
                anchors { top: allHeader.bottom; topMargin: 8; left: parent.left; right: parent.right; bottom: parent.bottom
                          leftMargin: -12; rightMargin: -20 }
                active: view.allWanted
                sourceComponent: AllAppsView {
                    objectName: "allApps"
                    backend: view.backend
                    viewKind: ShellSettings.startAllView
                    focus: true
                    onMenuRequested: (app, at) => view.showMenu(app.favoriteId, false, at)
                }
                onLoaded: if (view.page === "all") item.forceActiveFocus()
            }
        }
        // a thin line, then Places
        Rectangle {
            x: view.leftWidth + 11
            width: 1
            height: body.height
            color: Tokens.strokeDivider
        }
        PlacesColumn {
            id: places
            objectName: "places"
            x: view.leftWidth + 24
            width: view.placesWidth
            backend: view.backend
            Keys.onLeftPressed: grid.forceActiveFocus(Qt.TabFocusReason)
        }
    }

    onPageChanged: {
        if (page === "all")
            allWanted = true
        if (page === "all" && allLoader.item)
            allLoader.item.forceActiveFocus()
        else if (page === "pinned")
            grid.forceActiveFocus()
    }
    Keys.onPressed: event => {
        if (event.key === Qt.Key_Backspace && page === "all") {
            page = "pinned"
            event.accepted = true
        }
    }
}
