/*
    ChoutesOS login screen (SDDM greeter theme, Qt 6).

    - Follows each user's own Plasma settings, copied by ChoutesOS into theme.conf.user:
      light or dark (scheme_USER), accent colour (accent_USER), and 12 or 24 hours (clock_USER).
    - Clock and date, a login card with the user picture, password, Caps Lock and
      wrong-password warnings.
    - Bottom left: the accounts of this computer, as on Windows, and "Other user" to type a
      user name.
    - Bottom right: session, keyboard layout (click to change), larger text, Sleep, Restart,
      and Shut Down; Restart and Shut Down ask first ("Are you sure?").
    - No logo, no computer name, and no version (pack 264): only the clock above the card.
    - Every size follows the screen size (from 1024x600 to 4K and portrait screens).
    - The background does not move. Animations only answer what the user does: buttons,
      typing the password (each dot appears), checking the password, a wrong password.
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import QtQuick.Shapes

Rectangle {
    id: root
    width: 1920
    height: 1080
    color: root.light ? "#F5F4F9" : "#0B0A12"

    function setting(key, fallback) {
        var value = "";
        if (typeof config !== "undefined" && config) {
            if (typeof config.stringValue === "function")
                value = config.stringValue(key);
            else if (config[key] !== undefined)
                value = config[key];
        }
        return value ? String(value) : fallback;
    }

    // --- Accounts and sessions ------------------------------------------------------------
    property int userIndex: userModel.lastIndex >= 0 ? userModel.lastIndex : 0
    property int sessionIndex: sessionModel.lastIndex >= 0 ? sessionModel.lastIndex : 0
    property bool otherUser: users.count === 0
    readonly property var currentUser: !otherUser && users.count > 0 && userIndex < users.count ? users.itemAt(userIndex) : null
    readonly property string userName: otherUser ? typedName.text.trim() : (currentUser ? currentUser.userName : "")
    readonly property string sessionName: sessions.count > 0 && sessionIndex < sessions.count && sessions.itemAt(sessionIndex)
                                          ? sessions.itemAt(sessionIndex).sessionName : ""
    property bool failed: false
    property bool busy: false
    property bool largeText: false

    // --- Settings of the chosen user ------------------------------------------------------
    // The key of the chosen user, or the defaults of this computer (the first user).
    function userSetting(key, fallback) {
        var own = root.otherUser || root.userName === "" ? "" : root.setting(key + "_" + root.userName, "");
        return own !== "" ? own : root.setting(key, fallback);
    }
    readonly property bool light: userSetting("scheme", "dark") === "light"
    readonly property color accent: {
        var a = userSetting("accent", "#9660F8");
        return /^#[0-9A-Fa-f]{6}$/.test(a) ? a : "#9660F8";
    }
    // The time format of Plasma for the chosen user (locale_USER: LC_TIME of Region &
    // Language, written by choutes-greeter-sync), so that AM/PM is written as in Plasma
    // (for example PG and PTG in Bahasa Melayu).
    readonly property var timeLocale: {
        var name = userSetting("locale", "");
        return /^[A-Za-z]{2,3}(_[A-Za-z]{2})?([.@][A-Za-z0-9_.@-]+)?$/.test(name) ? Qt.locale(name.split(".")[0].split("@")[0]) : Qt.locale();
    }
    readonly property bool twelveHours: {
        var own = userSetting("clock", "");
        if (own === "12") return true;
        if (own === "24") return false;
        var f = root.timeLocale.timeFormat(Locale.ShortFormat);
        return f.indexOf("AP") >= 0 || f.indexOf("ap") >= 0 || f.indexOf("A") >= 0 || f.indexOf("a") >= 0;
    }
    // 12 hours: 6:38 (and PTG beside it); 24 hours: 18:38. Qt.formatTime gives 0 to 23 for
    // "h" when the same format has no AP, so the hour is worked out here.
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

    // --- Colours (ChoutesOS Dark or Light, with the accent of the user) --------------------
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
    Behavior on color { ColorAnimation { duration: 250 } }

    // Every size: u pixels for each pixel of a 1920x1080 design; larger with "Larger text".
    readonly property real fit: Math.max(0.62, Math.min(width / 1920, height / 1080))
    readonly property real u: fit * (largeText ? 1.22 : 1)
    function px(n) { return Math.round(n * root.u); }
    readonly property real margin: Math.round(36 * root.fit)

    function login() {
        if (root.busy)
            return;
        if (root.userName === "") {
            typedName.forceActiveFocus();
            return;
        }
        root.busy = true;
        root.failed = false;
        sddm.login(root.userName, password.text, root.sessionIndex);
    }

    function chooseUser(index) {
        root.otherUser = index < 0;
        if (index >= 0)
            root.userIndex = index;
        root.failed = false;
        password.text = "";
        popups.close();
        if (root.otherUser) typedName.forceActiveFocus(); else password.forceActiveFocus();
    }

    Repeater {
        id: users
        model: userModel
        Item {
            required property string name
            required property string realName
            required property string icon
            readonly property string userName: name
            readonly property string displayName: realName !== "" ? realName : name
            // Only a picture the user chose (System Settings > Users); otherwise the first
            // letter of the name, as on the lock screen (face_USER, from choutes-greeter-sync).
            readonly property string picture: root.setting("face_" + name, "") === "custom" ? icon : ""
        }
    }
    Repeater {
        id: sessions
        model: sessionModel
        Item {
            required property string name
            readonly property string sessionName: name
        }
    }

    Connections {
        target: sddm
        function onLoginFailed() {
            root.busy = false;
            root.failed = true;
            password.text = "";
            password.forceActiveFocus();
            shake.restart();
        }
        function onLoginSucceeded() {
            leave.start();
        }
    }

    // --- Background: the ChoutesOS contour lines, dark or light; never moves --------------
    readonly property string background: setting("background", "background.jpg")
    readonly property bool ownBackground: background === "background.jpg"
    Image {
        id: darkBackground
        anchors.fill: parent
        source: root.ownBackground ? "background.jpg" : root.background
        sourceSize.width: root.width
        sourceSize.height: root.height
        fillMode: Image.PreserveAspectCrop
        smooth: true
        opacity: root.ownBackground && root.light ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: 300 } }
    }
    Image {
        id: lightBackground
        anchors.fill: parent
        visible: root.ownBackground
        source: root.ownBackground ? "background-light.jpg" : ""
        sourceSize.width: root.width
        sourceSize.height: root.height
        fillMode: Image.PreserveAspectCrop
        smooth: true
        opacity: root.light ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 300 } }
    }
    // Keeps text readable at the bottom.
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: root.light ? "#00F5F4F9" : "#1A0B0A12" }
            GradientStop { position: 0.65; color: root.light ? "#00F5F4F9" : "#330B0A12" }
            GradientStop { position: 1.0; color: root.light ? "#66F5F4F9" : "#990B0A12" }
        }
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

        // --- Login card ------------------------------------------------------------------
        Item {
            id: loginCard
            anchors.horizontalCenter: parent.horizontalCenter
            y: Math.round(clock.y + clock.height + Math.max(root.px(28), parent.height * 0.045))
            width: Math.min(root.px(430), parent.width - 2 * root.margin)
            height: cardColumn.implicitHeight + root.px(64)
            transform: Translate { id: shakeShift }

            // Frosted glass: the blurred background behind the card, cut to its corners.
            Image { id: blurDark; source: "background-blur.jpg"; visible: false }
            Image { id: blurLight; source: "background-light-blur.jpg"; visible: false }
            Canvas {
                id: glass
                anchors.fill: parent
                readonly property string picture: Qt.resolvedUrl(root.light ? "background-light-blur.jpg" : "background-blur.jpg")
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
                    if (root.ownBackground && isImageLoaded(picture) && iw > 0 && ih > 0) {
                        var s = Math.max(root.width / iw, root.height / ih);
                        var ox = (root.width - iw * s) / 2, oy = (root.height - ih * s) / 2;
                        c.drawImage(picture, (loginCard.x - ox) / s, (loginCard.y - oy) / s, width / s, height / s,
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
                    target: loginCard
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

                // User picture with a ring in the accent colour; it turns while the
                // password is checked.
                Avatar {
                    anchors.horizontalCenter: parent.horizontalCenter
                    size: root.px(104)
                    name: root.currentUser ? root.currentUser.displayName : ""
                    picture: root.currentUser ? root.currentUser.picture : ""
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
                        text: root.otherUser ? qsTr("Other user") : root.currentUser ? root.currentUser.displayName : ""
                        color: root.text
                        font.family: "Inter"
                        font.pixelSize: root.px(25)
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }
                }

                // User name, only for "Other user".
                Rectangle {
                    width: parent.width
                    height: root.otherUser ? root.px(50) : 0
                    visible: root.otherUser
                    radius: root.px(14)
                    color: typedName.activeFocus ? root.fieldFocus : root.field
                    border.width: typedName.activeFocus ? 2 : 1
                    border.color: typedName.activeFocus ? root.accent : root.line
                    Behavior on border.color { ColorAnimation { duration: 160 } }
                    TextInput {
                        id: typedName
                        anchors.left: parent.left
                        anchors.leftMargin: root.px(18)
                        anchors.right: parent.right
                        anchors.rightMargin: root.px(18)
                        anchors.verticalCenter: parent.verticalCenter
                        color: root.text
                        selectionColor: root.accent
                        selectedTextColor: "#FFFFFF"
                        font.family: "Inter"
                        font.pixelSize: root.px(16)
                        clip: true
                        enabled: !root.busy
                        KeyNavigation.tab: password
                        Keys.onReturnPressed: password.forceActiveFocus()
                        Keys.onEnterPressed: password.forceActiveFocus()
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: typedName.text === ""
                            text: qsTr("User name")
                            color: root.textFaint
                            font: typedName.font
                        }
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
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            echoMode: reveal.shown ? TextInput.Normal : TextInput.Password
                            // While hidden, the dots below are shown instead of the text.
                            color: reveal.shown ? root.text : "transparent"
                            selectionColor: reveal.shown ? root.accent : "transparent"
                            selectedTextColor: "#FFFFFF"
                            // The cursor only where letters are shown (not over the dots).
                            cursorDelegate: Rectangle {
                                width: 2
                                color: root.accent
                                opacity: reveal.shown || password.text === "" ? 1 : 0
                            }
                            font.family: "Inter"
                            font.pixelSize: root.px(16)
                            focus: true
                            enabled: !root.busy
                            onTextChanged: if (text !== "") root.failed = false
                            Keys.onReturnPressed: root.login()
                            Keys.onEnterPressed: root.login()
                            Keys.onEscapePressed: text = ""
                        }
                        Row {
                            id: dots
                            visible: !reveal.shown
                            anchors.verticalCenter: parent.verticalCenter
                            // Keeps the newest dots in view when the password is long.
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
                            text: root.busy ? qsTr("Signing in…") : qsTr("Password")
                            color: root.textFaint
                            font: password.font
                        }
                    }
                    // Show or hide the password.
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
                            onClicked: { reveal.shown = !reveal.shown; password.forceActiveFocus(); }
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
                            onClicked: root.login()
                        }
                    }
                }

                // Wrong password or Caps Lock.
                Item {
                    width: parent.width
                    height: root.px(20)
                    readonly property bool capsOn: typeof keyboard !== "undefined" && keyboard && keyboard.capsLock
                    opacity: root.failed || capsOn ? 1 : 0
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
                            text: root.failed ? qsTr("Wrong password. Try again.") : qsTr("Caps Lock is on")
                            color: root.failed ? root.danger : root.warning
                            font.family: "Inter"
                            font.pixelSize: root.px(13)
                            font.weight: Font.Medium
                        }
                    }
                }
            }
        }

        // --- Bottom left: accounts, as on Windows ----------------------------------------
        Column {
            id: accountList
            x: root.margin
            anchors.bottom: parent.bottom
            anchors.bottomMargin: root.margin
            width: Math.min(root.px(270), (parent.width - loginCard.width) / 2 - root.margin - root.px(16))
            spacing: root.px(4)
            visible: width > root.px(150)

            Repeater {
                // At most six accounts are listed; others can be typed with "Other user",
                // the last row.
                model: Math.min(users.count, 6) + 1
                Rectangle {
                    id: accountRow
                    required property int index
                    readonly property bool other: index === Math.min(users.count, 6)
                    readonly property var account: other ? null : users.itemAt(index)
                    readonly property bool chosen: other ? root.otherUser : (!root.otherUser && index === root.userIndex)
                    width: accountList.width
                    height: root.px(52)
                    radius: root.px(12)
                    color: chosen ? root.surfaceHover : rowArea.containsMouse ? root.surface : "transparent"
                    border.width: chosen ? 1 : 0
                    border.color: root.line
                    Behavior on color { ColorAnimation { duration: 140 } }
                    Avatar {
                        id: rowAvatar
                        x: root.px(8)
                        anchors.verticalCenter: parent.verticalCenter
                        size: root.px(36)
                        name: accountRow.account ? accountRow.account.displayName : ""
                        picture: accountRow.account ? accountRow.account.picture : ""
                        accent: root.accent
                        accentLight: root.accentText
                    }
                    Text {
                        anchors.left: rowAvatar.right
                        anchors.leftMargin: root.px(12)
                        anchors.right: parent.right
                        anchors.rightMargin: root.px(10)
                        anchors.verticalCenter: parent.verticalCenter
                        text: accountRow.other ? qsTr("Other user") : accountRow.account ? accountRow.account.displayName : ""
                        color: accountRow.chosen ? root.text : root.textMuted
                        font.family: "Inter"
                        font.pixelSize: root.px(14)
                        font.weight: accountRow.chosen ? Font.DemiBold : Font.Normal
                        elide: Text.ElideRight
                    }
                    MouseArea {
                        id: rowArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.chooseUser(accountRow.other ? -1 : accountRow.index)
                    }
                }
            }
        }

        // --- Bottom right: session, keyboard, larger text, power -------------------------
        readonly property var layouts: typeof keyboard !== "undefined" && keyboard && keyboard.layouts ? keyboard.layouts : []
        readonly property string layoutName: {
            if (stage.layouts.length < 1) return "";
            var layout = stage.layouts[keyboard.currentLayout];
            return layout && layout.shortName ? String(layout.shortName).toUpperCase() : "";
        }
        Row {
            id: bottomRight
            anchors.right: parent.right
            anchors.rightMargin: root.margin
            anchors.bottom: parent.bottom
            anchors.bottomMargin: root.margin
            spacing: root.px(8)

            // Pills that open a list: session and keyboard layout.
            Repeater {
                model: [
                    { kind: "sessions", glyph: "monitor", tip: qsTr("Session") },
                    { kind: "layouts", glyph: "keyboard", tip: qsTr("Keyboard layout") }
                ]
                Rectangle {
                    id: pill
                    required property var modelData
                    readonly property string label: modelData.kind === "sessions" ? root.sessionName : stage.layoutName
                    readonly property bool opens: modelData.kind === "sessions" ? sessions.count > 1 : stage.layouts.length > 1
                    anchors.verticalCenter: parent.verticalCenter
                    visible: label !== ""
                    width: pillRow.implicitWidth + root.px(28)
                    height: root.px(40)
                    radius: height / 2
                    color: pillArea.pressed ? root.surfacePressed : pillArea.containsMouse ? root.surfaceHover : root.surface
                    border.width: 1
                    border.color: pillArea.containsMouse ? root.lineStrong : root.line
                    scale: pillArea.pressed ? 0.96 : 1
                    Behavior on color { ColorAnimation { duration: 120 } }
                    Behavior on scale { NumberAnimation { duration: 90 } }
                    Row {
                        id: pillRow
                        anchors.centerIn: parent
                        spacing: root.px(8)
                        Glyph { anchors.verticalCenter: parent.verticalCenter; name: pill.modelData.glyph; size: root.px(16); color: root.textMuted }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: pill.label
                            color: root.textMuted
                            font.family: "Inter"
                            font.pixelSize: root.px(13)
                            font.weight: Font.Medium
                        }
                        Glyph { anchors.verticalCenter: parent.verticalCenter; name: "chevronDown"; size: root.px(13); color: root.textMuted; visible: pill.opens }
                    }
                    Tip {
                        text: pill.modelData.tip
                        shown: pillArea.containsMouse && popups.kind === ""
                        unit: root.u
                        ink: root.text
                        fill: root.popup
                        edge: root.line
                    }
                    MouseArea {
                        id: pillArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: pill.opens ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: if (pill.opens) popups.toggle(pill.modelData.kind, pill)
                    }
                }
            }

            // Round buttons: larger text, then Sleep, Restart, Shut Down.
            Repeater {
                model: [
                    { action: "text", glyph: "accessibility" },
                    { action: "suspend", glyph: "moon" },
                    { action: "reboot", glyph: "restart" },
                    { action: "powerOff", glyph: "power" }
                ]
                Rectangle {
                    id: button
                    required property var modelData
                    readonly property string action: modelData.action
                    readonly property bool active: action === "text" && root.largeText
                    anchors.verticalCenter: parent.verticalCenter
                    visible: action === "suspend" ? sddm.canSuspend : action === "reboot" ? sddm.canReboot
                           : action === "powerOff" ? sddm.canPowerOff : true
                    width: root.px(44)
                    height: width
                    radius: width / 2
                    color: active ? root.accent
                         : buttonArea.pressed ? root.surfacePressed : buttonArea.containsMouse ? root.surfaceHover : root.surface
                    border.width: 1
                    border.color: active ? root.accent : buttonArea.containsMouse ? root.lineStrong : root.line
                    scale: buttonArea.pressed ? 0.92 : 1
                    Behavior on color { ColorAnimation { duration: 120 } }
                    Behavior on scale { NumberAnimation { duration: 90 } }
                    Glyph {
                        anchors.centerIn: parent
                        name: button.modelData.glyph
                        size: root.px(19)
                        color: button.active ? "#FFFFFF" : root.text
                    }
                    Tip {
                        text: button.action === "text" ? (root.largeText ? qsTr("Normal text size") : qsTr("Larger text"))
                            : button.action === "suspend" ? qsTr("Sleep")
                            : button.action === "reboot" ? qsTr("Restart") : qsTr("Shut Down")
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
                            if (button.action === "text") root.largeText = !root.largeText;
                            else if (button.action === "suspend") sddm.suspend();
                            else confirm.ask(button.action);
                        }
                    }
                }
            }
        }

        // --- Lists that open above the session and keyboard buttons ----------------------
        Rectangle {
            id: popups
            property string kind: ""
            property Item anchorItem: null
            function toggle(what, item) {
                if (kind === what) { close(); return; }
                kind = what;
                anchorItem = item;
            }
            function close() { kind = ""; }
            visible: kind !== ""
            z: 10
            width: root.px(280)
            height: popupColumn.implicitHeight + root.px(12)
            x: anchorItem ? Math.max(root.margin, Math.min(root.width - width - root.margin,
                            anchorItem.mapToItem(stage, 0, 0).x + anchorItem.width - width)) : 0
            y: bottomRight.y - height - root.px(10)
            radius: root.px(14)
            color: root.popup
            border.width: 1
            border.color: root.line
            Column {
                id: popupColumn
                x: root.px(6)
                y: root.px(6)
                width: parent.width - root.px(12)
                Repeater {
                    model: popups.kind === "sessions" ? sessions.count
                         : popups.kind === "layouts" ? stage.layouts.length : 0
                    Rectangle {
                        id: choice
                        required property int index
                        readonly property bool current: popups.kind === "sessions" ? index === root.sessionIndex
                                                        : index === keyboard.currentLayout
                        width: popupColumn.width
                        height: root.px(38)
                        radius: root.px(10)
                        color: current ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.22)
                             : choiceArea.containsMouse ? root.surface : "transparent"
                        Text {
                            x: root.px(12)
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - root.px(24)
                            text: {
                                if (popups.kind === "sessions")
                                    return sessions.itemAt(choice.index) ? sessions.itemAt(choice.index).sessionName : "";
                                var l = stage.layouts[choice.index];
                                return l ? (l.longName ? l.longName : String(l.shortName).toUpperCase()) : "";
                            }
                            color: root.text
                            font.family: "Inter"
                            font.pixelSize: root.px(13)
                            elide: Text.ElideRight
                        }
                        MouseArea {
                            id: choiceArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (popups.kind === "sessions")
                                    root.sessionIndex = choice.index;
                                else
                                    keyboard.currentLayout = choice.index;
                                popups.close();
                                password.forceActiveFocus();
                            }
                        }
                    }
                }
            }
        }
        // --- "Are you sure?" before Restart and Shut Down (pack 264) ------------------------
        Item {
            id: confirm
            objectName: "confirmDialog"
            property string action: ""
            function ask(what) {
                popups.close();
                action = what;
                confirmCard.forceActiveFocus();
            }
            function cancel() {
                action = "";
                if (root.otherUser && typedName.text === "") typedName.forceActiveFocus(); else password.forceActiveFocus();
            }
            function accept() {
                var what = action;
                action = "";
                if (what === "reboot") sddm.reboot(); else if (what === "powerOff") sddm.powerOff();
            }
            anchors.fill: parent
            z: 20
            visible: opacity > 0
            opacity: action !== "" ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 160 } }
            Rectangle {
                anchors.fill: parent
                color: root.light ? "#66F5F4F9" : "#990B0A12"
            }
            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                onClicked: confirm.cancel()
            }
            Rectangle {
                id: confirmCard
                anchors.centerIn: parent
                width: Math.min(root.px(420), parent.width - root.margin * 2)
                height: confirmColumn.implicitHeight + root.px(48)
                radius: root.px(20)
                color: root.popup
                border.width: 1
                border.color: root.line
                scale: confirm.action !== "" ? 1 : 0.96
                Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                focus: confirm.action !== ""
                Keys.onEscapePressed: confirm.cancel()
                Keys.onReturnPressed: confirm.accept()
                Keys.onEnterPressed: confirm.accept()
                MouseArea { anchors.fill: parent }
                Column {
                    id: confirmColumn
                    x: root.px(24)
                    y: root.px(24)
                    width: parent.width - root.px(48)
                    spacing: root.px(8)
                    Text {
                        width: parent.width
                        text: confirm.action === "reboot" ? qsTr("Restart the computer?") : qsTr("Shut down the computer?")
                        color: root.text
                        font.family: "Inter"
                        font.pixelSize: root.px(19)
                        font.weight: Font.DemiBold
                        wrapMode: Text.WordWrap
                    }
                    Text {
                        width: parent.width
                        text: qsTr("Are you sure? Work that is not saved in other accounts is lost.")
                        color: root.textMuted
                        font.family: "Inter"
                        font.pixelSize: root.px(13)
                        wrapMode: Text.WordWrap
                    }
                    Item { width: 1; height: root.px(12) }
                    Row {
                        anchors.right: parent.right
                        spacing: root.px(10)
                        Repeater {
                            model: ["cancel", "accept"]
                            Rectangle {
                                id: answer
                                required property string modelData
                                readonly property bool main: modelData === "accept"
                                width: Math.max(root.px(104), answerText.implicitWidth + root.px(32))
                                height: root.px(40)
                                radius: height / 2
                                color: main ? (answerArea.pressed ? root.accentPressed : answerArea.containsMouse ? root.accentHover : root.accent)
                                     : (answerArea.pressed ? root.surfacePressed : answerArea.containsMouse ? root.surfaceHover : root.surface)
                                border.width: main ? 0 : 1
                                border.color: root.line
                                Text {
                                    id: answerText
                                    anchors.centerIn: parent
                                    text: !answer.main ? qsTr("Cancel")
                                        : confirm.action === "reboot" ? qsTr("Restart") : qsTr("Shut Down")
                                    color: answer.main ? "#FFFFFF" : root.text
                                    font.family: "Inter"
                                    font.pixelSize: root.px(14)
                                    font.weight: Font.Medium
                                }
                                MouseArea {
                                    id: answerArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: answer.main ? confirm.accept() : confirm.cancel()
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // The screen appears with a short fade; nothing moves afterwards on its own.
    NumberAnimation {
        id: enter
        target: stage
        property: "opacity"
        to: 1
        duration: 450
        easing.type: Easing.OutCubic
    }

    // The session starts: the screen fades to black.
    ParallelAnimation {
        id: leave
        NumberAnimation { target: stage; property: "opacity"; to: 0; duration: 300 }
        NumberAnimation { target: curtain; property: "opacity"; to: 1; duration: 450 }
    }
    Rectangle {
        id: curtain
        anchors.fill: parent
        color: "#000000"
        opacity: 0
    }

    // A click outside a list closes it.
    MouseArea {
        anchors.fill: parent
        z: -1
        onClicked: {
            popups.close();
            if (root.otherUser && typedName.text === "") typedName.forceActiveFocus(); else password.forceActiveFocus();
        }
    }

    Component.onCompleted: {
        if (root.otherUser) typedName.forceActiveFocus(); else password.forceActiveFocus();
        enter.start();
    }
}
