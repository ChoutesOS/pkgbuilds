/*
    Software: applications from Flathub and packages from the AUR, with their
    official icons, screenshots, and developers; install, open, and remove them; and the
    updates of the whole system (one ChoutesOS system update, the Flatpak applications, and the
    AUR packages). A restart is asked for only when an update changes the system (kernel,
    drivers, desktop). Follows the colours and the accent colour of the system.
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import QtQuick.Window
import QtCore
import QtQuick.Controls as Controls

Window {
    id: root
    width: 1200
    height: 780
    minimumWidth: 960
    minimumHeight: 640
    visible: true
    color: theme.c.bg
    title: qsTr("Software")
    // Pack 280: closed while it installs or updates, Software goes on without a window and closes
    // by itself when it is done; otherwise it closes now.
    onClosing: (close) => {
        if (backend.task !== "" || root.queue.length > 0) {
            close.accepted = false;
            backend.continueHidden();
            root.hide();
        } else {
            Qt.quit();
        }
    }
    Connections {
        target: backend
        function onShowRequested(page) {
            root.show();
            root.raise();
            root.requestActivate();
            if (page === "updates" || page === "installed" || page === "appimages")
                root.go(page);
        }
        function onCheckedRecently() {
            root.toastText = "ok: " + qsTr("Checked a moment ago: this is the newest list of updates.");
            root.toastOpen = true;
            toastTimer.restart();
        }
    }

    ChoutesBackdrop { }

    // home, category, search, details, installed, updates
    property string view: backend.startPage === "updates" ? "updates" : "home"
    property string backView: "home"
    property string categoryId: "games"
    property string query: ""
    property string detailKey: ""
    property int variantIndex: 0
    property bool showLog: false
    // "Copy Log" shows "Copied" for two seconds.
    property bool logCopied: false
    Timer {
        id: copiedTimer
        interval: 2000
        onTriggered: root.logCopied = false
    }
    // Installed: only applications, or everything (also libraries and tools from the AUR).
    property bool showEverything: false
    // Installed > Select: several applications chosen, then removed at once.
    property bool selecting: false
    property var selectedApps: []
    property bool confirmRemove: false
    // Pack 227: the warning before an AUR package that is new or used by few people is shown three
    // times at most (the note on its page stays); the places on the left can be hidden. Both are
    // remembered in ~/.config/choutes-store.conf.
    property bool aurAsk: false
    property string aurAskName: ""
    property string aurAskId: ""
    Settings {
        id: storePrefs
        location: StandardPaths.writableLocation(StandardPaths.ConfigLocation) + "/choutes-store.conf"
        category: "Store"
        property int aurWarnings: 0
        property bool railHidden: false
    }
    function install(source, id, name, trusted) {
        if (source === "aur" && !trusted && storePrefs.aurWarnings < 3) {
            root.aurAskId = id;
            root.aurAskName = name;
            root.aurAsk = true;
            return;
        }
        backend.storeInstall(source, id, name);
    }
    // Applications that wait to be installed ("source:id").
    readonly property var queue: JSON.parse(backend.storeQueue)
    // Pack 276b: the installs that run and wait (one list), and the progress of every update.
    property bool jobsOpen: false
    readonly property var jobs: JSON.parse(backend.storeJobs)
    readonly property var updProg: JSON.parse(backend.updateProgress)
    onJobsChanged: if (root.jobs.length === 0) root.jobsOpen = false
    // What an application that is being installed or removed shows under its name (pack 276).
    function workText(progress) {
        var verb = backend.storeVerb === "remove" ? qsTr("Removing…") : qsTr("Installing…");
        return progress >= 0 ? verb + "  " + Math.round(progress * 100) + "%" : verb;
    }
    // Pack 267: the AppImages that Software added, the one that waits for Add, and WinBoat.
    readonly property var appImages: JSON.parse(backend.appImages)
    readonly property var appImagePending: backend.appImagePending !== "" ? JSON.parse(backend.appImagePending) : null
    // The AppImage whose name and icon are being changed (pack 273), by its id.
    property string appImageEditId: ""
    readonly property var appImageEdit: {
        for (var i = 0; i < root.appImages.length; i++)
            if (root.appImages[i].id === root.appImageEditId)
                return root.appImages[i];
        return null;
    }
    function saveAppImageEdit() {
        var name = editName.text.trim();
        if (name === "")
            return;
        if (root.appImageEdit && name !== root.appImageEdit.name)
            backend.renameAppImage(root.appImageEditId, name);
        root.appImageEditId = "";
    }
    property bool winboatAsk: false
    readonly property bool winboatBusy: backend.storeBusy === "winboat:winboat"
    // The screenshot shown large (-1: none), and the screenshots of that application.
    property int shotIndex: -1
    property var shotList: []
    property bool removeData: false
    // Updates: the history of the last changes, opened on request.
    property bool historyOpen: false
    property int historyShown: 12
    readonly property var history: historyOpen ? JSON.parse(backend.updateHistory()) : []
    function isSelected(key) {
        for (var i = 0; i < root.selectedApps.length; i++)
            if (root.selectedApps[i].key === key)
                return true;
        return false;
    }
    function toggleSelected(app, variant) {
        var out = [], found = false;
        for (var i = 0; i < root.selectedApps.length; i++) {
            if (root.selectedApps[i].key === app.key)
                found = true;
            else
                out.push(root.selectedApps[i]);
        }
        if (!found)
            out.push({ key: app.key, name: app.name || variant.id, source: variant.source, id: variant.id });
        root.selectedApps = out;
    }
    function removableVariant(app) {
        var v = app.variants && app.variants.length > 0 ? app.variants[0] : null;
        return v && v.id && backend.storeCanRemove(v.source || "", v.id || "") ? v : null;
    }
    function selectAll() {
        var out = [];
        for (var i = 0; i < root.installedApps.length; i++) {
            var app = root.installedApps[i], v = root.removableVariant(app);
            if (v)
                out.push({ key: app.key, name: app.name || v.id, source: v.source, id: v.id });
        }
        root.selectedApps = out;
    }
    function removeSelected() {
        var items = [];
        for (var i = 0; i < root.selectedApps.length; i++)
            items.push({ source: root.selectedApps[i].source, id: root.selectedApps[i].id });
        backend.storeRemoveMany(JSON.stringify({ items: items, data: root.removeData }));
        root.removeData = false;
        root.confirmRemove = false;
        root.selecting = false;
        root.selectedApps = [];
    }

    readonly property int rev: backend.storeRevision
    readonly property var homeSections: rev >= 0 ? JSON.parse(backend.storeHome()) : []
    readonly property var spotlightApps: rev >= 0 ? JSON.parse(backend.storeSpotlight()) : []
    readonly property var onlineSections: JSON.parse(backend.discoverOnline)
    readonly property var categoryApps: rev >= 0 && view === "category" ? JSON.parse(backend.storeCategory(categoryId)) : []
    // Search: Flathub on the internet (ranked by Flathub); the list on this computer when
    // Flathub cannot be reached.
    readonly property var onlineApps: JSON.parse(backend.flathubResults)
    readonly property var searchApps: query === "" ? []
                                    : backend.flathubError === "" && (onlineApps.length > 0 || backend.aurSearching) ? onlineApps
                                    : (rev >= 0 ? JSON.parse(backend.storeSearch(query)) : [])
    readonly property var detail: rev >= 0 && detailKey !== "" ? JSON.parse(backend.storeDetails(detailKey)) : ({})
    // Suggestions under the search bar (the list on this computer, while typing).
    property string suggestQuery: ""
    property bool suggestOpen: false
    property int suggestIndex: -1
    readonly property var suggestions: rev >= 0 && suggestQuery !== "" ? JSON.parse(backend.storeSearch(suggestQuery)).slice(0, 6) : []
    function runSearch(text) {
        text = text.trim();
        root.suggestOpen = false;
        root.query = text;
        backend.searchOnline(text);
        if (text !== "")
            root.go("search");
        else if (root.view === "search")
            root.go("home");
    }
    function pickSuggestion(app) {
        root.suggestOpen = false;
        root.openApp(app.key);
    }
    readonly property var installedAll: rev >= 0 && view === "installed" ? JSON.parse(backend.storeInstalled()) : []
    // Installed: its own search (only what is on this computer).
    property string installedQuery: ""
    readonly property var installedApps: {
        var q = installedQuery.trim().toLowerCase();
        return installedAll.filter(function(a) {
            if (!showEverything && !a.app)
                return false;
            if (q === "")
                return true;
            return ((a.name || "") + " " + (a.summary || "") + " " + (a.key || "")).toLowerCase().indexOf(q) >= 0;
        });
    }
    // Remove one application from the list (the same question as for several).
    function askRemove(app, variant) {
        root.selectedApps = [{ key: app.key, name: app.name || variant.id, source: variant.source, id: variant.id }];
        root.confirmRemove = true;
    }
    readonly property var aurApps: JSON.parse(backend.aurResults)
    readonly property var categories: backend.storeCategories

    readonly property var updates: JSON.parse(backend.updates)
    readonly property var systemUpdates: updates.filter(function(u) { return u.repo === "choutes" || u.repo === "arch"; })
    readonly property var appUpdates: updates.filter(function(u) { return u.repo === "flatpak"; })
    readonly property var aurUpdates: updates.filter(function(u) { return u.repo === "aur"; })
    readonly property bool updating: backend.task === "update" || (backend.task === "store" && backend.storeBusy === "")
    readonly property bool done: backend.taskResult.indexOf("ok: ") === 0
    readonly property bool failed: backend.taskResult.indexOf("error: ") === 0

    function openApp(key) {
        if (root.view !== "details")
            root.backView = root.view;
        root.variantIndex = 0;
        root.detailKey = key;
        root.view = "details";
        flick.contentY = 0;
    }
    // Opened at the page of one application (Get in Game Center).
    function showStartApp() {
        if (backend.startApp !== "") {
            root.openApp(backend.startApp);
            backend.startAppShown();
        }
    }
    Connections {
        target: backend
        function onStoreChanged() { root.showStartApp(); }
    }
    function go(view, category) {
        root.selecting = false;
        root.selectedApps = [];
        root.view = view;
        if (category !== undefined)
            root.categoryId = category;
        flick.contentY = 0;
    }
    function sourceName(source) {
        return source === "flatpak" ? qsTr("Flathub") : source === "flatpakref" ? qsTr("Flatpak") : source === "flatpark" ? qsTr("FlatPark")
             : source === "choutes" ? qsTr("ChoutesOS")
             : source === "aur" ? qsTr("AUR") : source === "winboat" ? qsTr("AppImage") : qsTr("System");
    }
    function totalBytes(list) {
        var n = 0;
        for (var i = 0; i < list.length; i++) n += list[i].bytes || 0;
        return n;
    }

    // An application icon of the catalogue, or a ChoutesOS tile when it has none.
    component AppIcon: Item {
        id: appIcon
        property string source
        property int size: 56
        width: size
        height: size
        Image {
            id: picture
            anchors.fill: parent
            source: appIcon.source
            sourceSize.width: 256
            sourceSize.height: 256
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            smooth: true
            mipmap: true
            visible: status === Image.Ready
        }
        ChoutesIconTile {
            anchors.centerIn: parent
            visible: picture.status !== Image.Ready
            size: appIcon.size
            glyph: "apps"
            tone: "accent"
        }
    }

    // Pack 276: an installation is shown on the icon of the application, as in the stores of phones:
    // the icon becomes smaller and a ring around it fills with the progress (it turns while the
    // progress is not known yet). An application in the queue has the empty ring.
    component StoreIcon: Item {
        id: storeIcon
        property string source
        property int size: 56
        property int ringSize: size + 14
        property real lineWidth: 3.5
        property bool busy: false
        property bool queued: false
        property real value: -1
        property color ringColor: theme.c.accent
        property color trackColor: theme.c.track
        readonly property bool working: storeIcon.busy || storeIcon.queued
        width: ringSize
        height: ringSize
        AppIcon {
            anchors.centerIn: parent
            size: storeIcon.size
            source: storeIcon.source
            scale: storeIcon.working ? 0.62 : 1
            Behavior on scale { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
        }
        ChoutesRing {
            anchors.fill: parent
            visible: storeIcon.working
            opacity: storeIcon.working ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 200 } }
            lineWidth: storeIcon.lineWidth
            color: storeIcon.ringColor
            trackColor: storeIcon.trackColor
            value: storeIcon.busy ? storeIcon.value : 0
        }
    }

    // A small label with the source of an application.
    component SourceLabel: Rectangle {
        id: sourceLabel
        property string source
        width: sourceText.implicitWidth + 14
        height: 20
        radius: 10
        readonly property bool flat: sourceLabel.source.indexOf("flatpak") === 0 || sourceLabel.source === "flatpark"
        color: sourceLabel.source === "aur" ? theme.c.warningSoft : sourceLabel.flat ? theme.c.accentSoft : theme.c.surfaceAlt
        border.width: 1
        border.color: sourceLabel.source === "aur" ? theme.c.warningBorder : sourceLabel.flat ? theme.c.accentSoftBorder : theme.c.border
        Text {
            id: sourceText
            anchors.centerIn: parent
            text: sourceLabel.source === "flatpak" ? qsTr("Flathub") : sourceLabel.source === "flatpakref" ? qsTr("Flatpak")
                : sourceLabel.source === "flatpark" ? qsTr("FlatPark")
                : sourceLabel.source === "choutes" ? qsTr("ChoutesOS")
                : sourceLabel.source === "aur" ? qsTr("AUR") : sourceLabel.source === "winboat" ? qsTr("AppImage") : qsTr("System")
            color: sourceLabel.source === "aur" ? theme.c.warningText : sourceLabel.flat ? theme.c.accentText : theme.c.textMuted
            font.family: "Inter"
            font.pixelSize: 10
            font.weight: Font.DemiBold
        }
    }

    // The developer of an application, with a check mark when Flathub verified it.
    component Developer: Row {
        id: developerRow
        property string name
        property bool verified: false
        property int size: 12
        spacing: 5
        visible: developerRow.name !== ""
        Text {
            id: developerText
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, developerRow.width > 0 ? developerRow.width - 20 : implicitWidth)
            text: developerRow.name
            color: theme.c.textFaint
            font.family: "Inter"
            font.pixelSize: developerRow.size
            font.weight: Font.Medium
            elide: Text.ElideRight
        }
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            visible: developerRow.verified
            width: developerRow.size + 2
            height: width
            radius: width / 2
            color: theme.c.accent
            ChoutesGlyph {
                anchors.centerIn: parent
                size: developerRow.size - 3
                name: "check"
                color: theme.c.onAccent
            }
        }
    }

    // One application, as a wide tile like the stores of other systems (pack 222): the icon on
    // the left; the name, the developer, and two lines of summary next to it; the source, and
    // Install or Open at the bottom. Installed > Select: a click chooses it instead.
    component AppCard: Rectangle {
        id: card
        property var app: ({})
        property bool selectable: false
        property bool picked: false
        // Installed: a Remove button next to Open (one click, then one question).
        property bool removeButton: false
        signal opened(string key)
        signal toggled()
        signal removeRequested()
        readonly property var variant: card.app.variants && card.app.variants.length > 0 ? card.app.variants[0] : ({})
        readonly property bool busy: backend.storeBusy !== "" && backend.storeBusy === (card.variant.source + ":" + card.variant.id)
        readonly property bool queued: root.queue.indexOf(card.variant.source + ":" + card.variant.id) >= 0
        readonly property bool stoppable: card.busy && backend.canCancel
        readonly property bool removable: card.selectable && !!card.variant.id
                                          && backend.storeCanRemove(card.variant.source || "", card.variant.id || "")
        height: 142
        radius: 14
        opacity: card.selectable && !card.removable ? 0.45 : 1
        color: card.picked ? theme.c.accentSoft : cardArea.containsMouse ? theme.c.surfaceHover : theme.c.surface
        border.width: card.picked ? 2 : 1
        border.color: card.picked ? theme.c.accent : cardArea.containsMouse ? theme.c.accentSoftBorder : theme.c.border
        Behavior on color { ColorAnimation { duration: 120 } }

        MouseArea {
            id: cardArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: card.selectable && !card.removable ? Qt.ArrowCursor : Qt.PointingHandCursor
            onClicked: {
                if (card.selectable) {
                    if (card.removable)
                        card.toggled();
                } else {
                    card.opened(card.app.key);
                }
            }
        }
        // The icon sits on a soft plate, as in the stores of other systems.
        Rectangle {
            id: cardPlate
            x: 14
            y: 14
            width: 76
            height: 76
            radius: 16
            color: theme.c.surfaceAlt
            border.width: 1
            border.color: theme.c.divider
            StoreIcon {
                anchors.centerIn: parent
                size: 56
                ringSize: 68
                source: card.app.icon || ""
                busy: card.busy
                queued: card.queued
                value: backend.taskProgress
            }
        }
        // Installed > Select: chosen or not.
        Rectangle {
            visible: card.selectable
            anchors.right: parent.right
            anchors.rightMargin: 14
            y: 14
            width: 28
            height: 28
            radius: 14
            color: card.picked ? theme.c.accent : "transparent"
            border.width: card.picked ? 0 : 2
            border.color: card.removable ? theme.c.checkBorder : theme.c.border
            ChoutesGlyph {
                anchors.centerIn: parent
                visible: card.picked
                name: "check"
                size: 15
                lineWidth: 2.6
                color: "#FFFFFF"
            }
        }
        Column {
            id: cardText
            anchors.left: cardPlate.right
            anchors.leftMargin: 14
            anchors.right: parent.right
            anchors.rightMargin: card.selectable ? 52 : 16
            y: 14
            spacing: 3
            Text {
                width: parent.width
                text: card.app.name || ""
                color: theme.c.text
                font.family: "Inter"
                font.pixelSize: 15
                font.weight: Font.Bold
                elide: Text.ElideRight
            }
            Developer {
                width: parent.width
                name: card.app.developer || ""
                verified: !!card.app.verified
                size: 11
            }
            Text {
                width: parent.width
                height: 32
                text: card.busy ? root.workText(backend.taskProgress)
                    : card.queued ? qsTr("Waiting to install") : (card.app.summary || "")
                color: card.busy || card.queued ? theme.c.accentText : theme.c.textMuted
                font.family: "Inter"
                font.pixelSize: 12
                font.weight: card.busy || card.queued ? Font.DemiBold : Font.Normal
                wrapMode: Text.WordWrap
                maximumLineCount: 2
                elide: Text.ElideRight
            }
        }
        SourceLabel {
            anchors.left: cardPlate.left
            anchors.verticalCenter: cardButton.verticalCenter
            visible: !card.selectable && !(card.app.installed && !card.removeButton)
            source: card.variant.ref ? "flatpakref" : card.variant.remote === "flatpark" ? "flatpark" : (card.variant.source || "flatpak")
        }
        ChoutesBadge {
            anchors.left: cardPlate.left
            anchors.verticalCenter: cardButton.verticalCenter
            visible: !!card.app.installed && !card.selectable && !card.removeButton
            text: qsTr("Installed")
            tone: "success"
        }
        ChoutesButton {
            id: cardButton
            anchors.right: parent.right
            anchors.rightMargin: 14
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 12
            visible: !card.selectable
            compact: true
            glyph: card.busy ? "close" : card.app.installed ? "rocket" : card.queued ? "close" : "download"
            primary: !card.app.installed && !card.busy && !card.queued
            active: !card.busy || card.stoppable
            label: card.stoppable ? qsTr("Cancel")
                 : card.busy ? (backend.storeVerb === "remove" ? qsTr("Removing…") : qsTr("Installing…"))
                 : card.app.installed ? qsTr("Open")
                 : card.queued ? qsTr("Cancel") : backend.task !== "" ? qsTr("Add to queue") : qsTr("Get")
            onActivated: {
                if (card.stoppable)
                    backend.cancelTask();
                else if (card.busy)
                    return;
                else if (card.app.installed)
                    backend.storeOpen(card.variant.source, card.variant.id);
                else if (card.queued)
                    backend.storeUnqueue(card.variant.source + ":" + card.variant.id);
                else if (card.variant.source === "aur" && !card.app.trusted && !card.app.verified)
                    card.opened(card.app.key);
                else
                    backend.storeInstall(card.variant.source, card.variant.id, card.app.name);
            }
        }
        ChoutesButton {
            anchors.right: cardButton.left
            anchors.rightMargin: 8
            anchors.verticalCenter: cardButton.verticalCenter
            visible: card.removeButton && !card.selectable && !!card.app.installed && !!card.variant.id
                     && backend.storeCanRemove(card.variant.source || "", card.variant.id || "")
            compact: true
            glyph: "trash"
            label: qsTr("Remove")
            active: backend.task === ""
            onActivated: card.removeRequested()
        }
    }

    // One place in the navigation rail on the left (pack 222): its line icon over its name; the
    // current place has a coloured tile and a bar on its left.
    component RailItem: Rectangle {
        id: railItem
        property var entry: ({})
        property int slot: -1
        property int badge: 0
        readonly property bool current: root.navIndex === railItem.slot
        width: 76
        height: 58
        radius: 12
        color: railItem.current ? theme.c.surfaceHover : railArea.containsMouse ? theme.c.surface : "transparent"
        Rectangle {
            visible: railItem.current
            x: 0
            anchors.verticalCenter: parent.verticalCenter
            width: 4
            height: 26
            radius: 2
            color: theme.c.accent
        }
        Item {
            id: railTile
            anchors.horizontalCenter: parent.horizontalCenter
            y: 7
            width: 30
            height: 30
            Rectangle {
                anchors.fill: parent
                radius: 10
                visible: railItem.current
                gradient: Gradient {
                    GradientStop { position: 0.0; color: railItem.entry.c1 || "#B98CFF" }
                    GradientStop { position: 1.0; color: railItem.entry.c2 || "#5B18E5" }
                }
            }
            ChoutesGlyph {
                anchors.centerIn: parent
                size: 18
                lineWidth: 2
                name: railItem.entry.glyph || "dot"
                color: railItem.current ? "#FFFFFF" : theme.c.textMuted
            }
            Rectangle {
                visible: railItem.badge > 0
                x: parent.width - 8
                y: -6
                width: Math.max(18, railBadge.implicitWidth + 8)
                height: 18
                radius: 9
                color: backend.releaseUpdate !== "" ? theme.c.warning : theme.c.danger
                Text {
                    id: railBadge
                    anchors.centerIn: parent
                    text: railItem.badge
                    color: "#FFFFFF"
                    font.family: "Inter"
                    font.pixelSize: 10
                    font.weight: Font.Bold
                }
            }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: railTile.bottom
            anchors.topMargin: 4
            width: parent.width - 6
            horizontalAlignment: Text.AlignHCenter
            text: railItem.entry.title || ""
            color: railItem.current ? theme.c.text : theme.c.textMuted
            font.family: "Inter"
            font.pixelSize: 11
            font.weight: railItem.current ? Font.DemiBold : Font.Medium
            elide: Text.ElideRight
        }
        MouseArea {
            id: railArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.go(railItem.entry.view, railItem.entry.category || undefined)
        }
    }

    // A title above a group of cards.
    component SectionTitle: Text {
        width: parent ? parent.width : 0
        color: theme.c.text
        font.family: "Inter"
        font.pixelSize: 19
        font.weight: Font.Bold
        topPadding: 8
    }

    // One update in the Updates page.
    component UpdateLine: Rectangle {
        id: line
        property var item: ({})
        property bool odd: false
        // Pack 276b: its own icon (the application's, or the kind of package), with a ring while it
        // waits and while it is updated, and a check mark when it is done.
        readonly property string progKey: (line.item.repo || "") + ":" + (line.item.id || line.item.name || "")
        readonly property var prog: root.updProg[line.progKey] || null
        readonly property string iconSource: root.rev >= 0 ? backend.updateIcon(line.item.repo || "", line.item.name || "", line.item.id || "") : ""
        width: parent ? parent.width : 0
        height: 58
        color: line.odd ? theme.c.surfaceAlt : "transparent"
        Item {
            id: lineIcon
            x: 14
            anchors.verticalCenter: parent.verticalCenter
            width: 44
            height: 44
            readonly property bool working: !!line.prog && line.prog.s !== "done"
            AppIcon {
                anchors.centerIn: parent
                visible: line.iconSource !== ""
                size: 32
                source: line.iconSource
                scale: lineIcon.working ? 0.64 : 1
                Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
            }
            ChoutesIconTile {
                anchors.centerIn: parent
                visible: line.iconSource === ""
                size: 32
                glyph: line.item.glyph || "package"
                tone: line.item.repo === "choutes" ? "accent" : "neutral"
                scale: lineIcon.working ? 0.64 : 1
                Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
            }
            ChoutesRing {
                anchors.fill: parent
                visible: lineIcon.working
                lineWidth: 3
                value: line.prog && line.prog.s === "run" ? line.prog.v : 0
            }
            Rectangle {
                visible: !!line.prog && line.prog.s === "done"
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                width: 18
                height: 18
                radius: 9
                color: theme.c.success
                border.width: 2
                border.color: theme.c.surface
                ChoutesGlyph {
                    anchors.centerIn: parent
                    name: "check"
                    size: 10
                    lineWidth: 2.6
                    color: "#FFFFFF"
                }
            }
        }
        Column {
            anchors.left: lineIcon.right
            anchors.leftMargin: 12
            anchors.right: lineVersions.left
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2
            Text {
                width: parent.width
                text: line.item.name || ""
                color: theme.c.text
                font.family: "Inter"
                font.pixelSize: 13
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }
            Text {
                width: parent.width
                // While it is updated: how far it is; otherwise what changed, when the update says so.
                visible: text !== ""
                text: !line.prog ? (line.item.notes || "")
                    : line.prog.s === "wait" ? qsTr("Waiting")
                    : line.prog.s === "run" ? (line.prog.v >= 0 ? qsTr("Updating…  %1%").arg(Math.round(line.prog.v * 100)) : qsTr("Updating…"))
                    : line.prog.d ? qsTr("Downloaded: installed when the computer restarts") : qsTr("Updated")
                maximumLineCount: 2
                wrapMode: Text.WordWrap
                color: line.prog ? (line.prog.s === "done" ? theme.c.successText : theme.c.accentText) : theme.c.textMuted
                font.family: "Inter"
                font.pixelSize: 11
                font.weight: line.prog ? Font.DemiBold : Font.Normal
                elide: Text.ElideRight
            }
        }
        Text {
            id: lineVersions
            anchors.right: parent.right
            anchors.rightMargin: 18
            anchors.verticalCenter: parent.verticalCenter
            text: (line.item.old || "") !== "" ? (line.item.old + "  →  " + (line.item.new || "")) : (line.item.new || "")
            color: theme.c.textFaint
            font.family: "JetBrains Mono"
            font.pixelSize: 11
        }
    }

    // A group of updates with its name and size.
    component UpdateGroup: Rectangle {
        id: group
        property string title
        property string subtitle
        property string glyph
        property var items: []
        width: parent ? parent.width : 0
        visible: group.items.length > 0
        height: group.items.length > 0 ? groupHead.height + groupList.height + 8 : 0
        radius: 16
        color: theme.c.surface
        border.width: 1
        border.color: theme.c.border
        clip: true
        Item {
            id: groupHead
            width: parent.width
            height: 68
            ChoutesIconTile {
                id: groupIcon
                x: 18
                anchors.verticalCenter: parent.verticalCenter
                size: 40
                glyph: group.glyph
                tone: "accent"
            }
            Column {
                anchors.left: groupIcon.right
                anchors.leftMargin: 14
                anchors.right: parent.right
                anchors.rightMargin: 18
                anchors.verticalCenter: parent.verticalCenter
                spacing: 3
                Text {
                    text: group.title
                    color: theme.c.text
                    font.family: "Inter"
                    font.pixelSize: 15
                    font.weight: Font.DemiBold
                }
                Text {
                    width: parent.width
                    text: group.subtitle
                    color: theme.c.textMuted
                    font.family: "Inter"
                    font.pixelSize: 12
                    elide: Text.ElideRight
                }
            }
        }
        Column {
            id: groupList
            anchors.top: groupHead.bottom
            width: parent.width
            Rectangle { width: parent.width; height: 1; color: theme.c.divider }
            Repeater {
                model: group.items.length > 30 ? group.items.slice(0, 30) : group.items
                UpdateLine {
                    required property var modelData
                    required property int index
                    width: groupList.width
                    item: modelData
                    odd: index % 2 === 1
                }
            }
            Text {
                visible: group.items.length > 30
                x: 18
                height: 32
                verticalAlignment: Text.AlignVCenter
                text: qsTr("and %n more", "", group.items.length - 30)
                color: theme.c.textFaint
                font.family: "Inter"
                font.pixelSize: 12
            }
        }
    }

    // A small value with its name, on the page of an application.
    component Fact: Rectangle {
        id: fact
        property string label
        property string value
        property real maxWidth: 400
        visible: fact.value !== ""
        width: Math.min(fact.maxWidth, Math.max(150, factValue.implicitWidth + 32))
        height: 62
        radius: 12
        color: theme.c.surface
        border.width: 1
        border.color: theme.c.border
        Column {
            x: 16
            anchors.verticalCenter: parent.verticalCenter
            spacing: 3
            Text {
                text: fact.label
                color: theme.c.textFaint
                font.family: "Inter"
                font.pixelSize: 11
                font.weight: Font.Bold
                font.capitalization: Font.AllUppercase
            }
            Text {
                id: factValue
                width: Math.min(implicitWidth, fact.maxWidth - 32)
                text: fact.value
                color: theme.c.text
                font.family: "Inter"
                font.pixelSize: 13
                font.weight: Font.Medium
                elide: Text.ElideRight
            }
        }
    }

    // Settings page (pack 267): a card with a title and its rows.
    component SettingSection: Rectangle {
        id: settingSection
        property string title
        property string glyph: "settings"
        default property alias rows: sectionRows.data
        width: parent ? parent.width : 400
        height: sectionRows.implicitHeight + 72
        radius: 16
        color: theme.c.surface
        border.width: 1
        border.color: theme.c.border
        Row {
            x: 20
            y: 20
            spacing: 10
            ChoutesGlyph {
                anchors.verticalCenter: parent.verticalCenter
                name: settingSection.glyph
                size: 18
                color: theme.c.accentText
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: settingSection.title
                color: theme.c.text
                font.family: "Inter"
                font.pixelSize: 16
                font.weight: Font.Bold
            }
        }
        Column {
            id: sectionRows
            x: 20
            y: 56
            width: parent.width - 40
        }
    }
    // One setting with an on/off switch.
    component SettingRow: Item {
        id: settingRow
        property string title
        property string text
        property bool checked: false
        property bool active: true
        property bool divider: true
        signal toggled(bool value)
        width: parent ? parent.width : 400
        height: Math.max(58, settingText.implicitHeight + 26)
        Rectangle {
            visible: settingRow.divider
            width: parent.width
            height: 1
            color: theme.c.divider
        }
        Column {
            id: settingText
            anchors.left: parent.left
            anchors.right: settingSwitch.left
            anchors.rightMargin: 18
            anchors.verticalCenter: parent.verticalCenter
            spacing: 3
            Text {
                width: parent.width
                text: settingRow.title
                color: theme.c.text
                font.family: "Inter"
                font.pixelSize: 14
                font.weight: Font.DemiBold
                wrapMode: Text.WordWrap
            }
            Text {
                width: parent.width
                visible: settingRow.text !== ""
                text: settingRow.text
                color: theme.c.textMuted
                font.family: "Inter"
                font.pixelSize: 12
                wrapMode: Text.WordWrap
            }
        }
        ChoutesSwitch {
            id: settingSwitch
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            checked: settingRow.checked
            active: settingRow.active
            onToggled: (value) => settingRow.toggled(value)
        }
    }
    // Choices side by side; the chosen one in the accent colour.
    component Segments: Flow {
        id: segments
        property var options: []
        property var current
        property bool active: true
        signal picked(var value)
        spacing: 8
        Repeater {
            model: segments.options
            Rectangle {
                id: segment
                required property var modelData
                readonly property bool on: segments.current === segment.modelData.value
                width: segmentText.implicitWidth + 30
                height: 34
                radius: 10
                opacity: segments.active ? 1 : 0.5
                color: segment.on ? theme.c.accent : segmentPick.containsMouse ? theme.c.surfaceHover : theme.c.surfaceAlt
                border.width: 1
                border.color: segment.on ? theme.c.accent : theme.c.border
                Behavior on color { ColorAnimation { duration: 120 } }
                Text {
                    id: segmentText
                    anchors.centerIn: parent
                    text: segment.modelData.label
                    color: segment.on ? theme.c.onAccent : theme.c.text
                    font.family: "Inter"
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                }
                MouseArea {
                    id: segmentPick
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: segments.active
                    cursorShape: Qt.PointingHandCursor
                    onClicked: segments.picked(segment.modelData.value)
                }
            }
        }
    }
    // Pause updates (pack 267): choose how long and see the day they come back, then Pause; while
    // paused, how much of the pause is over and Resume.
    component PauseCard: Rectangle {
        id: pauseBox
        readonly property var info: JSON.parse(backend.pauseInfo)
        readonly property bool paused: !!pauseBox.info.paused
        property int choice: 7
        width: parent ? parent.width : 400
        height: pauseColumn.implicitHeight + 40
        radius: 16
        color: pauseBox.paused ? theme.c.warningSoft : theme.c.surface
        border.width: 1
        border.color: pauseBox.paused ? theme.c.warningBorder : theme.c.border
        Column {
            id: pauseColumn
            x: 20
            y: 20
            width: parent.width - 40
            spacing: 14
            Row {
                width: parent.width
                spacing: 14
                ChoutesIconTile {
                    id: pauseIcon
                    anchors.verticalCenter: parent.verticalCenter
                    size: 44
                    glyph: "clock"
                    tone: pauseBox.paused ? "warning" : "neutral"
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - pauseIcon.width - 14
                    spacing: 3
                    Text {
                        width: parent.width
                        text: pauseBox.paused ? qsTr("Updates are paused") : qsTr("Pause updates")
                        color: pauseBox.paused ? theme.c.warningText : theme.c.text
                        font.family: "Inter"
                        font.pixelSize: 16
                        font.weight: Font.Bold
                    }
                    Text {
                        width: parent.width
                        text: pauseBox.paused ? qsTr("They come back by themselves on %1.").arg(pauseBox.info.until)
                                              : qsTr("No checks, no notifications, and no updates for a while, for example during a trip or before an exam. At most one month.")
                        color: pauseBox.paused ? theme.c.warningText : theme.c.textMuted
                        font.family: "Inter"
                        font.pixelSize: 12
                        wrapMode: Text.WordWrap
                    }
                }
            }
            Column {
                visible: pauseBox.paused
                width: parent.width
                spacing: 10
                ChoutesProgress {
                    width: parent.width
                    height: 8
                    value: pauseBox.info.fraction !== undefined ? pauseBox.info.fraction : 0
                }
                Item {
                    width: parent.width
                    height: 34
                    Text {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        text: qsTr("%n day(s) left", "", pauseBox.info.daysLeft || 0)
                        color: theme.c.warningText
                        font.family: "Inter"
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                    }
                    ChoutesButton {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        primary: true
                        compact: true
                        glyph: "refresh"
                        label: qsTr("Resume updates now")
                        active: backend.task === ""
                        onActivated: backend.resumeUpdates()
                    }
                }
                Text {
                    width: parent.width
                    text: qsTr("Fixes for security problems wait too, so do not pause for longer than you need.")
                    color: theme.c.warningText
                    font.family: "Inter"
                    font.pixelSize: 12
                    wrapMode: Text.WordWrap
                }
            }
            Column {
                visible: !pauseBox.paused
                width: parent.width
                spacing: 12
                Segments {
                    width: parent.width
                    options: [{ value: 7, label: qsTr("1 week") }, { value: 14, label: qsTr("2 weeks") },
                              { value: 21, label: qsTr("3 weeks") }, { value: 30, label: qsTr("1 month") }]
                    current: pauseBox.choice
                    active: backend.task === "" && !backend.checking
                    onPicked: (value) => pauseBox.choice = value
                }
                Item {
                    width: parent.width
                    height: 34
                    Text {
                        anchors.left: parent.left
                        anchors.right: pauseNow.left
                        anchors.rightMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        text: backend.requiredPending
                              ? qsTr("Not now: the new kernel (or the keys of ChoutesOS) must be installed first.")
                              : qsTr("Updates come back on %1").arg(backend.pausePreview(pauseBox.choice))
                        color: theme.c.textMuted
                        font.family: "Inter"
                        font.pixelSize: 13
                        elide: Text.ElideRight
                    }
                    ChoutesButton {
                        id: pauseNow
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        compact: true
                        glyph: "clock"
                        label: qsTr("Pause")
                        active: backend.task === "" && !backend.checking && !backend.requiredPending
                        onActivated: backend.pauseUpdates(pauseBox.choice)
                    }
                }
            }
        }
    }
    // Featured on the home page (pack 267): a large card with an icon, a text, and its button.
    component FeatureCard: Rectangle {
        id: feature
        property string title
        property string text
        property string note
        property string icon
        property string glyph: "apps"
        property string tone: "accent"
        property string button
        property string buttonGlyph: "download"
        property bool buttonActive: true
        property bool busy: false
        signal activated()
        signal opened()
        height: Math.max(150, featureText.implicitHeight + 40)
        radius: 18
        color: featureArea.containsMouse ? theme.c.surfaceHover : theme.c.surface
        border.width: 1
        border.color: featureArea.containsMouse ? theme.c.accentSoftBorder : theme.c.border
        Behavior on color { ColorAnimation { duration: 120 } }
        MouseArea {
            id: featureArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: feature.opened()
        }
        Rectangle {
            id: featurePlate
            x: 20
            y: 20
            width: 76
            height: 76
            radius: 18
            color: theme.c.surfaceAlt
            border.width: 1
            border.color: theme.c.divider
            AppIcon {
                anchors.centerIn: parent
                size: 56
                source: feature.icon
                visible: feature.icon !== ""
            }
            ChoutesIconTile {
                anchors.centerIn: parent
                visible: feature.icon === ""
                size: 56
                glyph: feature.glyph
                tone: feature.tone
            }
        }
        Column {
            id: featureText
            anchors.left: featurePlate.right
            anchors.leftMargin: 18
            anchors.right: parent.right
            anchors.rightMargin: 20
            y: 20
            spacing: 6
            Text {
                width: parent.width
                text: feature.title
                color: theme.c.text
                font.family: "Inter"
                font.pixelSize: 17
                font.weight: Font.Bold
                elide: Text.ElideRight
            }
            Text {
                width: parent.width
                text: feature.text
                color: theme.c.textMuted
                font.family: "Inter"
                font.pixelSize: 13
                wrapMode: Text.WordWrap
            }
            Text {
                width: parent.width
                visible: feature.note !== ""
                text: feature.note
                color: theme.c.textFaint
                font.family: "Inter"
                font.pixelSize: 11
                wrapMode: Text.WordWrap
            }
            ChoutesButton {
                compact: true
                primary: !feature.busy
                glyph: feature.buttonGlyph
                label: feature.button
                ring: feature.busy
                ringValue: backend.taskProgress
                active: feature.buttonActive && !feature.busy
                onActivated: feature.activated()
            }
        }
    }

    // Sidebar --------------------------------------------------------------------------------
    readonly property var navItems: [
        { view: "home", category: "", title: qsTr("Home"), glyph: "home", c1: "#B98CFF", c2: "#5B18E5" },
        { view: "category", category: "games", title: qsTr("Games"), glyph: "gamepad", c1: "#FF7A6B", c2: "#C8245E",
          line: qsTr("Game launchers, emulators, and games that run well on ChoutesOS.") },
        { view: "category", category: "create", title: qsTr("Create"), glyph: "bolt", c1: "#FFB15C", c2: "#D9531E",
          line: qsTr("Draw, edit photos and videos, record, and make music.") },
        { view: "category", category: "work", title: qsTr("Work"), glyph: "layers", c1: "#5ED2FF", c2: "#2361D6",
          line: qsTr("Office, notes, mail, and everything for school and work.") },
        { view: "category", category: "internet", title: qsTr("Internet"), glyph: "globe", c1: "#4FE3B0", c2: "#0C7F58",
          line: qsTr("Browsers, chat, video calls, and downloads.") },
        { view: "category", category: "develop", title: qsTr("Develop"), glyph: "code", c1: "#8FA8FF", c2: "#3B48C9",
          line: qsTr("Code editors, tools, and everything to build software.") },
        { view: "category", category: "learn", title: qsTr("Learn"), glyph: "info", c1: "#FFD84D", c2: "#B86E05",
          line: qsTr("Education, science, languages, and reference.") },
        { view: "category", category: "utilities", title: qsTr("Utilities"), glyph: "settings", c1: "#A9B4D0", c2: "#4E5878",
          line: qsTr("Small tools that help every day.") },
        { view: "installed", category: "", title: qsTr("Installed"), glyph: "apps", c1: "#6EE7A1", c2: "#16804A" },
        { view: "updates", category: "", title: qsTr("Updates"), glyph: "download", c1: "#FF9AA8", c2: "#D62F4B" },
        { view: "settings", category: "", title: qsTr("Settings"), glyph: "settings", c1: "#C3C9DA", c2: "#5B6480" },
        { view: "appimages", category: "", title: qsTr("AppImages"), glyph: "package", c1: "#FFC86B", c2: "#C26A12" }
    ]
    readonly property int navIndex: {
        var v = root.view === "details" ? root.backView : root.view;
        for (var i = 0; i < navItems.length; i++)
            if (navItems[i].view === v && (v !== "category" || navItems[i].category === root.categoryId))
                return i;
        return -1;
    }

    // Places of Software: a navigation rail on the left, like the stores of other systems (pack 222):
    // Home and the categories at the top, the installed applications and the updates at the bottom.
    Rectangle {
        id: tabs
        anchors.left: parent.left
        anchors.top: topBar.bottom
        anchors.bottom: taskBar.top
        width: storePrefs.railHidden ? 0 : 92
        visible: width > 0
        clip: true
        Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        color: theme.c.sidebar
        Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: theme.c.divider }
        Flickable {
            id: tabFlick
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.topMargin: 10
            anchors.bottom: railLibrary.top
            anchors.bottomMargin: 6
            contentWidth: width
            contentHeight: tabRow.height
            flickableDirection: Flickable.VerticalFlick
            boundsBehavior: Flickable.StopAtBounds
            interactive: contentHeight > height
            clip: true
            Column {
                id: tabRow
                x: 8
                spacing: 2
                Repeater {
                    model: root.navItems.slice(0, 8)
                    RailItem {
                        required property var modelData
                        required property int index
                        entry: modelData
                        slot: index
                    }
                }
            }
        }
        Column {
            id: railLibrary
            x: 8
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 10
            spacing: 2
            Rectangle {
                x: 14
                width: 48
                height: 1
                color: theme.c.divider
            }
            RailItem {
                entry: root.navItems[11]
                slot: 11
            }
            RailItem {
                entry: root.navItems[8]
                slot: 8
            }
            RailItem {
                entry: root.navItems[9]
                slot: 9
                badge: root.updates.length
            }

        }
    }

    // Search bar -----------------------------------------------------------------------------
    Rectangle {
        id: topBar
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: 66
        color: theme.c.sidebar
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: theme.c.divider }
        // Show or hide the places on the left (remembered).
        Rectangle {
            id: railToggle
            x: 14
            anchors.verticalCenter: parent.verticalCenter
            width: 40
            height: 40
            radius: 12
            color: railToggleArea.containsMouse ? theme.c.surfaceHover : "transparent"
            Column {
                anchors.centerIn: parent
                spacing: 4
                Repeater {
                    model: 3
                    Rectangle {
                        width: 18
                        height: 2
                        radius: 1
                        color: theme.c.text
                    }
                }
            }
            MouseArea {
                id: railToggleArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: storePrefs.railHidden = !storePrefs.railHidden
            }
        }
        Row {
            id: brand
            x: 64
            anchors.verticalCenter: parent.verticalCenter
            spacing: 12
            Item {
                width: 42
                height: 42
                Image {
                    id: brandIcon
                    anchors.fill: parent
                    source: "file:///usr/share/icons/hicolor/scalable/apps/choutes-store.svg"
                    sourceSize.width: 84
                    sourceSize.height: 84
                    smooth: true
                    visible: status === Image.Ready
                }
                ChoutesIconTile {
                    anchors.centerIn: parent
                    visible: brandIcon.status !== Image.Ready
                    size: 42
                    glyph: "store"
                    tone: "accent"
                }
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: qsTr("Software")
                color: theme.c.text
                font.family: "Inter"
                font.pixelSize: 20
                font.weight: Font.Bold
            }
        }
        Row {
            id: quick
            // Installed and Updates are in the rail, unless it is hidden; Settings is always here (pack 267).
            anchors.right: parent.right
            anchors.rightMargin: 28
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10
            ChoutesButton {
                visible: storePrefs.railHidden
                glyph: "package"
                label: qsTr("AppImages")
                primary: root.view === "appimages"
                onActivated: root.go("appimages")
            }
            ChoutesButton {
                visible: storePrefs.railHidden
                glyph: "apps"
                label: qsTr("Installed")
                primary: root.view === "installed" || (root.view === "details" && root.backView === "installed")
                onActivated: root.go("installed")
            }
            Item {
                id: jobsButton
                visible: root.jobs.length > 0
                anchors.verticalCenter: parent.verticalCenter
                width: 40
                height: 40
                Rectangle {
                    anchors.fill: parent
                    radius: 20
                    color: jobsArea.containsMouse || root.jobsOpen ? theme.c.surfaceHover : theme.c.surface
                    border.width: 1
                    border.color: theme.c.border
                }
                ChoutesRing {
                    anchors.fill: parent
                    anchors.margins: 3
                    lineWidth: 3
                    value: backend.task === "store" && backend.storeBusy !== "" ? backend.taskProgress : 0
                }
                ChoutesGlyph {
                    anchors.centerIn: parent
                    name: "download"
                    size: 15
                    color: theme.c.accentText
                }
                Rectangle {
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.rightMargin: -5
                    anchors.topMargin: -5
                    width: Math.max(18, jobsCount.implicitWidth + 8)
                    height: 18
                    radius: 9
                    color: theme.c.accent
                    border.width: 2
                    border.color: theme.c.bg
                    Text {
                        id: jobsCount
                        anchors.centerIn: parent
                        text: root.jobs.length
                        color: "#FFFFFF"
                        font.family: "Inter"
                        font.pixelSize: 10
                        font.weight: Font.Bold
                    }
                }
                MouseArea {
                    id: jobsArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.jobsOpen = !root.jobsOpen
                }
            }
            ChoutesButton {
                glyph: "settings"
                label: qsTr("Settings")
                primary: root.view === "settings"
                onActivated: root.go("settings")
            }
            ChoutesButton {
                visible: storePrefs.railHidden
                glyph: "download"
                label: qsTr("Updates")
                primary: root.view === "updates"
                onActivated: root.go("updates")
                Rectangle {
                    visible: root.updates.length > 0
                    anchors.right: parent.right
                    anchors.rightMargin: -6
                    anchors.top: parent.top
                    anchors.topMargin: -7
                    width: Math.max(20, updateCount.implicitWidth + 10)
                    height: 20
                    radius: 10
                    color: backend.releaseUpdate !== "" ? theme.c.warning : theme.c.danger
                    Text {
                        id: updateCount
                        anchors.centerIn: parent
                        text: root.updates.length
                        color: "#FFFFFF"
                        font.family: "Inter"
                        font.pixelSize: 11
                        font.weight: Font.Bold
                    }
                }
            }
        }
        Rectangle {
            id: searchBox
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(680, parent.width - 2 * (Math.max(brand.x + brand.width, quick.visible ? quick.width + 24 : 0) + 24))
            anchors.verticalCenter: parent.verticalCenter
            height: 42
            radius: 21
            color: theme.c.surface
            border.width: searchInput.activeFocus ? 2 : 1
            border.color: searchInput.activeFocus ? theme.c.accent : theme.c.border
            Behavior on border.color { ColorAnimation { duration: 140 } }
            ChoutesGlyph {
                id: searchGlyph
                x: 16
                anchors.verticalCenter: parent.verticalCenter
                size: 18
                name: "search"
                color: theme.c.textFaint
            }
            TextInput {
                id: searchInput
                anchors.left: searchGlyph.right
                anchors.leftMargin: 10
                anchors.right: clearSearch.left
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                color: theme.c.text
                selectionColor: theme.c.accent
                selectedTextColor: theme.c.onAccent
                font.family: "Inter"
                font.pixelSize: 14
                clip: true
                onTextChanged: { root.suggestIndex = -1; suggestTimer.restart(); }
                Keys.onEscapePressed: {
                    if (root.suggestOpen)
                        root.suggestOpen = false;
                    else
                        text = "";
                }
                Keys.onDownPressed: {
                    if (root.suggestions.length > 0) {
                        root.suggestOpen = true;
                        root.suggestIndex = Math.min(root.suggestIndex + 1, root.suggestions.length - 1);
                    }
                }
                Keys.onUpPressed: root.suggestIndex = Math.max(root.suggestIndex - 1, -1)
                onAccepted: {
                    if (root.suggestOpen && root.suggestIndex >= 0 && root.suggestIndex < root.suggestions.length) {
                        root.pickSuggestion(root.suggestions[root.suggestIndex]);
                        return;
                    }
                    root.runSearch(text);
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: searchInput.text === ""
                    text: qsTr("Search applications and games on Flathub, FlatPark, and the AUR")
                    color: theme.c.textFaint
                    font: searchInput.font
                }
            }
            ChoutesGlyph {
                id: clearSearch
                anchors.right: parent.right
                anchors.rightMargin: 16
                anchors.verticalCenter: parent.verticalCenter
                size: 16
                name: "close"
                color: clearArea.containsMouse ? theme.c.text : theme.c.textFaint
                visible: searchInput.text !== ""
                MouseArea {
                    id: clearArea
                    anchors.fill: parent
                    anchors.margins: -8
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: searchInput.text = ""
                }
            }
            Timer {
                id: suggestTimer
                interval: 120
                onTriggered: {
                    var text = searchInput.text.trim();
                    root.suggestQuery = text;
                    root.suggestOpen = text !== "" && searchInput.activeFocus;
                    if (text === "" && root.view === "search")
                        root.go("home");
                }
            }
        }
    }

    // Suggestions ----------------------------------------------------------------------------
    Rectangle {
        id: suggestBox
        z: 20
        visible: root.suggestOpen && root.suggestQuery !== "" && searchInput.activeFocus
        x: topBar.x + searchBox.x
        y: topBar.y + searchBox.y + searchBox.height + 6
        width: searchBox.width
        height: suggestColumn.implicitHeight + 12
        radius: 16
        color: theme.c.surface
        border.width: 1
        border.color: theme.c.border
        Column {
            id: suggestColumn
            x: 6
            y: 6
            width: parent.width - 12
            Repeater {
                model: root.suggestions
                Rectangle {
                    id: suggestRow
                    required property var modelData
                    required property int index
                    width: suggestColumn.width
                    height: 52
                    radius: 12
                    color: index === root.suggestIndex || suggestArea.containsMouse ? theme.c.surfaceHover : "transparent"
                    AppIcon {
                        id: suggestIcon
                        x: 10
                        size: 32
                        anchors.verticalCenter: parent.verticalCenter
                        source: suggestRow.modelData.icon || ""
                    }
                    Column {
                        anchors.left: suggestIcon.right
                        anchors.leftMargin: 12
                        anchors.right: parent.right
                        anchors.rightMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 2
                        Text {
                            width: parent.width
                            text: suggestRow.modelData.name || ""
                            color: theme.c.text
                            font.family: "Inter"
                            font.pixelSize: 14
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                        }
                        Text {
                            width: parent.width
                            text: suggestRow.modelData.summary || ""
                            color: theme.c.textMuted
                            font.family: "Inter"
                            font.pixelSize: 12
                            elide: Text.ElideRight
                        }
                    }
                    MouseArea {
                        id: suggestArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.pickSuggestion(suggestRow.modelData)
                    }
                }
            }
            // The last row: every result, also from Flathub and the AUR on the internet.
            Rectangle {
                width: suggestColumn.width
                height: 40
                radius: 12
                color: allArea.containsMouse ? theme.c.surfaceHover : "transparent"
                Text {
                    x: 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: qsTr("Show all results for \u201c%1\u201d  (Enter)").arg(root.suggestQuery)
                    color: theme.c.accentText
                    font.family: "Inter"
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                }
                MouseArea {
                    id: allArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.runSearch(searchInput.text)
                }
            }
        }
    }

    // Content --------------------------------------------------------------------------------
    Flickable {
        id: flick
        objectName: "page"    // found by the package check
        anchors.left: tabs.right
        anchors.right: parent.right
        anchors.top: topBar.bottom
        anchors.bottom: taskBar.top
        contentHeight: content.height + 48
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        Controls.ScrollBar.vertical: Controls.ScrollBar { }

        Column {
            id: content
            x: 36
            y: 4
            width: flick.width - 72
            spacing: 16
            readonly property int columns: Math.max(1, Math.floor((width + 14) / 330))
            readonly property real cardWidth: (width - (columns - 1) * 14) / columns

            // Pack 280: Software was updated while it was open.
            Rectangle {
                width: parent.width
                visible: backend.selfUpdated
                height: visible ? restartRow.implicitHeight + 28 : 0
                radius: 16
                color: theme.c.accentSoft
                border.width: 1
                border.color: theme.c.accentSoftBorder
                Row {
                    id: restartRow
                    x: 18
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 36
                    spacing: 14
                    ChoutesIconTile {
                        anchors.verticalCenter: parent.verticalCenter
                        size: 40
                        glyph: "refresh"
                        tone: "accent"
                    }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 40 - restartButton.width - 28
                        spacing: 2
                        Text {
                            width: parent.width
                            text: qsTr("Software was updated")
                            color: theme.c.text
                            font.family: "Inter"
                            font.pixelSize: 15
                            font.weight: Font.Bold
                        }
                        Text {
                            width: parent.width
                            text: qsTr("Restart Software to use the new version (for example the applications of FlatPark).")
                            color: theme.c.textMuted
                            font.family: "Inter"
                            font.pixelSize: 12
                            wrapMode: Text.WordWrap
                        }
                    }
                    ChoutesButton {
                        id: restartButton
                        anchors.verticalCenter: parent.verticalCenter
                        primary: true
                        glyph: "refresh"
                        label: qsTr("Restart Software")
                        active: backend.task === "" && root.queue.length === 0
                        onActivated: backend.restartSelf()
                    }
                }
            }

            // Settings of Software (pack 267).
            Column {
                id: settingsPage
                width: parent.width
                visible: root.view === "settings"
                spacing: 16
                readonly property var prefs: JSON.parse(backend.storeSettings)
                Column {
                    width: parent.width
                    spacing: 4
                    topPadding: 8
                    Text {
                        text: qsTr("Settings")
                        color: theme.c.text
                        font.family: "Inter"
                        font.pixelSize: 26
                        font.weight: Font.Bold
                    }
                    Text {
                        width: parent.width
                        text: qsTr("How Software looks for updates, and where it finds applications.")
                        color: theme.c.textMuted
                        font.family: "Inter"
                        font.pixelSize: 13
                        wrapMode: Text.WordWrap
                    }
                }
                SettingSection {
                    title: qsTr("Updates")
                    glyph: "download"
                    SettingRow {
                        divider: false
                        title: qsTr("Look for updates by itself")
                        text: qsTr("Software checks in the background after you log in, and tells you about new updates. Nothing is installed without you.")
                        checked: !!settingsPage.prefs.auto_check
                        onToggled: (value) => backend.setStoreSetting("auto_check", value ? "true" : "false")
                    }
                    Item {
                        width: parent.width
                        height: oftenColumn.implicitHeight + 26
                        Rectangle {
                            width: parent.width
                            height: 1
                            color: theme.c.divider
                        }
                        Column {
                            id: oftenColumn
                            y: 13
                            width: parent.width
                            spacing: 8
                            opacity: settingsPage.prefs.auto_check ? 1 : 0.5
                            Text {
                                width: parent.width
                                text: qsTr("How often")
                                color: theme.c.text
                                font.family: "Inter"
                                font.pixelSize: 14
                                font.weight: Font.DemiBold
                            }
                            Text {
                                width: parent.width
                                text: qsTr("For ChoutesOS and your applications. The other system packages and the AUR are checked once a week.")
                                color: theme.c.textMuted
                                font.family: "Inter"
                                font.pixelSize: 12
                                wrapMode: Text.WordWrap
                            }
                            Segments {
                                width: parent.width
                                options: [{ value: 6, label: qsTr("Every 6 hours") }, { value: 24, label: qsTr("Every day") },
                                          { value: 168, label: qsTr("Every week") }]
                                current: settingsPage.prefs.check_hours
                                active: !!settingsPage.prefs.auto_check
                                onPicked: (value) => backend.setStoreSetting("check_hours", String(value))
                            }
                        }
                    }
                    SettingRow {
                        title: qsTr("Tell me about updates")
                        text: qsTr("A notification when updates are ready, and when a new version of ChoutesOS is out.")
                        checked: !!settingsPage.prefs.notify
                        onToggled: (value) => backend.setStoreSetting("notify", value ? "true" : "false")
                    }
                }
                PauseCard { }
                SettingSection {
                    title: qsTr("Where applications come from")
                    glyph: "globe"
                    SettingRow {
                        divider: false
                        title: qsTr("Flathub")
                        text: qsTr("Most applications and games, kept apart from the system. Always on.")
                        checked: true
                        active: false
                    }
                    SettingRow {
                        title: qsTr("FlatPark")
                        text: (backend.flatparkState === "ready"
                               ? qsTr("Community packages of desktop applications, signed, next to Flathub (for example ZapFast). Added on this computer.")
                               : qsTr("Community packages of desktop applications, signed, next to Flathub (for example ZapFast). Software adds it when it opens."))
                              + " " + qsTr("An application on both shows both on its page: you choose.")
                        checked: !!settingsPage.prefs.show_flatpark
                        onToggled: (value) => backend.setStoreSetting("show_flatpark", value ? "true" : "false")
                    }
                    SettingRow {
                        title: qsTr("AUR packages in the search")
                        text: qsTr("Packages of the Arch Linux community, built on your computer. Anyone can publish there: Software warns you about new and little-used ones.")
                        checked: !!settingsPage.prefs.show_aur
                        onToggled: (value) => backend.setStoreSetting("show_aur", value ? "true" : "false")
                    }
                }
                SettingSection {
                    title: qsTr("About Software")
                    glyph: "info"
                    Item {
                        width: parent.width
                        height: aboutColumn.implicitHeight + 6
                        Column {
                            id: aboutColumn
                            width: parent.width
                            spacing: 6
                            Text {
                                text: qsTr("ChoutesOS %1").arg(backend.currentVersion)
                                color: theme.c.text
                                font.family: "Inter"
                                font.pixelSize: 13
                                font.weight: Font.DemiBold
                            }
                            Text {
                                width: parent.width
                                text: qsTr("Software installs applications from Flathub, the AUR, and AppImages, and keeps ChoutesOS up to date. It sends nothing about your computer anywhere.")
                                color: theme.c.textMuted
                                font.family: "Inter"
                                font.pixelSize: 12
                                wrapMode: Text.WordWrap
                            }
                        }
                    }
                }
            }

            // The catalogue is being read, or is not there yet.
            Column {
                width: parent.width
                visible: backend.storeState !== "ready" && (root.view === "home" || root.view === "category" || root.view === "installed")
                spacing: 16
                topPadding: 80
                Item {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 100
                    height: 100
                    ChoutesRing {
                        anchors.fill: parent
                        visible: backend.storeState === "loading"
                        lineWidth: 4
                        value: -1
                    }
                    ChoutesIconTile {
                        anchors.centerIn: parent
                        size: backend.storeState === "loading" ? 64 : 76
                        glyph: "store"
                        tone: "accent"
                    }
                }
                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: backend.storeState === "loading" ? qsTr("Loading the applications…")
                                                           : qsTr("The list of applications is not downloaded yet")
                    color: theme.c.text
                    font.family: "Inter"
                    font.pixelSize: 17
                    font.weight: Font.DemiBold
                }
                Text {
                    width: parent.width
                    visible: backend.storeState === "empty"
                    horizontalAlignment: Text.AlignHCenter
                    text: backend.task === "store" ? qsTr("Downloading the list of Flathub applications. It takes about a minute.")
                                                   : qsTr("Connect to the internet and download it. It takes about a minute. Search works already.")
                    color: theme.c.textMuted
                    font.family: "Inter"
                    font.pixelSize: 13
                    wrapMode: Text.WordWrap
                }
                ChoutesButton {
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: backend.storeState === "empty"
                    primary: true
                    glyph: "download"
                    label: qsTr("Download the list")
                    active: backend.task === ""
                    onActivated: backend.refreshCatalog()
                }
            }

            // Discover: large pictures of the picks, then the lists of Flathub and the
            // categories.
            Column {
                width: parent.width
                visible: root.view === "home" && backend.storeState === "ready"
                spacing: 16

                // The pick of the moment, like the stores of other systems (pack 222): its
                // screenshot fills the whole banner, the name and Install sit on a dark veil at
                // the bottom left.
                Item {
                    id: spotlight
                    width: parent.width
                    height: root.spotlightApps.length > 0 ? Math.round(Math.max(300, Math.min(380, width * 0.34))) : 0
                    visible: height > 0
                    property int current: 0
                    readonly property var app: root.spotlightApps.length > 0
                                               ? root.spotlightApps[Math.min(current, root.spotlightApps.length - 1)] : ({})
                    readonly property var variant: app.variants && app.variants.length > 0 ? app.variants[0] : ({})

                    Timer {
                        interval: 7000
                        repeat: true
                        running: spotlight.visible && root.view === "home" && !spotArea.containsMouse
                                 && root.spotlightApps.length > 1
                        onTriggered: spotlight.current = (spotlight.current + 1) % root.spotlightApps.length
                    }
                    Rectangle {
                        anchors.fill: parent
                        radius: 22
                        color: theme.c.heroTop
                    }
                    // The screenshot, cut to the round corners of the banner (pack 278), filling it like
                    // PreserveAspectCrop, from its top.
                    Canvas {
                        id: spotShot
                        anchors.fill: parent
                        readonly property string src: spotlight.app.screenshot || ""
                        property string drawn: ""
                        opacity: spotShot.drawn !== "" && spotShot.drawn === spotShot.src ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: 400 } }
                        onSrcChanged: {
                            if (spotShot.src !== "" && !spotShot.isImageLoaded(spotShot.src))
                                spotShot.loadImage(spotShot.src);
                            spotShot.requestPaint();
                        }
                        onImageLoaded: spotShot.requestPaint()
                        onWidthChanged: spotShot.requestPaint()
                        onHeightChanged: spotShot.requestPaint()
                        Component.onCompleted: {
                            if (spotShot.src !== "" && !spotShot.isImageLoaded(spotShot.src))
                                spotShot.loadImage(spotShot.src);
                        }
                        onPaint: {
                            var c = getContext("2d");
                            c.reset();
                            if (spotShot.src === "" || !spotShot.isImageLoaded(spotShot.src) || width <= 0 || height <= 0) {
                                spotShot.drawn = "";
                                return;
                            }
                            var picture = c.createImageData(spotShot.src);
                            var iw = picture ? picture.width : 0, ih = picture ? picture.height : 0;
                            if (iw <= 0 || ih <= 0) {
                                spotShot.drawn = "";
                                return;
                            }
                            var scale = Math.max(width / iw, height / ih);
                            var sw = width / scale, sh = height / scale;
                            c.save();
                            c.beginPath();
                            c.roundedRect(0, 0, width, height, 22, 22);
                            c.clip();
                            c.drawImage(spotShot.src, (iw - sw) / 2, 0, sw, sh, 0, 0, width, height);
                            c.restore();
                            spotShot.drawn = spotShot.src;
                        }
                    }
                    // The veil: dark on the left and at the bottom, clear on the right.
                    Rectangle {
                        anchors.fill: parent
                        radius: 22
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0.0; color: "#F20D0A16" }
                            GradientStop { position: 0.42; color: "#C40D0A16" }
                            GradientStop { position: 0.75; color: "#300D0A16" }
                            GradientStop { position: 1.0; color: "#000D0A16" }
                        }
                    }
                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        height: parent.height * 0.45
                        radius: 22
                        gradient: Gradient {
                            GradientStop { position: 0.0; color: "#000D0A16" }
                            GradientStop { position: 1.0; color: "#B00D0A16" }
                        }
                    }
                    Rectangle {
                        anchors.fill: parent
                        radius: 22
                        color: "transparent"
                        border.width: 1
                        border.color: theme.c.accentSoftBorder
                    }
                    MouseArea {
                        id: spotArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.openApp(spotlight.app.key)
                    }
                    Column {
                        x: 40
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 34
                        width: Math.min(parent.width * 0.52, 560)
                        spacing: 10
                        Rectangle {
                            width: pickText.implicitWidth + 20
                            height: 24
                            radius: 12
                            color: "#33FFFFFF"
                            border.width: 1
                            border.color: "#55FFFFFF"
                            Text {
                                id: pickText
                                anchors.centerIn: parent
                                text: qsTr("Editor's pick")
                                color: "#FFFFFF"
                                font.family: "Inter"
                                font.pixelSize: 11
                                font.weight: Font.Bold
                                font.letterSpacing: 1.0
                                font.capitalization: Font.AllUppercase
                            }
                        }
                        Row {
                            width: parent.width
                            spacing: 16
                            Rectangle {
                                width: 76
                                height: 76
                                radius: 18
                                color: "#26FFFFFF"
                                border.width: 1
                                border.color: "#40FFFFFF"
                                StoreIcon {
                                    anchors.centerIn: parent
                                    size: 58
                                    ringSize: 68
                                    source: spotlight.app.icon || ""
                                    busy: backend.storeBusy !== "" && backend.storeBusy === (spotlight.variant.source + ":" + spotlight.variant.id)
                                    queued: root.queue.indexOf(spotlight.variant.source + ":" + spotlight.variant.id) >= 0
                                    value: backend.taskProgress
                                    ringColor: "#FFFFFF"
                                    trackColor: "#40FFFFFF"
                                }
                            }
                            Column {
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width - 92
                                spacing: 4
                                Text {
                                    width: parent.width
                                    text: spotlight.app.name || ""
                                    color: "#FFFFFF"
                                    font.family: "Inter"
                                    font.pixelSize: 32
                                    font.weight: Font.Bold
                                    elide: Text.ElideRight
                                }
                                Text {
                                    width: parent.width
                                    visible: text !== ""
                                    text: spotlight.app.developer || ""
                                    color: "#D8D2EA"
                                    font.family: "Inter"
                                    font.pixelSize: 13
                                    font.weight: Font.Medium
                                    elide: Text.ElideRight
                                }
                            }
                        }
                        Text {
                            width: parent.width
                            text: spotlight.app.summary || ""
                            color: "#EDEAF6"
                            font.family: "Inter"
                            font.pixelSize: 15
                            maximumLineCount: 2
                            wrapMode: Text.WordWrap
                            elide: Text.ElideRight
                        }
                        Row {
                            spacing: 10
                            topPadding: 4
                            ChoutesButton {
                                primary: true
                                readonly property bool queued: root.queue.indexOf(spotlight.variant.source + ":" + spotlight.variant.id) >= 0
                                readonly property bool busy: backend.storeBusy !== "" && backend.storeBusy === (spotlight.variant.source + ":" + spotlight.variant.id)
                                readonly property bool stoppable: busy && backend.canCancel
                                glyph: busy || queued ? "close" : spotlight.app.installed ? "rocket" : "download"
                                label: stoppable ? qsTr("Cancel") : busy ? root.workText(backend.taskProgress)
                                     : spotlight.app.installed ? qsTr("Open") : queued ? qsTr("Cancel")
                                     : backend.task !== "" ? qsTr("Add to queue") : qsTr("Get")
                                active: !busy || stoppable
                                onActivated: {
                                    if (stoppable)
                                        backend.cancelTask();
                                    else if (busy)
                                        return;
                                    else if (queued)
                                        backend.storeUnqueue(spotlight.variant.source + ":" + spotlight.variant.id);
                                    else if (spotlight.app.installed)
                                        backend.storeOpen(spotlight.variant.source, spotlight.variant.id);
                                    else
                                        backend.storeInstall(spotlight.variant.source, spotlight.variant.id, spotlight.app.name);
                                }
                            }
                            ChoutesButton {
                                label: qsTr("Details")
                                glyph: "arrowRight"
                                onActivated: root.openApp(spotlight.app.key)
                            }
                        }
                    }
                    // Position, and the next and previous pick.
                    Row {
                        anchors.right: parent.right
                        anchors.rightMargin: 32
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 24
                        spacing: 6
                        Repeater {
                            model: root.spotlightApps.length
                            Rectangle {
                                required property int index
                                anchors.verticalCenter: parent.verticalCenter
                                width: index === spotlight.current ? 22 : 8
                                height: 8
                                radius: 4
                                color: index === spotlight.current ? "#FFFFFF" : "#66FFFFFF"
                                Behavior on width { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
                                MouseArea {
                                    anchors.fill: parent
                                    anchors.margins: -4
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: spotlight.current = parent.index
                                }
                            }
                        }
                    }
                }

                // Lists of the Flathub website (popular, trending, new), then the picks and
                // categories of the list on this computer.
                Repeater {
                    model: root.onlineSections.concat(root.homeSections)
                    Column {
                        id: section
                        required property var modelData
                        width: content.width
                        spacing: 12
                        readonly property bool category: ["games", "create", "work", "internet"].indexOf(section.modelData.id) >= 0
                        Item {
                            width: parent.width
                            height: 36
                            SectionTitle {
                                anchors.verticalCenter: parent.verticalCenter
                                text: section.modelData.title
                            }
                            Text {
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                visible: section.category
                                text: qsTr("See all")
                                color: seeAll.containsMouse ? theme.c.text : theme.c.accentText
                                font.family: "Inter"
                                font.pixelSize: 13
                                font.weight: Font.DemiBold
                                MouseArea {
                                    id: seeAll
                                    anchors.fill: parent
                                    anchors.margins: -6
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.go("category", section.modelData.id)
                                }
                            }
                        }
                        Flow {
                            width: parent.width
                            spacing: 14
                            Repeater {
                                model: section.modelData.apps
                                AppCard {
                                    required property var modelData
                                    width: content.cardWidth
                                    app: modelData
                                    onOpened: (key) => root.openApp(key)
                                }
                            }
                        }
                    }
                }
            }

            // AppImages (pack 270): a place of its own in the menu. The AppImages that Software added,
            // Add an AppImage, and the folder they are kept in.
            Column {
                id: appImagePage
                width: parent.width
                visible: root.view === "appimages"
                spacing: 16
                readonly property var prefs: JSON.parse(backend.storeSettings)
                // A banner in its colour, like the categories.
                Rectangle {
                    width: parent.width
                    height: Math.max(136, appImageHead.implicitHeight + 44)
                    radius: 22
                    clip: true
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: "#C26A12" }
                        GradientStop { position: 1.0; color: "#FFC86B" }
                    }
                    ChoutesGlyph {
                        anchors.right: parent.right
                        anchors.rightMargin: 34
                        anchors.verticalCenter: parent.verticalCenter
                        size: 112
                        lineWidth: 1.6
                        name: "package"
                        color: "#FFFFFF"
                        opacity: 0.28
                        rotation: -8
                    }
                    Rectangle {
                        x: parent.width - 260
                        y: -60
                        width: 180
                        height: 180
                        radius: 90
                        color: "#FFFFFF"
                        opacity: 0.08
                    }
                    Rectangle {
                        id: appImageTile
                        x: 28
                        anchors.verticalCenter: parent.verticalCenter
                        width: 68
                        height: 68
                        radius: 20
                        color: "#30FFFFFF"
                        border.width: 1
                        border.color: "#50FFFFFF"
                        ChoutesGlyph {
                            anchors.centerIn: parent
                            size: 34
                            lineWidth: 2.2
                            name: "package"
                            color: "#FFFFFF"
                        }
                    }
                    Column {
                        id: appImageHead
                        anchors.left: appImageTile.right
                        anchors.leftMargin: 20
                        anchors.right: parent.right
                        anchors.rightMargin: 170
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 4
                        Text {
                            text: qsTr("AppImages")
                            color: "#FFFFFF"
                            font.family: "Inter"
                            font.pixelSize: 28
                            font.weight: Font.Bold
                        }
                        Text {
                            width: parent.width
                            text: qsTr("One file with an application, straight from its developers. Software keeps it in %1 and puts it in your menu with its own name and icon.").arg(String(appImagePage.prefs.appImageFolder || "~/Applications").replace(/^\/home\/[^\/]+/, "~"))
                            color: "#F2FFFFFF"
                            font.family: "Inter"
                            font.pixelSize: 14
                            wrapMode: Text.WordWrap
                        }
                    }
                }
                Flow {
                    width: parent.width
                    spacing: 10
                    ChoutesButton {
                        primary: true
                        glyph: "download"
                        label: qsTr("Add an AppImage…")
                        active: backend.nativeFilePicker && backend.appImageState === ""
                        onActivated: backend.chooseAppImage()
                    }
                    ChoutesButton {
                        glyph: "apps"
                        label: qsTr("Open the folder")
                        onActivated: backend.openAppImageFolder()
                    }
                }
                Text {
                    width: parent.width
                    text: qsTr("ChoutesOS does not check AppImages: add only the ones you trust. They are updated by their developers, not by Software. You can also open an AppImage file with Software.")
                    color: theme.c.textFaint
                    font.family: "Inter"
                    font.pixelSize: 12
                    wrapMode: Text.WordWrap
                }
                SectionTitle {
                    text: root.appImages.length > 0 ? qsTr("Your AppImages (%1)").arg(root.appImages.length) : qsTr("Your AppImages")
                }
                Rectangle {
                    width: parent.width
                    visible: root.appImages.length === 0
                    height: 120
                    radius: 18
                    color: theme.c.surface
                    border.width: 1
                    border.color: theme.c.border
                    ChoutesIconTile {
                        id: appImageEmptyIcon
                        x: 24
                        anchors.verticalCenter: parent.verticalCenter
                        size: 56
                        glyph: "package"
                        tone: "neutral"
                    }
                    Text {
                        anchors.left: appImageEmptyIcon.right
                        anchors.leftMargin: 18
                        anchors.right: parent.right
                        anchors.rightMargin: 24
                        anchors.verticalCenter: parent.verticalCenter
                        text: qsTr("No AppImages yet. Add one here, or open an AppImage file with Software: it gets a place in your menu.")
                        color: theme.c.textMuted
                        font.family: "Inter"
                        font.pixelSize: 13
                        wrapMode: Text.WordWrap
                    }
                }
                Flow {
                    width: parent.width
                    spacing: 14
                    Repeater {
                        model: root.appImages
                        Rectangle {
                            id: appImageCard
                            required property var modelData
                            width: content.cardWidth
                            height: 132
                            radius: 14
                            color: theme.c.surface
                            border.width: 1
                            border.color: theme.c.border
                            Rectangle {
                                id: appImagePlate
                                x: 14
                                anchors.verticalCenter: parent.verticalCenter
                                width: 64
                                height: 64
                                radius: 14
                                color: theme.c.surfaceAlt
                                border.width: 1
                                border.color: theme.c.divider
                                AppIcon {
                                    anchors.centerIn: parent
                                    size: 46
                                    source: appImageCard.modelData.icon || ""
                                }
                            }
                            Column {
                                anchors.left: appImagePlate.right
                                anchors.leftMargin: 14
                                anchors.right: appImageButtons.left
                                anchors.rightMargin: 10
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 4
                                Text {
                                    width: parent.width
                                    text: appImageCard.modelData.name
                                    color: theme.c.text
                                    font.family: "Inter"
                                    font.pixelSize: 15
                                    font.weight: Font.Bold
                                    elide: Text.ElideRight
                                }
                                Text {
                                    width: parent.width
                                    text: qsTr("AppImage") + "  ·  " + backend.sizeText(appImageCard.modelData.size)
                                    color: theme.c.textMuted
                                    font.family: "Inter"
                                    font.pixelSize: 12
                                    elide: Text.ElideRight
                                }
                            }
                            Column {
                                id: appImageButtons
                                anchors.right: parent.right
                                anchors.rightMargin: 14
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 6
                                ChoutesButton {
                                    compact: true
                                    width: 112
                                    glyph: "rocket"
                                    label: qsTr("Open")
                                    onActivated: backend.openAppImage(appImageCard.modelData.id)
                                }
                                ChoutesButton {
                                    compact: true
                                    width: 112
                                    glyph: "pencil"
                                    label: qsTr("Edit")
                                    onActivated: root.appImageEditId = appImageCard.modelData.id
                                }
                                ChoutesButton {
                                    compact: true
                                    width: 112
                                    glyph: "trash"
                                    label: qsTr("Remove")
                                    onActivated: backend.removeAppImage(appImageCard.modelData.id)
                                }
                            }
                        }
                    }
                }
            }

            // A category, search results, or the installed applications.
            Column {
                width: parent.width
                visible: (root.view === "category" || root.view === "search" || root.view === "installed")
                         && (backend.storeState === "ready" || root.view !== "category")
                spacing: 14
                // A category: a banner in its colour.
                Rectangle {
                    id: banner
                    readonly property var nav: {
                        for (var i = 0; i < root.navItems.length; i++)
                            if (root.navItems[i].category === root.categoryId)
                                return root.navItems[i];
                        return root.navItems[0];
                    }
                    width: parent.width
                    height: 136
                    visible: root.view === "category"
                    radius: 22
                    clip: true
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: banner.nav.c2 }
                        GradientStop { position: 1.0; color: banner.nav.c1 }
                    }
                    ChoutesGlyph {
                        anchors.right: parent.right
                        anchors.rightMargin: 34
                        anchors.verticalCenter: parent.verticalCenter
                        size: 112
                        lineWidth: 1.6
                        name: banner.nav.glyph
                        color: "#FFFFFF"
                        opacity: 0.28
                        rotation: -8
                    }
                    Rectangle {
                        x: parent.width - 260
                        y: -60
                        width: 180
                        height: 180
                        radius: 90
                        color: "#FFFFFF"
                        opacity: 0.08
                    }
                    Rectangle {
                        id: bannerTile
                        x: 28
                        anchors.verticalCenter: parent.verticalCenter
                        width: 68
                        height: 68
                        radius: 20
                        color: "#30FFFFFF"
                        border.width: 1
                        border.color: "#50FFFFFF"
                        ChoutesGlyph {
                            anchors.centerIn: parent
                            size: 34
                            lineWidth: 2.2
                            name: banner.nav.glyph
                            color: "#FFFFFF"
                        }
                    }
                    Column {
                        anchors.left: bannerTile.right
                        anchors.leftMargin: 20
                        anchors.right: parent.right
                        anchors.rightMargin: 170
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 4
                        Text {
                            width: parent.width
                            text: banner.nav.title
                            color: "#FFFFFF"
                            font.family: "Inter"
                            font.pixelSize: 30
                            font.weight: Font.Bold
                            elide: Text.ElideRight
                        }
                        Text {
                            width: parent.width
                            text: banner.nav.line || ""
                            color: "#FFFFFF"
                            opacity: 0.88
                            font.family: "Inter"
                            font.pixelSize: 14
                            wrapMode: Text.WordWrap
                            maximumLineCount: 2
                            elide: Text.ElideRight
                        }
                    }
                }
                Item {
                    width: parent.width
                    height: 40
                    visible: root.view !== "category"
                    Text {
                        anchors.left: parent.left
                        anchors.right: filter.visible ? installedSearch.left : parent.right
                        anchors.rightMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        text: {
                            if (root.view === "installed")
                                return qsTr("Installed");
                            if (root.view === "search")
                                return qsTr("Results for “%1”").arg(root.query);
                            for (var i = 0; i < root.categories.length; i++)
                                if (root.categories[i].id === root.categoryId)
                                    return root.categories[i].title;
                            return "";
                        }
                        color: theme.c.text
                        font.family: "Inter"
                        font.pixelSize: 26
                        font.weight: Font.Bold
                        elide: Text.ElideRight
                    }
                    // Installed: search only what is on this computer.
                    Rectangle {
                        id: installedSearch
                        anchors.right: selectButton.left
                        anchors.rightMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        visible: root.view === "installed"
                        width: Math.min(260, parent.width * 0.3)
                        height: 36
                        radius: 18
                        color: theme.c.surface
                        border.width: installedInput.activeFocus ? 2 : 1
                        border.color: installedInput.activeFocus ? theme.c.accent : theme.c.border
                        ChoutesGlyph {
                            id: installedGlyph
                            x: 12
                            anchors.verticalCenter: parent.verticalCenter
                            size: 15
                            name: "search"
                            color: theme.c.textFaint
                        }
                        TextInput {
                            id: installedInput
                            anchors.left: installedGlyph.right
                            anchors.leftMargin: 8
                            anchors.right: parent.right
                            anchors.rightMargin: 12
                            anchors.verticalCenter: parent.verticalCenter
                            color: theme.c.text
                            selectionColor: theme.c.accent
                            selectedTextColor: theme.c.onAccent
                            font.family: "Inter"
                            font.pixelSize: 13
                            clip: true
                            text: root.installedQuery
                            onTextChanged: root.installedQuery = text
                            Keys.onEscapePressed: text = ""
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: installedInput.text === ""
                                text: qsTr("Search installed")
                                color: theme.c.textFaint
                                font: installedInput.font
                            }
                        }
                    }
                    // Installed: choose several applications and remove them at once.
                    ChoutesButton {
                        id: selectButton
                        anchors.right: filter.left
                        anchors.rightMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        visible: root.view === "installed"
                        compact: true
                        glyph: root.selecting ? "close" : "check"
                        label: root.selecting ? qsTr("Cancel") : qsTr("Select")
                        active: backend.task === "" || root.selecting
                        onActivated: {
                            root.selecting = !root.selecting;
                            root.selectedApps = [];
                        }
                    }
                    // Installed: applications only, or everything.
                    Rectangle {
                        id: filter
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        visible: root.view === "installed"
                        width: filterRow.width + 8
                        height: 36
                        radius: 18
                        color: theme.c.surface
                        border.width: 1
                        border.color: theme.c.border
                        Row {
                            id: filterRow
                            x: 4
                            anchors.verticalCenter: parent.verticalCenter
                            Repeater {
                                model: [
                                    { all: false, label: qsTr("Applications") },
                                    { all: true, label: qsTr("Everything") }
                                ]
                                Rectangle {
                                    id: segment
                                    required property var modelData
                                    readonly property bool current: segment.modelData.all === root.showEverything
                                    width: segmentText.implicitWidth + 28
                                    height: 28
                                    radius: 14
                                    color: segment.current ? theme.c.accent : segmentArea.containsMouse ? theme.c.surfaceHover : "transparent"
                                    Behavior on color { ColorAnimation { duration: 140 } }
                                    Text {
                                        id: segmentText
                                        anchors.centerIn: parent
                                        text: segment.modelData.label
                                        color: segment.current ? theme.c.onAccent : theme.c.textMuted
                                        font.family: "Inter"
                                        font.pixelSize: 12
                                        font.weight: Font.DemiBold
                                    }
                                    MouseArea {
                                        id: segmentArea
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.showEverything = segment.modelData.all
                                    }
                                }
                            }
                        }
                    }
                }
                // A search on the internet: the results before are gone, a turning icon until the new ones come.
                Column {
                    width: parent.width
                    visible: root.view === "search" && backend.aurSearching
                    spacing: 14
                    topPadding: 48
                    bottomPadding: 48
                    // The stick figure searches (a still picture); the small icon turns while it searches.
                    ChoutesMascot {
                        anchors.horizontalCenter: parent.horizontalCenter
                        scene: "explorer"
                        size: 150
                    }
                    Item {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 56
                        height: 56
                        ChoutesRing {
                            anchors.fill: parent
                            lineWidth: 3.5
                            value: -1
                        }
                        ChoutesGlyph {
                            anchors.centerIn: parent
                            name: "search"
                            size: 20
                            color: theme.c.accentText
                        }
                    }
                    Text {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: qsTr("Searching Flathub and the AUR for “%1”…").arg(root.query)
                        color: theme.c.text
                        font.family: "Inter"
                        font.pixelSize: 15
                        font.weight: Font.DemiBold
                        wrapMode: Text.WordWrap
                    }
                    Text {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: qsTr("This takes a few seconds.")
                        color: theme.c.textMuted
                        font.family: "Inter"
                        font.pixelSize: 12
                    }
                }
                Text {
                    width: parent.width
                    readonly property var list: root.view === "installed" ? root.installedApps
                                              : root.view === "search" ? root.searchApps : root.categoryApps
                    visible: (root.view === "installed" || list.length === 0) && !(root.view === "search" && backend.aurSearching)
                             && !(root.view === "installed" && backend.storeState !== "ready")
                    text: root.view === "search" ? (backend.aurSearching ? qsTr("Searching Flathub and the AUR…")
                                                                         : qsTr("No application of Flathub matches. See the AUR below."))
                        : root.view === "installed"
                          ? (list.length === 0 ? qsTr("No application is installed yet.")
                             : root.showEverything ? qsTr("%n item(s): applications, and libraries and tools from the AUR.", "", list.length)
                             : qsTr("%n application(s). Choose Everything to also see libraries and tools from the AUR.", "", list.length))
                        : backend.storeHasFlathub ? qsTr("No applications in this category.")
                        : backend.task === "store" ? qsTr("Downloading the list of Flathub applications. It takes about a minute.")
                        : qsTr("The list of Flathub applications is not downloaded yet. Connect to the internet and download it.")
                    color: theme.c.textMuted
                    font.family: "Inter"
                    font.pixelSize: 13
                    wrapMode: Text.WordWrap
                }
                // A category without the Flathub list of this computer (pack 232).
                ChoutesButton {
                    visible: root.view === "category" && !backend.storeHasFlathub && backend.task !== "store"
                    primary: true
                    glyph: "download"
                    label: qsTr("Download the list")
                    active: backend.task === ""
                    onActivated: backend.refreshCatalog()
                }
                Flow {
                    width: parent.width
                    spacing: 14
                    Repeater {
                        model: root.view === "installed" ? root.installedApps
                             : root.view === "search" ? root.searchApps : root.categoryApps
                        AppCard {
                            id: listCard
                            required property var modelData
                            width: content.cardWidth
                            app: modelData
                            selectable: root.selecting && root.view === "installed"
                            picked: root.selecting && root.view === "installed" && root.isSelected(listCard.modelData.key)
                            removeButton: root.view === "installed"
                            onOpened: (key) => root.openApp(key)
                            onToggled: root.toggleSelected(listCard.app, listCard.variant)
                            onRemoveRequested: root.askRemove(listCard.app, listCard.variant)
                        }
                    }
                }
                // AUR packages of the search: built from source by the community.
                Column {
                    width: parent.width
                    visible: root.view === "search" && !backend.aurSearching && (root.aurApps.length > 0 || backend.aurError !== "")
                    spacing: 10
                    SectionTitle { text: qsTr("From the AUR") }
                    Text {
                        width: parent.width
                        text: backend.aurSearching ? qsTr("Searching the AUR…")
                            : backend.aurError !== "" ? backend.aurError
                            : qsTr("Packages made by the community, built on this computer. Open one to see whether many people trust it.")
                        color: backend.aurError !== "" ? theme.c.warningText : theme.c.textMuted
                        font.family: "Inter"
                        font.pixelSize: 12
                        wrapMode: Text.WordWrap
                    }
                    Flow {
                        width: parent.width
                        spacing: 14
                        Repeater {
                            model: root.aurApps
                            AppCard {
                                required property var modelData
                                width: content.cardWidth
                                app: modelData
                                onOpened: (key) => root.openApp(key)
                            }
                        }
                    }
                }
            }

            // Details of one application.
            Column {
                id: details
                width: parent.width
                visible: root.view === "details"
                spacing: 18
                readonly property var variants: root.detail.variants || []
                readonly property var variant: variants.length > 0 ? variants[Math.min(root.variantIndex, variants.length - 1)] : ({})
                readonly property bool busy: backend.storeBusy !== "" && backend.storeBusy === (variant.source + ":" + variant.id)
                readonly property bool queued: root.queue.indexOf(variant.source + ":" + variant.id) >= 0
                readonly property bool openable: !!variant.id && root.rev >= 0 && backend.storeCanOpen(variant.source || "", variant.id || "")
                // Sizes, read in the background (redrawn with storeRevision).
                readonly property var sizes: root.rev >= 0 && !!variant.id && !variant.ref
                                             ? JSON.parse(backend.storeSizes(variant.remote === "flatpark" ? "flatpark" : (variant.source || ""), variant.id || "")) : ({})

                ChoutesButton {
                    compact: true
                    label: qsTr("Back")
                    glyph: "home"
                    onActivated: root.go(root.backView)
                }
                // The application, like the stores of other systems (pack 226): a large card with the
                // icon on a plate, the name, the developer, the rating, and Install or Open.
                Rectangle {
                    id: detailHero
                    width: parent.width
                    height: Math.max(200, detailInfo.implicitHeight + 60)
                    radius: 22
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: theme.c.heroTop }
                        GradientStop { position: 1.0; color: theme.c.surface }
                    }
                    border.width: 1
                    border.color: theme.c.accentSoftBorder
                    Rectangle {
                        id: detailPlate
                        x: 28
                        anchors.verticalCenter: parent.verticalCenter
                        width: 140
                        height: 140
                        radius: 30
                        color: theme.c.surfaceAlt
                        border.width: 1
                        border.color: theme.c.divider
                        StoreIcon {
                            id: detailIcon
                            anchors.centerIn: parent
                            size: 108
                            ringSize: 126
                            lineWidth: 6
                            source: root.detail.icon || ""
                            busy: details.busy
                            queued: details.queued
                            value: backend.taskProgress
                        }
                    }
                    Column {
                        id: detailInfo
                        anchors.left: detailPlate.right
                        anchors.leftMargin: 26
                        anchors.right: detailButtons.left
                        anchors.rightMargin: 24
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 7
                        Text {
                            width: parent.width
                            text: root.detail.name || ""
                            color: theme.c.text
                            font.family: "Inter"
                            font.pixelSize: 30
                            font.weight: Font.Bold
                            elide: Text.ElideRight
                        }
                        Developer {
                            width: parent.width
                            name: (root.detail.developer || "") !== ""
                                  ? (details.variant.source === "aur" ? qsTr("Packaged by %1").arg(root.detail.developer) : root.detail.developer)
                                  : ""
                            verified: !!root.detail.verified
                            size: 14
                        }
                        // The rating, from the reviews (Flatpak applications).
                        Row {
                            visible: reviewsBox.visible && reviewsBox.total > 0
                            spacing: 8
                            Text {
                                text: reviewsBox.average.toFixed(1)
                                color: theme.c.text
                                font.family: "Inter"
                                font.pixelSize: 14
                                font.weight: Font.Bold
                            }
                            Text {
                                text: reviewsBox.stars(reviewsBox.average)
                                color: "#F5B83D"
                                font.family: "Inter"
                                font.pixelSize: 14
                            }
                            Text {
                                text: qsTr("%n rating(s)", "", reviewsBox.total)
                                color: theme.c.textMuted
                                font.family: "Inter"
                                font.pixelSize: 13
                            }
                        }
                        Text {
                            width: parent.width
                            text: root.detail.summary || ""
                            color: theme.c.textMuted
                            font.family: "Inter"
                            font.pixelSize: 14
                            elide: Text.ElideRight
                        }
                        Row {
                            spacing: 8
                            SourceLabel { source: details.variant.ref ? "flatpakref" : details.variant.remote === "flatpark" ? "flatpark" : (details.variant.source || "flatpak") }
                            ChoutesBadge {
                                visible: !!root.detail.verified
                                text: qsTr("Verified")
                                tone: "success"
                            }
                            ChoutesBadge {
                                visible: !!details.variant.installed
                                text: qsTr("Installed")
                                tone: "accent"
                            }
                            ChoutesBadge {
                                visible: !!root.detail.outOfDate
                                text: qsTr("Flagged out of date")
                                tone: "warning"
                            }
                        }
                        Text {
                            width: parent.width
                            visible: text !== ""
                            text: {
                                var z = details.sizes || {};
                                if (details.variant.installed)
                                    return z.installed ? qsTr("Uses %1 on this computer").arg(z.installed) : "";
                                var parts = [];
                                if (z.download)
                                    parts.push(qsTr("Download %1").arg(z.download));
                                if (z.installed)
                                    parts.push(qsTr("Installed %1").arg(z.installed));
                                if (z.extra)
                                    parts.push(qsTr("plus %1 of shared parts").arg(z.extra));
                                if (parts.length === 0 && details.variant.source === "aur")
                                    return qsTr("Built on this computer; the size is known after it is built");
                                if (parts.length === 0 && z.loading)
                                    return qsTr("Checking the size…");
                                if (parts.length === 0 && z.unknown)
                                    return qsTr("The size could not be checked right now");
                                return parts.join("  ·  ");
                            }
                            color: theme.c.textMuted
                            font.family: "Inter"
                            font.pixelSize: 13
                            elide: Text.ElideRight
                        }
                    }
                    Column {
                        id: detailButtons
                        anchors.right: parent.right
                        anchors.rightMargin: 28
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 10
                        ChoutesButton {
                            id: detailMain
                            width: Math.max(implicitWidth, 200)
                            primary: true
                            visible: !details.variant.installed || details.openable
                            readonly property bool stoppable: details.busy && backend.canCancel
                            glyph: detailMain.stoppable ? "close" : details.variant.installed ? "rocket" : details.queued ? "close" : "download"
                            label: detailMain.stoppable ? qsTr("Cancel")
                                 : details.busy ? root.workText(backend.taskProgress)
                                 : details.variant.installed ? qsTr("Open")
                                 : details.queued ? qsTr("Remove from queue") : backend.task !== "" ? qsTr("Add to queue") : qsTr("Install")
                            active: detailMain.stoppable || !details.busy
                            onActivated: {
                                if (detailMain.stoppable)
                                    backend.cancelTask();
                                else if (details.variant.installed)
                                    backend.storeOpen(details.variant.source, details.variant.id);
                                else if (details.queued)
                                    backend.storeUnqueue(details.variant.source + ":" + details.variant.id);
                                else {
                                    if (details.variant.source === "flatpak")
                                        backend.storeChooseRemote(details.variant.id, details.variant.remote || "flathub");
                                    root.install(details.variant.source, details.variant.id, root.detail.name || "",
                                                 !!(root.detail.trusted || details.variant.system));
                                }
                            }
                        }
                        ChoutesButton {
                            visible: !!details.variant.installed && backend.storeCanRemove(details.variant.source || "", details.variant.id || "")
                            width: Math.max(implicitWidth, 200)
                            label: qsTr("Remove")
                            active: backend.task === ""
                            onActivated: backend.storeRemove(details.variant.source, details.variant.id, root.detail.name || "")
                        }
                        // While it is installed: the state, and what the installation does (pack 276).
                        Text {
                            width: Math.max(detailMain.width, 200)
                            visible: details.busy
                            horizontalAlignment: Text.AlignHCenter
                            text: root.workText(backend.taskProgress)
                            color: theme.c.accentText
                            font.family: "Inter"
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                        }
                        Text {
                            width: Math.max(detailMain.width, 200)
                            visible: details.busy
                            horizontalAlignment: Text.AlignHCenter
                            text: root.showLog ? qsTr("Hide details") : qsTr("Show details")
                            color: detailLogArea.containsMouse ? theme.c.text : theme.c.textMuted
                            font.family: "Inter"
                            font.pixelSize: 12
                            font.underline: detailLogArea.containsMouse
                            MouseArea {
                                id: detailLogArea
                                anchors.fill: parent
                                anchors.margins: -4
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.showLog = !root.showLog
                            }
                        }
                    }
                }
                Rectangle {
                    width: parent.width
                    visible: details.busy && root.showLog
                    height: Math.min(180, detailLogText.implicitHeight + 24)
                    radius: 12
                    color: theme.c.codeBg
                    clip: true
                    Text {
                        id: detailLogText
                        x: 12
                        y: 12
                        width: parent.width - 24
                        text: backend.taskStatus + (backend.taskLog !== "" ? "\n" + backend.taskLog : "")
                        color: theme.c.codeText
                        font.family: "JetBrains Mono"
                        font.pixelSize: 11
                        wrapMode: Text.WrapAnywhere
                    }
                }
                // Sources: the same application from Flathub and the system.
                Row {
                    spacing: 8
                    visible: details.variants.length > 1
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: qsTr("Sources")
                        color: theme.c.textFaint
                        font.family: "Inter"
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                    }
                    Repeater {
                        model: details.variants
                        Rectangle {
                            id: chip
                            required property var modelData
                            required property int index
                            readonly property bool current: index === Math.min(root.variantIndex, details.variants.length - 1)
                            width: chipText.implicitWidth + 24
                            height: 30
                            radius: 15
                            color: current ? theme.c.accentSoft : chipArea.containsMouse ? theme.c.surfaceHover : theme.c.surface
                            border.width: 1
                            border.color: current ? theme.c.accentSoftBorder : theme.c.border
                            Text {
                                id: chipText
                                anchors.centerIn: parent
                                text: root.sourceName(chip.modelData.ref ? "flatpakref" : chip.modelData.remote === "flatpark" ? "flatpark" : chip.modelData.source) + (chip.modelData.installed && (!chip.modelData.origin || chip.modelData.source !== "flatpak"
                                       || (chip.modelData.remote || "flathub") === chip.modelData.origin) ? " ✓" : "")
                                color: chip.current ? theme.c.accentText : theme.c.textMuted
                                font.family: "Inter"
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                            }
                            MouseArea {
                                id: chipArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.variantIndex = chip.index
                            }
                        }
                    }
                }
                // A part of the system: shown, but never removed here.
                Rectangle {
                    width: parent.width
                    visible: !!details.variant.system
                    height: systemNote.implicitHeight + 24
                    radius: 12
                    color: theme.c.warningSoft
                    border.width: 1
                    border.color: theme.c.warningBorder
                    Row {
                        id: systemNote
                        x: 16
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 32
                        spacing: 10
                        ChoutesGlyph {
                            size: 16
                            name: "shield"
                            color: theme.c.warningText
                        }
                        Text {
                            width: parent.width - 26
                            text: qsTr("This is a system package of ChoutesOS. It is part of the system, so it cannot be removed. It is kept up to date with the system updates.")
                            color: theme.c.warningText
                            font.family: "Inter"
                            font.pixelSize: 12
                            wrapMode: Text.WordWrap
                        }
                    }
                }
                // AUR packages (not part of the system): trusted ones get a note, new or
                // little-used ones a warning.
                Rectangle {
                    width: parent.width
                    visible: details.variant.source === "aur" && !details.variant.system
                    height: aurNote.implicitHeight + 24
                    radius: 12
                    color: root.detail.trusted ? theme.c.surfaceAlt : theme.c.warningSoft
                    border.width: 1
                    border.color: root.detail.trusted ? theme.c.border : theme.c.warningBorder
                    Text {
                        id: aurNote
                        x: 16
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 32
                        text: root.detail.trusted
                              ? qsTr("This package comes from the AUR. It has been used by many people for a long time and has a maintainer. It is built on this computer, which takes a few minutes.")
                              : qsTr("Be careful: this AUR package is new, used by few people, or has no maintainer. Harmful packages have appeared in the AUR this way. Install it only if you know and trust it; it is built on this computer.")
                        color: root.detail.trusted ? theme.c.textMuted : theme.c.warningText
                        font.family: "Inter"
                        font.pixelSize: 12
                        wrapMode: Text.WordWrap
                    }
                }
                // Screenshots.
                Item {
                    id: shotsBox
                    width: parent.width
                    height: (root.detail.screenshots || []).length > 0 ? 340 : 0
                    visible: height > 0
                    ListView {
                        id: shots
                        anchors.fill: parent
                        orientation: ListView.Horizontal
                        spacing: 14
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        highlightMoveDuration: 250
                        model: root.detail.screenshots || []
                        delegate: Rectangle {
                            id: shot
                            required property string modelData
                            required property int index
                            width: 560
                            height: shots.height
                            radius: 14
                            color: theme.c.surfaceAlt
                            border.width: 1
                            border.color: shotArea.containsMouse ? theme.c.accentSoftBorder : theme.c.border
                            clip: true
                            Image {
                                id: shotImage
                                anchors.fill: parent
                                anchors.margins: 1
                                source: shot.modelData
                                fillMode: Image.PreserveAspectFit
                                asynchronous: true
                                smooth: true
                                mipmap: true
                                sourceSize.width: 1120
                            }
                            Text {
                                anchors.centerIn: parent
                                visible: shotImage.status !== Image.Ready
                                text: shotImage.status === Image.Loading ? qsTr("Loading…") : qsTr("No picture")
                                color: theme.c.textFaint
                                font.family: "Inter"
                                font.pixelSize: 12
                            }
                            MouseArea {
                                id: shotArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    root.shotList = root.detail.screenshots || [];
                                    root.shotIndex = shot.index;
                                }
                            }
                        }
                    }
                    // Arrows: one screenshot to the left or the right.
                    Repeater {
                        model: [-1, 1]
                        Rectangle {
                            id: arrow
                            required property int modelData
                            readonly property bool can: arrow.modelData < 0 ? !shots.atXBeginning : !shots.atXEnd
                            x: arrow.modelData < 0 ? 12 : shotsBox.width - width - 12
                            anchors.verticalCenter: parent.verticalCenter
                            width: 44
                            height: 44
                            radius: 22
                            visible: shots.contentWidth > shots.width + 4
                            opacity: arrow.can ? 1 : 0.35
                            color: arrowArea.containsMouse && arrow.can ? theme.c.accent : theme.c.raised
                            border.width: 1
                            border.color: theme.c.border
                            ChoutesGlyph {
                                anchors.centerIn: parent
                                name: "chevronRight"
                                size: 20
                                rotation: arrow.modelData < 0 ? 180 : 0
                                color: arrowArea.containsMouse && arrow.can ? "#FFFFFF" : theme.c.text
                            }
                            MouseArea {
                                id: arrowArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: arrow.can ? Qt.PointingHandCursor : Qt.ArrowCursor
                                onClicked: {
                                    if (!arrow.can)
                                        return;
                                    var step = 574 * arrow.modelData;
                                    shots.contentX = Math.max(0, Math.min(shots.contentWidth - shots.width, shots.contentX + step));
                                }
                            }
                        }
                    }
                }
                SectionTitle {
                    visible: (root.detail.description || "") !== ""
                    text: qsTr("About")
                }
                Text {
                    width: parent.width
                    visible: text !== ""
                    text: root.detail.description || ""
                    textFormat: Text.PlainText
                    color: theme.c.textMuted
                    font.family: "Inter"
                    font.pixelSize: 14
                    lineHeight: 1.3
                    wrapMode: Text.WordWrap
                }
                // Ratings and reviews (pack 220): from the Open Desktop Ratings Service, the reviews
                // of GNOME Software and KDE Discover; Flatpak applications only.
                Column {
                    id: reviewsBox
                    readonly property string appId: details.variant.source === "flatpak" ? (details.variant.id || "") : ""
                    readonly property var info: JSON.parse(backend.reviewsInfo || "{}")
                    readonly property bool mine: reviewsBox.info.id === reviewsBox.appId
                    readonly property var ratings: reviewsBox.mine ? (reviewsBox.info.ratings || {}) : {}
                    readonly property int total: reviewsBox.ratings.total || 0
                    readonly property real average: {
                        var sum = 0, n = 0;
                        for (var s = 1; s <= 5; s++) {
                            var c = reviewsBox.ratings["star" + s] || 0;
                            sum += s * c;
                            n += c;
                        }
                        return n > 0 ? sum / n : 0;
                    }
                    readonly property var entries: reviewsBox.mine ? (reviewsBox.info.reviews || []) : []
                    function stars(value) {
                        var full = Math.round(value), out = "";
                        for (var i = 1; i <= 5; i++) out += i <= full ? "★" : "☆";
                        return out;
                    }
                    width: parent.width
                    visible: reviewsBox.appId !== ""
                    spacing: 10
                    onAppIdChanged: if (reviewsBox.appId !== "") backend.loadReviews(reviewsBox.appId)
                    Component.onCompleted: if (reviewsBox.appId !== "") backend.loadReviews(reviewsBox.appId)
                    SectionTitle { text: qsTr("Ratings and reviews") }
                    Text {
                        visible: !reviewsBox.mine || reviewsBox.info.loading === true
                        text: qsTr("Reading the reviews…")
                        color: theme.c.textMuted
                        font.family: "Inter"
                        font.pixelSize: 13
                    }
                    Text {
                        visible: reviewsBox.mine && reviewsBox.info.loading !== true && reviewsBox.total === 0 && reviewsBox.entries.length === 0
                        width: parent.width
                        text: (reviewsBox.info.error || "") !== "" ? reviewsBox.info.error : qsTr("No reviews yet.")
                        color: theme.c.textMuted
                        font.family: "Inter"
                        font.pixelSize: 13
                        wrapMode: Text.WordWrap
                    }
                    Row {
                        visible: reviewsBox.total > 0
                        spacing: 18
                        Column {
                            spacing: 2
                            Text {
                                text: reviewsBox.average.toFixed(1)
                                color: theme.c.text
                                font.family: "Inter"
                                font.pixelSize: 40
                                font.weight: Font.Bold
                            }
                            Text {
                                text: reviewsBox.stars(reviewsBox.average)
                                color: theme.c.accent
                                font.pixelSize: 16
                            }
                            Text {
                                text: qsTr("%n rating(s)", "", reviewsBox.total)
                                color: theme.c.textMuted
                                font.family: "Inter"
                                font.pixelSize: 12
                            }
                        }
                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 4
                            Repeater {
                                model: [5, 4, 3, 2, 1]
                                delegate: Row {
                                    required property int modelData
                                    spacing: 8
                                    Text {
                                        width: 14
                                        text: String(modelData)
                                        color: theme.c.textMuted
                                        font.family: "Inter"
                                        font.pixelSize: 11
                                    }
                                    Rectangle {
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: 180
                                        height: 6
                                        radius: 3
                                        color: theme.c.border
                                        Rectangle {
                                            width: reviewsBox.total > 0 ? parent.width * (reviewsBox.ratings["star" + modelData] || 0) / reviewsBox.total : 0
                                            height: parent.height
                                            radius: 3
                                            color: theme.c.accent
                                        }
                                    }
                                }
                            }
                        }
                    }
                    Repeater {
                        model: reviewsBox.entries
                        delegate: Rectangle {
                            id: review
                            required property var modelData
                            width: reviewsBox.width
                            height: reviewCol.implicitHeight + 28
                            radius: 14
                            color: theme.c.surface
                            border.width: 1
                            border.color: theme.c.border
                            Column {
                                id: reviewCol
                                x: 16
                                y: 14
                                width: parent.width - 32
                                spacing: 4
                                Text {
                                    text: reviewsBox.stars((review.modelData.rating || 0) / 20)
                                    color: theme.c.accent
                                    font.pixelSize: 13
                                }
                                Text {
                                    width: parent.width
                                    text: review.modelData.summary || ""
                                    textFormat: Text.PlainText
                                    color: theme.c.text
                                    font.family: "Inter"
                                    font.pixelSize: 14
                                    font.weight: Font.DemiBold
                                    wrapMode: Text.WordWrap
                                }
                                Text {
                                    width: parent.width
                                    visible: text !== ""
                                    text: review.modelData.description || ""
                                    textFormat: Text.PlainText
                                    color: theme.c.textMuted
                                    font.family: "Inter"
                                    font.pixelSize: 13
                                    lineHeight: 1.2
                                    wrapMode: Text.WordWrap
                                }
                                Text {
                                    text: [review.modelData.user, review.modelData.date, review.modelData.version ? qsTr("version %1").arg(review.modelData.version) : ""]
                                          .filter(function (x) { return x; }).join("  ·  ")
                                    color: theme.c.textFaint
                                    font.family: "Inter"
                                    font.pixelSize: 11
                                }
                            }
                        }
                    }
                }
                SectionTitle { text: qsTr("Information") }
                Flow {
                    width: parent.width
                    spacing: 12
                    Fact { maxWidth: content.width; label: qsTr("Developer"); value: details.variant.source === "aur" ? "" : (root.detail.developer || "") }
                    Fact { maxWidth: content.width; label: qsTr("Maintainer"); value: details.variant.source === "aur" ? (root.detail.developer || "") : "" }
                    Fact { maxWidth: content.width; label: qsTr("Version"); value: details.variant.version || root.detail.version || "" }
                    Fact { maxWidth: content.width; label: qsTr("Source"); value: details.variant.source ? (details.variant.ref ? qsTr("Flatpak repository of the developer")
                                                                                                         : details.variant.source === "winboat" ? qsTr("AppImage of its developers (GitHub)")
                                                                                                         : root.sourceName(details.variant.source)) : "" }
                    Fact { maxWidth: content.width; label: qsTr("Package"); value: details.variant.id || "" }
                    Fact { maxWidth: content.width; label: qsTr("License"); value: (root.detail.license || "").replace("LicenseRef-proprietary", qsTr("Proprietary")) }
                    Fact { maxWidth: content.width; label: qsTr("Votes"); value: details.variant.source === "aur" && root.detail.votes ? String(root.detail.votes) : "" }
                    Fact { maxWidth: content.width; label: qsTr("Last updated"); value: details.variant.source === "aur" ? (root.detail.updated || "") : "" }
                }
                // What the application may use (installed Flatpak applications).
                Column {
                    id: permissions
                    readonly property var list: details.variant.source === "flatpak" && !!details.variant.installed && !!details.variant.id
                                                ? JSON.parse(backend.storePermissions(details.variant.id)) : []
                    width: parent.width
                    visible: permissions.list.length > 0
                    spacing: 10
                    SectionTitle { text: qsTr("Permissions") }
                    Text {
                        width: parent.width
                        text: qsTr("What this application may use on your computer. Orange ones reach further than most applications need.")
                        color: theme.c.textMuted
                        font.family: "Inter"
                        font.pixelSize: 12
                        wrapMode: Text.WordWrap
                    }
                    Flow {
                        width: parent.width
                        spacing: 8
                        Repeater {
                            model: permissions.list
                            Rectangle {
                                id: perm
                                required property var modelData
                                width: permRow.implicitWidth + 24
                                height: 36
                                radius: 18
                                color: perm.modelData.warn ? theme.c.warningSoft : theme.c.surface
                                border.width: 1
                                border.color: perm.modelData.warn ? theme.c.warningBorder : theme.c.border
                                Row {
                                    id: permRow
                                    anchors.centerIn: parent
                                    spacing: 8
                                    ChoutesGlyph {
                                        anchors.verticalCenter: parent.verticalCenter
                                        name: perm.modelData.glyph
                                        size: 15
                                        color: perm.modelData.warn ? theme.c.warningText : theme.c.accentText
                                    }
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: perm.modelData.text
                                        color: perm.modelData.warn ? theme.c.warningText : theme.c.text
                                        font.family: "Inter"
                                        font.pixelSize: 12
                                        font.weight: Font.Medium
                                    }
                                }
                            }
                        }
                    }
                }
                ChoutesButton {
                    visible: (root.detail.homepage || "") !== ""
                    label: qsTr("Website")
                    glyph: "globe"
                    onActivated: backend.openUrl(root.detail.homepage)
                }
            }

            // Updates of the whole system.
            Column {
                width: parent.width
                visible: root.view === "updates"
                spacing: 16

                // A new version of ChoutesOS: this one is out of date.
                Rectangle {
                    width: parent.width
                    visible: backend.releaseUpdate !== "" && !root.done
                    height: releaseRow.implicitHeight + 36
                    radius: 18
                    color: theme.c.warningSoft
                    border.width: 1
                    border.color: theme.c.warningBorder
                    Row {
                        id: releaseRow
                        x: 22
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 44
                        spacing: 16
                        ChoutesIconTile {
                            anchors.verticalCenter: parent.verticalCenter
                            size: 46
                            glyph: "sparkles"
                            tone: "warning"
                        }
                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - 62
                            spacing: 4
                            Text {
                                width: parent.width
                                text: qsTr("ChoutesOS %1 is available").arg(backend.releaseUpdate)
                                color: theme.c.text
                                font.family: "Inter"
                                font.pixelSize: 17
                                font.weight: Font.Bold
                                wrapMode: Text.WordWrap
                            }
                            Text {
                                width: parent.width
                                text: (backend.currentVersion !== "" ? qsTr("This computer runs ChoutesOS %1, which is out of date. ").arg(backend.currentVersion)
                                                                    : qsTr("The ChoutesOS on this computer is out of date. "))
                                      + qsTr("Older versions can have bugs and security problems that are already fixed. Update All installs the new version.")
                                color: theme.c.warningText
                                font.family: "Inter"
                                font.pixelSize: 13
                                wrapMode: Text.WordWrap
                            }
                        }
                    }
                }

                Rectangle {
                    width: parent.width
                    height: 112
                    radius: 20
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: theme.c.heroTop }
                        GradientStop { position: 1.0; color: theme.c.surface }
                    }
                    border.width: 1
                    border.color: theme.c.accentSoftBorder
                    ChoutesIconTile {
                        id: stateTile
                        x: 24
                        anchors.verticalCenter: parent.verticalCenter
                        size: 58
                        // Checking: the refresh icon turns. A problem: the warning sign, which
                        // never turns. Otherwise a check mark or the download arrow.
                        tone: backend.checking ? "accent"
                            : backend.checkError !== "" || root.failed ? "warning"
                            : root.updates.length === 0 ? "success" : "accent"
                        glyph: backend.checking ? "refresh"
                             : backend.checkError !== "" || root.failed ? "alert"
                             : root.updates.length === 0 ? "check" : "download"
                        spinning: backend.checking && glyph === "refresh"
                    }
                    Column {
                        anchors.left: stateTile.right
                        anchors.leftMargin: 18
                        anchors.right: checkButton.left
                        anchors.rightMargin: 18
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 5
                        Text {
                            width: parent.width
                            text: backend.checking ? qsTr("Checking for updates…")
                                : root.updating ? qsTr("Installing updates…")
                                : root.updates.length > 0 ? qsTr("%n update(s) available", "", root.updates.length)
                                : backend.checkError !== "" ? qsTr("Could not check for updates")
                                : qsTr("You have the latest of everything")
                            color: theme.c.text
                            font.family: "Inter"
                            font.pixelSize: 21
                            font.weight: Font.Bold
                            elide: Text.ElideRight
                        }
                        Text {
                            width: parent.width
                            text: backend.checkError !== "" ? backend.checkError
                                : (backend.checkedAt !== "" ? qsTr("Checked %1").arg(backend.checkedAt)
                                                            : qsTr("Software checks for updates in the background and tells you about new ones."))
                                  + (root.totalBytes(root.updates) > 0 ? "  ·  " + qsTr("%1 to download").arg(backend.sizeText(root.totalBytes(root.updates))) : "")
                            color: backend.checkError !== "" ? theme.c.warningText : theme.c.textMuted
                            font.family: "Inter"
                            font.pixelSize: 13
                            elide: Text.ElideRight
                        }
                    }
                    ChoutesButton {
                        id: checkButton
                        anchors.right: parent.right
                        anchors.rightMargin: 24
                        anchors.verticalCenter: parent.verticalCenter
                        // Pack 280: no waiting time; Software itself keeps the servers from being asked too often.
                        label: backend.checking ? qsTr("Checking…") : qsTr("Check Now")
                        glyph: "refresh"
                        active: backend.task === "" && !backend.checking && backend.pausedUntil === ""
                        onActivated: backend.checkNow()
                    }
                }

                // The big 2027 update (version 27): a notice for everyone until it is out.
                // Hidden once this computer runs version 27 or newer.
                Rectangle {
                    readonly property bool onBigUpdate: /^(27|2027)\./.test(backend.currentVersion)
                    width: parent.width
                    visible: !onBigUpdate
                    height: bigUpdateRow.implicitHeight + 36
                    radius: 18
                    color: theme.c.accentSoft
                    border.width: 1
                    border.color: theme.c.accentSoftBorder
                    Row {
                        id: bigUpdateRow
                        x: 22
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 44
                        spacing: 16
                        ChoutesIconTile {
                            anchors.verticalCenter: parent.verticalCenter
                            size: 46
                            glyph: "rocket"
                            tone: "accent"
                        }
                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - 62
                            spacing: 4
                            Text {
                                width: parent.width
                                text: qsTr("A big update is coming in 2027")
                                color: theme.c.text
                                font.family: "Inter"
                                font.pixelSize: 17
                                font.weight: Font.Bold
                                wrapMode: Text.WordWrap
                            }
                            Text {
                                width: parent.width
                                text: qsTr("Version 27 is planned for 2027, maybe in just a few months. When it is available, we recommend that you update to it. Until then, 2026.12.05 is the newest version.")
                                color: theme.c.accentText
                                font.family: "Inter"
                                font.pixelSize: 13
                                wrapMode: Text.WordWrap
                            }
                        }
                    }
                }

                // The Choutes Kernel: one kernel for every computer, with NVIDIA and Secure Boot support.
                // Shown until this computer runs it.
                Rectangle {
                    width: parent.width
                    visible: !/-choutes$/.test(backend.runningKernel)
                    height: kernelRow.implicitHeight + 36
                    radius: 18
                    color: theme.c.accentSoft
                    border.width: 1
                    border.color: theme.c.accentSoftBorder
                    Row {
                        id: kernelRow
                        x: 22
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 44
                        spacing: 16
                        ChoutesIconTile {
                            anchors.verticalCenter: parent.verticalCenter
                            size: 46
                            glyph: "kernel"
                            tone: "accent"
                        }
                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - 62
                            spacing: 4
                            Text {
                                width: parent.width
                                text: qsTr("The new Choutes Kernel supports NVIDIA and Secure Boot")
                                color: theme.c.text
                                font.family: "Inter"
                                font.pixelSize: 17
                                font.weight: Font.Bold
                                wrapMode: Text.WordWrap
                            }
                            Text {
                                width: parent.width
                                text: qsTr("ChoutesOS now has one kernel for every computer, tuned for games and the desktop. It comes with NVIDIA drivers built for it, and it works with Secure Boot. The next system update moves this computer to it, then a restart starts it. To use Secure Boot, choose Set Up Secure Boot below, then turn it on in the firmware settings.")
                                color: theme.c.accentText
                                font.family: "Inter"
                                font.pixelSize: 13
                                wrapMode: Text.WordWrap
                            }
                        }
                    }
                }

                // Secure Boot: set up here, in Software (SecureBootCard.qml).
                SecureBootCard {
                    width: parent.width
                    busy: backend.task !== ""
                }

                // Pause updates: 1, 2, or 3 weeks, or 1 month, never longer (new card, pack 267).
                PauseCard {
                    width: parent.width
                    visible: !root.updating && (backend.pausedUntil !== "" || !backend.updateWaiting)
                }

                // An update that waits for the next start (Restart Later).
                Rectangle {
                    width: parent.width
                    visible: backend.updateWaiting && backend.task === "" && !(root.done && backend.restartNeeded)
                    height: waitRow.implicitHeight + 32
                    radius: 16
                    color: theme.c.accentSoft
                    border.width: 1
                    border.color: theme.c.accentSoftBorder
                    Row {
                        id: waitRow
                        x: 18
                        width: parent.width - 36
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 14
                        ChoutesGlyph {
                            anchors.verticalCenter: parent.verticalCenter
                            size: 22
                            name: "power"
                            color: theme.c.accentText
                        }
                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - 22 - 14 - waitButtons.width - 14
                            spacing: 3
                            Text {
                                width: parent.width
                                text: qsTr("An update is ready")
                                color: theme.c.accentText
                                font.family: "Inter"
                                font.pixelSize: 14
                                font.weight: Font.DemiBold
                            }
                            Text {
                                width: parent.width
                                text: qsTr("It is installed the next time the computer starts, with the progress on the screen.")
                                color: theme.c.accentText
                                font.family: "Inter"
                                font.pixelSize: 12
                                wrapMode: Text.WordWrap
                            }
                        }
                        Row {
                            id: waitButtons
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 10
                            ChoutesButton {
                                label: qsTr("Cancel the Update")
                                onActivated: backend.cancelWaitingUpdate()
                            }
                            ChoutesButton {
                                primary: true
                                label: qsTr("Restart Now")
                                glyph: "power"
                                onActivated: backend.restartComputer()
                            }
                        }
                    }
                }

                // Result of the update: a restart applies every change.
                Rectangle {
                    width: parent.width
                    visible: backend.taskResult !== "" && backend.task === ""
                    height: resultRow.implicitHeight + 32
                    radius: 16
                    color: root.done ? theme.c.successSoft : theme.c.warningSoft
                    border.width: 1
                    border.color: root.done ? theme.c.successBorder : theme.c.warningBorder
                    Row {
                        id: resultRow
                        x: 18
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 36
                        spacing: 14
                        ChoutesGlyph {
                            anchors.verticalCenter: parent.verticalCenter
                            size: 22
                            name: root.done ? "check" : "alert"
                            color: root.done ? theme.c.successText : theme.c.warningText
                        }
                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - 22 - 14 - (restartButtons.visible ? restartButtons.width + 14 : 0)
                            spacing: 3
                            Text {
                                width: parent.width
                                text: backend.taskResult.replace(/^(ok|error): /, "")
                                color: root.done ? theme.c.successText : theme.c.warningText
                                font.family: "Inter"
                                font.pixelSize: 14
                                font.weight: Font.DemiBold
                                wrapMode: Text.WordWrap
                            }
                            Text {
                                width: parent.width
                                visible: root.done && backend.restartNeeded
                                text: backend.updateWaiting
                                      ? qsTr("Save your work, then restart. The progress is shown while the computer restarts. With Restart Later, the update waits until the next start.")
                                      : qsTr("Restart the computer now so that every change of the update is applied.")
                                color: theme.c.successText
                                font.family: "Inter"
                                font.pixelSize: 12
                                wrapMode: Text.WordWrap
                            }
                            // A failed update: copy what happened and ask on Discord.
                            Text {
                                width: parent.width
                                visible: !root.done && backend.hasLog
                                text: qsTr("Copy the log and send it on the ChoutesOS Discord server, and we will help.")
                                color: theme.c.warningText
                                font.family: "Inter"
                                font.pixelSize: 12
                                wrapMode: Text.WordWrap
                            }
                            Row {
                                visible: !root.done && backend.hasLog
                                spacing: 10
                                topPadding: 6
                                ChoutesButton {
                                    compact: true
                                    label: root.logCopied ? qsTr("Copied") : qsTr("Copy Log")
                                    glyph: root.logCopied ? "check" : "layers"
                                    onActivated: { backend.copyLog(); root.logCopied = true; copiedTimer.restart(); }
                                }
                                ChoutesButton {
                                    compact: true
                                    label: qsTr("ChoutesOS Discord")
                                    glyph: "users"
                                    onActivated: backend.openUrl("https://discord.gg/nYdsKv7Fra")
                                }
                            }
                        }
                        Row {
                            id: restartButtons
                            anchors.verticalCenter: parent.verticalCenter
                            visible: root.done && backend.restartNeeded
                            spacing: 10
                            ChoutesButton {
                                label: qsTr("Restart Later")
                                onActivated: backend.restartLater()
                            }
                            ChoutesButton {
                                primary: true
                                label: qsTr("Restart Now")
                                glyph: "power"
                                onActivated: backend.restartComputer()
                            }
                        }
                    }
                }

                UpdateGroup {
                    title: qsTr("ChoutesOS system update")
                    subtitle: qsTr("%n package(s) of ChoutesOS and the system, installed together", "", root.systemUpdates.length)
                              + (root.totalBytes(root.systemUpdates) > 0 ? "  ·  " + backend.sizeText(root.totalBytes(root.systemUpdates)) : "")
                    glyph: "sparkles"
                    items: root.systemUpdates
                }
                UpdateGroup {
                    title: qsTr("Applications")
                    subtitle: qsTr("%n update(s) from Flathub", "", root.appUpdates.length)
                              + (root.totalBytes(root.appUpdates) > 0 ? "  ·  " + backend.sizeText(root.totalBytes(root.appUpdates)) : "")
                    glyph: "apps"
                    items: root.appUpdates
                }
                UpdateGroup {
                    title: qsTr("AUR packages")
                    subtitle: qsTr("%n package(s), built on this computer after the other updates", "", root.aurUpdates.length)
                    glyph: "package"
                    items: root.aurUpdates
                }
                Row {
                    width: parent.width
                    visible: root.updates.length > 0
                    spacing: 10
                    ChoutesGlyph {
                        size: 16
                        name: "shield"
                        color: theme.c.textFaint
                    }
                    Text {
                        width: parent.width - 26
                        text: qsTr("ChoutesOS and its system packages are always updated together, the safe way. On Btrfs, a snapshot is saved before and after the update, so it can be undone with Btrfs Assistant. The system update is downloaded first and installed while the computer restarts, with the progress on the screen: choose Restart Now, or Restart Later and it is installed at the next start. Applications are updated at once.")
                        color: theme.c.textFaint
                        font.family: "Inter"
                        font.pixelSize: 12
                        wrapMode: Text.WordWrap
                    }
                }
                ChoutesButton {
                    visible: root.updates.length > 0 && !backend.updateWaiting && backend.pausedUntil === ""
                    primary: true
                    glyph: "download"
                    label: qsTr("Update All (%1)").arg(root.updates.length)
                    active: backend.task === "" && !backend.checking
                    onActivated: {
                        root.showLog = false;
                        backend.updateEverything(root.systemUpdates.length > 0, root.appUpdates.length > 0, root.aurUpdates.length > 0);
                    }
                }

                // History: what changed in the last updates.
                Rectangle {
                    width: parent.width
                    height: historyColumn.implicitHeight + 36
                    radius: 18
                    color: theme.c.surface
                    border.width: 1
                    border.color: theme.c.border
                    Column {
                        id: historyColumn
                        x: 20
                        y: 18
                        width: parent.width - 40
                        spacing: 10
                        Item {
                            width: parent.width
                            height: 40
                            ChoutesIconTile {
                                id: historyIcon
                                anchors.verticalCenter: parent.verticalCenter
                                size: 40
                                glyph: "history"
                                tone: "accent"
                            }
                            Column {
                                anchors.left: historyIcon.right
                                anchors.leftMargin: 14
                                anchors.right: historyButton.left
                                anchors.rightMargin: 12
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 2
                                Text {
                                    text: qsTr("Update history")
                                    color: theme.c.text
                                    font.family: "Inter"
                                    font.pixelSize: 15
                                    font.weight: Font.Bold
                                }
                                Text {
                                    width: parent.width
                                    text: qsTr("What was installed, updated, and removed on this computer, newest first.")
                                    color: theme.c.textMuted
                                    font.family: "Inter"
                                    font.pixelSize: 12
                                    elide: Text.ElideRight
                                }
                            }
                            ChoutesButton {
                                id: historyButton
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                compact: true
                                label: root.historyOpen ? qsTr("Hide") : qsTr("Show")
                                onActivated: {
                                    root.historyOpen = !root.historyOpen;
                                    root.historyShown = 12;
                                }
                            }
                        }
                        Repeater {
                            model: root.history.slice(0, root.historyShown)
                            Item {
                                id: event
                                required property var modelData
                                required property int index
                                readonly property bool newDay: event.index === 0 || root.history[event.index - 1].date !== event.modelData.date
                                width: historyColumn.width
                                height: (event.newDay ? 30 : 0) + 40
                                Text {
                                    visible: event.newDay
                                    y: 8
                                    text: event.modelData.date
                                    color: theme.c.textFaint
                                    font.family: "Inter"
                                    font.pixelSize: 11
                                    font.weight: Font.Bold
                                    font.letterSpacing: 1
                                }
                                Row {
                                    y: event.newDay ? 30 : 0
                                    height: 40
                                    width: parent.width
                                    spacing: 12
                                    Rectangle {
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: 10
                                        height: 10
                                        radius: 5
                                        color: event.modelData.action === "removed" ? theme.c.danger
                                             : event.modelData.action === "installed" ? theme.c.success : theme.c.accent
                                    }
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: Math.min(implicitWidth, parent.width * 0.4)
                                        text: event.modelData.name
                                        color: theme.c.text
                                        font.family: "Inter"
                                        font.pixelSize: 13
                                        font.weight: Font.DemiBold
                                        elide: Text.ElideRight
                                    }
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: event.modelData.action === "installed" ? qsTr("installed %1").arg(event.modelData.new)
                                            : event.modelData.action === "removed" ? qsTr("removed")
                                            : event.modelData.old + "  →  " + event.modelData.new
                                        color: theme.c.textMuted
                                        font.family: "Inter"
                                        font.pixelSize: 12
                                    }
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: event.modelData.time
                                        color: theme.c.textFaint
                                        font.family: "Inter"
                                        font.pixelSize: 11
                                    }
                                }
                            }
                        }
                        ChoutesButton {
                            visible: root.historyOpen && root.history.length > root.historyShown
                            compact: true
                            label: qsTr("Show more")
                            onActivated: root.historyShown += 20
                        }
                        Text {
                            visible: root.historyOpen && root.history.length === 0
                            text: qsTr("No updates yet.")
                            color: theme.c.textMuted
                            font.family: "Inter"
                            font.pixelSize: 12
                        }
                    }
                }
            }
        }
    }

    // Progress of an installation or an update -----------------------------------------------
    Rectangle {
        id: taskBar
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        readonly property bool oneApp: backend.task === "store" && backend.storeBusy !== "" && backend.storeBusy !== "many"
        height: backend.task !== "" && !oneApp ? taskColumn.implicitHeight + 28 : 0
        visible: height > 0
        color: theme.c.surface
        clip: true
        Behavior on height { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
        Rectangle { width: parent.width; height: 1; color: theme.c.divider }
        Column {
            id: taskColumn
            x: 36
            y: 14
            width: parent.width - 72
            spacing: 8
            Item {
                width: parent.width
                height: 20
                Text {
                    anchors.left: parent.left
                    anchors.right: cancelLink.visible ? cancelLink.left : logToggle.left
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: backend.taskStatus
                    color: theme.c.text
                    font.family: "Inter"
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }
                // Stops the installation or the update while it is still downloading or building.
                Text {
                    id: cancelLink
                    anchors.right: logToggle.left
                    anchors.rightMargin: 20
                    anchors.verticalCenter: parent.verticalCenter
                    visible: backend.canCancel
                    text: qsTr("Cancel")
                    color: cancelArea.containsMouse ? theme.c.text : theme.c.dangerText
                    font.family: "Inter"
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                    MouseArea {
                        id: cancelArea
                        anchors.fill: parent
                        anchors.margins: -6
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: backend.cancelTask()
                    }
                }
                Text {
                    id: logToggle
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.showLog ? qsTr("Hide details") : qsTr("Show details")
                    color: logArea.containsMouse ? theme.c.text : theme.c.accentText
                    font.family: "Inter"
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                    MouseArea {
                        id: logArea
                        anchors.fill: parent
                        anchors.margins: -6
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.showLog = !root.showLog
                    }
                }
            }
            ChoutesProgress {
                width: parent.width
                height: 6
                value: backend.taskProgress
            }
            Rectangle {
                width: parent.width
                height: root.showLog ? Math.min(160, logText.implicitHeight + 20) : 0
                visible: height > 0
                radius: 10
                color: theme.c.codeBg
                clip: true
                Text {
                    id: logText
                    x: 10
                    y: 10
                    width: parent.width - 20
                    text: backend.taskLog
                    color: theme.c.codeText
                    font.family: "JetBrains Mono"
                    font.pixelSize: 11
                    wrapMode: Text.WrapAnywhere
                }
            }
        }
    }

    // Installed > Select: how many are chosen, Select All, Remove.
    Rectangle {
        id: selectBar
        readonly property bool shown: root.selecting && root.view === "installed"
        anchors.horizontalCenter: flick.horizontalCenter
        y: shown ? taskBar.y - height - 20 : root.height + 8
        width: selectRow.implicitWidth + 36
        height: 64
        radius: 20
        color: theme.c.surface
        border.width: 1
        border.color: theme.c.accentSoftBorder
        opacity: shown ? 1 : 0
        Behavior on y { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 180 } }
        Row {
            id: selectRow
            anchors.centerIn: parent
            spacing: 12
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.selectedApps.length === 0 ? qsTr("Choose the applications to remove")
                                                     : qsTr("%n selected", "", root.selectedApps.length)
                color: theme.c.text
                font.family: "Inter"
                font.pixelSize: 14
                font.weight: Font.DemiBold
                rightPadding: 8
            }
            ChoutesButton {
                anchors.verticalCenter: parent.verticalCenter
                compact: true
                label: qsTr("Select All")
                onActivated: root.selectAll()
            }
            Rectangle {
                id: removeSelectedButton
                readonly property bool can: root.selectedApps.length > 0 && backend.task === ""
                anchors.verticalCenter: parent.verticalCenter
                width: removeSelectedRow.implicitWidth + 28
                height: 34
                radius: 10
                opacity: can ? 1 : 0.45
                color: removeSelectedArea.containsMouse && can ? Qt.lighter(theme.c.danger, 1.12) : theme.c.danger
                Behavior on color { ColorAnimation { duration: 120 } }
                Row {
                    id: removeSelectedRow
                    anchors.centerIn: parent
                    spacing: 8
                    ChoutesGlyph {
                        anchors.verticalCenter: parent.verticalCenter
                        name: "trash"
                        size: 14
                        lineWidth: 2.2
                        color: "#FFFFFF"
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: qsTr("Remove")
                        color: "#FFFFFF"
                        font.family: "Inter"
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                    }
                }
                MouseArea {
                    id: removeSelectedArea
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: removeSelectedButton.can
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.confirmRemove = true
                }
            }
        }
    }

    // The question before several applications are removed.
    Rectangle {
        anchors.fill: parent
        visible: root.confirmRemove
        color: "#A0000000"
        MouseArea {
            anchors.fill: parent
            onClicked: root.confirmRemove = false
        }
        Rectangle {
            anchors.centerIn: parent
            width: Math.min(parent.width - 80, 500)
            height: confirmColumn.implicitHeight + 56
            radius: 22
            color: theme.c.surface
            border.width: 1
            border.color: theme.c.border
            MouseArea { anchors.fill: parent }
            Column {
                id: confirmColumn
                x: 28
                y: 28
                width: parent.width - 56
                spacing: 14
                ChoutesIconTile {
                    size: 54
                    glyph: "trash"
                    tone: "danger"
                }
                Text {
                    width: parent.width
                    text: qsTr("Remove %n application(s)?", "", root.selectedApps.length)
                    color: theme.c.text
                    font.family: "Inter"
                    font.pixelSize: 22
                    font.weight: Font.Bold
                    wrapMode: Text.WordWrap
                }
                Text {
                    width: parent.width
                    text: {
                        var names = [];
                        for (var i = 0; i < Math.min(6, root.selectedApps.length); i++)
                            names.push(root.selectedApps[i].name);
                        var more = root.selectedApps.length - names.length;
                        return names.join(", ") + (more > 0 ? qsTr(" and %n more", "", more) : "") + ".";
                    }
                    color: theme.c.text
                    font.family: "Inter"
                    font.pixelSize: 14
                    wrapMode: Text.WordWrap
                }
                Text {
                    width: parent.width
                    text: root.removeData
                          ? qsTr("The settings and data of the Flatpak applications are deleted too (for example their saves and logins). Your own files in Documents, Pictures, and the other folders stay.")
                          : qsTr("Your files, game saves, and settings in your home folder stay. You can install the applications again in Software at any time.")
                    color: root.removeData ? theme.c.warningText : theme.c.textMuted
                    font.family: "Inter"
                    font.pixelSize: 13
                    wrapMode: Text.WordWrap
                }
                ChoutesCheck {
                    label: qsTr("Also delete their settings and data")
                    checked: root.removeData
                    onToggled: function (value) { root.removeData = value; }
                }
                Item { width: 1; height: 4 }
                Row {
                    anchors.right: parent.right
                    spacing: 10
                    ChoutesButton {
                        label: qsTr("Cancel")
                        onActivated: root.confirmRemove = false
                    }
                    Rectangle {
                        width: confirmRemoveText.implicitWidth + 36
                        height: 40
                        radius: 12
                        color: confirmRemoveArea.containsMouse ? Qt.lighter(theme.c.danger, 1.12) : theme.c.danger
                        Text {
                            id: confirmRemoveText
                            anchors.centerIn: parent
                            text: qsTr("Remove")
                            color: "#FFFFFF"
                            font.family: "Inter"
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                        }
                        MouseArea {
                            id: confirmRemoveArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.removeSelected()
                        }
                    }
                }
            }
        }
    }

    // The warning before an AUR package that is new, used by few people, or has no maintainer
    // (pack 227): shown three times at most; the note on the page of the package stays.
    Rectangle {
        anchors.fill: parent
        visible: root.aurAsk
        color: "#A0000000"
        MouseArea {
            anchors.fill: parent
            onClicked: root.aurAsk = false
        }
        Rectangle {
            anchors.centerIn: parent
            width: Math.min(parent.width - 80, 540)
            height: aurAskColumn.implicitHeight + 56
            radius: 22
            color: theme.c.surface
            border.width: 1
            border.color: theme.c.warningBorder
            MouseArea { anchors.fill: parent }
            Column {
                id: aurAskColumn
                x: 28
                y: 28
                width: parent.width - 56
                spacing: 14
                ChoutesIconTile {
                    size: 54
                    glyph: "alert"
                    tone: "warning"
                }
                Text {
                    width: parent.width
                    text: qsTr("Install %1 from the AUR?").arg(root.aurAskName)
                    color: theme.c.text
                    font.family: "Inter"
                    font.pixelSize: 22
                    font.weight: Font.Bold
                    wrapMode: Text.WordWrap
                }
                Text {
                    width: parent.width
                    text: qsTr("This package is new, used by few people, or has no maintainer. Harmful packages have appeared in the AUR this way. Read about the application and its publisher on their official page first, and install it only if you trust them.")
                    color: theme.c.warningText
                    font.family: "Inter"
                    font.pixelSize: 13
                    wrapMode: Text.WordWrap
                }
                Text {
                    width: parent.width
                    text: storePrefs.aurWarnings >= 2 ? qsTr("This is the last time this warning is shown. The note stays on the page of every such package.")
                        : qsTr("This warning is shown %n more time(s).", "", 2 - storePrefs.aurWarnings)
                    color: theme.c.textMuted
                    font.family: "Inter"
                    font.pixelSize: 12
                    wrapMode: Text.WordWrap
                }
                Item { width: 1; height: 4 }
                Row {
                    anchors.right: parent.right
                    spacing: 10
                    ChoutesButton {
                        label: qsTr("Cancel")
                        onActivated: root.aurAsk = false
                    }
                    ChoutesButton {
                        label: qsTr("AUR page")
                        glyph: "globe"
                        onActivated: Qt.openUrlExternally("https://aur.archlinux.org/packages/" + encodeURIComponent(root.aurAskId))
                    }
                    ChoutesButton {
                        primary: true
                        label: qsTr("Install anyway")
                        glyph: "download"
                        onActivated: {
                            storePrefs.aurWarnings = storePrefs.aurWarnings + 1;
                            root.aurAsk = false;
                            backend.storeInstall("aur", root.aurAskId, root.aurAskName);
                        }
                    }
                }
            }
        }
    }

    // An AppImage to add (opened in the file manager, or chosen with Add an AppImage), pack 267.
    Rectangle {
        anchors.fill: parent
        visible: root.appImagePending !== null || backend.appImageState === "reading" || backend.appImageState === "adding"
        color: "#A0000000"
        MouseArea {
            anchors.fill: parent
            onClicked: backend.cancelAppImage()
        }
        Rectangle {
            anchors.centerIn: parent
            width: Math.min(parent.width - 80, 540)
            height: appImageAsk.implicitHeight + 56
            radius: 22
            color: theme.c.surface
            border.width: 1
            border.color: theme.c.border
            MouseArea { anchors.fill: parent }
            Column {
                id: appImageAsk
                x: 28
                y: 28
                width: parent.width - 56
                spacing: 14
                Row {
                    width: parent.width
                    spacing: 16
                    Rectangle {
                        id: askPlate
                        width: 76
                        height: 76
                        radius: 18
                        color: theme.c.surfaceAlt
                        border.width: 1
                        border.color: theme.c.divider
                        AppIcon {
                            anchors.centerIn: parent
                            size: 56
                            visible: backend.appImageState !== "reading"
                            source: root.appImagePending ? (root.appImagePending.iconUrl || "") : ""
                        }
                        ChoutesRing {
                            anchors.centerIn: parent
                            visible: backend.appImageState === "reading"
                            width: 34
                            height: 34
                            lineWidth: 3.5
                        }
                    }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - askPlate.width - 16
                        spacing: 4
                        Text {
                            width: parent.width
                            text: backend.appImageState === "reading" ? qsTr("Reading the AppImage…")
                                : root.appImagePending ? qsTr("Add %1?").arg(root.appImagePending.name) : ""
                            color: theme.c.text
                            font.family: "Inter"
                            font.pixelSize: 21
                            font.weight: Font.Bold
                            wrapMode: Text.WordWrap
                        }
                        Text {
                            width: parent.width
                            visible: !!root.appImagePending
                            text: root.appImagePending ? ((root.appImagePending.summary || qsTr("AppImage")) + "  ·  " + backend.sizeText(root.appImagePending.size || 0)) : ""
                            color: theme.c.textMuted
                            font.family: "Inter"
                            font.pixelSize: 13
                            wrapMode: Text.WordWrap
                        }
                    }
                }
                Text {
                    width: parent.width
                    visible: !!root.appImagePending
                    text: qsTr("Software copies it to your Applications folder and puts it in your menu. An AppImage comes straight from its developers: ChoutesOS does not check it, so add it only when you trust where it comes from. It is updated by its developers, not by Software.")
                    color: theme.c.textMuted
                    font.family: "Inter"
                    font.pixelSize: 13
                    wrapMode: Text.WordWrap
                }
                Text {
                    width: parent.width
                    visible: !!root.appImagePending && root.appImagePending.type === 1
                    text: qsTr("This is an older kind of AppImage: its name and icon cannot be read, and it may not start.")
                    color: theme.c.warningText
                    font.family: "Inter"
                    font.pixelSize: 12
                    wrapMode: Text.WordWrap
                }
                Item { width: 1; height: 4 }
                Row {
                    anchors.right: parent.right
                    spacing: 10
                    ChoutesButton {
                        label: qsTr("Cancel")
                        active: backend.appImageState !== "adding"
                        onActivated: backend.cancelAppImage()
                    }
                    ChoutesButton {
                        primary: true
                        glyph: "download"
                        label: backend.appImageState === "adding" ? qsTr("Adding…") : qsTr("Add to my applications")
                        ring: backend.appImageState === "adding"
                        active: !!root.appImagePending && backend.appImageState === ""
                        onActivated: backend.addPendingAppImage()
                    }
                }
            }
        }
    }
    // The name and the icon of an AppImage, chosen by the user (pack 273).
    Rectangle {
        anchors.fill: parent
        visible: root.appImageEdit !== null
        color: "#A0000000"
        onVisibleChanged: {
            if (visible && root.appImageEdit) {
                editName.text = root.appImageEdit.name;
                editName.forceActiveFocus();
                editName.selectAll();
            }
        }
        MouseArea {
            anchors.fill: parent
            onClicked: root.appImageEditId = ""
        }
        Rectangle {
            anchors.centerIn: parent
            width: Math.min(parent.width - 80, 500)
            height: editColumn.implicitHeight + 56
            radius: 22
            color: theme.c.surface
            border.width: 1
            border.color: theme.c.border
            MouseArea { anchors.fill: parent }
            Column {
                id: editColumn
                x: 28
                y: 28
                width: parent.width - 56
                spacing: 18
                Text {
                    width: parent.width
                    text: qsTr("Name and icon")
                    color: theme.c.text
                    font.family: "Inter"
                    font.pixelSize: 21
                    font.weight: Font.Bold
                }
                Row {
                    width: parent.width
                    spacing: 18
                    Rectangle {
                        id: editPlate
                        width: 96
                        height: 96
                        radius: 22
                        color: theme.c.surfaceAlt
                        border.width: 1
                        border.color: theme.c.divider
                        AppIcon {
                            anchors.centerIn: parent
                            size: 68
                            source: root.appImageEdit ? (root.appImageEdit.icon || "") : ""
                        }
                    }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - editPlate.width - 18
                        spacing: 8
                        ChoutesButton {
                            glyph: "image"
                            label: qsTr("Change the icon…")
                            active: backend.nativeFilePicker
                            onActivated: backend.chooseAppImageIcon(root.appImageEditId)
                        }
                        ChoutesButton {
                            visible: !!(root.appImageEdit && root.appImageEdit.customIcon)
                            glyph: "refresh"
                            label: qsTr("The icon it came with")
                            onActivated: backend.resetAppImageIcon(root.appImageEditId)
                        }
                        Text {
                            width: parent.width
                            text: qsTr("A PNG, SVG, JPEG, or WebP picture of at most 5 MB.")
                            color: theme.c.textFaint
                            font.family: "Inter"
                            font.pixelSize: 12
                            wrapMode: Text.WordWrap
                        }
                    }
                }
                Column {
                    width: parent.width
                    spacing: 6
                    Text {
                        text: qsTr("Name")
                        color: theme.c.textMuted
                        font.family: "Inter"
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                    }
                    Rectangle {
                        width: parent.width
                        height: 44
                        radius: 12
                        color: theme.c.surfaceAlt
                        border.width: editName.activeFocus ? 2 : 1
                        border.color: editName.activeFocus ? theme.c.accent : theme.c.border
                        TextInput {
                            id: editName
                            anchors.fill: parent
                            anchors.leftMargin: 14
                            anchors.rightMargin: 14
                            verticalAlignment: TextInput.AlignVCenter
                            color: theme.c.text
                            selectionColor: theme.c.accent
                            selectedTextColor: theme.c.onAccent
                            font.family: "Inter"
                            font.pixelSize: 14
                            maximumLength: 80
                            selectByMouse: true
                            clip: true
                            Keys.onReturnPressed: root.saveAppImageEdit()
                            Keys.onEnterPressed: root.saveAppImageEdit()
                            Keys.onEscapePressed: root.appImageEditId = ""
                        }
                    }
                    Text {
                        width: parent.width
                        text: qsTr("The name in Software and in your menu. The file of the AppImage keeps its own name.")
                        color: theme.c.textFaint
                        font.family: "Inter"
                        font.pixelSize: 12
                        wrapMode: Text.WordWrap
                    }
                }
                Row {
                    anchors.right: parent.right
                    spacing: 10
                    ChoutesButton {
                        label: qsTr("Cancel")
                        onActivated: root.appImageEditId = ""
                    }
                    ChoutesButton {
                        primary: true
                        glyph: "check"
                        label: qsTr("Save")
                        active: editName.text.trim() !== ""
                        onActivated: root.saveAppImageEdit()
                    }
                }
            }
        }
    }
    Connections {
        target: backend
        function onWinboatAsked() { root.winboatAsk = true; }
    }
    Connections {
        target: backend
        function onAppImageChanged() {
            var state = backend.appImageState;
            if (state.indexOf("ok: ") === 0 || state.indexOf("error: ") === 0) {
                root.toastText = state;
                root.toastOpen = true;
                toastTimer.restart();
                backend.clearAppImageState();
            }
        }
    }

    // WinBoat: what it needs and what happens, before it is installed (pack 267).
    Rectangle {
        anchors.fill: parent
        visible: root.winboatAsk
        color: "#A0000000"
        MouseArea {
            anchors.fill: parent
            onClicked: root.winboatAsk = false
        }
        Rectangle {
            anchors.centerIn: parent
            width: Math.min(parent.width - 80, 580)
            height: winboatColumn.implicitHeight + 56
            radius: 22
            color: theme.c.surface
            border.width: 1
            border.color: theme.c.border
            MouseArea { anchors.fill: parent }
            Column {
                id: winboatColumn
                x: 28
                y: 28
                width: parent.width - 56
                spacing: 12
                ChoutesIconTile {
                    size: 54
                    glyph: "monitor"
                    tone: "accent"
                }
                Text {
                    width: parent.width
                    text: qsTr("Install WinBoat?")
                    color: theme.c.text
                    font.family: "Inter"
                    font.pixelSize: 22
                    font.weight: Font.Bold
                }
                Text {
                    width: parent.width
                    text: qsTr("WinBoat runs Windows in a container and shows its programs in their own windows. Software installs what it needs (Docker, Docker Compose, and FreeRDP), lets your account use Docker, then downloads WinBoat from its developers. When you start WinBoat the first time, it downloads and installs Windows itself; that takes a while.")
                    color: theme.c.textMuted
                    font.family: "Inter"
                    font.pixelSize: 13
                    wrapMode: Text.WordWrap
                }
                Repeater {
                    model: [qsTr("Virtualization (KVM, also called VT-x or AMD-V) must be turned on in the firmware of the computer."),
                            qsTr("At least 4 GB of memory, 2 processor threads, and 32 GB of free space."),
                            qsTr("Your account joins the docker group, which can act as the administrator. Sign out and in again once before the first start."),
                            qsTr("WinBoat is an early version. Windows needs a licence of its own.")]
                    Row {
                        required property string modelData
                        width: winboatColumn.width
                        spacing: 10
                        ChoutesGlyph {
                            y: 1
                            name: "check"
                            size: 15
                            color: theme.c.accentText
                        }
                        Text {
                            width: parent.width - 25
                            text: parent.modelData
                            color: theme.c.text
                            font.family: "Inter"
                            font.pixelSize: 12
                            wrapMode: Text.WordWrap
                        }
                    }
                }
                Item { width: 1; height: 4 }
                Row {
                    anchors.right: parent.right
                    spacing: 10
                    ChoutesButton {
                        label: qsTr("Cancel")
                        onActivated: root.winboatAsk = false
                    }
                    ChoutesButton {
                        label: qsTr("Its website")
                        glyph: "globe"
                        onActivated: Qt.openUrlExternally("https://github.com/TibixDev/winboat")
                    }
                    ChoutesButton {
                        primary: true
                        glyph: "download"
                        label: qsTr("Install WinBoat")
                        active: backend.task === ""
                        onActivated: {
                            root.winboatAsk = false;
                            backend.installWinBoat();
                        }
                    }
                }
            }
        }
    }

    // Pack 276b: the installs, as in the store of a phone: the application that is installed now, with
    // the ring on its icon and how far it is, and the ones that wait after it; each with Cancel.
    Rectangle {
        id: jobsSheet
        anchors.fill: parent
        visible: root.jobsOpen && root.jobs.length > 0
        color: "#80000000"
        MouseArea {
            anchors.fill: parent
            onClicked: root.jobsOpen = false
        }
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 18
            width: Math.min(parent.width - 40, 640)
            height: Math.min(parent.height - 120, jobsColumn.implicitHeight + 44)
            radius: 26
            color: theme.c.surface
            border.width: 1
            border.color: theme.c.border
            MouseArea { anchors.fill: parent }
            Flickable {
                anchors.fill: parent
                anchors.margins: 22
                contentHeight: jobsColumn.implicitHeight
                clip: true
                interactive: contentHeight > height
                Column {
                    id: jobsColumn
                    width: parent.width
                    spacing: 4
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 46
                        height: 5
                        radius: 3
                        color: theme.c.borderStrong
                    }
                    Item { width: 1; height: 10 }
                    Text {
                        text: qsTr("Installing")
                        color: theme.c.text
                        font.family: "Inter"
                        font.pixelSize: 22
                        font.weight: Font.Bold
                    }
                    Text {
                        width: parent.width
                        text: qsTr("One application at a time; the others wait in this order.")
                        color: theme.c.textMuted
                        font.family: "Inter"
                        font.pixelSize: 12
                        wrapMode: Text.WordWrap
                    }
                    Item { width: 1; height: 8 }
                    Repeater {
                        model: root.jobs
                        Item {
                            id: job
                            required property var modelData
                            readonly property bool running: job.modelData.state === "run"
                            readonly property bool stoppable: job.running && backend.canCancel
                            width: jobsColumn.width
                            height: 80
                            StoreIcon {
                                id: jobIcon
                                anchors.verticalCenter: parent.verticalCenter
                                size: 48
                                ringSize: 66
                                lineWidth: 3.5
                                source: job.modelData.icon || ""
                                busy: job.running
                                queued: !job.running
                                value: backend.taskProgress
                            }
                            Column {
                                anchors.left: jobIcon.right
                                anchors.leftMargin: 16
                                anchors.right: jobButton.left
                                anchors.rightMargin: 14
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 6
                                Text {
                                    width: parent.width
                                    text: job.modelData.name || ""
                                    color: theme.c.text
                                    font.family: "Inter"
                                    font.pixelSize: 15
                                    font.weight: Font.DemiBold
                                    elide: Text.ElideRight
                                }
                                Rectangle {
                                    width: jobState.implicitWidth + 18
                                    height: 24
                                    radius: 12
                                    color: theme.c.surfaceAlt
                                    border.width: 1
                                    border.color: theme.c.divider
                                    Text {
                                        id: jobState
                                        anchors.centerIn: parent
                                        text: job.running ? root.workText(backend.taskProgress) : qsTr("Waiting to install")
                                        color: job.running ? theme.c.accentText : theme.c.textMuted
                                        font.family: "Inter"
                                        font.pixelSize: 12
                                        font.weight: Font.DemiBold
                                    }
                                }
                            }
                            ChoutesButton {
                                id: jobButton
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                label: job.running && !job.stoppable ? (backend.storeVerb === "remove" ? qsTr("Removing…") : qsTr("Installing…")) : qsTr("Cancel")
                                active: !job.running || job.stoppable
                                onActivated: {
                                    if (job.stoppable)
                                        backend.cancelTask();
                                    else if (!job.running)
                                        backend.storeUnqueue(job.modelData.key);
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // A message after installing or removing an application (not for updates). It goes away
    // by itself after a few seconds, or when it is clicked.
    property bool toastOpen: false
    property string toastText: ""
    property string seenResult: ""
    Connections {
        target: backend
        function onTaskChanged() {
            if (backend.task !== "") {
                root.toastOpen = false;
                root.seenResult = "";
            } else if (backend.taskResult !== "" && backend.taskResult !== root.seenResult) {
                root.seenResult = backend.taskResult;
                root.toastText = backend.taskResult;
                root.toastOpen = root.view !== "updates";
                toastTimer.restart();
            }
        }
    }
    Timer {
        id: toastTimer
        interval: 4500
        onTriggered: root.toastOpen = false
    }
    Rectangle {
        id: toast
        readonly property bool cancelled: root.toastText.indexOf("Cancelled") >= 0
        readonly property bool good: root.toastText.indexOf("ok: ") === 0
        anchors.horizontalCenter: flick.horizontalCenter
        y: root.toastOpen ? root.height - height - 24 : root.height + 8
        width: Math.min(flick.width - 72, toastLabel.implicitWidth + 48)
        height: 46
        radius: 23
        color: toast.good ? theme.c.successSoft : toast.cancelled ? theme.c.raised : theme.c.warningSoft
        border.width: 1
        border.color: toast.good ? theme.c.successBorder : toast.cancelled ? theme.c.borderStrong : theme.c.warningBorder
        opacity: root.toastOpen ? 1 : 0
        Behavior on y { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 200 } }
        Text {
            id: toastLabel
            anchors.centerIn: parent
            width: Math.min(implicitWidth, parent.width - 32)
            text: root.toastText.replace(/^(ok|error): /, "")
            color: toast.good ? theme.c.successText : toast.cancelled ? theme.c.text : theme.c.warningText
            font.family: "Inter"
            font.pixelSize: 13
            font.weight: Font.DemiBold
            elide: Text.ElideRight
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.toastOpen = false
        }
    }

    Rectangle {
        id: viewer
        anchors.fill: parent
        z: 1000
        visible: root.shotIndex >= 0 && root.shotIndex < root.shotList.length
        color: "#E6000000"
        onVisibleChanged: if (visible) forceActiveFocus()
        Keys.onEscapePressed: root.shotIndex = -1
        Keys.onLeftPressed: if (root.shotIndex > 0) root.shotIndex -= 1
        Keys.onRightPressed: if (root.shotIndex < root.shotList.length - 1) root.shotIndex += 1
        MouseArea {
            anchors.fill: parent
            onClicked: root.shotIndex = -1
            onWheel: function (wheel) {
                if (wheel.angleDelta.y < 0 && root.shotIndex < root.shotList.length - 1) root.shotIndex += 1;
                else if (wheel.angleDelta.y > 0 && root.shotIndex > 0) root.shotIndex -= 1;
            }
        }
        Image {
            id: big
            anchors.centerIn: parent
            width: parent.width - 200
            height: parent.height - 140
            source: viewer.visible ? root.shotList[root.shotIndex] : ""
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            smooth: true
            mipmap: true
            MouseArea {
                // A click on the picture itself does not close the viewer.
                x: (big.width - big.paintedWidth) / 2
                y: (big.height - big.paintedHeight) / 2
                width: big.paintedWidth
                height: big.paintedHeight
            }
        }
        Text {
            anchors.centerIn: parent
            visible: big.status === Image.Loading
            text: qsTr("Loading…")
            color: "#FFFFFF"
            font.family: "Inter"
            font.pixelSize: 14
        }
        Repeater {
            model: [-1, 1]
            Rectangle {
                id: bigArrow
                required property int modelData
                readonly property bool can: bigArrow.modelData < 0 ? root.shotIndex > 0 : root.shotIndex < root.shotList.length - 1
                x: bigArrow.modelData < 0 ? 32 : viewer.width - width - 32
                anchors.verticalCenter: parent.verticalCenter
                width: 56
                height: 56
                radius: 28
                visible: bigArrow.can
                color: bigArrowArea.containsMouse ? theme.c.accent : "#33FFFFFF"
                ChoutesGlyph {
                    anchors.centerIn: parent
                    name: "chevronRight"
                    size: 24
                    rotation: bigArrow.modelData < 0 ? 180 : 0
                    color: "#FFFFFF"
                }
                MouseArea {
                    id: bigArrowArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.shotIndex += bigArrow.modelData
                }
            }
        }
        Rectangle {
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 24
            width: 44
            height: 44
            radius: 22
            color: closeArea.containsMouse ? theme.c.danger : "#33FFFFFF"
            ChoutesGlyph {
                anchors.centerIn: parent
                name: "close"
                size: 18
                color: "#FFFFFF"
            }
            MouseArea {
                id: closeArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.shotIndex = -1
            }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 26
            text: (root.shotIndex + 1) + " / " + root.shotList.length
            color: "#FFFFFF"
            font.family: "Inter"
            font.pixelSize: 14
            font.weight: Font.DemiBold
        }
    }
}
