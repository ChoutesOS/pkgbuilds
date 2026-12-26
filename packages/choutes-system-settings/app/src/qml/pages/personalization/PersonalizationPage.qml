// SPDX-License-Identifier: GPL-3.0-or-later
// Personalization: the desktop as it is now, drawn small, next to
// "Select a theme to apply" (ChoutesOS Night, ChoutesOS Day); the taskbar style
// (the ChoutesOS styles of choutes-plasma-theme); then a card per page.
import QtQuick
import QtQuick.Layouts
import org.choutes.settings

PageScaffold {
    id: page

    title: i18nc("@title settings category", "Personalization")
    showBack: false

    AppearanceSettings { id: looks }
    BackgroundSettings { id: background }

    // the ChoutesOS wallpaper, what the themes are drawn over
    readonly property url choutesWallpaper: background.wallpapers.length > 0 ? background.wallpapers[0].preview : ""

    banner: Component {
        RowLayout {
            spacing: Theme.s7
            PersonalizationPreview {
                Layout.alignment: Qt.AlignTop
                windows10: shellLook.windows10
                image: background.mode === "picture" ? (background.previewImage.toString() !== "" ? background.previewImage : page.choutesWallpaper) : ""
                color: background.mode === "color" ? background.color : Theme.backdropSolid
            }
            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignTop
                spacing: Theme.s3
                Text {
                    text: i18nc("@title:group", "Select a theme to apply")
                    font: Theme.bodyStrong
                    color: Theme.text
                }
                ThemesChoice {
                    Layout.fillWidth: true
                    appearance: looks
                    wallpaper: page.choutesWallpaper
                }
            }
        }
    }

    ShellLook { id: shellLook }

    ComboCard {
        Layout.fillWidth: true
        visible: shellLook.styles.length > 0
        enabled: !shellLook.busy
        iconName: "org.choutes.settings-taskbar"
        iconFallback: "preferences-desktop"
        title: i18nc("@label:listbox", "Taskbar style")
        description: shellLook.busy ? i18nc("@info", "Changing the taskbar…")
                   : i18nc("@info", "The taskbar, window buttons and accent color change together")
        searchId: "desktop-style"
        textRole: "text"
        valueRole: "value"
        model: shellLook.styles
        currentIndex: Math.max(0, indexOfValue(shellLook.look))
        onActivated: (index) => {
            shellLook.look = model[index].value
            currentIndex = Qt.binding(() => Math.max(0, indexOfValue(shellLook.look)))
        }
    }

    NavCard {
        Layout.fillWidth: true
        iconName: "org.choutes.settings-background"
        iconFallback: "preferences-desktop-wallpaper"
        title: i18nc("@title settings page", "Background")
        description: i18nc("@info", "Background picture, color, slideshow")
        target: "personalization/background"
    }
    NavCard {
        Layout.fillWidth: true
        iconName: "org.choutes.settings-colors"
        iconFallback: "preferences-desktop-color"
        title: i18nc("@title settings page", "Colors")
        description: i18nc("@info", "Accent color, transparency effects, dark or light")
        target: "personalization/colors"
    }
    NavCard {
        Layout.fillWidth: true
        iconName: "org.choutes.settings-themes"
        iconFallback: "preferences-desktop-theme-global"
        title: i18nc("@title settings page", "Themes")
        description: i18nc("@info", "ChoutesOS Night and ChoutesOS Day")
        target: "personalization/themes"
    }
    NavCard {
        Layout.fillWidth: true
        iconName: "org.choutes.settings-lock-screen"
        iconFallback: "system-lock-screen"
        title: i18nc("@title settings page", "Lock screen")
        description: i18nc("@info", "Lock and sign-in screen pictures, screen timeout")
        target: "personalization/lock-screen"
    }
    NavCard {
        Layout.fillWidth: true
        iconName: "org.choutes.settings-text-input"
        iconFallback: "input-keyboard-virtual"
        title: i18nc("@title settings page", "Text input")
        description: i18nc("@info", "On-screen keyboard")
        target: "personalization/text-input"
    }
    NavCard {
        Layout.fillWidth: true
        iconName: "org.choutes.settings-start"
        iconFallback: "start-here"
        title: i18nc("@title settings page", "Start")
        description: i18nc("@info", "Recent apps and items, folders")
        target: "personalization/start"
    }
    NavCard {
        Layout.fillWidth: true
        iconName: "org.choutes.settings-taskbar"
        iconFallback: "configure"
        title: i18nc("@title settings page", "Taskbar")
        description: i18nc("@info", "Taskbar behaviors, system pins")
        target: "personalization/taskbar"
    }
    NavCard {
        Layout.fillWidth: true
        iconName: "org.choutes.settings-fonts"
        iconFallback: "preferences-desktop-font"
        title: i18nc("@title settings page", "Fonts")
        description: i18nc("@info", "Install, manage")
        target: "personalization/fonts"
    }
    NavCard {
        Layout.fillWidth: true
        iconName: "org.choutes.settings-sounds"
        iconFallback: "preferences-desktop-notification"
        title: i18nc("@title settings page", "Sounds")
        description: i18nc("@info", "Sounds the system plays")
        target: "personalization/sounds"
    }
    NavCard {
        Layout.fillWidth: true
        iconName: "weather-few-clouds"
        iconFallback: "weather-clear"
        title: i18nc("@title settings page", "Weather")
        description: i18nc("@info", "Weather widget, place, temperature unit")
        target: "personalization/weather"
    }

    DesktopWidgets { id: widgets }
    ToggleCard {
        searchId: "music-widgets"
        Layout.fillWidth: true
        visible: widgets.musicAvailable
        iconName: "audio-x-generic"
        iconFallback: "media-playback-start"
        title: i18nc("@title", "Music widgets on the desktop")
        description: i18nc("@info", "Music card, lyrics and the music visualizer while a song plays")
        checked: widgets.music
        onToggled: widgets.music = checked
    }
}
