/*
    ChoutesOS lock screen: the same screen as the ChoutesOS login screen (SDDM theme), shown over
    the lock screen of Plasma by /usr/lib/choutes/lockscreen-build.

    - Background, clock and date (no logo, computer name, or version since pack 264), the card with the user picture,
      the greeting, the name, and the password field with its arrow button, exactly as on the
      login screen; light or dark, the accent colour, and 12 or 24 hours of the user (copied
      from Plasma by choutes-greeter-sync into @INFO@).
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
    readonly property color text: light ? "#1E1B2A" : "#F4F2FA"
    readonly property color textMuted: light ? "#4A4560" : "#CDC8DE"
    readonly property color textFaint: light ? "#77728C" : "#948EAB"
    readonly property color danger: light ? "#C42B3C" : "#FF8A99"
    readonly property color warning: light ? "#9A6200" : "#F6CC77"
    readonly property color surface: light ? "#B3FFFFFF" : "#1AFFFFFF"
    readonly property color surfaceHover: light ? "#E6FFFFFF" : "#2EFFFFFF"
    readonly property color surfacePressed: light ? "#FFFFFFFF" : "#40FFFFFF"
    readonly property color line: light ? "#261E1B2A" : "#26FFFFFF"
    readonly property color lineStrong: light ? "#401E1B2A" : "#4DFFFFFF"
    readonly property color popup: light ? "#F7FFFFFF" : "#F2161320"
    readonly property color field: light ? "#CCFFFFFF" : "#73100D18"
    readonly property color fieldFocus: light ? "#FFFFFFFF" : "#99100D18"

    readonly property real fit: Math.max(0.62, Math.min(width / 1920, height / 1080))
    property bool largeText: false
    readonly property real u: fit * (largeText ? 1.22 : 1)
    function px(n) { return Math.round(n * root.u); }
    readonly property real margin: Math.round(36 * root.fit)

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

    // --- Background: the ChoutesOS contour lines of the login screen ----------------------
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
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: root.light ? "#00F5F4F9" : "#1A0B0A12" }
            GradientStop { position: 0.65; color: root.light ? "#00F5F4F9" : "#330B0A12" }
            GradientStop { position: 1.0; color: root.light ? "#66F5F4F9" : "#990B0A12" }
        }
    }

    // Clicks never reach the hidden lock screen of Plasma; they put the keyboard into the
    // password field.
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.AllButtons
        cursorShape: Qt.ArrowCursor
        onPositionChanged: root.wake()
        onPressed: { root.wake(); root.focusPassword(); }
        onWheel: function (wheel) { wheel.accepted = true; }
    }

    Item {
        id: stage
        anchors.fill: parent
        opacity: 0

        // --- Clock and date --------------------------------------------------------------
        Column {
            id: clock
            anchors.horizontalCenter: parent.horizontalCenter
            y: Math.round(parent.height * 0.1)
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
                spacing: root.px(10)
                Text {
                    id: time
                    text: root.clockText(clock.now)
                    color: root.text
                    font.family: "Inter"
                    font.pixelSize: root.px(104)
                    font.weight: Font.Light
                    font.letterSpacing: -root.px(2)
                }
                Text {
                    anchors.baseline: time.baseline
                    visible: root.twelveHours
                    text: root.dayPart(clock.now)
                    color: root.textMuted
                    font.family: "Inter"
                    font.pixelSize: root.px(28)
                    font.weight: Font.Medium
                }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: clock.now.toLocaleDateString(root.timeLocale, "dddd, d MMMM yyyy")
                color: root.textMuted
                font.family: "Inter"
                font.pixelSize: root.px(19)
                font.letterSpacing: 0.3
            }
        }

        // --- Card --------------------------------------------------------------------------
        Item {
            id: card
            anchors.horizontalCenter: parent.horizontalCenter
            y: Math.round(clock.y + clock.height + Math.max(root.px(28), parent.height * 0.045))
            width: Math.min(root.px(430), parent.width - 2 * root.margin)
            height: cardColumn.implicitHeight + root.px(64)
            transform: Translate { id: shakeShift }

            Image { id: blurDark; source: "@SDDM@background-blur.jpg"; visible: false }
            Image { id: blurLight; source: "@SDDM@background-light-blur.jpg"; visible: false }
            Canvas {
                id: glass
                anchors.fill: parent
                readonly property string picture: root.light ? "@SDDM@background-light-blur.jpg" : "@SDDM@background-blur.jpg"
                readonly property var source: root.light ? blurLight : blurDark
                readonly property real corner: root.px(26)
                onPictureChanged: { if (isImageLoaded(picture)) requestPaint(); else loadImage(picture); }
                Component.onCompleted: loadImage(picture)
                onImageLoaded: requestPaint()
                onWidthChanged: requestPaint()
                onHeightChanged: requestPaint()
                onPaint: {
                    var c = getContext("2d");
                    c.reset();
                    c.beginPath();
                    c.roundedRect(0, 0, width, height, corner, corner);
                    c.closePath();
                    c.clip();
                    var iw = source.implicitWidth, ih = source.implicitHeight;
                    if (isImageLoaded(picture) && iw > 0 && ih > 0) {
                        var s = Math.max(root.width / iw, root.height / ih);
                        var ox = (root.width - iw * s) / 2, oy = (root.height - ih * s) / 2;
                        c.drawImage(picture, (card.x - ox) / s, (card.y - oy) / s, width / s, height / s,
                                    0, 0, width, height);
                        c.fillStyle = root.light ? "rgba(255, 255, 255, 0.55)" : "rgba(19, 17, 27, 0.55)";
                    } else {
                        c.fillStyle = root.light ? "rgba(255, 255, 255, 0.85)" : "rgba(19, 17, 27, 0.88)";
                    }
                    c.fillRect(0, 0, width, height);
                    var g = c.createLinearGradient(0, 0, 0, height);
                    g.addColorStop(0, root.light ? "rgba(255, 255, 255, 0.35)" : "rgba(255, 255, 255, 0.06)");
                    g.addColorStop(0.4, "rgba(255, 255, 255, 0.0)");
                    c.fillStyle = g;
                    c.fillRect(0, 0, width, height);
                }
                Connections {
                    target: root
                    function onLightChanged() { glass.requestPaint(); }
                    function onWidthChanged() { glass.requestPaint(); }
                    function onHeightChanged() { glass.requestPaint(); }
                }
                Connections {
                    target: card
                    function onXChanged() { glass.requestPaint(); }
                    function onYChanged() { glass.requestPaint(); }
                }
            }
            Rectangle {
                anchors.fill: parent
                radius: glass.corner
                color: "transparent"
                border.width: 1
                border.color: root.failed ? Qt.rgba(root.danger.r, root.danger.g, root.danger.b, 0.5) : root.line
                Behavior on border.color { ColorAnimation { duration: 200 } }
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
                anchors.horizontalCenter: parent.horizontalCenter
                y: root.px(32)
                width: parent.width - root.px(64)
                spacing: root.px(14)

                Avatar {
                    anchors.horizontalCenter: parent.horizontalCenter
                    size: root.px(104)
                    name: root.displayName
                    picture: root.picture
                    accent: root.accent
                    accentLight: root.accentText
                    ringed: true
                    turning: root.busy
                }

                Column {
                    width: parent.width
                    spacing: root.px(4)
                    Text {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: {
                            var h = clock.now.getHours();
                            return h < 5 ? qsTr("Good night") : h < 12 ? qsTr("Good morning")
                                 : h < 18 ? qsTr("Good afternoon") : qsTr("Good evening");
                        }
                        color: root.accentText
                        font.family: "Inter"
                        font.pixelSize: root.px(13)
                        font.weight: Font.DemiBold
                        font.letterSpacing: 1.2
                        font.capitalization: Font.AllUppercase
                    }
                    Text {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: root.displayName
                        color: root.text
                        font.family: "Inter"
                        font.pixelSize: root.px(25)
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }
                }

                // Password: each typed character appears as a dot that pops in.
                Rectangle {
                    id: field
                    width: parent.width
                    height: root.px(52)
                    radius: root.px(14)
                    color: password.activeFocus ? root.fieldFocus : root.field
                    border.width: password.activeFocus || root.failed ? 2 : 1
                    border.color: root.failed ? root.danger : password.activeFocus ? root.accent : root.line
                    Behavior on border.color { ColorAnimation { duration: 160 } }
                    Behavior on color { ColorAnimation { duration: 160 } }

                    Item {
                        id: entryArea
                        anchors.left: parent.left
                        anchors.leftMargin: root.px(18)
                        anchors.right: reveal.left
                        anchors.rightMargin: root.px(6)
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
                            font.pixelSize: root.px(16)
                            focus: true
                            // Read only (not disabled) while Plasma checks it: the keyboard stays here.
                            readOnly: root.busy
                            onTextChanged: if (text !== "") { root.failed = false; root.message = ""; }
                            onActiveFocusChanged: if (!activeFocus && root.active) refocus.restart()
                            Keys.onPressed: function (event) { root.wake(); event.accepted = false; }
                            Keys.onReturnPressed: root.submit()
                            Keys.onEnterPressed: root.submit()
                            Keys.onEscapePressed: function (event) {
                                if (!root.busy) password.text = "";
                                event.accepted = false;
                            }
                        }
                        Row {
                            id: dots
                            visible: !reveal.shown
                            anchors.verticalCenter: parent.verticalCenter
                            x: Math.min(0, entryArea.width - implicitWidth)
                            spacing: root.px(7)
                            Repeater {
                                model: password.text.length
                                Rectangle {
                                    width: root.px(9)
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
                        anchors.right: go.left
                        anchors.rightMargin: root.px(4)
                        anchors.verticalCenter: parent.verticalCenter
                        width: root.px(34)
                        height: width
                        opacity: password.text !== "" ? 1 : 0
                        visible: opacity > 0
                        Behavior on opacity { NumberAnimation { duration: 150 } }
                        Glyph {
                            anchors.centerIn: parent
                            name: reveal.shown ? "eyeOff" : "eye"
                            size: root.px(18)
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
                    Rectangle {
                        id: go
                        anchors.right: parent.right
                        anchors.rightMargin: root.px(6)
                        anchors.verticalCenter: parent.verticalCenter
                        width: root.px(40)
                        height: width
                        radius: root.px(11)
                        color: goArea.pressed ? root.accentPressed : goArea.containsMouse ? root.accentHover : root.accent
                        scale: goArea.pressed ? 0.92 : 1
                        Behavior on color { ColorAnimation { duration: 120 } }
                        Behavior on scale { NumberAnimation { duration: 90 } }
                        Glyph {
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

                // Wrong password, a message of Plasma, or Caps Lock.
                Item {
                    id: notice
                    width: parent.width
                    height: root.px(20)
                    readonly property string shownText: root.failed ? (root.message !== "" ? root.message : qsTr("Wrong password. Try again."))
                                                       : root.capsOn ? qsTr("Caps Lock is on") : ""
                    opacity: shownText !== "" ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 180 } }
                    Row {
                        anchors.centerIn: parent
                        spacing: root.px(8)
                        Glyph {
                            anchors.verticalCenter: parent.verticalCenter
                            name: "alert"
                            size: root.px(15)
                            color: root.failed ? root.danger : root.warning
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: notice.shownText
                            color: root.failed ? root.danger : root.warning
                            font.family: "Inter"
                            font.pixelSize: root.px(13)
                            font.weight: Font.Medium
                        }
                    }
                }
            }
        }

        // --- Bottom right: larger text and Sleep ----------------------------------------
        Row {
            anchors.right: parent.right
            anchors.rightMargin: root.margin
            anchors.bottom: parent.bottom
            anchors.bottomMargin: root.margin
            spacing: root.px(8)

            Repeater {
                model: [
                    { action: "text", glyph: "accessibility" },
                    { action: "suspend", glyph: "moon" }
                ]
                Rectangle {
                    id: button
                    required property var modelData
                    readonly property string action: modelData.action
                    readonly property bool lit: action === "text" && root.largeText
                    visible: action === "suspend" ? root.canSleep : true
                    width: root.px(44)
                    height: width
                    radius: width / 2
                    color: lit ? root.accent
                         : buttonArea.pressed ? root.surfacePressed : buttonArea.containsMouse ? root.surfaceHover : root.surface
                    border.width: 1
                    border.color: lit ? root.accent : buttonArea.containsMouse ? root.lineStrong : root.line
                    scale: buttonArea.pressed ? 0.92 : 1
                    Behavior on color { ColorAnimation { duration: 120 } }
                    Behavior on scale { NumberAnimation { duration: 90 } }
                    Glyph {
                        anchors.centerIn: parent
                        name: button.modelData.glyph
                        size: root.px(19)
                        color: button.lit ? "#FFFFFF" : root.text
                    }
                    Tip {
                        text: button.action === "text" ? (root.largeText ? qsTr("Normal text size") : qsTr("Larger text")) : qsTr("Sleep")
                        shown: buttonArea.containsMouse
                        unit: root.u
                        ink: root.text
                        fill: root.popup
                        edge: root.line
                    }
                    MouseArea {
                        id: buttonArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (button.action === "text") {
                                root.largeText = !root.largeText;
                            } else if (root.canSleep) {
                                password.text = "";
                                root.lockRoot.suspendToRam();
                            }
                            root.focusPassword();
                        }
                    }
                }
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

    // --- Parts (as on the login screen) ---------------------------------------------------
    component Glyph: Item {
        id: glyph
        property string name: "dot"
        property color color: "#FFFFFF"
        property real size: 24
        property real lineWidth: 2
        width: size
        height: size
        readonly property var paths: ({
            "dot": "M 12 12 L 12.01 12",
            "moon": "M 12 3 A 6 6 0 0 0 21 12 A 9 9 0 1 1 12 3 Z",
            "arrowRight": "M 5 12 L 19 12 M 12 5 L 19 12 L 12 19",
            "alert": "M 10.29 3.86 L 1.82 18 A 2 2 0 0 0 3.53 21 L 20.47 21 A 2 2 0 0 0 22.18 18 L 13.71 3.86 A 2 2 0 0 0 10.29 3.86 Z M 12 9 L 12 13 M 12 17 L 12.01 17",
            "eye": "M 2 12 C 4.5 7 8 5 12 5 C 16 5 19.5 7 22 12 C 19.5 17 16 19 12 19 C 8 19 4.5 17 2 12 Z M 12 9 A 3 3 0 1 0 12 15 A 3 3 0 1 0 12 9 Z",
            "eyeOff": "M 2 12 C 4.5 7 8 5 12 5 C 16 5 19.5 7 22 12 C 19.5 17 16 19 12 19 C 8 19 4.5 17 2 12 Z M 12 9 A 3 3 0 1 0 12 15 A 3 3 0 1 0 12 9 Z M 3 3 L 21 21",
            "accessibility": "M 16 3 A 1 1 0 1 0 16 5 A 1 1 0 1 0 16 3 Z M 18 19 L 19 12 L 13 13 M 5 8 L 8 5 L 13.5 8 L 11.14 11.5 M 4.24 14.5 A 5 5 0 0 0 11.12 20.5 M 13.76 17.5 A 5 5 0 0 0 6.88 11.5",
            "user": "M 20 21 L 20 19 A 4 4 0 0 0 16 15 L 8 15 A 4 4 0 0 0 4 19 L 4 21 M 12 3 A 4 4 0 1 0 12 11 A 4 4 0 1 0 12 3 Z"
        })
        Shape {
            width: 24
            height: 24
            scale: glyph.size / 24
            transformOrigin: Item.TopLeft
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: glyph.color
                strokeWidth: glyph.lineWidth
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin
                PathSvg { path: glyph.paths[glyph.name] !== undefined ? glyph.paths[glyph.name] : glyph.paths["dot"] }
            }
        }
    }

    component Tip: Rectangle {
        id: tip
        property string text
        property bool shown: false
        property real unit: 1
        property color ink: "#F4F2FA"
        property color fill: "#F2161320"
        property color edge: "#26FFFFFF"
        anchors.horizontalCenter: parent ? parent.horizontalCenter : undefined
        y: tip.shown ? -height - Math.round(10 * tip.unit) : -height - Math.round(4 * tip.unit)
        width: tipLabel.implicitWidth + Math.round(20 * tip.unit)
        height: Math.round(28 * tip.unit)
        radius: Math.round(8 * tip.unit)
        color: tip.fill
        border.width: 1
        border.color: tip.edge
        opacity: tip.shown && tip.text !== "" ? 1 : 0
        visible: opacity > 0
        z: 20
        Behavior on opacity { NumberAnimation { duration: 140 } }
        Behavior on y { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
        Text {
            id: tipLabel
            anchors.centerIn: parent
            text: tip.text
            color: tip.ink
            font.family: "Inter"
            font.pixelSize: Math.max(9, Math.round(12 * tip.unit))
            font.weight: Font.Medium
        }
    }

    component Avatar: Item {
        id: avatar
        property string name
        property string picture
        property real size: 48
        property bool ringed: false
        property bool turning: false
        property color accent: "#9660F8"
        property color accentLight: "#C4ABFF"
        width: size
        height: size

        Shape {
            anchors.fill: parent
            visible: avatar.ringed
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: "transparent"
                strokeWidth: -1
                fillRule: ShapePath.OddEvenFill
                fillGradient: ConicalGradient {
                    centerX: avatar.size / 2
                    centerY: avatar.size / 2
                    angle: 90
                    GradientStop { position: 0.0; color: avatar.accentLight }
                    GradientStop { position: 0.35; color: avatar.accent }
                    GradientStop { position: 0.7; color: Qt.darker(avatar.accent, 1.8) }
                    GradientStop { position: 1.0; color: avatar.accentLight }
                }
                PathAngleArc {
                    centerX: avatar.size / 2
                    centerY: avatar.size / 2
                    radiusX: avatar.size / 2
                    radiusY: avatar.size / 2
                    startAngle: 0
                    sweepAngle: 360
                }
                PathAngleArc {
                    centerX: avatar.size / 2
                    centerY: avatar.size / 2
                    radiusX: avatar.size / 2 - Math.max(2, avatar.size * 0.035)
                    radiusY: avatar.size / 2 - Math.max(2, avatar.size * 0.035)
                    startAngle: 0
                    sweepAngle: 360
                    moveToStart: true
                }
            }
            RotationAnimator on rotation {
                from: 0
                to: 360
                duration: 1200
                loops: Animation.Infinite
                running: avatar.turning
            }
        }
        Rectangle {
            id: disc
            anchors.fill: parent
            anchors.margins: avatar.ringed ? Math.round(avatar.size * 0.07) : 0
            radius: width / 2
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.lighter(avatar.accent, 1.12) }
                GradientStop { position: 1.0; color: Qt.darker(avatar.accent, 1.6) }
            }
        }
        Glyph {
            anchors.centerIn: disc
            visible: avatar.name === ""
            name: "user"
            size: disc.width * 0.46
            color: "#FFFFFF"
        }
        Text {
            anchors.centerIn: disc
            visible: avatar.name !== "" && !face.loaded
            text: avatar.name.charAt(0).toUpperCase()
            color: "#FFFFFF"
            font.family: "Inter"
            font.pixelSize: Math.max(8, Math.round(disc.width * 0.42))
            font.weight: Font.DemiBold
        }
        Canvas {
            id: face
            anchors.fill: disc
            readonly property string source: {
                var p = avatar.picture;
                if (!p || p.indexOf("/usr/share/sddm/faces/") === 0 || p.indexOf("file:///usr/share/sddm/faces/") === 0) return "";
                return p.indexOf("file://") === 0 ? p : "file://" + p;
            }
            property bool loaded: false
            function show() {
                loaded = false;
                if (source === "") { requestPaint(); return; }
                if (isImageLoaded(source)) { loaded = !isImageError(source); requestPaint(); }
                else loadImage(source);
            }
            onSourceChanged: show()
            onWidthChanged: requestPaint()
            Component.onCompleted: show()
            onImageLoaded: {
                loaded = source !== "" && isImageLoaded(source) && !isImageError(source);
                requestPaint();
            }
            onPaint: {
                var c = getContext("2d");
                c.reset();
                if (!loaded) return;
                c.save();
                c.beginPath();
                c.arc(width / 2, height / 2, width / 2, 0, Math.PI * 2);
                c.closePath();
                c.clip();
                c.drawImage(source, 0, 0, width, height);
                c.restore();
            }
        }
    }
}
