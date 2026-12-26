// The Start of the Side and Dock taskbars, one page with no switching: the
// person on top (StartHeader), the pinned apps, then every app.
//   Side ("list"): a tall drawer along the bar, every app A to Z in a list.
//   Dock ("grid"): a wide panel under the top bar, every app as big icons.
// It has no search box: the taskbar has the search, and typing anywhere in
// Start goes to it (the frame does that). Same signals as StartView.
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

    // "list" (Side) or "grid" (Dock)
    property string kind: "list"
    readonly property int sidePadding: kind === "grid" ? 28 : 20
    readonly property int pinColumns: Math.max(3, Math.min(Menu.columns, Math.floor((width - 2 * sidePadding) / 88)))

    function reset() {
        grid.page = 0
        grid.currentIndex = 0
        grid.keysUsed = false
        header.refresh()
        if (allLoader.item)
            allLoader.item.reset()
        grid.forceActiveFocus()
    }

    function showMenu(id, inPinned, globalPoint) {
        const p = view.mapFromGlobal(globalPoint.x, globalPoint.y)
        appMenu.openFor(id, inPinned, p)
    }

    // Tab and Shift+Tab: account, pinned, every app, the folder buttons, power
    function focusChain() {
        const chain = [header.accountButton, grid]
        if (allLoader.item)
            chain.push(allLoader.item)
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

    SectionHeader {
        id: pinnedHeader
        anchors { top: header.bottom; topMargin: 14; left: parent.left; right: parent.right
                  leftMargin: view.sidePadding; rightMargin: view.sidePadding }
        title: i18nd("choutes_shell_start", "Pinned")
    }

    PinnedGrid {
        id: grid
        objectName: "pinnedGrid"
        anchors { top: pinnedHeader.bottom; topMargin: 6; left: parent.left; right: parent.right
                  leftMargin: view.sidePadding; rightMargin: view.sidePadding }
        model: view.backend ? view.backend.pinnedModel : null
        rows: view.kind === "grid" ? 1 : 2
        columns: view.pinColumns
        focus: true
        onLaunch: row => view.backend.trigger(view.backend.pinnedModel, row)
        onMoved: (from, to) => view.backend.movePin(from, to)
        onMenuRequested: (row, favoriteId, at) => view.showMenu(favoriteId, true, at)
        Keys.onDownPressed: event => { if (allLoader.item) allLoader.item.forceActiveFocus(Qt.TabFocusReason) }
        Keys.onUpPressed: event => header.accountButton.forceActiveFocus(Qt.TabFocusReason)
    }

    Rectangle {
        id: line
        anchors { top: grid.bottom; topMargin: 10; left: parent.left; right: parent.right
                  leftMargin: view.sidePadding; rightMargin: view.sidePadding }
        height: 1
        color: Tokens.strokeDivider
    }

    SectionHeader {
        id: allHeader
        anchors { top: line.bottom; topMargin: 10; left: parent.left; right: parent.right
                  leftMargin: view.sidePadding; rightMargin: view.sidePadding }
        title: i18nd("choutes_shell_start", "All apps")
    }

    Loader {
        id: allLoader
        anchors { top: allHeader.bottom; topMargin: 6; left: parent.left; right: parent.right; bottom: parent.bottom
                  leftMargin: view.sidePadding - 12; rightMargin: view.sidePadding - 20; bottomMargin: 12 }
        sourceComponent: AllAppsView {
            objectName: "allApps"
            backend: view.backend
            viewKind: view.kind
            onMenuRequested: (app, at) => view.showMenu(app.favoriteId, false, at)
        }
    }
}
