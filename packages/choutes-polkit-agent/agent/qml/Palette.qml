// Colours, sizes and pictures of the ChoutesOS administrator prompt: dark rust-glass with the
// ChoutesOS purple, the same as the login and lock screens. Every value is a constant, so the
// prompt looks the same whatever the colours of the apps.
// SPDX-License-Identifier: GPL-3.0-or-later
// Adapted from the sign-in palette by techoraye.
//
// The type is ChoutesPalette (see qmldir): QtQuick already has a Palette type.
pragma Singleton

import QtQuick

QtObject {
    id: palette

    // --- pictures ----------------------------------------------------
    property url eye: "file:///usr/share/pixmaps/choutes.svg"
    readonly property url defaultFace: "file:///usr/share/sddm/faces/.face.icon"

    // --- accessibility ------------------------------------------------
    property bool highContrast: false
    property bool largerText: false
    readonly property real textScale: largerText ? 1.25 : 1.0

    // --- colours -----------------------------------------------------
    readonly property color night: "#110e1f"
    readonly property color nightHigh: "#e6141120"   // the glass of the card

    readonly property color text: highContrast ? "#ffffff" : "#f4f2fa"
    readonly property color textSecondary: highContrast ? "#ffffff" : "#bcb6cc"
    readonly property color accent: highContrast ? "#ffd400" : "#7b3cff"
    readonly property color accentHover: highContrast ? "#ffe24d" : "#8f57ff"
    readonly property color accentPressed: highContrast ? "#e6bf00" : "#6a2fe6"
    readonly property color textOnAccent: highContrast ? "#000000" : "#ffffff"
    readonly property color glow: "#7b3cff"
    readonly property color error: "#ff7a9a"
    readonly property color warning: "#ffb84d"
    readonly property color warningBand: highContrast ? "#000000" : "#2effb84d"

    readonly property color fieldFill: highContrast ? "#000000" : "#b3100d1c"
    readonly property color fieldBorder: highContrast ? "#ffffff" : "#33ffffff"
    readonly property color hoverFill: highContrast ? "#33ffffff" : "#17ffffff"
    readonly property color pressFill: highContrast ? "#1affffff" : "#0dffffff"
    readonly property color selectedFill: highContrast ? "#33ffffff" : "#24ffffff"
    readonly property color ring: highContrast ? "#ffffff" : "#33ffffff"

    readonly property color flyoutFill: highContrast ? "#000000" : "#eb141120"
    readonly property color flyoutBorder: highContrast ? "#ffffff" : "#24ffffff"

    readonly property color shadow: "#73000000"
    readonly property color dim: "#99000000"

    // focus ring: white, or yellow and thicker in high contrast
    readonly property color focus: highContrast ? "#ffd400" : "#f4f2fa"
    readonly property int focusWidth: highContrast ? 3 : 2

    // --- type --------------------------------------------------------
    readonly property string displayFamily: "Inter Display"
    readonly property string family: "Inter"

    // --- shapes: round, like the rest of ChoutesOS -----------------------
    // An icon of the prompt (eye-reveal, eye-hide, arrow-right), built into the binary.
    function icon(name) {
        return "qrc:/qt/qml/org/choutes/polkitagent/icons/" + name + ".svg"
    }

    readonly property int controlRadius: 10
    readonly property int fieldRadius: 10
    readonly property int flyoutRadius: 20
}
