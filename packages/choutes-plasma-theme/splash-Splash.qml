/*
    ChoutesOS login splash, shown while Plasma starts after signing in: the word "Welcome"
    (in the language of the user) under a turning ring in the ChoutesOS accent colour, over
    the blurred picture of the login screen. The sign out, restart and shut down screens
    (/usr/share/choutes/logout/ChoutesLogout.qml) look the same. ChoutesOS Light uses the
    light variant; light or dark and the accent follow the user's Plasma settings when
    greeter-sync has written them (/var/lib/choutes/lockscreen/ChoutesInfo.qml).
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtCore
import QtQuick
import QtQuick.Shapes

Rectangle {
    id: root
    // ChoutesOS Light: true (set when the package is built)
    readonly property bool light: false

    // Set by ksplashqml: 1 to 6 while the session starts.
    property int stage

    readonly property string sddm: "file:///usr/share/sddm/themes/choutes/"

    // The Plasma settings of the users (choutes-greeter-sync), read as the lock screen does.
    readonly property string login: {
        var home = String(StandardPaths.writableLocation(StandardPaths.HomeLocation));
        var parts = home.split("/").filter(function (p) { return p !== ""; });
        return parts.length > 0 ? parts[parts.length - 1] : "";
    }
    Loader {
        id: info
        source: "file:///var/lib/choutes/lockscreen/ChoutesInfo.qml"
    }
    function infoValue(group, fallback) {
        var item = info.item;
        if (!item || !item[group])
            return fallback;
        var value = item[group][root.login];
        return value !== undefined && value !== null && String(value) !== "" ? String(value) : fallback;
    }
    readonly property bool isLight: infoValue("schemes", light ? "light" : "dark") === "light"
    readonly property color accent: {
        var a = infoValue("accents", "#9660F8");
        return /^#[0-9A-Fa-f]{6}$/.test(a) ? a : "#9660F8";
    }
    readonly property color textColor: isLight ? "#1E1B2A" : "#F4F2FA"

    // The language of Plasma (LANGUAGE), else the format of the region.
    readonly property string lang: {
        var list = Qt.locale().uiLanguages;
        var first = list && list.length > 0 ? String(list[0]) : Qt.locale().name;
        return first.toLowerCase();
    }
    readonly property string welcome: lang.indexOf("ms") === 0 ? "Selamat datang"
                                    : lang.indexOf("zh") === 0 ? "欢迎"
                                    : "Welcome"

    // No zoom and a slower ring when the user turned animations off in Plasma.
    property bool reducedMotion: false
    Component.onCompleted: {
        try {
            var units = Qt.createQmlObject("import QtQuick\nimport org.kde.kirigami as K\n"
                + "QtObject { readonly property bool reduced: K.Units.longDuration <= 1 }", root, "Splash");
            reducedMotion = units.reduced;
        } catch (error) {}
        intro.start();
    }

    color: isLight ? "#F5F4F9" : "#0B0A12"

    Image {
        anchors.fill: parent
        source: root.sddm + (root.isLight ? "background-light-blur.jpg" : "background-blur.jpg")
        sourceSize.width: root.width
        sourceSize.height: root.height
        fillMode: Image.PreserveAspectCrop
        smooth: true
    }
    // A soft tint, so the word reads well on every picture.
    Rectangle {
        anchors.fill: parent
        color: root.isLight ? "#59F5F4F9" : "#730B0A12"
    }

    Column {
        id: content
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -Math.round(root.height * 0.04)
        spacing: 24
        opacity: 0
        scale: 0.97

        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 36
            height: 36

            // The track of the ring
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
            // The turning arc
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
                    running: true
                }
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.welcome
            color: root.textColor
            font.family: "Inter"
            font.weight: Font.DemiBold
            font.pixelSize: Math.max(26, Math.round(root.height * 0.026))
        }
    }

    ParallelAnimation {
        id: intro
        NumberAnimation { target: content; property: "opacity"; to: 1; duration: root.reducedMotion ? 0 : 300; easing.type: Easing.OutCubic }
        NumberAnimation { target: content; property: "scale"; to: 1; duration: root.reducedMotion ? 0 : 300; easing.type: Easing.OutCubic }
    }
}
