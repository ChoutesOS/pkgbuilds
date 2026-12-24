/*
    Settings of ChoutesOS: the settings of the computer in one window, with the light and the
    springs of rust-glass. It takes the place of KDE System Settings; every KDE settings module
    opens inside it (KcmView), and the system updates are on its Updates page.
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import QtQuick.Window
import QtQuick.Controls as Controls

Window {
    id: settings
    width: 1180
    height: 760
    minimumWidth: 640
    minimumHeight: 480
    // Small screens (a 1366 x 768 laptop): the window opens no larger than the free part of the screen.
    Component.onCompleted: {
        if (Screen.desktopAvailableWidth > 0 && Screen.desktopAvailableHeight > 0) {
            width = Math.min(width, Math.round(Screen.desktopAvailableWidth * 0.92));
            height = Math.min(height, Math.round(Screen.desktopAvailableHeight * 0.92));
        }
    }
    // Started at login in the background: the window shows when Settings is opened.
    visible: !backend.startHidden
    color: theme.c.sidebar

    // rust-glass, as Software: the night (or day) of the login screen behind see-through glass.
    // Transparency off (Personalization): the plain window colour.
    Loader {
        anchors.fill: parent
        z: -1
        Component.onCompleted: setSource(appsDir + "/ChoutesBackdrop.qml", { entrance: false })
    }
    title: qsTr("Settings")

    property string page: backend.startPage
    property string query: ""
    property var user: backend.get("user") || ({})
    readonly property bool wide: page === "home" && query === ""    // Home: no menu
    // A narrow window shows the menu as a row of icons; the search button opens the whole menu.
    readonly property bool narrow: width < 900
    property bool menuOpen: false
    readonly property bool rail: narrow && !menuOpen

    // A KDE settings module open inside Settings: which, its title as the row named it, the page
    // it was opened from (the way back) and its arguments.
    property string kcm: backend.startKcm
    property string kcmTitle: entryOf(backend.startKcm).t || ""
    property string kcmFrom: backend.startKcm !== "" ? (entryOf(backend.startKcm).s || "home") : ""
    property var kcmArgs: backend.startKcmArgs
    property var moduleView: null
    property var pending: null          // where to go once unsaved changes are applied or dropped

    function go(name) {
        if (leaving({ page: name }))
            return;
        query = "";
        navSearch.text = "";
        menuOpen = false;
        page = name;
    }
    function entryOf(name) {
        for (const e of index) if (name !== "" && e.kcm === name) return e;
        return {};
    }
    function openKcm(name, title, args) {
        let from = page;
        if (query !== "" || page === "home" || page === "module")
            from = entryOf(name).s || "home";
        title = title || entryOf(name).t || "";
        if (leaving({ kcm: name, title: title || "", from: from, args: args || [] }))
            return;
        kcmArgs = args || [];
        kcmTitle = title || "";
        kcmFrom = from;
        kcm = name;
        query = "";
        navSearch.text = "";
        page = "module";
    }
    // A module with changes not applied yet: ask first (Apply, Discard or stay).
    function leaving(target) {
        if (!moduleView || !moduleView.needsSave || (target.page === "module"))
            return false;
        pending = target;
        unsaved.open();
        return true;
    }
    function carryOn() {
        const target = pending;
        pending = null;
        if (!target)
            return;
        if (target.close)
            settings.close();
        else if (target.kcm)
            openKcm(target.kcm, target.title, target.args);
        else
            go(target.page);
    }
    // Closed, Settings waits in the background (it opens at once next time), back on Home.
    onClosing: (close) => {
        close.accepted = false;
        if (moduleView && moduleView.needsSave) {
            pending = { close: true };
            unsaved.open();
            return;
        }
        settings.hide();
        query = "";
        navSearch.text = "";
        page = "home";
        kcm = "";
        backend.windowClosed();
    }
    Connections {
        target: backend
        function onPageRequested(name) { settings.go(name) }
        function onKcmRequested(name, args) { settings.openKcm(name, "", args) }
    }

    // Every setting, for the pages and for "Find a setting". s: the page it is on; page or kcm:
    // what it opens (a KDE module opens inside Settings); k: other words people search for.
    readonly property var pages: [
        { id: "system", t: qsTr("System"), d: qsTr("Display, sound, notifications, power"), g: "monitor" },
        { id: "bluetooth", t: qsTr("Bluetooth & devices"), d: qsTr("Bluetooth, mouse, keyboard, printers"), g: "bluetooth" },
        { id: "network", t: qsTr("Network & internet"), d: qsTr("Wi-Fi, Ethernet, VPN, proxy"), g: "wifi" },
        { id: "personalization", t: qsTr("Personalization"), d: qsTr("Background, colours, themes, lock screen"), g: "palette" },
        { id: "apps", t: qsTr("Apps"), d: qsTr("Installed apps, default apps, startup"), g: "apps" },
        { id: "accounts", t: qsTr("Accounts"), d: qsTr("Your info, password, other users"), g: "user" },
        { id: "time", t: qsTr("Time & language"), d: qsTr("Date and time, region, typing"), g: "globe" },
        { id: "accessibility", t: qsTr("Accessibility"), d: qsTr("Text size, zoom, screen reader"), g: "access" },
        { id: "privacy", t: qsTr("Privacy & security"), d: qsTr("Screen lock, firewall, recent files"), g: "shield" }
    ]
    // The system tools of ChoutesOS, pages of Settings since 5.5.20 (pages/Tool.qml).
    readonly property var tools: ["drivers", "cleaner", "restore", "reset", "secureboot", "windows"]
    readonly property var index: [
        { s: "", t: qsTr("Updates"), d: qsTr("ChoutesOS, the kernel and the system packages"), g: "refresh", page: "updates", k: "update upgrade kernel choutesos version restart" },
        { s: "system", t: qsTr("Display"), d: qsTr("Brightness, night light, scale, resolution"), g: "monitor", page: "display", k: "screen monitor refresh rate hz orientation" },
        { s: "system", t: qsTr("Sound"), d: qsTr("Volume, speakers, microphone"), g: "audio", page: "sound", k: "audio output input headphones" },
        { s: "system", t: qsTr("Notifications"), d: qsTr("Alerts from apps and the system, do not disturb"), g: "bell", kcm: "kcm_notifications" },
        { s: "system", t: qsTr("Power"), d: qsTr("Power mode, battery, screen and sleep"), g: "power", page: "power", k: "battery sleep suspend energy" },
        { s: "system", t: qsTr("Multitasking"), d: qsTr("Virtual desktops"), g: "layers", kcm: "kcm_kwin_virtualdesktops", k: "workspace desktops" },
        { s: "system", t: qsTr("Screen edges"), d: qsTr("Actions when the pointer reaches a corner"), g: "window", kcm: "kcm_kwinscreenedges" },
        { s: "system", t: qsTr("About"), d: qsTr("Device specifications, ChoutesOS version"), g: "info", page: "about", k: "info center system information version kernel hardware" },
        { s: "system", t: qsTr("Drivers"), d: qsTr("Graphics, Wi-Fi and other drivers this computer needs"), g: "chip", page: "drivers", k: "driver manager nvidia amd graphics firmware hardware" },
        { s: "system", t: qsTr("Cleaner"), d: qsTr("Free up space: caches, old packages, logs"), g: "broom", page: "cleaner", k: "clean storage disk space cache junk" },
        { s: "system", t: qsTr("Restore points"), d: qsTr("Go back to how the system was before a change"), g: "history", page: "restore", k: "snapshot snapper backup rollback recovery" },
        { s: "system", t: qsTr("Reset System"), d: qsTr("Start over with a fresh ChoutesOS"), g: "rotate", page: "reset", k: "reset factory reinstall recovery" },
        { s: "bluetooth", t: qsTr("Add a Bluetooth device"), d: qsTr("Pair headphones, controllers, speakers"), g: "bluetooth", kcm: "kcm_bluetooth", k: "pair" },
        { s: "bluetooth", t: qsTr("Mouse"), d: qsTr("Pointer speed, buttons, scrolling"), g: "mouse", kcm: "kcm_mouse" },
        { s: "bluetooth", t: qsTr("Touchpad"), d: qsTr("Taps, gestures, scrolling"), g: "mouse", kcm: "kcm_touchpad" },
        { s: "bluetooth", t: qsTr("Keyboard"), d: qsTr("Layouts, repeat, NumLock"), g: "keyboard", kcm: "kcm_keyboard", k: "language layout" },
        { s: "bluetooth", t: qsTr("Game controllers"), d: qsTr("Test buttons and sticks"), g: "gamepad", kcm: "kcm_gamecontroller", k: "joystick gamepad" },
        { s: "bluetooth", t: qsTr("Drawing tablet"), d: qsTr("Pen buttons and screen area"), g: "tablet", kcm: "kcm_tablet" },
        { s: "bluetooth", t: qsTr("Printers"), d: qsTr("Add and manage printers"), g: "printer", kcm: "kcm_printer_manager" },
        { s: "bluetooth", t: qsTr("Removable storage"), d: qsTr("USB drives and external disks open by themselves"), g: "drive", kcm: "kcm_device_automounter", k: "usb pendrive flash external disk drive mount automount" },
        { s: "network", t: qsTr("Advanced network settings"), d: qsTr("Ethernet, Wi-Fi details, VPN, hotspot"), g: "network", kcm: "kcm_networkmanagement", k: "vpn ethernet ip dns hotspot" },
        { s: "network", t: qsTr("Proxy"), d: qsTr("Proxy server for the internet"), g: "globe", kcm: "kcm_proxy" },
        { s: "personalization", t: qsTr("Weather"), d: qsTr("Place and unit of the weather on the desktop, login and lock screens"), g: "cloud", page: "weather", k: "weather location city temperature celsius fahrenheit widget lock login" },
        { s: "personalization", t: qsTr("Themes"), d: qsTr("Global themes of the desktop"), g: "sparkles", kcm: "kcm_lookandfeel", k: "global theme look and feel" },
        { s: "personalization", t: qsTr("Colours"), d: qsTr("Colour schemes in detail"), g: "palette", kcm: "kcm_colors", k: "color scheme" },
        { s: "personalization", t: qsTr("Window decorations"), d: qsTr("Title bars and window buttons"), g: "window", kcm: "kcm_kwindecoration" },
        { s: "personalization", t: qsTr("Lock screen"), d: qsTr("Picture and when the screen locks"), g: "lock", kcm: "kcm_screenlocker" },
        { s: "personalization", t: qsTr("Fonts"), d: qsTr("Fonts and their size"), g: "font", kcm: "kcm_fonts" },
        { s: "personalization", t: qsTr("Icons"), d: qsTr("Icon theme"), g: "image", kcm: "kcm_icons" },
        { s: "personalization", t: qsTr("Cursors"), d: qsTr("Pointer theme and size"), g: "cursor", kcm: "kcm_cursortheme", k: "mouse pointer" },
        { s: "personalization", t: qsTr("System sounds"), d: qsTr("Sounds the system plays"), g: "audio", kcm: "kcm_soundtheme" },
        { s: "personalization", t: qsTr("Splash screen"), d: qsTr("What shows while the desktop starts"), g: "rocket", kcm: "kcm_splashscreen" },
        { s: "personalization", t: qsTr("Login screen"), d: qsTr("The sign-in screen (SDDM)"), g: "user", kcm: "kcm_sddm" },
        { s: "apps", t: qsTr("Windows App Support"), d: qsTr("Run programs and games made for Windows"), g: "window", page: "windows", k: "wine proton exe windows app support" },
        { s: "apps", t: qsTr("Default apps"), d: qsTr("Web browser, email, file manager"), g: "check", kcm: "kcm_componentchooser", k: "browser" },
        { s: "apps", t: qsTr("Startup"), d: qsTr("Apps that open when you sign in"), g: "rocket", kcm: "kcm_autostart", k: "autostart" },
        { s: "apps", t: qsTr("File types"), d: qsTr("Which app opens which kind of file"), g: "library", kcm: "kcm_filetypes", k: "open with" },
        { s: "apps", t: qsTr("Shortcuts"), d: qsTr("Keyboard shortcuts of the desktop and apps"), g: "keyboard", kcm: "kcm_keys", k: "hotkey" },
        { s: "accounts", t: qsTr("Your info"), d: qsTr("Name, picture, password"), g: "user", kcm: "kcm_users", k: "avatar password" },
        { s: "accounts", t: qsTr("Other users"), d: qsTr("Add or remove people on this computer"), g: "users", kcm: "kcm_users", k: "family add user" },
        { s: "accounts", t: qsTr("Online accounts"), d: qsTr("Accounts used by apps"), g: "globe", kcm: "kcm_kaccounts" },
        { s: "time", t: qsTr("Region & language"), d: qsTr("Language, formats of dates and numbers"), g: "globe", kcm: "kcm_regionandlang", k: "locale format" },
        { s: "time", t: qsTr("Keyboard layouts"), d: qsTr("Languages you type in"), g: "keyboard", kcm: "kcm_keyboard" },
        { s: "time", t: qsTr("Spell check"), d: qsTr("Dictionaries and checking"), g: "pencil", kcm: "kcm_spellchecking" },
        { s: "accessibility", t: qsTr("Accessibility"), d: qsTr("Bell, sticky keys, mouse keys, screen reader"), g: "access", kcm: "kcm_access", k: "screen reader orca" },
        { s: "accessibility", t: qsTr("Text size"), d: qsTr("Bigger or smaller text"), g: "font", kcm: "kcm_fonts" },
        { s: "accessibility", t: qsTr("Desktop effects"), d: qsTr("Zoom, magnifier, colour blindness"), g: "sparkles", kcm: "kcm_kwin_effects", k: "magnifier zoom" },
        { s: "accessibility", t: qsTr("Animations"), d: qsTr("Animation speed and other behaviour"), g: "bolt", kcm: "kcm_workspace" },
        { s: "privacy", t: qsTr("Secure Boot"), d: qsTr("Start only signed software, for games that need it"), g: "shield", page: "secureboot", k: "secure boot uefi mok anti cheat signed shim" },
        { s: "privacy", t: qsTr("Screen lock"), d: qsTr("Lock after a while, password on wake"), g: "lock", kcm: "kcm_screenlocker" },
        { s: "privacy", t: qsTr("Firewall"), d: qsTr("Block connections from the network"), g: "shield", kcm: "kcm_firewall" },
        { s: "privacy", t: qsTr("Recent files"), d: qsTr("What the system remembers you opened"), g: "history", kcm: "kcm_recentFiles", k: "activity history" },
        { s: "privacy", t: qsTr("File search"), d: qsTr("Which folders are searched"), g: "search", kcm: "kcm_baloofile", k: "index baloo" },
        { s: "privacy", t: qsTr("Remote desktop"), d: qsTr("Use this computer from another one"), g: "monitor", kcm: "kcm_krdpserver" }
    ]
    function titleOf(id) {
        for (const p of pages) if (p.id === id) return p.t;
        for (const e of index) if (e.page === id) return e.t;
        return "";
    }
    function sectionOf(id) {
        if (id === "module")
            return pages.some(p => p.id === kcmFrom) ? kcmFrom : sectionOf(kcmFrom);
        for (const e of index) if (e.page === id) return e.s;
        return "";
    }
    function entries(section) {
        return index.filter(e => e.s === section && (!e.kcm || backend.hasModule(e.kcm)));
    }
    function search(text) {
        const q = text.trim().toLowerCase();
        if (q === "") return [];
        const all = pages.map(p => ({ s: "", t: p.t, d: p.d, g: p.g, page: p.id, k: "" })).concat(index);
        return all.filter(e => (!e.kcm || backend.hasModule(e.kcm))
                          && (e.t + " " + e.d + " " + (e.k || "")).toLowerCase().indexOf(q) >= 0);
    }
    readonly property var nav: [{ id: "home", t: qsTr("Home"), g: "home" }].concat(pages)

    // ---------------------------------------------------------------------------------------
    // Home (the whole window) or a page with the menu on the left.

    Item {
        id: menu
        visible: !settings.wide
        width: settings.rail ? 64 : settings.width < 1100 ? 240 : 280
        anchors.top: parent.top
        anchors.bottom: parent.bottom

        Row {
            id: profile
            x: 16; y: 16
            spacing: 12
            Avatar { size: settings.rail ? 32 : 52; anchors.verticalCenter: parent.verticalCenter }
            Column {
                visible: !settings.rail
                width: menu.width - 16 - 52 - 12 - 12
                anchors.verticalCenter: parent.verticalCenter
                Text { text: settings.user.name || ""; color: theme.c.text; font.pixelSize: 15; font.weight: Font.DemiBold; elide: Text.ElideRight; width: parent.width }
                Text { text: settings.user.login ? settings.user.login + "@" + settings.user.host : ""; color: theme.c.textMuted; font.pixelSize: 12; elide: Text.ElideRight; width: parent.width }
            }
        }
        SettingsSearch {
            id: navSearch
            visible: !settings.rail
            x: 12; y: profile.y + 52 + 18
            width: parent.width - 24
            height: settings.rail ? 0 : implicitHeight
            onTextChanged: settings.query = text
        }
        // The search button of the row of icons.
        Rectangle {
            visible: settings.rail
            x: 8; y: navSearch.y - 6
            width: 48; height: 38; radius: 6
            color: railSearch.containsMouse ? theme.c.surfaceAlt : "transparent"
            SettingsGlyph { name: "search"; size: 16; color: theme.c.textMuted; anchors.centerIn: parent }
            MouseArea {
                id: railSearch
                anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                onClicked: { settings.menuOpen = true; navSearch.focusEnd(); }
            }
            Controls.ToolTip.visible: railSearch.containsMouse
            Controls.ToolTip.text: qsTr("Find a setting")
        }
        ListView {
            id: navList
            anchors.top: navSearch.bottom
            anchors.topMargin: settings.rail ? 40 : 12
            anchors.bottom: parent.bottom
            x: 8
            width: parent.width - 16
            model: settings.nav
            spacing: 2
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            footer: Item {
                width: navList.width; height: 40
                Rectangle {
                    anchors.fill: parent; anchors.topMargin: 2; radius: 6
                    color: settings.page === "updates" && settings.query === "" ? theme.c.surfaceHover : upArea.containsMouse ? theme.c.surfaceAlt : "transparent"
                    SettingsTile { glyph: "refresh"; size: 18; x: settings.rail ? (parent.width - width) / 2 : 12; anchors.verticalCenter: parent.verticalCenter }
                    Text { visible: !settings.rail; x: 42; text: qsTr("ChoutesOS Update"); color: theme.c.text; font.pixelSize: 13; anchors.verticalCenter: parent.verticalCenter }
                    MouseArea { id: upArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: settings.go("updates") }
                    Controls.ToolTip.visible: settings.rail && upArea.containsMouse
                    Controls.ToolTip.text: qsTr("ChoutesOS Update")
                }
            }
            delegate: Rectangle {
                id: item
                required property var modelData
                readonly property bool current: settings.query === "" && (settings.page === modelData.id || settings.sectionOf(settings.page) === modelData.id)
                width: navList.width
                height: 38
                radius: 6
                color: current ? theme.c.surfaceHover : itemArea.containsMouse ? theme.c.surfaceAlt : "transparent"
                Behavior on color { ColorAnimation { duration: 120 } }
                // The mark of the open page grows in with the spring of rust-glass.
                Rectangle {
                    width: 3; radius: 2
                    height: item.current ? 16 : 0
                    color: theme.c.accent
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    Behavior on height { SpringAnimation { spring: 5; damping: 0.55; epsilon: 0.3 } }
                }
                SettingsTile { glyph: item.modelData.g; size: 18; x: settings.rail ? (parent.width - width) / 2 : 12; anchors.verticalCenter: parent.verticalCenter }
                Text {
                    visible: !settings.rail
                    x: 42
                    width: parent.width - x - 8
                    elide: Text.ElideRight
                    text: item.modelData.t
                    color: theme.c.text
                    font.pixelSize: 13
                    font.weight: item.current ? Font.DemiBold : Font.Normal
                    anchors.verticalCenter: parent.verticalCenter
                }
                MouseArea { id: itemArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: settings.go(item.modelData.id) }
                Controls.ToolTip.visible: settings.rail && itemArea.containsMouse
                Controls.ToolTip.text: item.modelData.t
            }
        }
    }

    Rectangle {
        id: panel
        anchors.left: settings.wide ? parent.left : menu.right
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: settings.wide ? 0 : 8
        anchors.leftMargin: 0
        anchors.bottom: parent.bottom
        // A pane of glass over the night of the login screen, as the page of Software.
        color: settings.wide ? (theme.glass ? "transparent" : theme.c.bg) : theme.glass ? theme.c.glassTint : theme.c.bg
        radius: settings.wide ? 0 : 12
        border.width: settings.wide ? 0 : 1
        border.color: theme.c.border

        Loader {
            id: home
            anchors.fill: parent
            active: settings.wide
            sourceComponent: HomePage { }
        }
        Loader {
            anchors.fill: parent
            anchors.margins: 1
            active: settings.page !== "home" && settings.query === ""
            source: !active ? "" : settings.page === "module" ? "pages/Module.qml" : ["display", "sound", "power", "about", "bluetooth", "network", "personalization", "time", "updates", "weather"]
                .indexOf(settings.page) >= 0 ? "pages/" + settings.page.charAt(0).toUpperCase() + settings.page.slice(1) + ".qml"
                : settings.tools.indexOf(settings.page) >= 0 ? "pages/Tool.qml" : "pages/List.qml"
        }
        Loader {
            anchors.fill: parent
            active: settings.query !== ""
            source: active ? "pages/Search.qml" : ""
        }
    }

    // What is typed in the search box of Home moves to the box above the menu, where the results show.
    function startSearch(text) {
        navSearch.text = text;
        navSearch.focusEnd();
    }

    Controls.Popup {
        id: unsaved
        anchors.centerIn: parent
        width: 420
        modal: true
        padding: 24
        closePolicy: Controls.Popup.CloseOnEscape
        onClosed: if (settings.pending && !unsaved.decided) settings.pending = null
        property bool decided: false
        onOpened: decided = false
        background: Rectangle { radius: 10; color: theme.c.popup; border.width: 1; border.color: theme.c.border }
        contentItem: Column {
            spacing: 16
            Text {
                width: parent.width
                text: qsTr("Apply the changes to %1?").arg(settings.kcmTitle || (settings.moduleView ? settings.moduleView.title : ""))
                color: theme.c.text
                font.pixelSize: 16
                font.weight: Font.DemiBold
                wrapMode: Text.WordWrap
            }
            Text {
                width: parent.width
                text: qsTr("The changes on this page are not applied yet.")
                color: theme.c.textMuted
                font.pixelSize: 13
                wrapMode: Text.WordWrap
            }
            Row {
                anchors.right: parent.right
                spacing: 8
                SettingsButton { text: qsTr("Cancel"); onClicked: unsaved.close() }
                SettingsButton { text: qsTr("Discard"); onClicked: { unsaved.decided = true; settings.moduleView.reset(); unsaved.close(); settings.carryOn() } }
                SettingsButton { text: qsTr("Apply"); primary: true; onClicked: { unsaved.decided = true; settings.moduleView.apply(); unsaved.close(); settings.carryOn() } }
            }
        }
    }
}
