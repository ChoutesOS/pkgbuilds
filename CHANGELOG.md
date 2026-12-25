# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### ChoutesOS, 26 December 2026

- `choutes-files` 25.12.3.r20261226-1: the Files sidebar has section headings, Pinned and Devices, in the ChoutesOS accent colour, and each drive shows how full it is under its name. A pinned folder can take one of eight colours: right-click it and pick Folder colour. The new Two panes button in the command bar shows two folders side by side, to move or copy files between them; the tab then names both folders.
- `choutes-calamares-config` 2026.12.26: the installer uses GRUB as the only boot loader. The System page no longer offers systemd-boot, so every new installation starts with GRUB, which also lists restore points and other systems on the disk. The installer now comes from the ChoutesOS installer repository (github.com/ChoutesOS/installer), names the boot loader folder and the startup entry ChoutesOS, and removes entries with the earlier name.

### ChoutesOS, 25 December 2026

- `choutes-plasma-theme` 0.21.1-2: the system sounds play again on every computer: when you sign in, sign out, restart or shut down, and for notifications. On some computers the volume of the system sounds (Notification sounds, the streams with `media.role=event`) was muted or at zero; other accounts had them switched off, named a sound theme that is not installed, or kept their own copy of these sounds without sound, also as keys reset in the account that hide the system default (`Key[$d]`), so they stayed silent while music and videos played. The next time each user signs in, these settings go back to the ChoutesOS defaults once (`/usr/lib/choutes/sounds-fix`), and the volume of the system sounds goes back to full when it was muted or below 10%; a sound theme that is installed and a volume the user set stay.
- `choutes-plasma-theme` 0.21.1: the taskbar has its own search bar: Alt+Space or a click opens the search above the taskbar for apps, files and settings, and no search bar opens at the top of the screen any more (Alt+F2 included). The menu button is a grid of nine squares, and the menu opens without the error it showed. The time is smaller with the date under it, a notifications bell takes the place of Show Desktop, and the power button is no longer on the right of the taskbar. The taskbar hides behind a full window and comes back when the pointer reaches the bottom of the screen. Settings can pick one of five taskbar styles (islands, classic, seven, dock and side). Your own picture, GIF or video can be the wallpaper, and moving wallpapers play. The login and lock screens show the weather of your own place and the true battery state. Edit Mode is gone, Win+V opens the clipboard history, the desktop apps carry ChoutesOS names, there is no yearly request to donate, and KDE apps open and save files in a details list with the folder path as buttons.
- `choutes-polkit-agent` 1.0.0: the new ChoutesOS administrator prompt replaces the KDE password window. When an app asks for your password to make changes, the screen dims and a rust-glass card in the ChoutesOS colours shows the app, who published it and what it will run, with Yes and No. It is adapted from the GPL-3.0-or-later administrator prompt by techoraye.
- `choutes-motion` 1.1.0: clearer window motion, and windows minimise with a genie effect.
- `choutes-decoration` 1.1.0: the ChoutesOS application style: rounder, roomier right-click menus and lists in every app, to match the rest of the desktop.
- `choutes-music-widgets` 1.2.0: the music widgets show for Spotify in a web browser and for any music player.
- `choutes-apps` 5.5.19-6: Software has a new design, like a modern app store. Home has a large carousel and rows of apps; Apps and Games list their kinds; the search suggests apps while you type; an app page shows screenshots, the details, and ratings and reviews from the Open Desktop Ratings Service, where you can also write one. Library shows what is downloading and waiting, the app updates and your installed apps, with an Add AppImage button. Installs wait in turn and can be cancelled. Settings in Software checks for app updates by itself, repairs apps and removes unused runtimes with their data. Software follows ChoutesOS light and dark and the accent colour, and fits small screens such as 1280x720 and 1366x768. System updates stay in Settings > Updates, and the ChoutesOS tools such as Cleaner are pages of Settings, so Software no longer lists them. The window is adapted from the GPL-3.0-or-later store by techoraye.
- `choutes-task-manager` 2026.12.25: the Task Manager of ChoutesOS is now built from the ChoutesOS apps (github.com/ChoutesOS/apps), drawn with the ChoutesOS UI module. Ctrl+Shift+Esc opens it as before, and an existing install moves to it with the system update.
- `choutes-play` 1.0.0, `choutes-proton` 11.19, `choutes-apps` 5.5.19-4 and `choutes-settings` 0.19.0-39: Choutes Play replaces Faugus Launcher. It is the ChoutesOS game launcher for Windows and Linux games, based on Faugus Launcher (MIT), with its own icon. Its default runner is Choutes Proton, GE-Proton 11-19 packaged for ChoutesOS. When you sign in, an existing Faugus Launcher install moves to Choutes Play by itself: games, prefixes, covers and settings, with `~/Faugus` becoming `~/ChoutesPlay`, and menu, desktop and Steam shortcuts that now open Choutes Play. Folders are renamed in place, or copied and compared before the old copy is removed when they are on another drive; games and prefixes kept in other folders stay where they are, and a runner chosen for a game stays. Faugus Launcher is removed. Software, the Gaming profile, Windows App Support (Play as a Game) and ChoutesOS Setup name Choutes Play, and computers that have Faugus Launcher get Choutes Play with the system update.
- `choutes-files` 25.12.3-2: ChoutesOS Files opens again. The first version needed a newer Qt than ChoutesOS has, so the file manager did not start after the update; it is now built for the Qt that ChoutesOS uses.
- `choutes-files` 25.12.3.r20261225-1 (with `choutes-decoration` 1.1.0-1): Files is built from the newest Files source. Under the ChoutesOS window decoration its tabs and the minimise, maximise and close buttons share one row, with no second title bar above it. Closing a tab works again: before, a tab closed with its cross, a middle click or the tab menu came back. Files is now the Open and Save dialog of every app, Qt and GTK alike (through the desktop portal), in place of the KDE dialog.
- `choutes-apps` 5.5.19-3 and `choutes-system-settings` 5.5.19-2: Settings > Updates finds every system update again. Its check read only the newer versions of installed packages, so a new package that replaces an installed one, such as ChoutesOS Files in place of Dolphin, was left out and Settings said that ChoutesOS was up to date while `choutes update` found updates. The check now lists everything the update installs, these packages show as "Replaces dolphin", and they are also installed while KDE Plasma updates wait for testing. While Settings checks for updates only the arrow turns, and the icon stands upright afterwards.
- `choutes-apps` 5.5.19-5 and `choutes-system-settings` 5.5.19-3: every ChoutesOS update is installed at the restart again, with the Updating screen at start-up, also when only the ChoutesOS applications are new. Since `choutes-apps` 5.5.9 such an update was installed at once, so the restart after it showed the normal start-up. Pause updates is only in Settings > Updates now, no longer also in Software's Library.
- `choutes-apps` 5.5.19-5: ChoutesOS updates no longer ask for the password; apps from outside ChoutesOS (the AUR) still do. Helium can be removed in Software like any other app; only the parts of ChoutesOS (Files, Settings, Software and the other ChoutesOS apps) stay. Other file managers, app stores and AUR helpers (such as yay or pikaur) cannot be installed, in Software, with `choutes` or with pacman, because ChoutesOS has its own Files, Software and `choutes`.
- `choutes-settings` 0.19.0-40: `choutes update` installs the ChoutesOS update when the computer restarts, with the Updating screen, like Settings > Updates. Before, it installed the update at once and then always said to restart, also when nothing was new; now it says that ChoutesOS is up to date. `choutes install` also installs apps from the AUR, after saying that they come from outside ChoutesOS. `paru`, `yay` and the other AUR helpers in a terminal point to `choutes`.
- `choutes-branding` 5.2.0-7: from the boot menu to the login screen only the ChoutesOS boot screen shows: no kernel or start-up lines and no blinking cursor before or after it.

### ChoutesOS, 24 December 2026

- `choutes-files` 25.12.3: ChoutesOS Files replaces Dolphin as the file manager. Folders are purple in the ChoutesOS look, tabs sit in the title bar, and Home and This PC show your folders and drives (the system drive is called ChoutesOS). The right-click menu is short, with Show more options for the rest; the Recycle Bin has its own properties window; network drives reconnect when you sign in. Your files, bookmarks and settings stay as they are.
- `choutes-apps` 5.5.19-2: every ChoutesOS app opens again the way it was closed (maximized, full screen, or its size and place), kept in `~/.local/state/choutes/windows.json`. An AppImage added in Software gets the icon its developers put in it, also when that icon is a link into `usr/share/icons` inside the AppImage, in the menu and in Software; AppImages added before without an icon get theirs when Software opens.

### ChoutesOS, 23 December 2026

- `choutes-plasma-theme` 0.21.0: new icons everywhere: a fresh, modern icon set for folders, files, the panel and the menus, and new app icons for the ChoutesOS applications and the common KDE applications, each a rounded tile with a symbol for what the application does. Folders still follow the accent colour, and the theme names stay the same, so your settings keep working.
- `choutes-settings` 0.19.0-38: USB sticks, external disks and memory cards are mounted by themselves when they are plugged in, and at login, for every user. NTFS drives are mounted with ntfs-3g and belong to the user, so files and folders can be added and deleted without `chmod`; before, the read-only mark that Windows puts on many folders made them read-only. FAT and exFAT drives keep belonging to the user.
- `choutes-system-settings` 5.5.19 and `choutes-apps` 5.5.19: Settings, the ChoutesOS settings application, replaces KDE System Settings. Every page works inside Settings, including the KDE settings modules, and every way that opened System Settings opens Settings. System updates (ChoutesOS, the kernel and the system packages) are now in Settings > Updates: they are downloaded now and installed while the computer starts again, with a Restart now button once the update is ready (a shutdown and a new start installs it too). Software shows the updates of your applications (Flatpak and AUR) and needs no restart. Settings and Software stay ready in the background, so they open at once, and a notification shows for 15 seconds when new updates are found.
- `choutes-apps` 5.5.18-3: Cleaner, Welcome, Reset System, Restore Points, What's New and Windows App Support open again. The window parts `ChoutesFrame` and `ChoutesNavPane` were missing from `choutes-app-base` since 5.5.16, so those windows stopped with "ChoutesFrame is not a type". Building the package now fails when a window uses a part that is not installed.
- `choutes-apps` 5.5.18-2: the list of the parts of ChoutesOS matches the current image. The names of the earlier desktop are gone; KDE Plasma, the ChoutesOS packages and the applications of the image are on it. Software and `choutes remove` keep these, and `choutes list` leaves them out.
- `choutes-task-manager` 1.0.0, `choutes-apps` 5.5.18 and `choutes-settings` 0.19.0-37: the new ChoutesOS Task Manager replaces Mission Center. Ctrl+Shift+Esc opens it: processes, performance, startup apps, users, details and services. Mission Center is removed by itself once the new Task Manager is installed.
- `choutes-apps` 5.5.17 and `choutes-settings` 0.19.0-36: apps that you installed yourself, such as wallpapers and widgets for KDE Plasma, can be removed again in Software and with `choutes remove`. Only the real parts of ChoutesOS stay protected (exact names and the KDE Plasma group, not every name that starts with plasma, kwin, python, ...), and a removal that is refused no longer makes a restore point. `choutes list` no longer shows the parts of ChoutesOS as installed by you.
- `choutes-apps` 5.5.16: every ChoutesOS application has a new ChoutesOS design with rust-glass, including its animations: Software, Welcome, Cleaner, Driver Manager, Windows App Support, Restore Points, Reset System, What's New, and ChoutesOS Setup all use the same glass side panel with the application's icon and its pages, a title with the page name, and glass cards. ChoutesOS Setup shows its steps at the top and one glass panel for each step. All nine applications have new icons. Game Center and System Health are removed.

### ChoutesOS, 22 December 2026

- `choutes-apps` 5.5.13: Software has a new store design: a slim bar with Back and a wide search, a narrow side bar (Home, Apps, Games, Library, Settings), large page titles, a large card with a screenshot, chips for the kinds of apps and games, and a Library page with Installed, Updates, and AppImages. After an update, Software has no Restart button any more: it only says to restart when it suits you, and a restart, or a shutdown and a new start, installs the update. The other ChoutesOS applications keep their design for now.

### Choutes Project 2026.11.14

- Software and Drivers no longer say that the computer is offline while the internet works: NetworkManager's answer counts only when it reports a full connection; otherwise a real connection to the servers decides.
- The Check Now button of Software never waits longer than its two-minute pause, also when the clock of the computer is set back after a check.
- After a change between light and dark, the icons of the panel (sound, network, clipboard, and the others) take the new colours at once: the change is read once the global theme has finished writing its settings.
- Folders in the accent colour no longer replace the small monochrome icons: Show Desktop in the panel and the side bars keep their own icons.
- The previews of Choutes Project Light and Choutes Project Dark (System Settings and the first start) are real screenshots of the desktop.

### Choutes Project 2026.11.13

- Boot splash: a real light version for the Light theme (with the same animation), and an update screen whose progress is shown by the dots of the C.
- System and driver updates are installed while the computer restarts: Restart Now or Restart Later.
- Drivers: search for any driver (printers, controllers, Wi-Fi, graphics) and install it.
- New design and new icons for Software, Drivers, Cleaner, and Welcome; the mascot moves in the apps, the installer, and the first start.
- Welcome: a short tour with Everyday, Gaming, or Both (gaming mode switches on by itself when a game runs), dark or light and an accent colour.
- Windows App Support: .exe and .msi files open with a double-click (Wine, or Proton through Faugus Launcher for games).
- New system sounds, window animations, a new fastfetch with the real logo, a browser start page, and a notice after a crash.
- Plasma Setup: a Make It Yours page (dark or light and an accent colour).
- The login and lock screens follow a change between Light and Dark at once.
- Choutes Project everywhere: names of the themes, colours, icons, sounds, login screen, lock screen, and messages.
- `choutes-branding` 5.0.2: the Choutes Project mascot (`/usr/share/choutes/mascot`) and a new background for the first start.
- `choutes-plasma-theme` 0.12.0: the purple logo on the menu button; login and lock screens on contour lines without the logo, with a larger and sharper logo; new previews of the themes.
- `plasma-setup` 6.8.2-5: Choutes Project Setup with the waving mascot, the new background, and the celebrating mascot when it is done.
- `choutes-settings` 0.18.0: computers installed with an older image get ONLYOFFICE, qBittorrent, Haruna, and GParted once.
- `choutes-apps` 5.1.0: Welcome shows the mascot of Choutes Project.

### Choutes Project 2026.11.07

- `choutes-welcome` 2.7.1: the App Store is renamed the Choutes Project Store. Everything that needs the administrator password (updates, applications, drivers, AUR packages) goes through one root session (`system-update session`, `root-session`: a socket that only the user can open, ending 20 minutes after its last task), so the password is asked once and remembered for 20 minutes, for the Choutes Project Store and Driver Manager together, also after they are reopened; paru installs the AUR packages it builds through `store-sudo`. A restart is asked for only when an update changes the system. A failed task offers Copy Log and the Choutes Project Discord server. Every update shows its short release notes (Choutes Project notes, Flathub release notes), or nothing. The status icon turns only while checking. Driver Manager has a picture and checks drivers only when the computer is online.
- `choutes-plasma-theme` 0.10.0: the login screen shows the picture of a user only when the user chose one (`face_USER`), otherwise the first letter of the name, as the lock screen; a Choutes Project lock screen that is the screen of the Choutes Project login screen (background, logo, computer name, version, clock, user card, password field), laid over the lock screen of the installed Plasma, which still checks the password and takes over when needed (`lockscreen-build`, run again after every Plasma update). The login and lock screens get the settings of the users from `greeter-sync` right after a login, a change of the settings, a new account, or a change of the language of the system (`choutes-greeter-sync.path`; no polkit rule any more). The login screen clock follows the time format of Plasma (12 or 24 hours, AM/PM in the language of the user, for example PG/PTG). Fewer favourites in the menu (also on installed systems), and Konsole is no longer pinned. Larger login splash logo.
- `choutes-settings` 0.12.1: the Choutes Project pacman guard: updates of installed packages are allowed only from the Choutes Project Store and installer, and other desktop environments cannot be installed. `pacman` in a terminal (`/usr/local/bin/pacman`, also with sudo, paru, and yay) stops system updates and fresh package lists before anything is downloaded. `choutes-update` opens the Choutes Project Store.
- `choutes-branding` 0.9.0: the boot splash logo is larger and follows the size of the screen. A light boot splash (`choutes-light`) for Choutes Project Light: `boot-splash` (choutes-boot-splash.service, started by `greeter-sync`) chooses it after the colours of the first user and makes the boot images again only when it changes.
- `choutes-release` 2026.11.07: Choutes Project 2026.11.07.
- `plasma-setup` 6.8.2-4: no Restart and Shut Down buttons on the welcome screen of the first start wizard.
- README: the trademark notice of other projects is removed.

### Added

- `choutes-welcome` 2.6.0: the App Store runs in the background (`choutes-welcome --background`), started at login through `~/.config/autostart/choutes-app-store.desktop`, which is added once for every user and shows in System Settings > Autostart. It checks Choutes Project and Flatpak one minute after login and every 6 hours, the system packages and the AUR once a week, and tells about waiting updates at every login and about new ones later, with "Update Now" (opens the App Store and installs everything) and "View Updates". The systemd timer of 2.5.0 is removed.
- `choutes-welcome` 2.6.0: a new version of Choutes Project (a newer `choutes-release` in the Choutes Project repository) is told in its own notification ("Choutes Project YYYY.MM.DD is available", the version of the computer is out of date), on the Updates page, and in Welcome.
- `choutes-welcome` 2.6.0: Discover shows large pictures of the picks and the lists "Popular on Flathub", "Trending now", and "New and updated" (`flathub.org/api/v2/collection`); every card shows the developer (Flathub) or maintainer (AUR); AUR pages show the votes, the maintainer, the last update, and the licence (`aur.archlinux.org/rpc/v5/info`).
- `choutes-welcome` 2.6.0: a Driver Manager icon (`choutes-drivers`).
- `choutes-release` 2026.11.06: the Choutes Project version (`VERSION`, `VERSION_ID`) is part of `os-release`; the package version is the Choutes Project version.
- `choutes-plasma-theme` 0.9.0: the bottom panel follows the screen height (40, 42, 44, or 48 pixels); a Plasma update script adjusts panels that still have the earlier height of 46.

- `choutes-welcome` 2.5.0: the App Store searches Flathub online (`flathub.org/api/v2/search`) and reads missing descriptions and screenshots from `flathub.org/api/v2/appstream`; it downloads the Flathub list (`flatpak update --appstream`) when it is missing. The shop shows Flathub applications; the same application from the Arch or Choutes Project repositories is another source on its page.
- `choutes-welcome` 2.5.0: background update check with notifications (`notify-send`, "Open App Store"): Choutes Project and Flatpak at every start and every 6 hours, Arch Linux and the AUR once a week; only new updates are notified. `libnotify` is a new dependency.
- `choutes-welcome` 2.4.0: the Choutes Project App Store (`choutes-welcome --app store`): applications and games from Flathub, the Arch and Choutes Project repositories (AppStream data of `archlinux-appstream-data`), and the AUR (searched online, built with `paru` in a terminal), with their official icons, screenshots, descriptions, versions, and licences; install, open, and remove them (parts of Choutes Project cannot be removed). Its Updates page installs the Choutes Project system update, the Flatpak applications, and the AUR packages, and recommends a restart after a system update. It replaces Bazaar and Software Update; `--app update` opens its Updates page.
- `choutes-plasma-theme` 0.8.0: window decorations "Choutes Project" and "Choutes Project Light" (Aurorae): the title bar in the header colour of Choutes Project, rounded top corners, a thin outline, a soft shadow, and minimise, maximise, and close on the right as on Windows (close turns red). Choutes Project Dark and Choutes Project Light choose them; `aurorae` is a new dependency.
- `choutes-plasma-theme` 0.8.0: a complete modern Choutes Project sound theme (46 sounds, every event name of the freedesktop sound theme that KDE uses, including the sample `theme-demo` played by System Settings). Nothing falls back to Ocean any more.
- `choutes-plasma-theme` 0.8.0: the login screen lists the accounts of the computer at the bottom left (with their pictures, as on Windows) and "Other user" to type a user name; a "Larger text" button; the keyboard layout can be changed with a click; the computer name and the Choutes Project version at the top right.
- `choutes-wallpapers` 0.2.0-2: the default wallpaper "Choutes Project (light and dark)": white contour lines with a light colour scheme, black ones with a dark colour scheme.
- `choutes-welcome` 2.3.0: Software Update updates the Flatpak applications too ("Applications", from Flathub), after the system update.
- `choutes-plasma-theme` 0.7.0-9: the Choutes Project login screen (SDDM theme `choutes`, Qt 6), now the default instead of Breeze: clock and date, a login card with the picture or first letter of the account, a password field that can show the password, Caps Lock and wrong-password warnings, user and session choice, and Sleep, Restart, and Shut Down, on the Choutes Project contour lines without the logo. Another theme can still be chosen in System Settings.

### Changed

- `choutes-welcome` 2.6.0: the App Store installs from Flathub and the AUR only; system packages are shown when they are installed (labelled "Choutes Project" or "System"). Installed shows applications, or everything with "Everything". The message after an installation goes away by itself.
- `choutes-welcome` 2.6.0: new About Choutes Project window with the tabs Overview, Project, Support, and Legal. Driver Manager builds the NVIDIA 580 legacy driver from the AUR itself, without a terminal.
- `choutes-branding` 0.7.0 and `choutes-plasma-theme` 0.9.0: the boot and login splash have a light behind the logo that breathes, a sheen of light that glides across the logo every few seconds, and a progress bar with a glowing end and a shine; nothing turns.
- `choutes-plasma-theme` 0.9.0: the favourites of the menu name Helium and Dolphin by their launchers instead of `preferred://browser` and `preferred://filemanager`, which some systems showed as Helium twice; `favorites-fix` corrects existing users once before Plasma starts.
- `choutes-welcome` 2.5.0: AUR packages are built and installed by the App Store itself (`paru --noconfirm --skipreview --removemake --sudo pkexec`), without a terminal; the details of the build are hidden until shown. The Updates page no longer opens on its own; a notification tells about new updates.
- `choutes-branding` 0.6.0 and `choutes-plasma-theme` 0.8.2: the boot and login splash show a thin rounded progress bar under the Choutes Project logo instead of the orbit; nothing turns.
- `choutes-plasma-theme` 0.8.1: the window decoration is Breeze again (the Choutes Project Aurorae decorations of 0.8.0 are removed; users who had them get Breeze at the next login). The App Store replaces Bazaar and Software Update on the panel and in the favourites.
- `choutes-plasma-theme` 0.8.1 and `choutes-branding` 0.5.0: new login splash and boot splash: the horizontal Choutes Project logo, larger, with the Choutes Project orbit below it, a light that travels around a ring like the one of the Choutes Project mark.
- `choutes-welcome` 2.4.0: `system-update` also installs (`install`) and removes (`remove`) single applications for the App Store; without fresh package lists it installs the application together with a full system update, never as a partial update.
- `choutes-plasma-theme` 0.8.0: new login splash for Choutes Project Dark and Choutes Project Light: the Choutes Project mark with a soft purple light and a five-dot spinner, as the boot splash; System Settings shows its preview.
- `choutes-plasma-theme` 0.8.0: the login screen no longer moves in the background; animations only answer what the user does (buttons, each dot of the password, checking the password, a wrong password). Every size follows the screen size, from 1024x600 to 4K and portrait screens.
- `choutes-plasma-theme` 0.8.0: the login screen follows the colours of the chosen user: light (Choutes Project Light) or dark, and the accent colour chosen in System Settings. `choutes-greeter-sync` copies them with the clock format; the user path unit also watches `kdeglobals`.
- `choutes-plasma-theme` 0.8.0: Choutes Project Light changes the wallpaper and the lock screen to the white contour lines (the global themes use "Choutes Project (light and dark)"). Plasma updates desktops with the Choutes Project Contour wallpaper once for every user.
- `choutes-plasma-theme` 0.8.0: the application menu has 16 favourites (browser, files, Steam, Bazaar, Software Update, System Settings, Konsole, Kate, Spotify, Vesktop, ZapZap, Spectacle, Gwenview, Okular, KCalc, Driver Manager).
- `choutes-branding` 0.4.0: new boot splash (Plymouth): the Choutes Project mark with a soft purple light and a spinner, sized for every screen; "Shutting down" and "Restarting" at the end; a rounded field for the passphrase of an encrypted disk. A pacman hook makes the boot images again after an update of the boot splash, so the new splash shows at the next start.
- `choutes-welcome` 2.3.0: Software Update installs one Choutes Project system update: the Choutes Project and Arch packages together (`pacman -Syyu`); the separate Choutes Project and Arch choices are gone. Updates are checked after every login and every 12 hours.
- `choutes-welcome` 2.3.0: Welcome, Driver Manager, Software Update, and About Choutes Project follow the accent colour chosen in System Settings (the Choutes Project purple by default) and change with it.
- `choutes-settings` 0.11.0-3: the terminal update runs `pacman -Syyu` and then `flatpak update`, and points to Software Update.
- `choutes-plasma-theme` 0.7.0-10: new design of the Choutes Project login screen: a frosted glass card over the blurred contour lines, a greeting by the time of day, a ring around the user picture that turns while the password is checked, two soft purple lights that drift slowly, session and keyboard layout at the bottom left, round Sleep, Restart, and Shut Down buttons with their names at the bottom right, and short animations when the screen appears, after a wrong password, and when the session starts.
- `choutes-plasma-theme` 0.7.0-10: the clock of the login screen follows the time format of each user in Plasma (Digital Clock 12-Hour or 24-Hour, otherwise the time format of Region & Language). `choutes-greeter-sync.service` copies it to the theme at boot and whenever a user changes it (a user path unit starts it; a polkit rule allows only this service).
- `choutes-welcome` 2.2.2: Software Update shows the time of the last check in the 12 or 24 hour format of Plasma.

### Fixed

- `choutes-welcome` 2.2.1: after a check, the icon of Software Update (and every other Choutes Project icon that turns while it works) could stay tilted or upside down; the turning icon is now a separate copy, so the icon itself is always upright.
- `choutes-welcome` 2.2.1: the light behind the Choutes Project logo on the Welcome page reached past the rounded corners of the card and showed square edges; it now stays inside the card. The logo no longer moves up and down.

## [2026.11.06] - 2026-11-06

First release of Choutes Project.

### Added

- `choutes-welcome` 2.2.0: Driver Manager scans every device and shows whether its driver is installed, missing, or out of date, with Install, Update, and Fix All. NVIDIA graphics get the NVIDIA driver with the open kernel modules (GeForce 16, RTX 20, and newer, built for every installed kernel, with `nvidia-prime` on computers with two graphics chips), or the NVIDIA 580 legacy driver from the AUR for GeForce 900 and 10 cards, built as the user in a terminal. The boot images are made again after the NVIDIA driver is installed or removed.
- `choutes-welcome` 2.2.0: Software Update shows for every update what it is, its kind (bug-fix, feature, major update, new release, or rebuild), its category, its download size, whether a restart is needed, and, for Choutes Project updates, what changed (from `choutes-notes.json`, published with the repository).
- `choutes-welcome` 2.2.0: Welcome shows an overview of the computer (processor, graphics, memory), the waiting updates, and quick actions; the Choutes Project applications use their own line icons, which look right in Choutes Project Dark and Choutes Project Light.

### Changed

- `choutes-release` 0.3.0: the packages are downloaded from the public `Choutes-Project/packages` repository. `scripts/release.sh --publish` publishes from the computer of the maintainer; the GitHub workflow was removed.
- `choutes-welcome` 2.1.0: new design of Welcome to Choutes Project, Driver Manager, Software Update, and About Choutes Project. The windows follow the light or dark colours of the system and change with them, and share one set of buttons, check boxes, labels, and progress bars. Software Update shows its state with an icon (checking, up to date, updates available, problem), opens and closes the package lists with an animation, shows a progress bar and the details on request while it installs, and the result afterwards. Driver Manager marks devices that need action and animates the choices. Welcome moves its page highlight and shows the page with a short fade; page dots show where you are.
- `choutes-welcome` 2.1.0: About Choutes Project describes Choutes Project as made in Malaysia together with the Choutes Project community.
- `choutes-welcome` 2.0.1: Software Update names its two sources "Choutes Project updates" and "Arch updates" (from the Arch repositories) and uses a generic package icon for the Arch updates.

### Fixed

- `choutes-plasma-theme` 0.7.0-8: with Choutes Project Light, the panel and system tray icons (network, sound, battery) were white on the light panel. Choutes Project Light now uses the light companion of the icon theme, with dark panel icons; Choutes Project Dark keeps the white ones.
- `choutes-welcome` 2.0.1: About Choutes Project could not be scrolled to the end, so the Support Choutes Project box, the links, and the notice at the bottom were out of reach. The window now scrolls to its end and shows the Choutes Project copyright and trademark notice. The package check now fails when a page of Welcome, Driver Manager, Software Update, or About Choutes Project cannot be scrolled to its end.
- `choutes-plasma-theme` 0.7.0-7: with Choutes Project Light, the start menu showed the white Choutes Project logo on the light panel. The Choutes Project Light icon theme now has the logo in the dark text colour of the theme; Choutes Project Dark keeps the white logo.

### Added

- `choutes-welcome` 1.0.0: the Welcome to Choutes Project window, shown at login until it is turned off, with step-by-step guides for drivers, updates, applications, and gaming, and help through the Choutes Project Discord server; and Drivers & Hardware, which shows the processor, microcode, graphics, Vulkan, OpenGL, video decoding, network, and audio drivers in use.
- Repository documentation, license, and changelog.
- Links to the Choutes Project Discord server and donation page, and a Sponsor button through `FUNDING.yml`.
- `choutes-keyring` package with the Choutes Project package signing key.
- `choutes-release` package with the Choutes Project identity, mirror list, and `os-release` hook.
- `scripts/release.sh` to build, sign, and publish the repository.
- GitHub Actions workflow that publishes the signed repository to a release.
- `plasma-setup` 6.8.2, the KDE first start wizard, built from the KDE release tag; `scripts/build-deps.sh` lists the build dependencies of compiled packages, which the workflow installs.
- `choutes-branding`, `choutes-wallpapers`, and `choutes-settings` packages.
- `choutes-wallpapers` 0.2.0: 1920x1080 versions of all 31 wallpapers, next to the 3840x2160 versions.

### Changed

- `choutes-settings` 0.11.0-2: the terminal System Update entry is hidden from the menu; Software Update replaces it.
- `choutes-plasma-theme` 0.7.0-6: global themes Choutes Project Dark and Choutes Project Light (with the Choutes Project Light colours and icons and the white Contour wallpaper); Plasma's day and night switching uses them.
- `choutes-welcome` 2.0.0: Driver Manager is its own application: it detects the hardware, shows the driver of every device with its choices, marks the recommended ones, installs or removes them with Apply Changes, and points to driver updates. Software Update checks the Choutes Project repository every day and Arch Linux every 3 days, opens when updates are waiting, shows where each update comes from (Choutes Project is recommended), installs both together or one of them, and can remind again in 7 days. About Choutes Project tells why Choutes Project exists, who makes it, and how to support it. The Welcome window opens these applications.
- `choutes-plasma-theme` 0.7.0-5: the login screen always uses the Bibata cursor: `zz-choutes-cursor.conf` is read after every other SDDM setting file (also after `kde_settings.conf`), and the greeter account gets Bibata as its default cursor theme and mouse setting through systemd-tmpfiles at every start.
- `choutes-welcome` 1.1.0: Drivers & Hardware lists the drivers that the computer still needs (processor microcode, Broadcom Wi-Fi, missing firmware, HP printers) and installs them with one click through a polkit-protected helper that installs only known driver packages; devices without a driver link to help on the Choutes Project Discord server.
- `choutes-plasma-theme` 0.7.0-4: the default cursor of the system (`/usr/share/icons/default`) is no longer replaced, because it belongs to the Arch Linux package `default-cursors` and the two packages could not be installed together; the login screen keeps the Bibata cursor through its own settings.
- `choutes-release` 0.2.0-2: the support and bug report addresses of the system (`os-release`) point to the Choutes Project Discord server.
- README: help and bug reports through the Choutes Project Discord server.
- `plasma-setup` 6.8.2-2: Choutes Project welcome screen (logo, name, and the Choutes Project Contour wallpaper instead of the Plasma defaults), no page that would switch the global theme to Breeze, and the theme of the setup session is no longer copied to the new user, who now starts with the Choutes Project desktop.
- `choutes-plasma-theme` 0.7.0-2: the Choutes Project Contour wallpaper is the default wallpaper of the global theme, so every place where Plasma uses a default wallpaper shows it.
- `choutes-plasma-theme` 0.7.0: Bazaar keeps its own application icon instead of the unrelated WhiteSur icon.
- `choutes-settings` 0.11.0: GRUB no longer prints "Loading Linux" and "Loading initial ramdisk" before the boot splash (a pacman hook updates `/etc/grub.d/10_linux` after every GRUB update); the welcome notification is replaced by the Welcome window.
- `choutes-branding` 0.3.0: the boot splash shows messages, such as the request to remove the installation medium before restarting; background of the first start wizard.
- `plasma-setup` 6.8.2-3: the first start wizard uses the Choutes Project setup background, without a second logo, and the Begin Setup button has a plain arrow icon.
- `choutes-plasma-theme` 0.7.0-3: Bibata Modern Classic is the default cursor, including on the login screen.
- `choutes-settings` 0.10.0: the welcome notification is not shown in the first start session of Plasma Setup.
- `choutes-settings` 0.9.0: gaming and performance tuning. `ntsync` is loaded at startup and `/dev/ntsync` is usable by Wine and Proton; split lock mitigation and the NMI watchdog are off; dirty pages are written in smaller batches; the zram device is as large as the memory, up to 8 GB.
- `choutes-settings` 0.8.0: Flatpak applications may read the GTK settings written by Plasma, so GTK and GNOME applications such as Bazaar use the same window buttons and colours as the rest of the desktop.

- `choutes-plasma-theme` 0.6.0: the Choutes Project icon theme is based on WhiteSur (dark, pinned to the 2026-09-10 release) with folders in the Choutes Project purple; Dolphin keeps the Choutes Project violet folder as its application icon.

- `choutes-release` 0.2.0: pacman downloads Choutes Project packages directly from the `repo-x86_64` release on GitHub.
- `choutes-plasma-theme` 0.5.0: Bibata Modern Classic cursor and the Choutes Project Contour (black) wallpaper by default on the desktop, lock screen, and login screen; Dolphin's application icon uses the violet folder.
- `choutes-settings` 0.7.0: one native welcome notification after the first login, with a shortcut to the network settings.

- `choutes-settings` 0.4.0: the Fastfetch logo is the official Choutes Project icon in its own white and purple colours.
- `choutes-plasma-theme` 0.2.0: the application launcher uses a generic menu icon instead of the Choutes Project logo.
- `choutes-plasma-theme` 0.3.0: complete global theme. Refined colour scheme with purple-tinted dark surfaces, white text, and the official purple accent; Choutes Project Plasma style with translucent, blurred panels; original Choutes Project sound theme (login, logout, notifications, warnings, errors, devices, power) with login and logout sounds enabled; Inter for the interface and JetBrains Mono for terminals; login splash with a progress line that matches the boot splash; Choutes Project logo and black wallpaper on the login screen; floating bottom panel; window decorations without title bar separator and with larger shadows.
- `choutes-plasma-theme` 0.4.0: the application launcher shows the white one-colour Choutes Project mark (`choutes-menu`).
- `choutes-settings` 0.6.0: the Fastfetch logo is character art drawn from the official icon, with the white mark on purple.
- `choutes-settings` 0.5.0: Helium opens https://choutes.com the first time each user starts it. The Helium package files are not changed; a pacman hook keeps a Choutes Project copy of its launcher in `/var/lib/choutes/xdg`, which is listed first in `XDG_DATA_DIRS`.

### Fixed

- `choutes-plasma-theme` 0.2.0: ordinary folders in Dolphin were blue. The icon theme linked only the explicitly named violet icons, while Papirus defines `folder` and `inode-directory` in its places directories as links to the blue icons. Every default folder name is now linked to its violet counterpart, and the build fails if a generic folder icon is not violet.
