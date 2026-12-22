#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""ChoutesOS: Plasma Setup in the design of the ChoutesOS installer (requirements 5F).
Run by build() of the plasma-setup PKGBUILD on the unpacked source: python3 choutes-restyle.py SRCDIR
  - the card of the steps: the dark purple-night colours of the installer, a thin border, larger;
  - the step heading in Inter, a progress bar of the steps in the ChoutesOS purple;
  - Next and Finish are the highlighted (purple) buttons;
  - the first page shows the dark ChoutesOS background (the one of the login screen, without
    a logo) instead of the KDE one, on a dark colour while it loads;
  - (pack 197) after Finish, the new account signs in by itself once: straight to the desktop
    (the temporary automatic login of KDE, removed again by choutes-setup-apply.service as soon as
    the account is signed in).
Every change is made only when its place is found exactly once; it prints what it did.
Running it twice changes nothing. Exits 1 when the card of the steps or the automatic first login
was not changed."""
import sys
from pathlib import Path

src = Path(sys.argv[1])
done, skipped = [], []


def find(name):
    hits = [p for p in src.rglob(name) if "/src/qml/" in str(p)]
    return hits[0] if len(hits) == 1 else None


def edit(path, label, old, new, marker):
    s = path.read_text(encoding="utf-8")
    if marker in s:
        done.append(label + " (before)")
        return
    if s.count(old) != 1:
        skipped.append(label)
        return
    path.write_text(s.replace(old, new), encoding="utf-8")
    done.append(label)


wizard = find("Wizard.qml")
landing = find("LandingComponent.qml")
if not wizard:
    sys.exit("choutes-restyle: Wizard.qml not found")

edit(wizard, "card colours", """            color: Kirigami.Theme.backgroundColor
            clip: true
""", """            color: "#15131F"
            // ChoutesOS: the colours of the installer
            Kirigami.Theme.backgroundColor: "#15131F"
            Kirigami.Theme.alternateBackgroundColor: "#1A1726"
            Kirigami.Theme.textColor: "#EEECF6"
            Kirigami.Theme.disabledTextColor: "#8C86A3"
            Kirigami.Theme.highlightColor: "#7C46F3"
            Kirigami.Theme.highlightedTextColor: "#FFFFFF"
            border.color: "#2E2843"
            border.width: 1
            clip: true
""", "// ChoutesOS: the colours of the installer")
edit(wizard, "card size", """            width: Kirigami.Settings.isMobile ? undefined : parent.width * 0.4
            height: Kirigami.Settings.isMobile ? undefined : parent.height * 0.7
""", """            width: Kirigami.Settings.isMobile ? undefined : Math.min(parent.width * 0.92, Math.max(680, parent.width * 0.46))
            height: Kirigami.Settings.isMobile ? undefined : Math.min(parent.height * 0.92, Math.max(560, parent.height * 0.74))
""", "Math.max(680, parent.width * 0.46)")
edit(wizard, "heading", """                    font.pointSize: 18
""", """                    font.pointSize: 18
                    font.family: "Inter"
                    font.weight: Font.DemiBold
                    color: "#FFFFFF"
""", 'font.family: "Inter"')
edit(wizard, "progress bar", """                // bottom footer
""", """                // ChoutesOS: the progress of the steps, as in the installer
                Rectangle {
                    Layout.fillWidth: true
                    Layout.leftMargin: Kirigami.Units.gridUnit * 2
                    Layout.rightMargin: Kirigami.Units.gridUnit * 2
                    implicitHeight: 4
                    radius: 2
                    color: "#2E2843"
                    Rectangle {
                        width: parent.width * Math.min(1, (root.currentIndex + 1) / Math.max(1, root.stepCount))
                        height: parent.height
                        radius: 2
                        color: "#7C46F3"
                        Behavior on width { NumberAnimation { duration: 250 } }
                    }
                }

                // bottom footer
""", "the progress of the steps, as in the installer")
edit(wizard, "Next button", """                        text: i18nc("@action:button", "Next")
""", """                        text: i18nc("@action:button", "Next")
                        highlighted: true
""", """"Next")
                        highlighted: true""")
edit(wizard, "Finish button", """                        text: i18nc("@action:button", "Finish")
""", """                        text: i18nc("@action:button", "Finish")
                        highlighted: true
""", """"Finish")
                        highlighted: true""")
if landing:
    # Any KDE "Next" wallpaper of the first page becomes the ChoutesOS wallpaper (Waves).
    t = landing.read_text(encoding="utf-8")
    if "wallpapers/ChoutesProject-" in t:
        done.append("wallpaper (ChoutesOS already)")
    elif "wallpapers/Next/" in t:
        t = t.replace("wallpapers/Next/contents/images_dark/", "wallpapers/ChoutesProject-Waves/contents/images_dark/")
        t = t.replace("wallpapers/Next/contents/images/", "wallpapers/ChoutesProject-Waves/contents/images/")
        t = t.replace('"5120x2880.png"', '"3840x2160.jpg"').replace('"1440x2960.png"', '"1440x2960.jpg"')
        landing.write_text(t, encoding="utf-8")
        done.append("wallpaper")
    else:
        done.append("wallpaper (no KDE wallpaper on the first page)")
else:
    done.append("wallpaper (no first page with a picture)")


# Pack 196: the window always full screen (the window manager sometimes showed it as a window).
main = find("Main.qml")
if main:
    edit(main, "full screen", """    visibility: Window.FullScreen
""", """    visibility: Window.FullScreen

    // ChoutesOS: always full screen, also when the window manager first shows a window
    // (a few tries only, so that it never loops).
    property int fullScreenTries: 0
    Component.onCompleted: root.showFullScreen()
    onVisibilityChanged: {
        if (root.visibility !== Window.FullScreen && root.visibility !== Window.Hidden && root.fullScreenTries < 5) {
            root.fullScreenTries++;
            Qt.callLater(root.showFullScreen);
        }
    }
""", "property int fullScreenTries")
else:
    skipped.append("full screen (Main.qml not found)")

if landing:
    # The background of the welcome screen: the dark ChoutesOS background of the login screen
    # (no logo; ChoutesOS is dark by default) instead of the old setup background.
    edit(landing, "welcome background", """            const landscapeFile = "setup-background.jpg";
            const portraitFile  = "setup-background.jpg";

            const lightFolder = "choutes/";
            const darkFolder  = "choutes/";""", """            const landscapeFile = "background.jpg";
            const portraitFile  = "background.jpg";

            const lightFolder = "sddm/themes/choutes/";
            const darkFolder  = "sddm/themes/choutes/";""", '"sddm/themes/choutes/";\n            const darkFolder')
    # A dark colour under the picture (never a white screen while it loads).
    edit(landing, "dark colour under the background", """    Image {
        id: backgroundImage
""", """    // ChoutesOS: dark under the background picture
    Rectangle {
        anchors.fill: parent
        color: "#0B0816"
    }

    Image {
        id: backgroundImage
""", "// ChoutesOS: dark under the background picture")
    # The stick figure as a still picture in its new design (it moves only in Plymouth).
    edit(landing, "still stick figure", """            AnimatedSprite {
                id: mascot
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredHeight: Kirigami.Units.gridUnit * 9
                Layout.preferredWidth: Math.round(Kirigami.Units.gridUnit * 9 * 220 / 340)
                source: "file:///usr/share/choutes/mascot/wave-frames.png"
                frameCount: 24
                frameWidth: 220
                frameHeight: 340
                frameDuration: 80
                loops: AnimatedSprite.Infinite
                running: true
                interpolate: false
                smooth: true
            }""", """            Rectangle {
                id: mascot
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: Kirigami.Units.gridUnit * 8
                Layout.preferredHeight: Kirigami.Units.gridUnit * 8
                radius: width / 2
                color: "#F6F2FC"
                Image {
                    anchors.fill: parent
                    anchors.margins: 4
                    source: "file:///usr/share/choutes/apps/mascot/hello.png"
                    sourceSize.width: 320
                    sourceSize.height: 320
                    fillMode: Image.PreserveAspectFit
                    smooth: true
                    mipmap: true
                }
            }""", "/usr/share/choutes/apps/mascot/hello.png")

# Pack 197: after Finish, straight to the desktop of the new account (once). KDE's temporary
# automatic login (Relogin) is used; its own removal hook only works in the setup session, so
# choutes-setup-apply.service removes it when the new account is signed in.
util = [p for p in src.rglob("initialstartutil.cpp") if "/src/" in str(p)]
if len(util) == 1:
    edit(util[0], "automatic first login", """    // setNewUserTempAutologin();
    // createNewUserAutostartHook();
""", """    // ChoutesOS: the new account signs in by itself once (choutes-setup-apply.service
    // removes the temporary automatic login when it is signed in).
    setNewUserTempAutologin();
""", "// ChoutesOS: the new account signs in by itself once")
else:
    skipped.append("automatic first login (initialstartutil.cpp not found)")

for d in done:
    print("choutes-restyle: " + d)
for s in skipped:
    print("choutes-restyle: NOT changed (not found once): " + s)
if "card colours" in skipped or any(x.startswith("automatic first login") for x in skipped):
    sys.exit(1)
