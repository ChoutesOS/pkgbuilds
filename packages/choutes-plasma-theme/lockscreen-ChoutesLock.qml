/*
    ChoutesOS lock screen: the same screen as the ChoutesOS login screen (SDDM theme), shown over
    the lock screen of Plasma by /usr/lib/choutes/lockscreen-build.

    - The layout of the login screen: the ChoutesOS logo at the top left, the large clock and
      date on the left, the card with the user picture, the name, "Local account", and the
      password field with its arrow button, and the square buttons at the bottom right (larger
      text, network, battery, power). Exactly as on the login screen; light or dark, the accent
      colour, and 12 or 24 hours of the user (copied from Plasma by choutes-greeter-sync into
      @INFO@).
    - On the right, only on the lock screen: the music that plays now and the latest
      notifications (ChoutesLockSide.qml, ChoutesLockMedia.qml).
    - The password is checked by Plasma itself (authenticator.respond, the call of Plasma's own
      lock screen), only after Plasma asked for it (no answer before the question, the timing
      problem of Plasma 6.8). Success unlocks through Plasma's own lock screen.
    - Plasma's own lock screen stays underneath and takes over whenever something is not as
      expected (no answer from Plasma, unlocking without a password, a fingerprint): the screen
      can always be unlocked.
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import QtQuick.Shapes
import QtCore
import "@SDDM@" as Login

Item {
    id: root
    objectName: "choutesLock"

    // Set by LockScreenUi.qml of Plasma (see lockscreen-build).
    property var plasmaRoot: null          // lockScreenRoot of Plasma (uiVisible)
    property var plasmaPassword: null      // the password field of Plasma
    // false: the lock screen of Plasma is shown instead of this one.
    property bool active: true
    // Without an answer of Plasma this long after the password was sent, Plasma's own lock
    // screen takes over.
    property int watchdogMs: 12000

    visible: active
    // Plasma starts asking for the password as soon as its lock screen is "shown".
    onPlasmaRootChanged: root.wake()

    // --- The user ------------------------------------------------------------------------
    readonly property string login: {
        var home = String(StandardPaths.writableLocation(StandardPaths.HomeLocation));
        var parts = home.split("/").filter(function (p) { return p !== ""; });
        return parts.length > 0 ? parts[parts.length - 1] : "";
    }
    readonly property string displayName: typeof kscreenlocker_userName !== "undefined" && kscreenlocker_userName
                                          ? String(kscreenlocker_userName) : root.login
    readonly property string picture: typeof kscreenlocker_userImage !== "undefined" && kscreenlocker_userImage
                                      ? String(kscreenlocker_userImage) : ""

    // The Plasma settings of the users (choutes-greeter-sync).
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
    function infoText(name) {
        var item = info.item;
        return item && item[name] ? String(item[name]) : "";
    }

    readonly property bool light: infoValue("schemes", "dark") === "light"
    readonly property color accent: {
        var a = infoValue("accents", "#9660F8");
        return /^#[0-9A-Fa-f]{6}$/.test(a) ? a : "#9660F8";
    }
    // The lock screen runs in the session of the user: Qt.locale() is the format of Region &
    // Language, as in Plasma.
    readonly property var timeLocale: Qt.locale()
    readonly property bool twelveHours: {
        var own = infoValue("clocks", "");
        if (own === "12") return true;
        if (own === "24") return false;
        var f = root.timeLocale.timeFormat(Locale.ShortFormat);
        return f.indexOf("AP") >= 0 || f.indexOf("ap") >= 0 || f.indexOf("A") >= 0 || f.indexOf("a") >= 0;
    }
    function clockText(now) {
        var m = now.getMinutes();
        var mm = (m < 10 ? "0" : "") + m;
        if (!root.twelveHours) {
            var h24 = now.getHours();
            return (h24 < 10 ? "0" : "") + h24 + ":" + mm;
        }
        var h = now.getHours() % 12;
        return (h === 0 ? 12 : h) + ":" + mm;
    }
    function dayPart(now) {
        var text = now.getHours() < 12 ? root.timeLocale.amText : root.timeLocale.pmText;
        return text !== "" ? text : (now.getHours() < 12 ? "AM" : "PM");
    }

    // --- Colours (as on the login screen) -----------------------------------------------
    readonly property color accentHover: Qt.lighter(accent, 1.12)
    readonly property color accentPressed: Qt.darker(accent, 1.15)
    readonly property color accentText: light ? Qt.darker(accent, 1.3) : Qt.lighter(accent, 1.45)
    readonly property color text: light ? "#1E1B2A" : "#FFFFFF"
    readonly property color textMuted: light ? "#4A4560" : "#D9D5E6"
    readonly property color textFaint: light ? "#77728C" : "#9B95B0"
    readonly property color danger: light ? "#C42B3C" : "#FF8A99"
    readonly property color warning: light ? "#9A6200" : "#F6CC77"
    readonly property color card: light ? "#B3FFFFFF" : "#C0110E1F"
    readonly property color surface: light ? "#99FFFFFF" : "#120F0D1A"
    readonly property color surfaceHover: light ? "#E6FFFFFF" : "#26FFFFFF"
    readonly property color surfacePressed: light ? "#FFFFFFFF" : "#38FFFFFF"
    readonly property color line: light ? "#261E1B2A" : "#24FFFFFF"
    readonly property color lineStrong: light ? "#401E1B2A" : "#45FFFFFF"
    readonly property color popup: light ? "#F7FFFFFF" : "#F2161320"
    readonly property color field: light ? "#CCFFFFFF" : "#F222202D"
    readonly property color fieldFocus: light ? "#FFFFFFFF" : "#F2262331"

    // Every size: u pixels for each pixel of a 1920x1080 design; larger with "Larger text".
    readonly property real fit: Math.max(0.62, Math.min(width / 1920, height / 1080))
    property bool largeText: false
    readonly property real u: fit * (largeText ? 1.22 : 1)
    function px(n) { return Math.round(n * root.u); }
    // Left edge of the logo, clock and card; bottom and right edge of the buttons.
    readonly property real side: Math.round(Math.min(120 * root.fit, root.width * 0.07))
    readonly property real edge: Math.round(40 * root.fit)

    // --- Unlocking (Plasma checks the password) ------------------------------------------
    property bool prompted: false          // Plasma asks for the password now
    property bool responded: false         // a password was sent to Plasma
    property bool busy: false
    property bool failed: false
    property bool hasPending: false
    property string pending: ""
    property string message: ""

    readonly property bool hasAuthenticator: typeof authenticator !== "undefined" && authenticator !== null

    // As Plasma's own lock screen does when the user moves the mouse or presses a key.
    function wake() {
        if (!root.active || !root.plasmaRoot)
            return;
        try {
            if (root.plasmaRoot.uiVisible === false)
                root.plasmaRoot.uiVisible = true;
        } catch (error) {}
    }

    function send(secret) {
        root.prompted = false;
        root.responded = true;
        watchdog.restart();
        authenticator.respond(secret);
    }

    function submit() {
        if (!root.active || root.busy || !root.hasAuthenticator)
            return;
        root.busy = true;
        root.failed = false;
        root.message = "";
        root.wake();
        var asked = root.prompted;
        try {
            if (!asked && typeof authenticator.promptForSecret === "string" && authenticator.promptForSecret !== "")
                asked = true;
        } catch (error) {}
        if (asked) {
            root.send(password.text);
        } else {
            // Plasma has not asked yet: the password is sent when it asks.
            root.pending = password.text;
            root.hasPending = true;
            waitForPrompt.restart();
        }
    }

    // Plasma's own lock screen takes over (it is underneath, unchanged).
    function handOver() {
        watchdog.stop();
        waitForPrompt.stop();
        root.busy = false;
        root.hasPending = false;
        root.pending = "";
        password.text = "";
        root.active = false;
        try {
            if (root.plasmaRoot) root.plasmaRoot.uiVisible = true;
        } catch (error) {}
        try {
            if (root.plasmaPassword) root.plasmaPassword.forceActiveFocus();
        } catch (error) {}
    }

    Connections {
        target: root.hasAuthenticator ? authenticator : null
        ignoreUnknownSignals: true
        function onPromptForSecretChanged() {
            root.prompted = true;
            if (root.hasPending) {
                waitForPrompt.stop();
                var secret = root.pending;
                root.hasPending = false;
                root.pending = "";
                root.send(secret);
            }
            // Plasma puts the keyboard into its own (hidden) field when it asks.
            if (root.active)
                Qt.callLater(root.focusPassword);
        }
        function onFailed(kind) {
            if (kind !== undefined && Number(kind) !== 0)
                return;                         // fingerprint or smart card
            watchdog.stop();
            root.responded = false;
            root.busy = false;
            root.failed = true;
            password.text = "";
            shake.restart();
            if (root.active)
                Qt.callLater(root.focusPassword);
        }
        function onSucceeded() {
            watchdog.stop();
            // Plasma closes the lock screen now. Unlocked without a password (fingerprint, an
            // account without a password), Plasma shows its own button to continue instead.
            if (!root.responded)
                root.handOver();
            else
                afterSuccess.start();
        }
        function onErrorMessageChanged() {
            try { root.message = String(authenticator.errorMessage || ""); } catch (error) {}
        }
        function onInfoMessageChanged() {
            try { root.message = String(authenticator.infoMessage || ""); } catch (error) {}
        }
    }

    Timer {
        id: waitForPrompt
        interval: 1500
        onTriggered: {
            if (!root.hasPending)
                return;
            // No question from Plasma: send it anyway, as Plasma's own lock screen does.
            var secret = root.pending;
            root.hasPending = false;
            root.pending = "";
            root.send(secret);
        }
    }
    Timer {
        id: afterSuccess
        interval: 1500
        onTriggered: root.handOver()
    }
    Timer {
        id: watchdog
        interval: root.watchdogMs
        onTriggered: root.handOver()
    }

    function focusPassword() {
        if (root.active)
            password.forceActiveFocus();
    }
    Timer {
        id: refocus
        interval: 120
        onTriggered: root.focusPassword()
    }

    // Caps Lock (Plasma's keyboard indicator; nothing is shown when it is not available).
    Loader {
        id: caps
        source: "ChoutesCaps.qml"
    }
    readonly property bool capsOn: caps.item ? caps.item.locked === true : false

    // Sleep, as offered by Plasma's lock screen (kscreenlocker).
    readonly property var lockRoot: {
        var p = root.parent;
        while (p) {
            if (p.suspendToRamSupported !== undefined)
                return p;
            p = p.parent;
        }
        return null;
    }
    readonly property bool canSleep: root.lockRoot !== null && root.lockRoot.suspendToRamSupported === true
    readonly property bool canHibernate: root.lockRoot !== null && root.lockRoot.suspendToDiskSupported === true

    // --- Background: Choutes Night Lock or Choutes Day Lock, as on the login screen --------
    Rectangle {
        anchors.fill: parent
        color: root.light ? "#F5F4F9" : "#0B0A12"
    }
    Image {
        anchors.fill: parent
        source: "@SDDM@background.jpg"
        sourceSize.width: root.width
        sourceSize.height: root.height
        fillMode: Image.PreserveAspectCrop
        smooth: true
        opacity: root.light ? 0 : 1
    }
    Image {
        anchors.fill: parent
        source: "@SDDM@background-light.jpg"
        sourceSize.width: root.width
        sourceSize.height: root.height
        fillMode: Image.PreserveAspectCrop
        smooth: true
        opacity: root.light ? 1 : 0
    }

    // The background, blurred: what the glass cards show through (Login.Glass).
    Item {
        id: frostLayer
        anchors.fill: parent
        visible: false
        Image {
            anchors.fill: parent
            source: root.light ? "@SDDM@background-light-blur.jpg" : "@SDDM@background-blur.jpg"
            sourceSize.width: Math.max(1, Math.round(root.width / 2))
            sourceSize.height: Math.max(1, Math.round(root.height / 2))
            fillMode: Image.PreserveAspectCrop
            smooth: true
        }
    }

    // Clicks never reach the hidden lock screen of Plasma; they close the power list and put
    // the keyboard into the password field.
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.AllButtons
        cursorShape: Qt.ArrowCursor
        onPositionChanged: root.wake()
        onPressed: { root.wake(); powerList.close(); root.focusPassword(); }
        onWheel: function (wheel) { wheel.accepted = true; }
    }

    Item {
        id: stage
        anchors.fill: parent
        opacity: 0

        // --- Top left: the ChoutesOS logo -------------------------------------------------
        Image {
            id: brand
            x: root.side
            y: Math.round(60 * root.fit)
            height: Math.round(40 * root.fit)
            fillMode: Image.PreserveAspectFit
            sourceSize.height: height * 2
            source: root.light ? "@LOGO@choutes-horizontal.svg" : "@LOGO@choutes-horizontal-white.svg"
            smooth: true
        }

        // --- Card (left): picture, name, "Local account", password ----------------
        Item {
            id: card
            x: Math.round((root.width - width) / 2)
            y: rightSide.y + rightSide.height + (rightSide.height > 0 ? root.px(40) : root.px(52))
            width: Math.min(root.px(360), parent.width - 2 * root.side)
            height: cardColumn.implicitHeight
            transform: [ Translate { id: shakeShift }, Translate { id: cardLift; y: root.px(24) } ]
            opacity: 0

            // Glass, as on rust-glass; the rim turns red after a wrong password.
            HoverHandler { id: cardHover }
            Login.Glass {
                id: cardGlass
                visible: false
                anchors.fill: parent
                frost: frostLayer
                radius: root.px(20)
                unit: root.u
                light: root.light
                line: root.line
                hovered: cardHover.hovered
                glow: root.failed ? Qt.rgba(root.danger.r, root.danger.g, root.danger.b, 0.7) : "transparent"
            }
            Timer {
                interval: cardIn.running || shake.running ? 30 : 800
                repeat: true
                running: true
                onTriggered: cardGlass.place()
            }
            // The card rises with a spring when the screen locks.
            SequentialAnimation {
                id: cardIn
                running: true
                PauseAnimation { duration: 120 }
                ParallelAnimation {
                    NumberAnimation { target: card; property: "opacity"; to: 1; duration: 360; easing.type: Easing.OutCubic }
                    NumberAnimation { target: cardLift; property: "y"; to: 0; duration: 700; easing.type: Easing.OutBack; easing.overshoot: 1.1 }
                }
            }

            SequentialAnimation {
                id: shake
                NumberAnimation { target: shakeShift; property: "x"; to: -root.px(14); duration: 50 }
                NumberAnimation { target: shakeShift; property: "x"; to: root.px(12); duration: 70 }
                NumberAnimation { target: shakeShift; property: "x"; to: -root.px(8); duration: 60 }
                NumberAnimation { target: shakeShift; property: "x"; to: root.px(5); duration: 60 }
                NumberAnimation { target: shakeShift; property: "x"; to: 0; duration: 50 }
            }

            Column {
                id: cardColumn
                width: parent.width
                spacing: root.px(18)

                // The picture and the name.
                Column {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: root.px(12)
                    Login.Avatar {
                        id: cardAvatar
                        anchors.horizontalCenter: parent.horizontalCenter
                        size: root.px(88)
                        name: ""
                        picture: root.picture
                        accent: root.accent
                        accentLight: root.accentText
                        ringed: root.busy
                        turning: root.busy
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: Math.min(implicitWidth, card.width)
                        text: root.displayName
                        color: root.text
                        font.family: "Inter"
                        font.pixelSize: root.px(21)
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }
                }

                // Password and the arrow button.
                Item {
                    width: parent.width
                    height: root.px(48)

                    Rectangle {
                        id: field
                        anchors.left: parent.left
                        anchors.right: go.left
                        anchors.rightMargin: root.px(10)
                        height: parent.height
                        radius: height / 2
                        color: root.light ? (password.activeFocus ? "#B3FFFFFF" : "#80FFFFFF")
                                          : (password.activeFocus ? "#99201C2E" : "#66151220")
                        Login.Glass {
                            id: fieldGlass
                            anchors.fill: parent
                            z: -1
                            frost: frostLayer
                            radius: parent.radius
                            unit: root.u
                            light: root.light
                            line: "transparent"
                            tint: "transparent"
                            raised: false
                        }
                        Timer {
                            interval: 900
                            repeat: true
                            running: true
                            triggeredOnStart: true
                            onTriggered: fieldGlass.place()
                        }
                        border.width: root.failed ? 2 : 1
                        border.color: root.failed ? root.danger : password.activeFocus ? root.lineStrong : root.line
                        Behavior on border.color { ColorAnimation { duration: 160 } }
                        Behavior on color { ColorAnimation { duration: 160 } }

                        Item {
                            id: entryArea
                            anchors.left: parent.left
                            anchors.leftMargin: root.px(14)
                            anchors.right: reveal.left
                            anchors.rightMargin: root.px(4)
                            anchors.top: parent.top
                            anchors.bottom: parent.bottom
                            clip: true

                            TextInput {
                                id: password
                                objectName: "choutesPassword"
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                echoMode: reveal.shown ? TextInput.Normal : TextInput.Password
                                color: reveal.shown ? root.text : "transparent"
                                selectionColor: reveal.shown ? root.accent : "transparent"
                                selectedTextColor: "#FFFFFF"
                                cursorDelegate: Rectangle {
                                    width: 2
                                    color: root.accent
                                    opacity: reveal.shown || password.text === "" ? 1 : 0
                                }
                                font.family: "Inter"
                                font.pixelSize: root.px(15)
                                focus: true
                                // Read only (not disabled) while Plasma checks it: the keyboard stays here.
                                readOnly: root.busy
                                onTextChanged: if (text !== "") { root.failed = false; root.message = ""; }
                                onActiveFocusChanged: if (!activeFocus && root.active && powerList.kind === "") refocus.restart()
                                Keys.onPressed: function (event) { root.wake(); event.accepted = false; }
                                Keys.onReturnPressed: root.submit()
                                Keys.onEnterPressed: root.submit()
                                Keys.onEscapePressed: function (event) {
                                    if (!root.busy) password.text = "";
                                    powerList.close();
                                    event.accepted = false;
                                }
                            }
                            Row {
                                id: dots
                                visible: !reveal.shown
                                anchors.verticalCenter: parent.verticalCenter
                                x: Math.min(0, entryArea.width - implicitWidth)
                                spacing: root.px(6)
                                Repeater {
                                    model: password.text.length
                                    Rectangle {
                                        width: root.px(8)
                                        height: width
                                        radius: width / 2
                                        color: root.text
                                        NumberAnimation on scale {
                                            from: 0
                                            to: 1
                                            duration: 160
                                            easing.type: Easing.OutBack
                                            easing.overshoot: 2.2
                                        }
                                    }
                                }
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: password.text === ""
                                text: root.busy ? qsTr("Unlocking…") : qsTr("Password")
                                color: root.textFaint
                                font: password.font
                            }
                        }
                        Item {
                            id: reveal
                            property bool shown: false
                            anchors.right: parent.right
                            anchors.rightMargin: root.px(6)
                            anchors.verticalCenter: parent.verticalCenter
                            width: root.px(32)
                            height: width
                            opacity: password.text !== "" ? 1 : 0
                            visible: opacity > 0
                            Behavior on opacity { NumberAnimation { duration: 150 } }
                            Login.Glyph {
                                anchors.centerIn: parent
                                name: reveal.shown ? "eyeOff" : "eye"
                                size: root.px(17)
                                color: revealArea.containsMouse ? root.text : root.textFaint
                            }
                            MouseArea {
                                id: revealArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: { reveal.shown = !reveal.shown; root.focusPassword(); }
                            }
                        }
                    }
                    Rectangle {
                        id: go
                        anchors.right: parent.right
                        width: parent.height
                        height: width
                        radius: width / 2
                        color: goArea.pressed ? root.accentPressed : goArea.containsMouse ? root.accentHover : root.accent
                        scale: goArea.pressed ? 0.92 : 1
                        Behavior on color { ColorAnimation { duration: 120 } }
                        Behavior on scale { NumberAnimation { duration: 90 } }
                        Login.Glyph {
                            anchors.centerIn: parent
                            anchors.horizontalCenterOffset: goArea.containsMouse ? root.px(2) : 0
                            name: "arrowRight"
                            size: root.px(18)
                            lineWidth: 2.4
                            color: "#FFFFFF"
                            Behavior on anchors.horizontalCenterOffset { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                        }
                        MouseArea {
                            id: goArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: { root.focusPassword(); root.submit(); }
                        }
                    }
                }

                // Wrong password, a message of Plasma, or Caps Lock, under the password. Part
                // of the card, so it never covers the password, at any text size.
                Row {
                    id: notice
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: root.px(8)
                    readonly property string shownText: root.failed ? (root.message !== "" ? root.message : qsTr("Wrong password. Try again."))
                                                       : root.capsOn ? qsTr("Caps Lock is on") : ""
                    opacity: shownText !== "" ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 180 } }
                    Login.Glyph {
                        anchors.verticalCenter: parent.verticalCenter
                        name: "alert"
                        size: root.px(15)
                        color: root.failed ? root.danger : root.warning
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(implicitWidth, card.width - root.px(24))
                        text: notice.shownText
                        wrapMode: Text.Wrap
                        color: root.failed ? root.danger : root.warning
                        font.family: "Inter"
                        font.pixelSize: root.px(13)
                        font.weight: Font.Medium
                    }
                }
            }
        }

        // --- Clock and date, top centre -------------------------------------------------
        Column {
            id: clock
            anchors.horizontalCenter: parent.horizontalCenter
            // The clock, the weather, the music and notifications, and the picture with the
            // password stand as one group in the middle.
            y: Math.max(brand.y + brand.height + root.px(16),
                        Math.round((root.height - (height + root.px(24) + weather.height + (weather.shown ? root.px(28) : root.px(12))
                                                   + rightSide.height + (rightSide.height > 0 ? root.px(40) : root.px(52)) + card.height)) / 2))
            spacing: root.px(2)
            property date now: new Date()
            Timer {
                interval: 1000
                running: true
                repeat: true
                onTriggered: clock.now = new Date()
            }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: root.px(12)
                Text {
                    id: time
                    text: root.clockText(clock.now)
                    color: root.text
                    font.family: "Inter"
                    font.pixelSize: root.px(128)
                    font.weight: Font.Bold
                    font.letterSpacing: -root.px(3)
                }
                Text {
                    anchors.baseline: time.baseline
                    visible: root.twelveHours
                    text: root.dayPart(clock.now)
                    color: root.textMuted
                    font.family: "Inter"
                    font.pixelSize: root.px(30)
                    font.weight: Font.DemiBold
                }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: clock.now.toLocaleDateString(root.timeLocale, "dddd, d MMMM")
                color: root.textMuted
                font.family: "Inter"
                font.pixelSize: root.px(22)
            }
        }

        // --- Bottom right: larger text, network, battery, power ---------------------------
        Row {
            id: bottomRight
            anchors.right: parent.right
            anchors.rightMargin: root.edge
            anchors.bottom: parent.bottom
            anchors.bottomMargin: root.edge - Math.round(4 * root.fit)
            spacing: root.px(8)

            SquareButton {
                glyph: "accessibility"
                active: root.largeText
                tip: root.largeText ? qsTr("Normal text size") : qsTr("Larger text")
                onClicked: root.largeText = !root.largeText
            }

            // Network (plasma-nm); left out when it cannot be read.
            Loader {
                id: network
                anchors.verticalCenter: parent.verticalCenter
                source: "@SDDM@Network.qml"
                visible: false
                readonly property bool shown: status === Loader.Ready && item !== null && item.known
            }
            SquareButton {
                visible: network.shown
                glyph: network.item ? network.item.glyph : "wifi"
                tip: network.item ? network.item.tip : ""
                showsOnly: true
            }

            // Battery (Plasma power management); only on computers with a battery.
            Loader {
                id: battery
                anchors.verticalCenter: parent.verticalCenter
                source: "@SDDM@Battery.qml"
                visible: false
                readonly property bool shown: status === Loader.Ready && item !== null && item.present
            }
            SquareButton {
                visible: battery.shown
                showsOnly: true
                tip: battery.item ? battery.item.tip : ""
                Login.BatteryIcon {
                    anchors.centerIn: parent
                    size: root.px(22)
                    percent: battery.item ? battery.item.percent : 100
                    charging: battery.item ? battery.item.charging : false
                    color: root.text
                    accent: root.accent
                }
            }

            // Power: Sleep and Hibernate (what Plasma's lock screen offers).
            SquareButton {
                id: powerButton
                glyph: "power"
                tip: qsTr("Power")
                active: powerList.kind === "power"
                visible: root.canSleep || root.canHibernate
                onClicked: powerList.toggle()
            }
        }

        // --- The weather now, under the clock (Weather.qml of the login screen) -----------
        Login.Weather {
            id: weather
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: clock.bottom
            anchors.topMargin: root.px(24)
            theme: root
            frost: frostLayer
        }

        // --- Middle: the music that plays and the latest notifications --------------------
        // (ChoutesLockSide.qml; when it cannot be loaded, the middle stays empty.)
        Loader {
            id: rightSide
            x: Math.round((root.width - width) / 2)
            anchors.top: weather.bottom
            anchors.topMargin: weather.shown ? root.px(28) : root.px(12)
            width: Math.min(root.px(440), root.width - 2 * root.side)
            height: item ? item.implicitHeight : 0
            source: "ChoutesLockSide.qml"
            onLoaded: {
                item.frost = frostLayer;
                item.available = Qt.binding(function () { return root.height - clock.height - weather.height - card.height - root.px(190); });
                item.theme = root;
            }
        }

        // --- The power list, above the power button ---------------------------------------
        Rectangle {
            id: powerList
            property string kind: ""
            readonly property var entries: {
                var p = [];
                if (root.canSleep) p.push({ value: "suspend", label: qsTr("Sleep"), glyph: "moon" });
                if (root.canHibernate) p.push({ value: "hibernate", label: qsTr("Hibernate"), glyph: "power" });
                return p;
            }
            function toggle() { kind = kind === "" ? "power" : ""; }
            function close() { kind = ""; }
            function choose(entry) {
                close();
                password.text = "";
                if (entry.value === "suspend" && root.canSleep) root.lockRoot.suspendToRam();
                else if (entry.value === "hibernate" && root.canHibernate) root.lockRoot.suspendToDisk();
                root.focusPassword();
            }
            visible: kind !== "" && entries.length > 0
            z: 10
            width: root.px(240)
            height: powerColumn.implicitHeight + root.px(12)
            readonly property point at: visible ? powerButton.mapToItem(stage, 0, 0) : Qt.point(0, 0)
            x: Math.max(root.px(12), Math.min(root.width - width - root.px(12), at.x + powerButton.width - width))
            y: at.y - height - root.px(10)
            radius: root.px(14)
            color: root.popup
            border.width: 1
            border.color: root.line
            Column {
                id: powerColumn
                x: root.px(6)
                y: root.px(6)
                width: parent.width - root.px(12)
                Repeater {
                    model: powerList.entries
                    Rectangle {
                        id: choice
                        required property var modelData
                        width: powerColumn.width
                        height: root.px(40)
                        radius: root.px(10)
                        color: choiceArea.containsMouse ? root.surfaceHover : "transparent"
                        Row {
                            x: root.px(12)
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: root.px(10)
                            Login.Glyph {
                                anchors.verticalCenter: parent.verticalCenter
                                name: choice.modelData.glyph
                                size: root.px(16)
                                color: root.text
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: choice.modelData.label
                                color: root.text
                                font.family: "Inter"
                                font.pixelSize: root.px(14)
                            }
                        }
                        MouseArea {
                            id: choiceArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: powerList.choose(choice.modelData)
                        }
                    }
                }
            }
        }
    }

    // A square button of the bottom right (as on the login screen).
    component SquareButton: Rectangle {
        id: square
        property string glyph: ""
        property string tip: ""
        property bool active: false
        property bool showsOnly: false   // network and battery: only show, nothing to press
        signal clicked()
        anchors.verticalCenter: parent ? parent.verticalCenter : undefined
        width: root.px(44)
        height: width
        radius: root.px(14)
        color: active ? root.accent : squareArea.pressed && !showsOnly ? root.surfacePressed : "transparent"
        // Springs, as on rust-glass.
        scale: squareArea.pressed && !showsOnly ? 0.88 : squareArea.containsMouse && !showsOnly ? 1.06 : 1
        Behavior on color { ColorAnimation { duration: 120 } }
        Behavior on scale { SpringAnimation { spring: 6; damping: 0.32; epsilon: 0.002 } }
        Login.Glass {
            id: squareGlass
            z: -1
            anchors.fill: parent
            visible: !square.active
            frost: frostLayer
            radius: square.radius
            unit: root.u
            light: root.light
            line: root.line
            hovered: squareArea.containsMouse
            Timer { interval: 900; repeat: true; running: squareGlass.visible; onTriggered: squareGlass.place() }
        }
        Login.Glyph {
            anchors.centerIn: parent
            visible: square.glyph !== ""
            name: square.glyph !== "" ? square.glyph : "dot"
            size: root.px(19)
            color: square.active ? "#FFFFFF" : root.text
        }
        Login.Tip {
            text: square.tip
            shown: squareArea.containsMouse && powerList.kind === ""
            unit: root.u
            ink: root.text
            fill: root.popup
            edge: root.line
        }
        MouseArea {
            id: squareArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: square.showsOnly ? Qt.ArrowCursor : Qt.PointingHandCursor
            onClicked: {
                if (!square.showsOnly) square.clicked();
                root.focusPassword();
            }
        }
    }

    NumberAnimation {
        id: enter
        target: stage
        property: "opacity"
        to: 1
        duration: 450
        easing.type: Easing.OutCubic
    }

    Component.onCompleted: {
        root.focusPassword();
        root.wake();
        enter.start();
    }
}
