// SPDX-License-Identifier: GPL-3.0-or-later
// Time & language > Typing: the keyboard layouts in use, how fast a held
// key repeats, and where to add a layout.
import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import org.choutes.settings

PageScaffold {
    id: page

    crumbs: [{ text: i18nc("@title settings category", "Time & language"), target: "time" },
             { text: i18nc("@title settings page", "Typing") }]

    KeyboardLayouts { id: keyboard }
    SpellingSettings { id: spelling }

    Connections {
        target: Router
        function onAnchorRequested(anchor) {
            if (anchor === "layout-options")
                layouts.expanded = true
        }
    }

    // a value is written once the slider rests, not at every step
    Timer {
        id: writeDelay
        interval: 300
        onTriggered: {
            keyboard.repeatDelay = delayCard.value
            keyboard.repeatRate = rateCard.value
        }
    }

    Expander {
        id: layouts
        iconName: "org.choutes.settings-typing"
        iconFallback: "input-keyboard"
        title: i18n("Keyboard layouts")
        description: keyboard.layouts.map((l) => l.name).join(", ")
        searchId: "keyboard-layouts"
        expanded: true

        headerContent: [
            Button {
                id: addLayoutButton
                anchors.verticalCenter: parent ? parent.verticalCenter : undefined
                text: i18nc("@action:button add a keyboard layout", "Add a keyboard")
                onClicked: {
                    if (layoutPicker.all.length === 0)
                        layoutPicker.all = keyboard.availableLayouts()
                    layoutPicker.open()
                }
            }
        ]

        Repeater {
            model: keyboard.layouts
            ExpanderRow {
                id: layoutRow
                required property var modelData
                required property int index
                title: modelData.name
                description: index === 0 ? i18n("Used first") : ""
                Text {
                    anchors.verticalCenter: parent ? parent.verticalCenter : undefined
                    text: (layoutRow.modelData.variant !== "" ? layoutRow.modelData.variant : layoutRow.modelData.layout).toUpperCase()
                    font: Theme.captionStrong
                    color: Theme.textSecondary
                }
                T.AbstractButton {
                    id: layoutMore
                    anchors.verticalCenter: parent ? parent.verticalCenter : undefined
                    implicitWidth: 36
                    implicitHeight: 32
                    hoverEnabled: true
                    focusPolicy: Qt.StrongFocus
                    Accessible.role: Accessible.Button
                    Accessible.name: i18nc("@action:button %1 is a keyboard layout", "More options for %1", layoutRow.modelData.name)
                    onClicked: layoutMenu.open()
                    background: Item {
                        Rectangle {
                            anchors.fill: parent
                            radius: Theme.radiusControl
                            color: layoutMore.down ? Theme.subtlePressed : layoutMore.hovered ? Theme.subtleHover : "transparent"
                        }
                        FocusRing { shown: layoutMore.visualFocus }
                    }
                    contentItem: Item {
                        Glyph { anchors.centerIn: parent; name: "more"; size: 16; color: Theme.text }
                    }
                    ActionMenu {
                        id: layoutMenu
                        y: layoutMore.height + 2
                        x: layoutMore.width - width
                        actions: [{ id: "up", text: i18nc("@action:inmenu", "Move up"), enabled: layoutRow.index > 0 },
                                  { id: "down", text: i18nc("@action:inmenu", "Move down"),
                                    enabled: layoutRow.index < keyboard.layouts.length - 1 },
                                  { id: "remove", text: i18nc("@action:inmenu", "Remove"),
                                    enabled: keyboard.layouts.length > 1 }]
                        onTriggered: (id) => {
                            if (id === "up")
                                keyboard.moveLayout(layoutRow.index, -1)
                            else if (id === "down")
                                keyboard.moveLayout(layoutRow.index, 1)
                            else if (id === "remove")
                                keyboard.removeLayout(layoutRow.index)
                        }
                    }
                }
            }
        }
        ExpanderRow {
            title: i18n("Let me use a different keyboard layout for each app window")
            searchId: "layout-per-window"
            ToggleSwitch {
                checked: keyboard.layoutPerWindow
                Accessible.name: i18n("Let me use a different keyboard layout for each app window")
                onToggled: keyboard.layoutPerWindow = checked
            }
        }
        ExpanderRow {
            title: i18n("Also switch layouts with")
            description: i18n("Meta+Space always switches")
            searchId: "layout-options"
            ComboBox {
                id: switchCombo
                anchors.verticalCenter: parent ? parent.verticalCenter : undefined
                readonly property var options: ["", "grp:alt_shift_toggle", "grp:ctrl_shift_toggle", "grp:caps_toggle", "grp:alt_space_toggle"]
                model: [i18nc("@item:inlistbox no extra switch key", "Nothing else"), i18n("Alt+Shift"), i18n("Ctrl+Shift"),
                        i18n("Caps Lock"), i18n("Alt+Space")]
                currentIndex: Math.max(0, options.indexOf(keyboard.switchKey))
                Accessible.name: i18n("Also switch layouts with") + ", " + displayText
                onActivated: (index) => keyboard.switchKey = options[index]
            }
        }
    }

    KeyboardLayoutPicker {
        id: layoutPicker
        anchorItem: addLayoutButton
        used: keyboard.layouts
        onPicked: (layout, variant) => keyboard.addLayout(layout, variant)
    }

    SectionHeader { text: i18n("Key repeat") }

    SliderCard {
        id: delayCard
        iconName: "org.choutes.settings-typing"
        iconFallback: "input-keyboard"
        title: i18n("Repeat delay")
        description: i18n("How long to hold a key before it starts repeating")
        searchId: "repeat-delay"
        from: 100
        to: 1000
        stepSize: 50
        value: keyboard.repeatDelay
        textFromValue: (v) => i18nc("@label milliseconds", "%1 ms", Math.round(v))
        onMoved: writeDelay.restart()
    }

    SliderCard {
        id: rateCard
        iconName: "org.choutes.settings-typing"
        iconFallback: "input-keyboard"
        title: i18n("Repeat rate")
        description: i18n("How fast a held key repeats")
        searchId: "repeat-rate"
        from: 2
        to: 50
        stepSize: 1
        value: keyboard.repeatRate
        textFromValue: (v) => i18nc("@label key repeats per second", "%1 per second", Math.round(v))
        onMoved: writeDelay.restart()
    }

    Card {
        iconName: "org.choutes.settings-text-input"
        iconFallback: "edit-rename"
        title: i18n("Try it here")
        TextField {
            anchors.verticalCenter: parent ? parent.verticalCenter : undefined
            width: 240
            placeholderText: i18n("Hold a key down")
            Accessible.name: i18n("Try the key repeat here")
        }
    }

    SectionHeader {
        text: i18n("Spelling")
        visible: spelling.available
    }

    ToggleCard {
        iconName: "org.choutes.settings-text-input"
        iconFallback: "tools-check-spelling"
        title: i18n("Highlight misspelled words")
        description: i18n("In apps that check spelling as you type")
        searchId: "highlight-misspelled"
        visible: spelling.available
        checked: spelling.highlight
        onToggled: spelling.highlight = checked
    }

    ComboCard {
        id: spellingLanguage
        iconName: "org.choutes.settings-language"
        iconFallback: "preferences-desktop-locale"
        title: i18n("Spelling language")
        searchId: "spelling-language"
        visible: spelling.available
        readonly property var codes: [""].concat(spelling.languages.map((l) => l.code))
        model: [i18nc("@item:inlistbox spelling language", "Detect automatically")].concat(spelling.languages.map((l) => l.name))
        currentIndex: Math.max(0, codes.indexOf(spelling.language))
        onActivated: (index) => spelling.language = codes[index]
    }

    SectionHeader { text: i18n("Related settings") }

    NavCard {
        iconName: "org.choutes.settings-accessibility-keyboard"
        iconFallback: "preferences-desktop-accessibility"
        title: i18n("Accessibility keyboard settings")
        description: i18n("Sticky keys, filter keys and the on-screen keyboard")
        target: "accessibility/keyboard"
    }
    NavCard {
        iconName: "org.choutes.settings-language"
        iconFallback: "preferences-desktop-locale"
        title: i18n("Language & region")
        description: i18n("Display language, date and number formats")
        target: "time/language"
    }
}
