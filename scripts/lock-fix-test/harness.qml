// Stand-in for the SDDM greeter: loads the ChoutesOS login theme with fake accounts and puts it in
// one state (args: users N, other, failed, large), for pictures. Test branch only.
import QtQuick
import QtQuick.Window

Window {
    id: win
    width: Screen.width
    height: Screen.height
    visible: true
    color: "black"
    readonly property var args: Qt.application.arguments
    function has(a) { return args.indexOf(a) >= 0; }

    QtObject {
        id: sddm
        property bool canSuspend: true
        property bool canReboot: true
        property bool canPowerOff: true
        signal loginFailed()
        signal loginSucceeded()
        function login(u, p, s) { console.log("login", u, s); fail.start(); }
        function suspend() {}
        function reboot() {}
        function powerOff() {}
    }
    Timer { id: fail; interval: 400; onTriggered: sddm.loginFailed() }
    ListModel {
        id: userModel
        property int lastIndex: 0
        ListElement { name: "choutes"; realName: "Choutes"; icon: "" }
        ListElement { name: "wafiq"; realName: "Wafiq"; icon: "" }
        // "late": the list is empty when the theme starts and fills a moment later.
        Component.onCompleted: if (win.has("late")) clear()
    }
    Timer {
        interval: 900
        running: win.has("late")
        onTriggered: {
            userModel.append({ name: "choutes", realName: "Choutes", icon: "" });
            userModel.append({ name: "wafiq", realName: "Wafiq", icon: "" });
        }
    }
    ListModel {
        id: sessionModel
        property int lastIndex: 0
        ListElement { name: "ChoutesOS" }
    }
    QtObject {
        id: config
        function stringValue(k) { return k === "clock_choutes" ? "12" : ""; }
    }
    Loader {
        id: loader
        anchors.fill: parent
        source: "file:///usr/share/sddm/themes/choutes/Main.qml"
        onStatusChanged: if (status === Loader.Error) console.log("LOAD ERROR")
    }
    Timer {
        interval: 2500
        running: true
        onTriggered: {
            var t = loader.item;
            if (!t) { console.log("no theme"); return; }
            if (win.has("large")) t.largeText = true;
            if (win.has("other")) t.chooseUser(-1);
            if (win.has("pick")) t.chooseUser(0);
            if (win.has("failed")) { t.login(); }
            console.log("state set; otherUser=" + t.otherUser + " largeText=" + t.largeText);
        }
    }
}
