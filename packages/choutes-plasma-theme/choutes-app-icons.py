#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""The application icons of ChoutesOS's own apps, drawn from code.

Every icon is a plain rounded square app tile, filled with a gradient of its own
colour, with a glass light from the top, a thin white edge, and a white symbol that
shows what the app does. Usage: choutes-app-icons.py OUTPUT_DIR
"""
import math
import sys
from pathlib import Path

TILE = "M284 72 H740 C890 72 952 134 952 284 V740 C952 890 890 952 740 952 H284 C134 952 72 890 72 740 V284 C72 134 134 72 284 72 Z"

# name: (top right colour, middle colour, bottom left colour, symbol, other names)
APPS = {
    # ChoutesOS's own apps
    "choutes-store":          ("#4A2AD8", "#6A2DEB", "#B05AEA", "store", ()),
    "choutes-cleaner":        ("#0E8F86", "#14B8A6", "#5EE6C9", "cleaner", ()),
    "choutes-drivers":        ("#2D3FD8", "#4F6BF5", "#8FA8FF", "drivers", ()),
    "choutes-welcome":        ("#6A2DEB", "#9660F8", "#EC6FD0", "welcome", ()),
    "choutes-windows-apps":   ("#1767D6", "#3D8BFD", "#7CC4FF", "windows", ()),
    "choutes-restore-points": ("#D9620F", "#F59E0B", "#FFD166", "restore", ()),
    "choutes-reset":          ("#C2273B", "#EF4444", "#FF8A80", "reset", ()),
    "choutes-whats-new":      ("#B0186E", "#EC4899", "#FF9ECF", "whatsnew", ()),
    "choutes-setup":          ("#312E9E", "#6366F1", "#A5B4FC", "setup", ()),
    # the everyday apps of KDE that ChoutesOS ships: the same family, each in its own colour
    "systemsettings":         ("#3B3F5C", "#5A5F86", "#9A93C9", "settings",
                               ("preferences-system", "org.kde.systemsettings")),
    "choutes-terminal":       ("#141320", "#2A2740", "#5B4E8C", "terminal",
                               ("org.kde.konsole", "konsole", "utilities-terminal", "terminal")),
    "org.kde.kate":           ("#1B5FD0", "#3F86F2", "#86BDFF", "editor",
                               ("kate", "org.kde.kwrite", "kwrite", "accessories-text-editor", "text-editor")),
    "org.kde.spectacle":      ("#C2185B", "#EC4899", "#FF9AD5", "screenshot",
                               ("spectacle", "applets-screenshooter", "accessories-screenshot")),
    "org.kde.gwenview":       ("#16803C", "#22C55E", "#8CF0A8", "photos",
                               ("gwenview", "image-viewer", "multimedia-photo-viewer")),
    "org.kde.okular":         ("#B4232E", "#E5484D", "#FF9A8A", "document",
                               ("okular", "document-viewer")),
    "org.kde.ark":            ("#A35A10", "#D9822B", "#FFC06A", "archive",
                               ("ark", "utilities-file-archiver")),
    "org.kde.elisa":          ("#C2410C", "#F97316", "#FFB36B", "music",
                               ("elisa", "multimedia-audio-player")),
    "org.kde.haruna":         ("#4C1D95", "#7C3AED", "#C08BFF", "video",
                               ("haruna", "multimedia-video-player")),
    "org.kde.kcalc":          ("#0F766E", "#14B8A6", "#7DE8D6", "calculator",
                               ("kcalc", "accessories-calculator")),
    "org.kde.plasma-systemmonitor": ("#0B7A55", "#10B981", "#7EF0C4", "monitor",
                               ("plasma-systemmonitor", "utilities-system-monitor", "ksysguard")),
    "org.kde.kinfocenter":    ("#1D4ED8", "#3B82F6", "#93C5FD", "info",
                               ("kinfocenter", "hwinfo", "help-about")),
    "org.kde.partitionmanager": ("#3730A3", "#6366F1", "#A5B4FC", "disk",
                               ("partitionmanager",)),
}

S = 'fill="none" stroke="#fff" stroke-linecap="round" stroke-linejoin="round"'

def gear(cx=525, cy=530, outer=250, inner=196, teeth=8):
    """A gear: teeth around a ring, as one path (the hole is drawn on top)."""
    pts = []
    for i in range(teeth):
        a = 2 * math.pi * i / teeth
        w = math.pi / teeth * 0.55
        for ang, r in ((a - w * 1.25, inner), (a - w * 0.75, outer), (a + w * 0.75, outer), (a + w * 1.25, inner)):
            pts.append((cx + r * math.cos(ang), cy + r * math.sin(ang)))
    return "M" + " L".join(f"{x:.1f} {y:.1f}" for x, y in pts) + " Z"


SYMBOLS = {
    "settings": f'''<path d="{gear()}" fill="#fff" stroke="#fff" stroke-width="30" stroke-linejoin="round"/>
<circle cx="525" cy="530" r="92" fill="#4E5276"/><circle cx="525" cy="530" r="92" fill="none" stroke="#fff" stroke-opacity="0.35" stroke-width="10"/>''',
    "terminal": f'''<path d="M350 420 L460 510 L350 600" {S} stroke-width="60"/>
<path d="M510 640 H690" {S} stroke-width="60"/>''',
    "editor": f'''<path d="M330 380 H560 M330 480 H520 M330 580 H440" {S} stroke-width="50"/>
<path d="M500 700 L520 620 L700 440 Q730 410 760 440 Q790 470 760 500 L580 680 Z" fill="#fff"/>''',
    "screenshot": f'''<path d="M330 450 V380 Q330 340 370 340 H440 M610 340 H680 Q720 340 720 380 V450 M720 610 V680 Q720 720 680 720 H610 M440 720 H370 Q330 720 330 680 V610" {S} stroke-width="52"/>
<circle cx="525" cy="530" r="70" fill="#fff"/>''',
    "photos": f'''<rect x="310" y="340" width="440" height="370" rx="70" {S} stroke-width="50"/>
<path d="M330 660 L450 530 L540 620 L600 560 L730 690" {S} stroke-width="46"/>
<circle cx="630" cy="440" r="42" fill="#fff"/>''',
    "document": f'''<path d="M380 300 H580 L690 410 V720 Q690 760 650 760 H380 Q340 760 340 720 V340 Q340 300 380 300 Z" {S} stroke-width="50"/>
<path d="M580 300 V410 H690" {S} stroke-width="44"/>
<path d="M420 530 H610 M420 630 H560" {S} stroke-width="44"/>''',
    "archive": f'''<rect x="320" y="330" width="400" height="120" rx="36" fill="#fff"/>
<path d="M350 470 V700 Q350 740 390 740 H650 Q690 740 690 700 V470" {S} stroke-width="50"/>
<path d="M460 560 H580" {S} stroke-width="50"/>''',
    "music": f'''<path d="M480 640 V340 L700 300 V590" {S} stroke-width="52"/>
<circle cx="410" cy="650" r="80" fill="#fff"/><circle cx="630" cy="600" r="80" fill="#fff"/>''',
    "video": '''<path d="M440 360 Q400 340 400 390 V670 Q400 720 440 700 L700 560 Q740 530 700 500 Z" fill="#fff"/>''',
    "calculator": f'''<rect x="360" y="300" width="320" height="460" rx="64" {S} stroke-width="48"/>
<rect x="420" y="360" width="200" height="90" rx="20" fill="#fff"/>
<g fill="#fff"><circle cx="450" cy="540" r="28"/><circle cx="520" cy="540" r="28"/><circle cx="590" cy="540" r="28"/>
<circle cx="450" cy="620" r="28"/><circle cx="520" cy="620" r="28"/><circle cx="590" cy="620" r="28"/>
<circle cx="450" cy="700" r="28"/><circle cx="520" cy="700" r="28"/><circle cx="590" cy="700" r="28"/></g>''',
    "monitor": f'''<path d="M290 560 H410 L470 420 L560 680 L620 520 L660 560 H760" {S} stroke-width="54"/>''',
    "info": f'''<circle cx="525" cy="350" r="44" fill="#fff"/>
<path d="M470 470 H530 V730 M460 730 H600" {S} stroke-width="56"/>''',
    "disk": f'''<circle cx="525" cy="530" r="220" {S} stroke-width="50"/>
<path d="M525 530 V330 A200 200 0 0 1 725 530 Z" fill="#fff"/>''',
    # a shopping bag with a sparkle
    "store": f'''<path d="M340 440 H700 L676 770 Q672 800 642 800 H398 Q368 800 364 770 Z" {S} stroke-width="56"/>
<path d="M430 440 V400 Q430 300 520 300 Q610 300 610 400 V440" {S} stroke-width="56"/>
<path d="M520 560 L540 610 L590 630 L540 650 L520 700 L500 650 L450 630 L500 610 Z" fill="#fff"/>''',
    # a broom with a sparkle: clean
    "cleaner": f'''<path d="M700 300 L540 520" {S} stroke-width="52"/>
<path d="M500 500 L600 580 L520 760 Q380 740 330 640 Z" fill="#fff"/>
<path d="M455 640 L420 720 M510 670 L480 748" stroke="#14B8A6" stroke-opacity="0.55" stroke-width="22" stroke-linecap="round"/>
<path d="M330 330 L346 376 L392 392 L346 408 L330 454 L314 408 L268 392 L314 376 Z" fill="#fff"/>''',
    # a chip with pins
    "drivers": f'''<rect x="370" y="380" width="300" height="300" rx="56" {S} stroke-width="54"/>
<rect x="460" y="470" width="120" height="120" rx="22" fill="#fff"/>
<path d="M450 380 V310 M590 380 V310 M450 680 V750 M590 680 V750 M370 460 H300 M370 600 H300 M670 460 H740 M670 600 H740" {S} stroke-width="44"/>''',
    # a house with a heart: welcome home
    "welcome": f'''<path d="M300 520 L525 320 L750 520" {S} stroke-width="60"/>
<path d="M360 470 V720 Q360 760 400 760 H650 Q690 760 690 720 V470" {S} stroke-width="56"/>
<path d="M525 690 C450 640 430 610 430 580 C430 545 470 530 500 550 L525 570 L550 550 C580 530 620 545 620 580 C620 610 600 640 525 690 Z" fill="#fff"/>''',
    # a window with four app tiles inside
    "windows": f'''<rect x="300" y="320" width="440" height="400" rx="64" {S} stroke-width="52"/>
<path d="M300 420 H740" {S} stroke-width="40"/>
<rect x="390" y="480" width="110" height="80" rx="18" fill="#fff"/><rect x="540" y="480" width="110" height="80" rx="18" fill="#fff"/>
<rect x="390" y="590" width="110" height="64" rx="18" fill="#fff" fill-opacity="0.8"/><rect x="540" y="590" width="110" height="64" rx="18" fill="#fff" fill-opacity="0.8"/>''',
    # stacked snapshots of the system, the top one saved
    "restore": f'''<path d="M525 300 L760 420 L525 540 L290 420 Z" fill="#fff"/>
<path d="M290 530 L525 650 L760 530" {S} stroke-width="50"/>
<path d="M290 640 L525 760 L760 640" {S} stroke-width="50" stroke-opacity="0.75"/>''',
    # two arrows round: start over
    "reset": f'''<path d="M700 450 A190 190 0 0 0 350 470" {S} stroke-width="56"/>
<path d="M700 330 V460 H580" {S} stroke-width="56"/>
<path d="M340 610 A190 190 0 0 0 690 590" {S} stroke-width="56"/>
<path d="M340 730 V600 H460" {S} stroke-width="56"/>''',
    # a gift with a sparkle: what is new after an update
    "whatsnew": f'''<rect x="330" y="500" width="380" height="270" rx="44" {S} stroke-width="52"/>
<rect x="300" y="410" width="440" height="110" rx="40" fill="#fff"/>
<path d="M520 520 V770" {S} stroke-width="48"/>
<path d="M520 410 Q440 300 400 350 Q370 400 520 410 Q670 400 640 350 Q600 300 520 410" {S} stroke-width="40"/>
<path d="M700 250 L716 296 L762 312 L716 328 L700 374 L684 328 L638 312 L684 296 Z" fill="#fff"/>''',
    # three sliders: set up the computer the way you use it
    "setup": f'''<path d="M320 380 H720 M320 530 H720 M320 680 H720" {S} stroke-width="44" stroke-opacity="0.75"/>
<circle cx="600" cy="380" r="56" fill="#fff"/><circle cx="430" cy="530" r="56" fill="#fff"/><circle cx="640" cy="680" r="56" fill="#fff"/>''',
}


def icon(name, top, mid, low, symbol):
    return f'''<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 1024 1024">
<defs>
<linearGradient id="fill" x1="0.95" y1="0.05" x2="0.1" y2="0.95"><stop offset="0" stop-color="{top}"/><stop offset="0.5" stop-color="{mid}"/><stop offset="1" stop-color="{low}"/></linearGradient>
<linearGradient id="glass" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fff" stop-opacity="0.32"/><stop offset="0.5" stop-color="#fff" stop-opacity="0.04"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></linearGradient>
<radialGradient id="glow" cx="0.22" cy="0.86" r="0.7"><stop offset="0" stop-color="#fff" stop-opacity="0.22"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></radialGradient>
</defs>
<path d="{TILE}" transform="translate(0 14)" fill="#000" fill-opacity="0.16"/>
<path d="{TILE}" fill="url(#fill)"/>
<path d="{TILE}" fill="url(#glow)"/>
<path d="{TILE}" fill="url(#glass)"/>
<path d="{TILE}" fill="none" stroke="#fff" stroke-opacity="0.3" stroke-width="10"/>
<g transform="translate(-13 -18)">
{SYMBOLS[symbol]}
</g>
</svg>
'''


def main():
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    for name, (top, mid, low, symbol, aliases) in APPS.items():
        (out / f"{name}.svg").write_text(icon(name, top, mid, low, symbol), encoding="utf-8")
        for alias in aliases:
            link = out / f"{alias}.svg"
            if not link.exists():
                link.symlink_to(f"{name}.svg")
    missing = [n for n in APPS if not (out / f"{n}.svg").is_file()]
    assert not missing and set(APPS[n][3] for n in APPS) <= set(SYMBOLS), missing


if __name__ == "__main__":
    main()
