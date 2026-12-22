/*
    Round user picture of the ChoutesOS login screen. Without a picture: the first letter of
    the name (or a person icon for "Other user") on the accent colour. The stock face of SDDM
    is not used. "ringed" adds a ring in the accent colour that turns while "turning" is on.
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import QtQuick.Shapes

Item {
    id: avatar
    property string name            // shown as its first letter; empty: person icon
    property string picture         // path of the account picture, may be empty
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
            GradientStop { position: 0.0; color: Qt.darker(avatar.accent, 1.3) }
            GradientStop { position: 1.0; color: Qt.lighter(avatar.accent, 1.05) }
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
            // The stock face of SDDM (given as a path or as a file:// address) is never shown:
            // the first letter of the name is, as on the ChoutesOS lock screen.
            var p = avatar.picture;
            var plain = p && p.indexOf("file://") === 0 ? p.substring(7) : p;
            if (!plain || plain.indexOf("/usr/share/sddm/faces/") === 0) return "";
            return "file://" + plain;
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
