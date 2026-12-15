// First start of ChoutesOS: the account, the administrator password, and the computer
// name, in the same frame as the installer (sidebar with steps, content, bottom bar).
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window

ApplicationWindow {
    id: win
    visible: true
    // No window manager runs here: the window covers the screen by itself.
    flags: testMode ? Qt.Window : Qt.FramelessWindowHint
    width: 1280
    height: 800
    color: "#1A1922"
    title: "ChoutesOS"
    font.family: "Inter"
    font.pixelSize: 14

    readonly property color ink: "#EEECF6"
    readonly property color soft: "#B4AFC8"
    readonly property color muted: "#8C86A3"
    readonly property color control: "#232030"
    readonly property color controlLine: "#3E3954"
    readonly property color accent: "#6A2DEB"
    readonly property color accentLight: "#9660F8"
    readonly property color bad: "#FF8A8A"
    readonly property real u: Math.max(0.9, Math.min(1.6, Math.min(width / 1280, height / 800)))

    property int step: 0
    property string error: ""
    property bool working: false
    readonly property var steps: ["Welcome", "Your account", "Administrator", "Finish"]

    component Button2: Rectangle {
        id: b
        property string label
        property bool primary: false
        signal activated()
        implicitWidth: Math.max(96 * win.u, t.implicitWidth + 36 * win.u)
        implicitHeight: 34 * win.u
        radius: 7 * win.u
        opacity: enabled ? 1 : 0.45
        color: primary ? (area.pressed ? "#5520C4" : (area.containsMouse ? "#7A40F2" : win.accent))
                       : (area.pressed ? "#3A2A66" : (area.containsMouse ? "#2E2A3D" : win.control))
        border.width: primary ? 0 : 1
        border.color: area.containsMouse ? win.accentLight : win.controlLine
        Behavior on color { ColorAnimation { duration: 100 } }
        Text { id: t; anchors.centerIn: parent; text: b.label; color: win.ink; font.family: "Inter"; font.pixelSize: 13 * win.u; font.weight: b.primary ? Font.DemiBold : Font.Normal }
        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; enabled: b.enabled; cursorShape: Qt.PointingHandCursor; onClicked: b.activated() }
    }
    component Caption: Text { color: win.soft; font.family: "Inter"; font.pixelSize: 13 * win.u; Layout.topMargin: 14 * win.u }
    component Field: TextField {
        id: f
        Layout.fillWidth: true
        Layout.preferredHeight: 38 * win.u
        Layout.topMargin: 6 * win.u
        color: win.ink
        placeholderTextColor: "#6F6A85"
        font.family: "Inter"; font.pixelSize: 14 * win.u
        leftPadding: 12 * win.u; rightPadding: 12 * win.u
        selectByMouse: true
        background: Rectangle { radius: 7 * win.u; color: "#15131F"; border.color: f.activeFocus ? win.accentLight : win.controlLine }
    }
    component Secret: Field {
        id: s
        property bool shown: false
        echoMode: shown ? TextInput.Normal : TextInput.Password
        rightPadding: 56 * win.u
        Text {
            anchors.right: parent.right; anchors.rightMargin: 12 * win.u; anchors.verticalCenter: parent.verticalCenter
            text: s.shown ? "Hide" : "Show"; color: "#B79CFF"; font.family: "Inter"; font.pixelSize: 12 * win.u
            MouseArea { anchors.fill: parent; anchors.margins: -8; cursorShape: Qt.PointingHandCursor; onClicked: s.shown = !s.shown }
        }
    }
    component Heading: Text { color: win.ink; font.family: "Inter"; font.pixelSize: 26 * win.u; font.weight: Font.Bold; font.letterSpacing: -0.3 }
    component Lead: Text { color: win.soft; font.family: "Inter"; font.pixelSize: 14.5 * win.u; wrapMode: Text.WordWrap; lineHeight: 1.3; Layout.fillWidth: true; Layout.topMargin: 10 * win.u }

    // ---------------------------------------------------------------- sidebar
    Rectangle {
        id: sidebar
        width: Math.round(232 * win.u)
        anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom
        clip: true
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#120D20" }
            GradientStop { position: 1.0; color: "#0B0912" }
        }
        Image {
            anchors.left: parent.left; anchors.bottom: parent.bottom
            width: parent.width; height: 300 * win.u
            sourceSize.width: 232; sourceSize.height: 300
            source: "data:image/svg+xml;utf8," + encodeURIComponent(
                '<svg xmlns="http://www.w3.org/2000/svg" width="232" height="300" fill="none" stroke="#9660F8" stroke-width="1">' +
                [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12].map(function (i) {
                    var y = 30 + i * 22
                    return '<path stroke-opacity="' + (0.05 + 0.012 * i).toFixed(3) + '" d="M-20 ' + y + ' C60 ' + (y - 40) + ' 120 ' + (y + 30) + ' 200 ' + (y - 10) + ' S300 ' + (y + 20) + ' 340 ' + (y - 30) + '"/>'
                }).join("") + '</svg>')
        }
        Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: "#241F35" }
        Image {
            id: wordmark
            x: 22 * win.u; y: 26 * win.u
            width: 138 * win.u
            fillMode: Image.PreserveAspectFit
            source: "file:///usr/share/choutes/logo/choutes-project-lockup-white-1000.png"
            sourceSize.width: 276 * win.u
            smooth: true; mipmap: true
        }
        Text {
            x: 22 * win.u
            anchors.top: wordmark.bottom; anchors.topMargin: 10 * win.u
            text: "SETUP"
            color: "#8F7CCB"
            font.family: "Inter"; font.pixelSize: 10.5 * win.u; font.weight: Font.Bold; font.letterSpacing: 2.6
        }
        Column {
            x: 12 * win.u
            y: 118 * win.u
            width: parent.width - 24 * win.u
            Repeater {
                model: win.steps
                delegate: Rectangle {
                    readonly property bool current: index === win.step
                    readonly property bool done: index < win.step
                    width: parent.width; height: 40 * win.u; radius: 8 * win.u
                    color: current ? "#241B45" : "transparent"
                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        x: 12 * win.u
                        spacing: 12 * win.u
                        Rectangle {
                            width: 22 * win.u; height: width; radius: width / 2
                            color: current ? win.accent : (done ? "#7C46F3" : "transparent")
                            border.width: current || done ? 0 : 1.5
                            border.color: win.controlLine
                            Text { anchors.centerIn: parent; text: done ? "✓" : String(index + 1); color: current || done ? "#FFFFFF" : win.muted; font.family: "Inter"; font.pixelSize: 11 * win.u; font.weight: Font.Bold }
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData
                            color: current ? "#FFFFFF" : (done ? win.ink : "#9A94B2")
                            font.family: "Inter"; font.pixelSize: 13.5 * win.u; font.weight: current ? Font.DemiBold : Font.Normal
                        }
                    }
                }
            }
        }
        Text {
            x: 22 * win.u
            anchors.bottom: parent.bottom; anchors.bottomMargin: 20 * win.u
            text: "ChoutesOS 5.0"
            color: "#6F6A85"
            font.family: "Inter"; font.pixelSize: 12 * win.u
        }
    }

    // ---------------------------------------------------------------- bottom bar
    Item {
        id: footer
        anchors.left: sidebar.right; anchors.right: parent.right; anchors.bottom: parent.bottom
        height: 66 * win.u
        Rectangle { width: parent.width; height: 1; color: "#262433" }
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 24 * win.u; anchors.rightMargin: 24 * win.u
            spacing: 10 * win.u
            Text { Layout.fillWidth: true; text: win.error; color: win.bad; font.family: "Inter"; font.pixelSize: 13 * win.u; elide: Text.ElideRight }
            Button2 { visible: win.step === 1 || win.step === 2; label: "Back"; onActivated: { win.error = ""; win.step-- } }
            Button2 {
                primary: true
                enabled: !win.working
                label: win.step === 0 ? "Start" : (win.step === 2 ? (win.working ? "Setting up…" : "Finish") : (win.step === 3 ? "Restart" : "Next"))
                onActivated: win.next()
            }
        }
    }

    // ---------------------------------------------------------------- content
    Item {
        anchors.left: sidebar.right; anchors.right: parent.right
        anchors.top: parent.top; anchors.bottom: footer.top

        ColumnLayout {
            visible: win.step === 0
            x: 72 * win.u; y: 56 * win.u
            width: Math.min(560 * win.u, parent.width - 144 * win.u)
            spacing: 0
            Heading { text: "Welcome to ChoutesOS" }
            Lead { text: "Three short steps and this computer is ready: your account, the administrator password, and the name of this computer." }
        }

        ColumnLayout {
            visible: win.step === 1
            x: 72 * win.u; y: 56 * win.u
            width: Math.min(460 * win.u, parent.width - 144 * win.u)
            spacing: 0
            Heading { text: "Your account" }
            Lead { text: "You sign in with this account." }
            Caption { text: "Your name"; Layout.topMargin: 28 * win.u }
            Field {
                id: fullName
                placeholderText: "Alex Tan"
                onTextEdited: {
                    if (!userName.edited) userName.text = backend.suggestUsername(text)
                    if (!hostName.edited) hostName.text = (backend.suggestUsername(text) || "choutes") + "-pc"
                }
            }
            Caption { text: "User name" }
            Field { id: userName; property bool edited: false; placeholderText: "alex"; onTextEdited: edited = true; validator: RegularExpressionValidator { regularExpression: /[a-z_][a-z0-9_-]{0,31}/ } }
            Caption { text: "Password" }
            Secret { id: pass1; placeholderText: "Leave empty to sign in without a password" }
            Secret { id: pass2; placeholderText: "Password again"; visible: pass1.text.length > 0 }
            CheckBox {
                id: autologin
                visible: pass1.text.length > 0
                Layout.topMargin: 12 * win.u
                text: "Sign in automatically"
                contentItem: Text { text: autologin.text; color: win.ink; font.family: "Inter"; font.pixelSize: 13.5 * win.u; leftPadding: autologin.indicator.width + 8; verticalAlignment: Text.AlignVCenter }
            }
        }

        ColumnLayout {
            visible: win.step === 2
            x: 72 * win.u; y: 56 * win.u
            width: Math.min(460 * win.u, parent.width - 144 * win.u)
            spacing: 0
            Heading { text: "Administrator" }
            Lead { text: "The administrator (root) password repairs the system when something goes wrong. Keep it safe." }
            Caption { text: "Administrator password"; Layout.topMargin: 28 * win.u }
            Secret { id: root1; placeholderText: "At least 6 characters" }
            Secret { id: root2; placeholderText: "Administrator password again" }
            Caption { text: "Computer name" }
            Field { id: hostName; property bool edited: false; text: "choutes-pc"; onTextEdited: edited = true }
        }

        ColumnLayout {
            visible: win.step === 3
            x: 72 * win.u; y: 56 * win.u
            width: Math.min(560 * win.u, parent.width - 144 * win.u)
            spacing: 0
            Heading { text: "All set, " + (fullName.text.split(" ")[0] || userName.text) }
            Lead { text: "The computer restarts and checks its system files once. Then your desktop opens." }
        }
    }

    function next() {
        error = ""
        if (step === 0) { step = 1; fullName.forceActiveFocus(); return }
        if (step === 1) {
            if (fullName.text.trim().length === 0) { error = "Enter your name."; return }
            var e = backend.checkUsername(userName.text)
            if (e) { error = e; return }
            if (pass1.text.length > 0 && pass1.text !== pass2.text) { error = "The two passwords are not the same."; return }
            step = 2; root1.forceActiveFocus(); return
        }
        if (step === 2) {
            if (root1.text.length < 6) { error = "The administrator password needs at least 6 characters."; return }
            if (root1.text !== root2.text) { error = "The two administrator passwords are not the same."; return }
            var h = backend.checkHostname(hostName.text)
            if (h) { error = h; return }
            working = true
            var result = backend.finish(fullName.text.trim(), userName.text, pass1.text, root1.text, hostName.text, autologin.checked)
            working = false
            if (result) { error = result; return }
            step = 3; return
        }
        backend.restart()
    }

    Shortcut { sequences: ["Return", "Enter"]; onActivated: win.next() }

    Component.onCompleted: {
        if (!testMode) { x = 0; y = 0; width = Screen.width; height = Screen.height }
        requestActivate()
    }
}
