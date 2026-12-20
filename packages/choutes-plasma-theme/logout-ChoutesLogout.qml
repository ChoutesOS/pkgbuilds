/*
    ChoutesOS sign out, restart and shut down screens. Laid over Plasma's own logout screen
    (one Loader added at the end of Logout.qml of the Plasma shell by
    /usr/lib/choutes/logout-build); Plasma's screen stays underneath and takes over whenever
    this file cannot be loaded.

      Start menu Sign Out, Restart, Shut Down  the words "Signing out", "Restarting" or
                                               "Shutting down" under a turning ring, at once:
                                               the Start menu was the question.
      Ctrl+Alt+Del (sdtype -1)                 Sleep, Restart, Shut Down, Sign Out and Cancel;
                                               nothing happens until someone chooses.

    The session is asked through SessionManagement (org.kde.plasma.private.sessions) and not
    through the signals of the greeter: those end the greeter at once and the words would
    disappear. When an application keeps the session from ending, the screen leaves after
    holdLimit so its question can be answered. Plasma's own screen is left as it is for
    PackageKit updates waiting to be installed and when applications block shutting down.
    The look is the one of the login splash (Splash.qml of the ChoutesOS global themes).
    Line icons follow Lucide icons (ISC License, Copyright (c) Lucide Contributors).
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtCore
import QtQuick
import QtQuick.Shapes
import "ChoutesLogoutState.js" as State

Item {
    id: root

    // Plasma's Logout.qml (set by the Loader of logout-build)
    property Item plasmaRoot: null

    // --- What the greeter tells us (its context properties, read safely) ------------------
    readonly property int shutdownType: typeof sdtype !== "undefined" ? sdtype : -1
    readonly property bool mayShutDown: typeof maysd !== "undefined" ? maysd : true
    readonly property bool mayLogOut: typeof canLogout !== "undefined" ? canLogout : true
    readonly property bool mayRestart: mayShutDown
    readonly property bool maySleep: typeof spdMethods !== "undefined" && spdMethods !== null && spdMethods.SuspendState === true
    readonly property bool updatesWaiting: typeof softwareUpdatePending !== "undefined" && softwareUpdatePending === true
    readonly property bool shutdownBlocked: mayShutDown && typeof shutdownInhibitors !== "undefined"
        && shutdownInhibitors !== null && shutdownInhibitors.length > 0
        && (shutdownType === 1 || shutdownType === 2)
    // Plasma's own screen for what only it knows how to do or show.
    readonly property bool leaveToPlasma: updatesWaiting || shutdownBlocked || plasmaRoot === null

    visible: !leaveToPlasma
    enabled: !leaveToPlasma

    // --- The Plasma settings of the user (choutes-greeter-sync) ---------------------------
    readonly property string login: {
        var home = String(StandardPaths.writableLocation(StandardPaths.HomeLocation));
        var parts = home.split("/").filter(function (p) { return p !== ""; });
        return parts.length > 0 ? parts[parts.length - 1] : "";
    }
    Loader {
        id: info
        source: "@INFO@"
    }
    function infoValue(group, fallback) {
        var item = info.item;
        if (!item || !item[group])
            return fallback;
        var value = item[group][root.login];
        return value !== undefined && value !== null && String(value) !== "" ? String(value) : fallback;
    }
    readonly property bool light: infoValue("schemes", "dark") === "light"
    readonly property color accent: {
        var a = infoValue("accents", "#9660F8");
        return /^#[0-9A-Fa-f]{6}$/.test(a) ? a : "#9660F8";
    }
    readonly property color text: light ? "#1E1B2A" : "#F4F2FA"
    readonly property color textMuted: light ? "#4A4560" : "#CDC8DE"
    readonly property color surface: light ? "#B3FFFFFF" : "#1AFFFFFF"
    readonly property color surfaceHover: light ? "#E6FFFFFF" : "#2EFFFFFF"
    readonly property color line: light ? "#261E1B2A" : "#26FFFFFF"

    // --- Words: the language of Plasma (LANGUAGE), else the format of the region ----------
    readonly property string lang: {
        var list = Qt.locale().uiLanguages;
        var first = list && list.length > 0 ? String(list[0]) : Qt.locale().name;
        var l = first.toLowerCase();
        return l.indexOf("ms") === 0 ? "ms" : l.indexOf("zh") === 0 ? "zh" : "en";
    }
    readonly property var words: ({
        "en": { signingOut: "Signing out", restarting: "Restarting", shuttingDown: "Shutting down",
                sleep: "Sleep", restart: "Restart", shutDown: "Shut down", signOut: "Sign out", cancel: "Cancel" },
        "ms": { signingOut: "Sedang log keluar", restarting: "Sedang mula semula", shuttingDown: "Sedang menutup",
                sleep: "Tidur", restart: "Mula semula", shutDown: "Tutup", signOut: "Log keluar", cancel: "Batal" },
        "zh": { signingOut: "正在注销", restarting: "正在重新启动", shuttingDown: "正在关机",
                sleep: "睡眠", restart: "重新启动", shutDown: "关机", signOut: "注销", cancel: "取消" }
    })
    function tr(key) { return words[lang][key]; }

    // --- What is happening, shared by the screens of every monitor ------------------------
    property QtObject bus: null
    readonly property string phase: bus ? bus.phase : ""
    readonly property bool ending: phase !== ""
    property QtObject sessions: null
    property bool reducedMotion: false

    readonly property int holdLimit: 10000      // long enough for a normal session to end first
    readonly property int askDelay: 500         // the words are seen before the session is asked

    function make(source) {
        try {
            return Qt.createQmlObject(source, root, "ChoutesLogout");
        } catch (error) {
            return null;
        }
    }

    function phaseFor(type) {
        switch (type) {
        case 0:
        case 3: return "signingOut";
        case 1: return "restarting";
        case 2: return "shuttingDown";
        }
        return "";
    }

    function end(newPhase) {
        if (ending || newPhase === "")
            return;
        bus.phase = newPhase;
    }

    // Every window runs its own timers; only the first one asks the session.
    function ask() {
        if (!State.claim())
            return;
        switch (phase) {
        case "signingOut":
            if (sessions) sessions.logoutNow(); else plasmaRoot.logoutRequested();
            break;
        case "restarting":
            if (sessions) sessions.restartNow(); else plasmaRoot.rebootRequested();
            break;
        case "shuttingDown":
            if (sessions) sessions.shutDownNow(); else plasmaRoot.haltRequested();
            break;
        }
    }

    function sleepNow() {
        if (typeof plasmaRoot.sleepRequested === "function")
            plasmaRoot.sleepRequested();
        else
            plasmaRoot.suspendRequested(2);
    }

    function cancel() {
        if (!ending && plasmaRoot)
            plasmaRoot.cancelRequested();
    }

    onEndingChanged: if (ending && started) { askTimer.start(); holdTimer.start(); }

    Component.onCompleted: {
        if (!State.bus)
            State.bus = Qt.createQmlObject("import QtQml\nQtObject { property string phase: \"\" }", plasmaRoot || root, "ChoutesLogoutState");
        bus = State.bus;
        sessions = make("import org.kde.plasma.private.sessions\n"
                        + "SessionManagement {\n"
                        + "  function shutDownNow() { requestShutdown(SessionManagement.Skip) }\n"
                        + "  function restartNow() { requestReboot(SessionManagement.Skip) }\n"
                        + "  function logoutNow() { requestLogout(SessionManagement.Skip) }\n"
                        + "}");
        var units = make("import QtQuick\nimport org.kde.kirigami as K\n"
                         + "QtObject { readonly property bool reduced: K.Units.longDuration <= 1 }");
        if (units)
            reducedMotion = units.reduced;
        start();
    }
    // The Loader of logout-build sets plasmaRoot once this item is made.
    onPlasmaRootChanged: Qt.callLater(start)

    property bool started: false
    function start() {
        if (started || leaveToPlasma)
            return;
        started = true;
        end(phaseFor(shutdownType));
        if (ending) {
            // a second monitor: the first one has already started the clock
            askTimer.start();
            holdTimer.start();
        }
        forceActiveFocus();
    }

    Timer { id: askTimer; interval: root.askDelay; onTriggered: root.ask() }
    Timer { id: holdTimer; interval: root.holdLimit; onTriggered: if (root.plasmaRoot) root.plasmaRoot.cancelRequested() }

    // --- Look -----------------------------------------------------------------------------
    opacity: 0
    NumberAnimation on opacity { to: 1; duration: root.reducedMotion ? 0 : 200; easing.type: Easing.OutCubic }

    Rectangle {
        anchors.fill: parent
        color: root.light ? "#F5F4F9" : "#0B0A12"
    }
    Image {
        anchors.fill: parent
        source: "@SDDM@" + (root.light ? "background-light-blur.jpg" : "background-blur.jpg")
        sourceSize.width: root.width
        sourceSize.height: root.height
        fillMode: Image.PreserveAspectCrop
        smooth: true
    }
    Rectangle {
        anchors.fill: parent
        color: root.light ? "#59F5F4F9" : "#730B0A12"
    }
    // Clicks never reach Plasma's screen; a click beside the choices cancels, as in Plasma.
    MouseArea {
        anchors.fill: parent
        onClicked: root.cancel()
    }

    Keys.onEscapePressed: root.cancel()

    // The words, with the ring of the login splash.
    Column {
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -Math.round(root.height * 0.04)
        spacing: 24
        visible: root.ending

        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 36
            height: 36
            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.22)
                    strokeWidth: 3
                    fillColor: "transparent"
                    PathAngleArc { centerX: 18; centerY: 18; radiusX: 15.5; radiusY: 15.5; startAngle: 0; sweepAngle: 360 }
                }
            }
            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: root.accent
                    strokeWidth: 3
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap
                    PathAngleArc { centerX: 18; centerY: 18; radiusX: 15.5; radiusY: 15.5; startAngle: -90; sweepAngle: 110 }
                }
                RotationAnimator on rotation {
                    from: 0
                    to: 360
                    duration: root.reducedMotion ? 2400 : 1100
                    loops: Animation.Infinite
                    running: root.ending
                }
            }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.ending ? root.tr(root.phase) : ""
            color: root.text
            font.family: "Inter"
            font.weight: Font.DemiBold
            font.pixelSize: Math.max(26, Math.round(root.height * 0.026))
        }
    }

    // Ctrl+Alt+Del: the choices.
    component Glyph: Item {
        id: glyph
        property string name: "power"
        property color color: "#FFFFFF"
        readonly property var paths: ({
            "power": "M 12 2 L 12 12 M 18.36 6.64 A 9 9 0 1 1 5.64 6.64",
            "restart": "M 21 12 A 9 9 0 1 1 12 3 C 14.52 3 16.93 4 18.74 5.74 L 21 8 M 21 3 L 21 8 L 16 8",
            "moon": "M 12 3 A 6 6 0 0 0 21 12 A 9 9 0 1 1 12 3 Z",
            "logOut": "M 9 21 L 5 21 A 2 2 0 0 1 3 19 L 3 5 A 2 2 0 0 1 5 3 L 9 3 M 16 17 L 21 12 L 16 7 M 21 12 L 9 12"
        })
        width: 24
        height: 24
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: glyph.color
                strokeWidth: 2
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin
                PathSvg { path: glyph.paths[glyph.name] }
            }
        }
    }

    readonly property var choices: {
        var list = [];
        if (maySleep) list.push({ key: "sleep", glyph: "moon" });
        if (mayRestart) list.push({ key: "restart", glyph: "restart" });
        if (mayShutDown) list.push({ key: "shutDown", glyph: "power" });
        if (mayLogOut) list.push({ key: "signOut", glyph: "logOut" });
        return list;
    }
    property int current: 0

    function choose(key) {
        if (key === "sleep") sleepNow();
        else if (key === "restart") end("restarting");
        else if (key === "shutDown") end("shuttingDown");
        else if (key === "signOut") end("signingOut");
    }

    Keys.onLeftPressed: current = Math.max(0, current - 1)
    Keys.onRightPressed: current = Math.min(choices.length - 1, current + 1)
    Keys.onTabPressed: current = (current + 1) % Math.max(1, choices.length)
    Keys.onReturnPressed: if (!ending && choices.length > 0) choose(choices[current].key)
    Keys.onEnterPressed: if (!ending && choices.length > 0) choose(choices[current].key)

    Column {
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -Math.round(root.height * 0.03)
        spacing: 36
        visible: !root.ending

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 28
            Repeater {
                model: root.choices
                delegate: Column {
                    id: choice
                    required property var modelData
                    required property int index
                    readonly property bool active: area.containsMouse || root.current === index
                    spacing: 12
                    width: 96
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 72
                        height: 72
                        radius: 36
                        color: choice.active ? root.surfaceHover : root.surface
                        border.width: root.current === choice.index ? 2 : 1
                        border.color: root.current === choice.index ? root.accent : root.line
                        Behavior on color { ColorAnimation { duration: 120 } }
                        Glyph {
                            anchors.centerIn: parent
                            name: choice.modelData.glyph
                            color: choice.active ? root.text : root.textMuted
                        }
                        MouseArea {
                            id: area
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onEntered: root.current = choice.index
                            onClicked: root.choose(choice.modelData.key)
                        }
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                        text: root.tr(choice.modelData.key)
                        color: choice.active ? root.text : root.textMuted
                        font.family: "Inter"
                        font.pixelSize: 15
                    }
                }
            }
        }

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: cancelText.implicitWidth + 40
            height: 38
            radius: 19
            color: cancelArea.containsMouse ? root.surfaceHover : root.surface
            border.width: 1
            border.color: root.line
            Text {
                id: cancelText
                anchors.centerIn: parent
                text: root.tr("cancel")
                color: root.text
                font.family: "Inter"
                font.pixelSize: 14
            }
            MouseArea {
                id: cancelArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.cancel()
            }
        }
    }
}
