#!/usr/bin/env python3
"""ChoutesOS glass Plasma style (after rust-glass): writes the frame SVGs of the "choutes"
Plasma style (panel, pop-ups, tooltips, desktop widgets) into the folder given as argument.

Every frame is a rust-glass pane: the colour of the colour scheme (dark or light) let
through by KWin's blur, a soft sheen at the top, a thin rim (light above, ChoutesOS purple
below), round corners, a soft shadow and a blur mask of the same shape. Colours come from
the colour scheme (ColorScheme-* classes), so the same files serve ChoutesOS Dark and Light.
"""
import os
import sys

PURPLE = "#9660f8"
L = 32  # length of the edge tiles and the centre


class Svg:
    def __init__(self):
        self.parts = []
        self.defs = []

    def add(self, s):
        self.parts.append(s)


def rect(x, y, w, h, style, cls=None):
    c = ' class="%s"' % cls if cls else ""
    return '<rect x="%g" y="%g" width="%g" height="%g"%s style="%s"/>' % (x, y, w, h, c, style)


def path(d, style, cls=None, extra=""):
    c = ' class="%s"' % cls if cls else ""
    return '<path d="%s"%s style="%s"%s/>' % (d, c, style, extra)


BG = "ColorScheme-Background"
TX = "ColorScheme-Text"


def frame(prefix, R, alpha, rim_top, rim_bottom, hairline, sheen, ox, oy, s, defs):
    """The nine tiles of a frame, its top-left at (ox, oy). prefix: "" or "mask-"."""
    fill = "fill:currentColor;fill-opacity:%g" % alpha
    if prefix:
        fill = "fill:#000000"
    hl = "fill:currentColor;fill-opacity:%g" % hairline
    top = "fill:#ffffff;fill-opacity:%g" % rim_top
    bot = "fill:%s;fill-opacity:%g" % (PURPLE, rim_bottom)
    she = "fill:#ffffff;fill-opacity:%g" % sheen
    x0, x1, x2 = ox, ox + R, ox + R + L
    y0, y1, y2 = oy, oy + R, oy + R + L

    def g(name, x, y, body):
        s.add('<g id="%s%s" transform="translate(%g,%g)">%s</g>' % (prefix, name, x, y, "".join(body)))

    def arc(r, sx, sy, ex, ey, sweep=1):
        return "A %g,%g 0 0 %d %g,%g" % (r, r, sweep, ex, ey)

    # Quarter disk of the top-left corner, centre (R, R); the other corners are rotations.
    def corner(rot, inner):
        body = [path("M 0,%g %s L %g,%g Z" % (R, arc(R, 0, R, R, 0), R, R), fill, None if prefix else BG)]
        if not prefix:
            if sheen:
                body.append(path("M 0,%g %s L %g,%g Z" % (R, arc(R, 0, R, R, 0), R, R), she) if rot in (0, 90) else "")
            ring = lambda r, w: "M %g,%g %s L %g,%g %s Z" % (
                R - r, R, arc(r, 0, 0, R, R - r), R, R - r + w, arc(r - w, 0, 0, R - r + w, R, 0))
            body.append(path(ring(R, 1), hl, TX))
            if inner:
                body.append(path(ring(R - 1, 1), inner))
        return '<g transform="rotate(%d,%g,%g)">%s</g>' % (rot, R / 2, R / 2, "".join(body))

    g("topleft", x0, y0, [corner(0, top)])
    g("topright", x2, y0, [corner(90, top)])
    g("bottomright", x2, y2, [corner(180, bot)])
    g("bottomleft", x0, y2, [corner(270, bot)])

    def edge(name, x, y, w, h, side, inner):
        body = [rect(0, 0, w, h, fill, None if prefix else BG)]
        if not prefix:
            if sheen and side == "top":
                body.append(rect(0, 0, w, h, she))
            if sheen and side in ("left", "right"):
                body.append(rect(0, 0, w, h, "fill:url(#sheen)"))
            line = {"top": (0, 0, w, 1), "bottom": (0, h - 1, w, 1),
                    "left": (0, 0, 1, h), "right": (w - 1, 0, 1, h)}[side]
            body.append(rect(*line, hl, TX))
            line2 = {"top": (0, 1, w, 1), "bottom": (0, h - 2, w, 1),
                     "left": (1, 0, 1, h), "right": (w - 2, 0, 1, h)}[side]
            body.append(rect(*line2, inner))
        g(name, x, y, body)

    side_rim = "fill:url(#siderim)"
    edge("top", x1, y0, L, R, "top", top)
    edge("bottom", x1, y2, L, R, "bottom", bot)
    edge("left", x0, y1, R, L, "left", side_rim)
    edge("right", x2, y1, R, L, "right", side_rim)
    body = [rect(0, 0, L, L, fill, None if prefix else BG)]
    if not prefix and sheen:
        body.append(rect(0, 0, L, L, "fill:url(#sheen)"))
    g("center", x1, y1, body)


def shadow(R, S, alphas, ox, oy, s, defs):
    """Shadow tiles: S pixels outside the frame, R inside (under the round corner)."""
    T = R + S
    a_top, a_side, a_bottom = alphas
    stop = R / T

    def lin(gid, x1, y1, x2, y2, a):
        defs.append('<linearGradient id="%s" x1="%g" y1="%g" x2="%g" y2="%g">'
                    '<stop offset="0" stop-color="#000" stop-opacity="0"/>'
                    '<stop offset="%g" stop-color="#000" stop-opacity="0"/>'
                    '<stop offset="%g" stop-color="#000" stop-opacity="%g"/>'
                    '<stop offset="%g" stop-color="#000" stop-opacity="%g"/>'
                    '<stop offset="1" stop-color="#000" stop-opacity="0"/></linearGradient>'
                    % (gid, x1, y1, x2, y2, stop - 0.001, stop, a, stop + (1 - stop) * 0.35, a * 0.45))

    def rad(gid, a):
        defs.append('<radialGradient id="%s" cx="0" cy="0" r="%g" gradientUnits="userSpaceOnUse">'
                    '<stop offset="%g" stop-color="#000" stop-opacity="%g"/>'
                    '<stop offset="%g" stop-color="#000" stop-opacity="%g"/>'
                    '<stop offset="1" stop-color="#000" stop-opacity="0"/></radialGradient>'
                    % (gid, T, stop, a, stop + (1 - stop) * 0.35, a * 0.45))

    lin("sh-top", 0, 1, 0, 0, a_top)
    lin("sh-bottom", 0, 0, 0, 1, a_bottom)
    lin("sh-left", 1, 0, 0, 0, a_side)
    lin("sh-right", 0, 0, 1, 0, a_side)
    for name, a in (("tl", (a_top + a_side) / 2), ("tr", (a_top + a_side) / 2),
                    ("bl", (a_bottom + a_side) / 2), ("br", (a_bottom + a_side) / 2)):
        rad("sh-" + name, a)

    # Bottom-right corner drawn with its origin at the centre of the round corner; the
    # others are mirrored around the tile centre.
    corner = "M 0,%g A %g,%g 0 0 0 %g,0 L %g,0 L %g,%g L 0,%g Z" % (R, R, R, R, T, T, T, T)

    def ctile(name, x, y, mirror, grad):
        m = {"br": "", "bl": "matrix(-1,0,0,1,%g,0)" % T, "tr": "matrix(1,0,0,-1,0,%g)" % T,
             "tl": "matrix(-1,0,0,-1,%g,%g)" % (T, T)}[mirror]
        inner = '<path d="%s" style="fill:url(#%s);fill-rule:evenodd"/>' % (corner, grad)
        if m:
            inner = '<g transform="%s">%s</g>' % (m, inner)
        s.add('<g id="shadow-%s" transform="translate(%g,%g)">%s</g>' % (name, x, y, inner))

    xa, xb, xc = ox, ox + T, ox + T + L
    ya, yb, yc = oy, oy + T, oy + T + L
    ctile("topleft", xa, ya, "tl", "sh-tl")
    ctile("topright", xc, ya, "tr", "sh-tr")
    ctile("bottomleft", xa, yc, "bl", "sh-bl")
    ctile("bottomright", xc, yc, "br", "sh-br")
    s.add('<rect id="shadow-top" x="%g" y="%g" width="%g" height="%g" style="fill:url(#sh-top)"/>' % (xb, ya, L, T))
    s.add('<rect id="shadow-bottom" x="%g" y="%g" width="%g" height="%g" style="fill:url(#sh-bottom)"/>' % (xb, yc, L, T))
    s.add('<rect id="shadow-left" x="%g" y="%g" width="%g" height="%g" style="fill:url(#sh-left)"/>' % (xa, yb, T, L))
    s.add('<rect id="shadow-right" x="%g" y="%g" width="%g" height="%g" style="fill:url(#sh-right)"/>' % (xc, yb, T, L))
    s.add('<rect id="shadow-center" x="%g" y="%g" width="%g" height="%g" style="fill:#000;fill-opacity:0.001"/>' % (xb, yb, L, L))
    return T


def hints(prefix, margins, ox, oy, s):
    """Margin hints: the width (left, right) or height (top, bottom) of each rect is the margin."""
    l, t, r, b = margins
    for name, x, y, w, h in (("left-margin", 0, 0, l, 4), ("right-margin", 0, 6, r, 4),
                             ("top-margin", 30, 0, 4, t), ("bottom-margin", 36, 0, 4, b)):
        s.add('<rect id="%shint-%s" x="%g" y="%g" width="%g" height="%g" style="fill:none"/>'
              % (prefix, name, ox + x, oy + y, w, h))


def write(path_, R, alpha, margins, shadow_size, shadow_alphas, sheen=0.05, rim_top=0.26,
          rim_bottom=0.34, hairline=0.12, extra=""):
    s = Svg()
    defs = []
    defs.append('<linearGradient id="sheen" x1="0" y1="0" x2="0" y2="1">'
                '<stop offset="0" stop-color="#fff" stop-opacity="%g"/>'
                '<stop offset="0.45" stop-color="#fff" stop-opacity="0"/></linearGradient>' % sheen)
    defs.append('<linearGradient id="siderim" x1="0" y1="0" x2="0" y2="1">'
                '<stop offset="0" stop-color="#fff" stop-opacity="%g"/>'
                '<stop offset="1" stop-color="%s" stop-opacity="%g"/></linearGradient>'
                % (rim_top, PURPLE, rim_bottom))
    W = 2 * R + L
    frame("", R, alpha, rim_top, rim_bottom, hairline, sheen, 0, 0, s, defs)
    frame("mask-", R, alpha, rim_top, rim_bottom, hairline, sheen, W + 10, 0, s, defs)
    T = shadow(R, shadow_size, shadow_alphas, 2 * W + 20, 0, s, defs)
    hints("", margins, 0, W + 10, s)
    S = shadow_size
    hints("shadow-", (S, S, S, S), 60, W + 10, s)
    # The edges are stretched, not tiled (the sheen and the rim are gradients).
    s.add('<rect id="hint-stretch-borders" x="0" y="%g" width="4" height="4" style="fill:none"/>' % (W + 30))
    s.add(extra)
    width = 2 * W + 20 + 2 * T + L
    height = max(W, 2 * T + L) + 60
    style = ('<style type="text/css" id="current-color-scheme">'
             '.ColorScheme-Background{color:#15131f;}.ColorScheme-Text{color:#ecebf3;}</style>')
    out = ('<?xml version="1.0" encoding="UTF-8"?>\n'
           '<!-- ChoutesOS glass Plasma style, made by scripts/glass-plasma-style/make.py -->\n'
           '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d">'
           '<defs>%s%s</defs>%s</svg>\n' % (width, height, width, height, style, "".join(defs), "".join(s.parts)))
    os.makedirs(os.path.dirname(path_), exist_ok=True)
    with open(path_, "w") as f:
        f.write(out)


def main(root):
    shadow_pop = (0.16, 0.22, 0.30)
    for kind, a_panel, a_dialog in (("", 0.86, 0.90), ("translucent/", 0.50, 0.58), ("solid/", 0.96, 0.97)):
        base = os.path.join(root, kind)
        # Taskbar islands (theme 0.22.0): pill-shaped ends (a radius of 20 is half the lowest
        # bar), more room at the ends, a brighter sheen and rim, floating.
        write(base + "widgets/panel-background.svg", 20, a_panel, (14, 4, 14, 4), 16, shadow_pop,
              sheen=0.08, rim_top=0.32)
        # Menus, tray pop-ups, notifications, on-screen displays, KRunner, calendar.
        write(base + "dialogs/background.svg", 18, a_dialog, (8, 8, 8, 8), 22, (0.18, 0.24, 0.34))
        # Tooltips.
        write(base + "widgets/tooltip.svg", 12, a_dialog, (8, 6, 8, 6), 12, shadow_pop)
        # Widgets on the desktop.
        write(base + "widgets/background.svg", 20, a_dialog - 0.04, (12, 12, 12, 12), 18, (0.12, 0.16, 0.22))


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "out")
