/*
    ChoutesOS login screen (SDDM greeter theme, Qt 6), version 3 (20 December 2026: the
    maintainer's new design).

    - Background: Choutes Night Lock (dark) or Choutes Day Lock (light), the ChoutesOS login
      backgrounds; it never moves.
    - Top left: the ChoutesOS logo.
    - Top centre: a large clock, the date, and the weather now in a glass pill (Weather.qml,
      from choutes-weather; hidden while there is none).
    - Bottom centre: the user picture and name (a click opens the list of accounts of this
      computer and "Other user"), and the password in a glass field with the arrow button.
    - Glass in the style of rust-glass (Glass.qml, GlassCard.qml): the blurred background
      behind it, a rim of light, springs when it appears and is pressed.
    - Bottom right: square buttons: larger text, network, battery (only on computers with a
      battery) and power (Sleep, Restart, Shut Down; Restart and Shut Down ask first).
      The session and the keyboard layout get a button only when there is more than one to
      choose from.
    - Follows each user's own Plasma settings, copied by ChoutesOS into theme.conf.user:
      light or dark (scheme_USER), accent colour (accent_USER), and 12 or 24 hours (clock_USER).
    - Every size follows the screen size (from 1024x600 to 4K and portrait screens).
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import QtQuick.Effects

Rectangle {
    id: root
    width: 1920
    height: 1080
    color: root.light ? "#F2F0F8" : "#0B0A13"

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
    // "Other user" only when chosen from the list or when the list is empty. A list that
    // fills in after the screen appears still shows the last user, not a user name box.
    property bool chosenOther: false
    readonly property bool otherUser: chosenOther || users.count === 0
    readonly property var currentUser: !otherUser && users.count > 0 && userIndex < users.count ? users.itemAt(userIndex) : null
    readonly property string userName: otherUser ? typedName.text.trim() : (currentUser ? currentUser.userName : "")
    readonly property string sessionName: sessions.count > 0 && sessionIndex < sessions.count && sessions.itemAt(sessionIndex)
                                          ? sessions.itemAt(sessionIndex).sessionName : ""
    property bool failed: false
    property bool busy: false
    property bool largeText: false

    // --- Settings of the chosen user ------------------------------------------------------
    function userSetting(key, fallback) {
        var own = root.otherUser || root.userName === "" ? "" : root.setting(key + "_" + root.userName, "");
        return own !== "" ? own : root.setting(key, fallback);
    }
    readonly property bool light: userSetting("scheme", "dark") === "light"
    readonly property color accent: {
        var a = userSetting("accent", "#9660F8");
        return /^#[0-9A-Fa-f]{6}$/.test(a) ? a : "#9660F8";
    }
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
    Behavior on color { ColorAnimation { duration: 250 } }

    // Every size: u pixels for each pixel of a 1920x1080 design; larger with "Larger text".
    readonly property real fit: Math.max(0.62, Math.min(width / 1920, height / 1080))
    readonly property real u: fit * (largeText ? 1.22 : 1)
    function px(n) { return Math.round(n * root.u); }
    // Left edge of the logo, clock and card; bottom and right edge of the buttons.
    readonly property real side: Math.round(Math.min(120 * root.fit, root.width * 0.07))
    readonly property real edge: Math.round(40 * root.fit)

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
        root.chosenOther = index < 0;
        if (index >= 0)
            root.userIndex = index;
        root.failed = false;
        password.text = "";
        popups.close();
        if (root.otherUser) typedName.forceActiveFocus(); else password.forceActiveFocus();
    }
    function focusEntry() {
        if (root.otherUser && typedName.text === "") typedName.forceActiveFocus(); else password.forceActiveFocus();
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
            // Only a picture the user chose (System Settings > Users); otherwise the person icon.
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

    // --- Background: Choutes Night Lock or Choutes Day Lock; never moves ------------------
    readonly property string background: setting("background", "background.jpg")
    readonly property bool ownBackground: background === "background.jpg"
    Image {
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

    // The background, blurred: what the glass cards show through (Glass.qml).
    Item {
        id: frostLayer
        anchors.fill: parent
        visible: false
        Image {
            id: plainBackground
            anchors.fill: parent
            visible: false
            source: root.ownBackground ? "" : root.background
            sourceSize.width: Math.max(1, Math.round(root.width / 2))
            sourceSize.height: Math.max(1, Math.round(root.height / 2))
            fillMode: Image.PreserveAspectCrop
        }
        MultiEffect {
            anchors.fill: parent
            visible: !root.ownBackground && GraphicsInfo.api !== GraphicsInfo.Software
            source: plainBackground
            blurEnabled: true
            blur: 1
            blurMax: 64
        }
        Image {
            anchors.fill: parent
            visible: root.ownBackground
            source: root.ownBackground ? (root.light ? "background-light-blur.jpg" : "background-blur.jpg") : ""
            sourceSize.width: Math.max(1, Math.round(root.width / 2))
            sourceSize.height: Math.max(1, Math.round(root.height / 2))
            fillMode: Image.PreserveAspectCrop
            smooth: true
        }
    }

    Item {
        id: stage
        anchors.fill: parent
        opacity: 0

        // --- Top left: the ChoutesOS logo ---------------------------------------------------
        Image {
            id: brand
            x: root.side
            y: Math.round(60 * root.fit)
            height: Math.round(40 * root.fit)
            fillMode: Image.PreserveAspectFit
            sourceSize.height: height * 2
            source: {
                var file = root.light ? root.setting("logoLight", "/usr/share/choutes/logo/choutes-horizontal.svg")
                                      : root.setting("logo", "/usr/share/choutes/logo/choutes-horizontal-white.svg");
                return file.indexOf("/") === 0 ? "file://" + file : file;
            }
            smooth: true
        }

        // --- Login card (left) ------------------------------------------------------------
        Item {
            id: loginCard
            x: Math.round((root.width - width) / 2)
            y: weather.y + weather.height + root.px(64)
            width: Math.min(root.px(360), parent.width - 2 * root.side)
            height: cardColumn.implicitHeight
            transform: [ Translate { id: shakeShift }, Translate { id: cardLift; y: root.px(24) } ]
            opacity: 0

            // Glass, as on rust-glass; the rim turns red after a wrong password.
            HoverHandler { id: cardHover }
            Glass {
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
            // The card rises with a spring when the screen appears.
            SequentialAnimation {
                id: cardIn
                running: true
                PauseAnimation { duration: 120 }
                ParallelAnimation {
                    NumberAnimation { target: loginCard; property: "opacity"; to: 1; duration: 360; easing.type: Easing.OutCubic }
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

                // User: the picture and the name. A click opens the list of accounts.
                Rectangle {
                    id: userRow
                    readonly property bool opens: users.count > 0
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: Math.min(parent.width, Math.max(cardAvatar.width, nameRow.implicitWidth) + root.px(40))
                    height: userBox.implicitHeight + root.px(16)
                    radius: root.px(18)
                    color: userArea.containsMouse && opens ? root.surfaceHover : "transparent"
                    Behavior on color { ColorAnimation { duration: 120 } }
                    Column {
                        id: userBox
                        anchors.centerIn: parent
                        spacing: root.px(12)
                        Avatar {
                            id: cardAvatar
                            anchors.horizontalCenter: parent.horizontalCenter
                            size: root.px(88)
                            name: ""
                            picture: root.currentUser ? root.currentUser.picture : ""
                            accent: root.accent
                            accentLight: root.accentText
                            ringed: root.busy
                            turning: root.busy
                        }
                        Row {
                            id: nameRow
                            anchors.horizontalCenter: parent.horizontalCenter
                            spacing: root.px(6)
                            Text {
                                width: Math.min(implicitWidth, loginCard.width - root.px(70))
                                text: root.otherUser ? qsTr("Other user") : root.currentUser ? root.currentUser.displayName : ""
                                color: root.text
                                font.family: "Inter"
                                font.pixelSize: root.px(21)
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                            }
                            Glyph {
                                id: userChevron
                                anchors.verticalCenter: parent.verticalCenter
                                visible: userRow.opens
                                name: "chevronDown"
                                size: root.px(16)
                                color: root.textFaint
                            }
                        }
                    }
                    MouseArea {
                        id: userArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: userRow.opens ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: if (userRow.opens) popups.toggle("users", userRow, true)
                    }
                }

                // User name, only for "Other user".
                Rectangle {
                    width: parent.width
                    height: root.otherUser ? root.px(44) : 0
                    visible: root.otherUser
                    radius: root.px(10)
                    color: typedName.activeFocus ? root.fieldFocus : root.field
                    border.width: 1
                    border.color: typedName.activeFocus ? root.lineStrong : root.line
                    Behavior on border.color { ColorAnimation { duration: 160 } }
                    TextInput {
                        id: typedName
                        anchors.left: parent.left
                        anchors.leftMargin: root.px(14)
                        anchors.right: parent.right
                        anchors.rightMargin: root.px(14)
                        anchors.verticalCenter: parent.verticalCenter
                        color: root.text
                        selectionColor: root.accent
                        selectedTextColor: "#FFFFFF"
                        font.family: "Inter"
                        font.pixelSize: root.px(15)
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
                        Glass {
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
                                text: root.busy ? qsTr("Signing in…") : qsTr("Password")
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
                            Glyph {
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
                                onClicked: { reveal.shown = !reveal.shown; password.forceActiveFocus(); }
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

                // Wrong password or Caps Lock, under the password. Part of the card, so it
                // moves with the card and never covers the password, at any text size.
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: root.px(8)
                    readonly property bool capsOn: typeof keyboard !== "undefined" && keyboard && keyboard.capsLock
                    opacity: root.failed || capsOn ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 180 } }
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

        // --- Clock and date, top centre -------------------------------------------------
        Column {
            id: clock
            anchors.horizontalCenter: parent.horizontalCenter
            // The clock, the weather and the picture with the password stand as one group in the middle.
            y: Math.max(brand.y + brand.height + root.px(16),
                        Math.round((root.height - (height + root.px(24) + weather.height + root.px(64) + loginCard.height)) / 2))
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

        // --- The weather now, under the clock (Weather.qml) ------------------------------
        Weather {
            id: weather
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: clock.bottom
            anchors.topMargin: root.px(24)
            theme: root
            frost: frostLayer
        }

        // --- Bottom right: session, keyboard, larger text, network, battery, power --------
        readonly property var layouts: typeof keyboard !== "undefined" && keyboard && keyboard.layouts ? keyboard.layouts : []
        readonly property string layoutName: {
            if (stage.layouts.length < 1) return "";
            var layout = stage.layouts[keyboard.currentLayout];
            return layout && layout.shortName ? String(layout.shortName).toUpperCase() : "";
        }
        Row {
            id: bottomRight
            anchors.right: parent.right
            anchors.rightMargin: root.edge
            anchors.bottom: parent.bottom
            anchors.bottomMargin: root.edge - Math.round(4 * root.fit)
            spacing: root.px(8)

            // Session and keyboard layout: only when there is more than one to choose from.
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
                    visible: opens && label !== ""
                    width: pillRow.implicitWidth + root.px(26)
                    height: root.px(44)
                    radius: root.px(10)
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
                        Glyph { anchors.verticalCenter: parent.verticalCenter; name: pill.modelData.glyph; size: root.px(16); color: root.text }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: pill.label
                            color: root.text
                            font.family: "Inter"
                            font.pixelSize: root.px(13)
                            font.weight: Font.Medium
                        }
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
                        cursorShape: Qt.PointingHandCursor
                        onClicked: popups.toggle(pill.modelData.kind, pill, false)
                    }
                }
            }

            // Larger text.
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
                source: "Network.qml"
                visible: false
                readonly property bool shown: status === Loader.Ready && item !== null && item.known
                property string glyph: item ? item.glyph : "wifi"
                property string tip: item ? item.tip : ""
            }
            SquareButton {
                visible: network.shown
                glyph: network.glyph
                tip: network.tip
                showsOnly: true
            }

            // Battery (Plasma power management); only on computers with a battery.
            Loader {
                id: battery
                anchors.verticalCenter: parent.verticalCenter
                source: "Battery.qml"
                visible: false
                readonly property bool shown: status === Loader.Ready && item !== null && item.present
            }
            SquareButton {
                visible: battery.shown
                showsOnly: true
                tip: battery.item ? battery.item.tip : ""
                BatteryIcon {
                    anchors.centerIn: parent
                    size: root.px(22)
                    percent: battery.item ? battery.item.percent : 100
                    charging: battery.item ? battery.item.charging : false
                    color: root.text
                    accent: root.accent
                }
            }

            // Power: Sleep, Restart, Shut Down.
            SquareButton {
                id: powerButton
                glyph: "power"
                tip: qsTr("Power")
                active: popups.kind === "power"
                visible: sddm.canSuspend || sddm.canReboot || sddm.canPowerOff
                onClicked: popups.toggle("power", powerButton, false)
            }
        }

        // --- Lists: accounts (above the card), session, keyboard and power ----------------
        Rectangle {
            id: popups
            property string kind: ""
            property Item anchorItem: null
            property bool alignLeft: false
            readonly property var entries: {
                if (kind === "users") {
                    var list = [];
                    for (var i = 0; i < Math.min(users.count, 8); i++)
                        list.push({ value: i, label: users.itemAt(i) ? users.itemAt(i).displayName : "", current: !root.otherUser && i === root.userIndex });
                    list.push({ value: -1, label: qsTr("Other user"), current: root.otherUser });
                    return list;
                }
                if (kind === "sessions") {
                    var s = [];
                    for (var j = 0; j < sessions.count; j++)
                        s.push({ value: j, label: sessions.itemAt(j) ? sessions.itemAt(j).sessionName : "", current: j === root.sessionIndex });
                    return s;
                }
                if (kind === "layouts") {
                    var k = [];
                    for (var n = 0; n < stage.layouts.length; n++) {
                        var l = stage.layouts[n];
                        k.push({ value: n, label: l ? (l.longName ? l.longName : String(l.shortName).toUpperCase()) : "", current: n === keyboard.currentLayout });
                    }
                    return k;
                }
                if (kind === "power") {
                    var p = [];
                    if (sddm.canSuspend) p.push({ value: "suspend", label: qsTr("Sleep"), glyph: "moon", current: false });
                    if (sddm.canReboot) p.push({ value: "reboot", label: qsTr("Restart"), glyph: "restart", current: false });
                    if (sddm.canPowerOff) p.push({ value: "powerOff", label: qsTr("Shut Down"), glyph: "power", current: false });
                    return p;
                }
                return [];
            }
            function toggle(what, item, left) {
                if (kind === what) { close(); return; }
                anchorItem = item;
                alignLeft = left;
                kind = what;
            }
            function choose(entry) {
                var what = kind;
                close();
                if (what === "users") { root.chooseUser(entry.value); return; }
                if (what === "sessions") root.sessionIndex = entry.value;
                else if (what === "layouts") keyboard.currentLayout = entry.value;
                else if (what === "power") {
                    if (entry.value === "suspend") sddm.suspend(); else confirm.ask(entry.value);
                    return;
                }
                root.focusEntry();
            }
            function close() { kind = ""; }
            visible: kind !== ""
            z: 10
            width: kind === "users" ? (anchorItem ? anchorItem.width : root.px(300)) : root.px(240)
            height: popupColumn.implicitHeight + root.px(12)
            readonly property point at: anchorItem && visible ? anchorItem.mapToItem(stage, 0, 0) : Qt.point(0, 0)
            x: Math.max(root.px(12), Math.min(root.width - width - root.px(12),
                        alignLeft ? at.x : at.x + (anchorItem ? anchorItem.width : 0) - width))
            y: at.y - height - root.px(10)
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
                    model: popups.entries
                    Rectangle {
                        id: choice
                        required property var modelData
                        width: popupColumn.width
                        height: root.px(40)
                        radius: root.px(10)
                        color: choice.modelData.current ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.22)
                             : choiceArea.containsMouse ? root.surfaceHover : "transparent"
                        Row {
                            x: root.px(12)
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: root.px(10)
                            Glyph {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: choice.modelData.glyph !== undefined
                                name: choice.modelData.glyph !== undefined ? choice.modelData.glyph : "dot"
                                size: root.px(16)
                                color: root.text
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                width: choice.width - root.px(24) - (choice.modelData.glyph !== undefined ? root.px(26) : 0)
                                text: choice.modelData.label
                                color: root.text
                                font.family: "Inter"
                                font.pixelSize: root.px(14)
                                elide: Text.ElideRight
                            }
                        }
                        MouseArea {
                            id: choiceArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: popups.choose(choice.modelData)
                        }
                    }
                }
            }
        }

        // --- "Are you sure?" before Restart and Shut Down --------------------------------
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
                root.focusEntry();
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
                color: root.light ? "#66F2F0F8" : "#990B0A13"
            }
            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                onClicked: confirm.cancel()
            }
            Rectangle {
                id: confirmCard
                anchors.centerIn: parent
                width: Math.min(root.px(420), parent.width - root.side * 2)
                height: confirmColumn.implicitHeight + root.px(48)
                radius: root.px(18)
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
                                radius: root.px(10)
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

    // A square button of the bottom right (larger text, network, battery, power).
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
        Glass {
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
        Glyph {
            anchors.centerIn: parent
            visible: square.glyph !== ""
            name: square.glyph !== "" ? square.glyph : "dot"
            size: root.px(19)
            color: square.active ? "#FFFFFF" : root.text
        }
        Tip {
            text: square.tip
            shown: squareArea.containsMouse && popups.kind === ""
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
            onClicked: if (!square.showsOnly) square.clicked()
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

    // The session starts: "Welcome" under the turning ring over the blurred background, the
    // same frame as the login splash of Plasma (Splash.qml of the ChoutesOS global themes), so
    // that the login screen, the splash and the desktop read as one screen.
    readonly property string welcomeText: {
        var list = Qt.locale().uiLanguages;
        var lang = String(list && list.length > 0 ? list[0] : Qt.locale().name).toLowerCase();
        return lang.indexOf("ms") === 0 ? "Selamat datang" : lang.indexOf("zh") === 0 ? "欢迎" : "Welcome";
    }
    Item {
        id: welcome
        anchors.fill: parent
        opacity: 0
        visible: opacity > 0

        Rectangle {
            anchors.fill: parent
            color: root.light ? "#F5F4F9" : "#0B0A12"
        }
        Image {
            anchors.fill: parent
            source: !welcome.visible ? "" : root.ownBackground
                    ? (root.light ? "background-light-blur.jpg" : "background-blur.jpg")
                    : root.background
            sourceSize.width: root.width
            sourceSize.height: root.height
            fillMode: Image.PreserveAspectCrop
            smooth: true
        }
        Rectangle {
            anchors.fill: parent
            color: root.light ? "#59F5F4F9" : "#730B0A12"
        }
        Column {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: -Math.round(root.height * 0.04)
            spacing: 24

            Canvas {
                id: welcomeRing
                anchors.horizontalCenter: parent.horizontalCenter
                width: 36
                height: 36
                onPaint: {
                    var ctx = getContext("2d");
                    ctx.reset();
                    ctx.lineWidth = 3;
                    ctx.lineCap = "round";
                    ctx.strokeStyle = Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.22);
                    ctx.beginPath();
                    ctx.arc(18, 18, 15.5, 0, 2 * Math.PI);
                    ctx.stroke();
                    ctx.strokeStyle = root.accent;
                    ctx.beginPath();
                    ctx.arc(18, 18, 15.5, -Math.PI / 2, -Math.PI / 2 + 110 * Math.PI / 180);
                    ctx.stroke();
                }
                Connections {
                    target: root
                    function onAccentChanged() { welcomeRing.requestPaint(); }
                }
                RotationAnimator on rotation {
                    from: 0
                    to: 360
                    duration: 1100
                    loops: Animation.Infinite
                    running: welcome.visible
                }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.welcomeText
                color: root.light ? "#1E1B2A" : "#F4F2FA"
                font.family: "Inter"
                font.weight: Font.DemiBold
                font.pixelSize: Math.max(26, Math.round(root.height * 0.026))
            }
        }
    }
    ParallelAnimation {
        id: leave
        NumberAnimation { target: stage; property: "opacity"; to: 0; duration: 250 }
        NumberAnimation { target: welcome; property: "opacity"; to: 1; duration: 250; easing.type: Easing.OutCubic }
    }

    // A click outside a list closes it.
    MouseArea {
        anchors.fill: parent
        z: -1
        onClicked: {
            popups.close();
            root.focusEntry();
        }
    }

    Component.onCompleted: {
        root.focusEntry();
        enter.start();
    }
}
