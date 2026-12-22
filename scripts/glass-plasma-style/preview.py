#!/usr/bin/env python3
"""Rough preview of the glass frames with QtSvg (the SVG engine of Plasma) over a blurred
wallpaper: python3 preview.py <style folder> <wallpaper> <out.png> [light]."""
import re
import sys
from PIL import Image, ImageFilter
from PySide6.QtCore import QRectF
from PySide6.QtGui import QGuiApplication, QImage, QPainter
from PySide6.QtSvg import QSvgRenderer

root, wall, out = sys.argv[1:4]
light = len(sys.argv) > 4
app = QGuiApplication([])
W, H = 1600, 900
bg = Image.open(wall).convert("RGB").resize((W, H))
blur = bg.filter(ImageFilter.GaussianBlur(18))


def renderer(rel):
    s = open("%s/translucent/%s" % (root, rel)).read()
    if light:
        s = s.replace("color:#15131f", "color:#eae8f1").replace("color:#ecebf3", "color:#1b1a24")
    return QSvgRenderer(s.encode())


def frame(img, p, r, rel, x, y, w, h):
    # Blur behind (as KWin does), then the nine tiles stretched as Plasma's FrameSvg does.
    img_box = blur.crop((x, y, x + w, y + h))
    q = QImage(img_box.tobytes(), w, h, 3 * w, QImage.Format_RGB888)
    mask = QImage(w, h, QImage.Format_ARGB32_Premultiplied)
    mask.fill(0)
    mp = QPainter(mask)
    tiles(mp, r, "mask-", 0, 0, w, h)
    mp.setCompositionMode(QPainter.CompositionMode_SourceIn)
    mp.drawImage(0, 0, q)
    mp.end()
    for name in ("shadow-",):
        tiles(p, r, name, x, y, w, h, shadow=True)
    p.drawImage(x, y, mask)
    tiles(p, r, "", x, y, w, h)


def tiles(p, r, prefix, x, y, w, h, shadow=False):
    b = r.boundsOnElement(prefix + "topleft")
    c = r.boundsOnElement(prefix + "bottomright")
    if shadow:
        m = r.boundsOnElement("shadow-hint-left-margin").width()
        x, y, w, h = x - m, y - m, w + 2 * m, h + 2 * m
    tl, br = b.width(), c.width()
    xs = [x, x + tl, x + w - br, x + w]
    ys = [y, y + tl, y + h - br, y + h]
    names = [["topleft", "top", "topright"], ["left", "center", "right"], ["bottomleft", "bottom", "bottomright"]]
    for i in range(3):
        for j in range(3):
            n = prefix + names[i][j]
            if r.elementExists(n):
                r.render(p, n, QRectF(xs[j], ys[i], xs[j + 1] - xs[j], ys[i + 1] - ys[i]))


img = QImage(W, H, QImage.Format_ARGB32_Premultiplied)
img.fill(0)
p = QPainter(img)
p.drawImage(0, 0, QImage(bg.tobytes(), W, H, 3 * W, QImage.Format_RGB888))
panel = renderer("widgets/panel-background.svg")
dialog = renderer("dialogs/background.svg")
tip = renderer("widgets/tooltip.svg")
widget = renderer("widgets/background.svg")
frame(img, p, panel, "", 560, 838, 480, 48)
frame(img, p, panel, "", 1340, 838, 248, 48)
frame(img, p, dialog, "", 560, 300, 520, 520)
frame(img, p, dialog, "", 1180, 40, 400, 110)
frame(img, p, tip, "", 1120, 790, 160, 34)
frame(img, p, widget, "", 40, 40, 340, 200)
p.end()
img.save(out)
