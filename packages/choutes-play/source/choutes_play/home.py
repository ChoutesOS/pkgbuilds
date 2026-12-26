"""Choutes Play home view, in the look of the ChoutesOS apps (Settings, Software).

Navigation rail on the left, the search bar on top, and the pages on a layer:
Home, Library and a page for each game. Colours, sizes and type are the ChoutesOS
tokens Settings and Software use. With the rust-glass effect on (the switch in
Settings, kdeglobals [ChoutesOS] TransparencyEffects) the surfaces are see-through glass with a
lit edge on the ChoutesOS glow; with it off they are solid and still.
"""

import os
import hashlib
import configparser

from gi.repository import Gtk, Gdk, GdkPixbuf, Gio, GLib, Pango, Adw

from choutes_play.path_manager import COVERS_DIR, BANNERS_DIR, ICONS_DIR, GAMES_JSON, PathManager
from choutes_play.utils import load_json_file, new_icon_image

KDEGLOBALS = os.path.join(GLib.get_user_config_dir(), "kdeglobals")

# The ChoutesOS tokens (the values of Settings and Software), night and day.
TOKENS = {
    True: {
        "backdrop": "#141318", "pane": "#100f13", "layer": "#1b1a1f",
        "card": "#212026", "card_hover": "#28272d", "card_border": "rgba(0,0,0,0.20)",
        "glass_layer": "rgba(255,255,255,0.03)", "glass_card": "rgba(255,255,255,0.05)",
        "glass_card_hover": "rgba(255,255,255,0.08)", "rim": "rgba(255,255,255,0.06)",
        "control": "rgba(255,255,255,0.07)", "control_hover": "rgba(255,255,255,0.10)",
        "control_pressed": "rgba(255,255,255,0.04)", "input": "#100f13",
        "subtle_hover": "rgba(255,255,255,0.06)", "subtle_selected": "rgba(255,255,255,0.09)",
        "stroke": "rgba(255,255,255,0.07)", "stroke_surface": "rgba(255,255,255,0.09)",
        "text": "#f1f0f4", "text2": "#b5b3bc", "text3": "#97949f",
        "accent_hover": "#a475fa", "accent_pressed": "#8550ea", "accent_text": "#c9aeff",
        "success": "#5fe0a1", "glow": "rgba(150,96,248,0.30)", "glow2": "rgba(192,64,255,0.14)",
        "hero_from": "rgba(150,96,248,0.38)", "shadow": "rgba(0,0,0,0.35)", "flyout": "#211f26",
    },
    False: {
        "backdrop": "#f5f4f7", "pane": "#eeedf1", "layer": "#fbfbfc",
        "card": "#ffffff", "card_hover": "#f7f7f9", "card_border": "rgba(23,21,28,0.07)",
        "glass_layer": "rgba(255,255,255,0.60)", "glass_card": "rgba(255,255,255,0.85)",
        "glass_card_hover": "rgba(255,255,255,0.97)", "rim": "rgba(255,255,255,0.90)",
        "control": "rgba(255,255,255,0.85)", "control_hover": "#f7f7f9",
        "control_pressed": "#f2f1f4", "input": "#ffffff",
        "subtle_hover": "rgba(23,21,28,0.04)", "subtle_selected": "rgba(23,21,28,0.06)",
        "stroke": "rgba(23,21,28,0.08)", "stroke_surface": "rgba(23,21,28,0.10)",
        "text": "#17151c", "text2": "#54525b", "text3": "#6c6975",
        "accent_hover": "#8a5af6", "accent_pressed": "#6a33e0", "accent_text": "#5b24d6",
        "success": "#0e7c48", "glow": "rgba(150,96,248,0.18)", "glow2": "rgba(192,64,255,0.10)",
        "hero_from": "rgba(150,96,248,0.22)", "shadow": "rgba(23,21,28,0.10)", "flyout": "#ffffff",
    },
}

CSS = """
/* Every window of Choutes Play (Settings, Add game, Edit) takes the ChoutesOS colours. */
@define-color window_bg_color {backdrop};
@define-color window_fg_color {text};
@define-color view_bg_color {layer};
@define-color view_fg_color {text};
@define-color headerbar_bg_color {backdrop};
@define-color headerbar_fg_color {text};
@define-color sidebar_bg_color {pane};
@define-color card_bg_color {card};
@define-color dialog_bg_color {layer};
@define-color popover_bg_color {flyout};
@define-color popover_fg_color {text};
@define-color accent_bg_color #9660f8;
@define-color accent_fg_color #ffffff;
@define-color accent_color {accent_text};
.cp-shell {{ background-color: {backdrop}; {backdrop_image} color: {text}; font-family: "Inter", sans-serif; }}
.cp-shell label {{ color: inherit; }}

/* Navigation rail, as in Software */
.cp-rail {{ background: {rail_bg}; padding: 8px 5px; }}
.cp-rail-item {{ background: none; border: none; box-shadow: none; border-radius: 6px; padding: 0;
    min-width: 78px; min-height: 58px; color: {text2}; {motion} }}
.cp-rail-item:hover {{ background-color: {subtle_hover}; color: {text}; }}
.cp-rail-item.cp-active {{ background-color: {subtle_selected}; color: {text}; }}
.cp-rail-item label {{ font-size: 11px; font-weight: 600; }}
.cp-rail-pill {{ background-color: #9660f8; border-radius: 2px; min-width: 3px; min-height: 16px; opacity: 0; {motion} }}
.cp-rail-item.cp-active .cp-rail-pill {{ opacity: 1; }}
.cp-badge {{ background-color: #9660f8; color: #ffffff; border-radius: 999px; font-size: 9px; font-weight: 700;
    min-width: 14px; min-height: 14px; padding: 0 3px; }}

/* Header with the search box */
.cp-header {{ min-height: 52px; }}
.cp-search {{ background-color: {control}; border: 1px solid {stroke}; border-radius: 6px; min-height: 34px;
    color: {text}; box-shadow: {rim_shadow}; }}
.cp-search:focus-within {{ background-color: {input}; border-color: #9660f8; }}
.cp-search image {{ color: {text2}; }}

/* The layer the pages sit on */
.cp-layer {{ background-color: {layer_bg}; border-top: 1px solid {stroke_surface}; border-left: 1px solid {stroke_surface};
    border-top-left-radius: 8px; }}

/* Type */
.cp-title-large {{ font-family: "Inter Display", "Inter", sans-serif; font-size: 34px; font-weight: 600; }}
.cp-title {{ font-family: "Inter Display", "Inter", sans-serif; font-size: 26px; font-weight: 600; }}
.cp-subtitle {{ font-size: 19px; font-weight: 600; }}
.cp-tile-title {{ font-size: 14px; font-weight: 600; }}
.cp-body-strong {{ font-size: 13px; font-weight: 600; }}
.cp-body-large {{ font-size: 16px; color: {text2}; }}
.cp-caption {{ font-size: 12px; color: {text2}; }}
.cp-caption-strong {{ font-size: 12px; font-weight: 600; color: {text2}; }}
.cp-tertiary {{ font-size: 12px; color: {text3}; }}
.cp-crumb {{ color: {text3}; }}
.cp-accent-text {{ color: {accent_text}; font-size: 13px; font-weight: 500; }}
.cp-success {{ color: {success}; font-size: 12px; font-weight: 600; }}

/* Buttons */
.cp-btn {{ background-color: {control}; border: 1px solid {stroke}; border-radius: 6px; min-height: 32px;
    padding: 0 14px; color: {text}; font-weight: 500; box-shadow: {rim_shadow}; {motion} }}
.cp-btn:hover {{ background-color: {control_hover}; }}
.cp-btn:active {{ background-color: {control_pressed}; }}
.cp-accent {{ background-color: #9660f8; {accent_image} border: none; border-radius: 999px; min-height: 36px;
    min-width: 120px; padding: 0 22px; color: #ffffff; font-weight: 600; box-shadow: {accent_shadow}; {motion} }}
.cp-accent:hover {{ background-color: {accent_hover}; }}
.cp-accent:active {{ background-color: {accent_pressed}; }}
.cp-accent label, .cp-accent image {{ color: #ffffff; }}
.cp-link {{ background: none; border: none; box-shadow: none; color: {accent_text}; font-weight: 500;
    padding: 2px 6px; min-height: 0; }}
.cp-link:hover {{ background-color: {subtle_hover}; }}
.cp-icon-btn {{ background: none; border: none; box-shadow: none; border-radius: 6px; min-width: 32px;
    min-height: 32px; padding: 0; color: {text}; }}
.cp-icon-btn:hover {{ background-color: {subtle_hover}; }}
.cp-chip {{ background-color: {control}; border: 1px solid {stroke}; border-radius: 999px; min-height: 30px;
    padding: 0 14px; color: {text}; font-weight: 500; box-shadow: none; {motion} }}
.cp-chip:hover {{ background-color: {control_hover}; }}
.cp-chip.cp-active {{ background-color: #9660f8; border-color: #9660f8; color: #ffffff; }}
.cp-tag {{ background-color: {subtle_selected}; border-radius: 999px; padding: 2px 10px; font-size: 12px; }}
.cp-pill {{ background-color: #9660f8; {accent_image} color: #ffffff; border-radius: 999px; padding: 3px 10px;
    font-size: 12px; font-weight: 600; }}
.cp-dropdown > button {{ background-color: {control}; border: 1px solid {stroke}; border-radius: 6px;
    min-height: 30px; color: {text}; box-shadow: none; }}

/* Cards */
.cp-card, .cp-surface {{ background-color: {card_bg}; border: 1px solid {card_border}; border-radius: 8px;
    box-shadow: {card_shadow}; color: {text}; }}
.cp-card {{ padding: 8px; {motion} }}
.cp-card:hover {{ background-color: {card_bg_hover}; {sheen} }}
.cp-surface {{ padding: 20px; }}
.cp-cover {{ border-radius: 6px; background-color: {subtle_selected}; }}
.cp-thumb {{ border-radius: 4px; background-color: {subtle_selected}; }}
.cp-initials {{ font-size: 30px; font-weight: 800; color: rgba(255,255,255,0.92); }}
.cp-round-play {{ background-color: #9660f8; border: none; border-radius: 999px; min-width: 32px; min-height: 32px;
    padding: 0; color: #ffffff; box-shadow: 0 2px 6px rgba(0,0,0,0.30); {motion} }}
.cp-round-play:hover {{ background-color: {accent_hover}; }}
.cp-round-play image {{ color: #ffffff; }}
.cp-playing-badge {{ background-color: rgba(16,15,19,0.82); color: {success_dark}; border-radius: 999px;
    padding: 2px 8px; font-size: 11px; font-weight: 700; }}

/* Hero */
.cp-hero {{ background-color: {card_bg}; background-image: linear-gradient(90deg, {hero_from}, transparent 72%);
    border: 1px solid {card_border}; border-radius: 12px; box-shadow: {card_shadow}; padding: 40px; }}
.cp-hero-art {{ border-radius: 8px; border: 1px solid {stroke_surface}; }}
.cp-hero-icon {{ border-radius: 12px; background-color: rgba(255,255,255,0.12); border: 1px solid {stroke_surface}; }}
.cp-hero-title {{ font-family: "Inter Display", "Inter", sans-serif; font-size: 40px; font-weight: 600; }}

/* Rows (Now playing) */
.cp-row {{ background-color: {card_bg}; border: 1px solid {card_border}; border-radius: 8px; box-shadow: {card_shadow};
    padding: 8px 16px; min-height: 48px; }}

/* Settings-style tiles on the game page */
.cp-stat-icon {{ background-color: #9660f8; {accent_image} border-radius: 8px; min-width: 36px; min-height: 36px; color: #ffffff; }}
.cp-stat-icon image {{ color: #ffffff; }}

/* The library grid: the window names its flow children "entry", so style by class */
.cp-lib-child, .cp-lib-child:hover, .cp-lib-child:focus, .cp-lib-child:focus-within {{
    background: none; border: none; padding: 0; min-height: 0; box-shadow: none; outline: none; }}
.cp-shell scrollbar {{ background: none; border: none; }}
"""

COVER_W, COVER_H = 152, 228
_texture_cache = {}


def rust_glass_on():
    """The rust-glass switch of Settings: kdeglobals [ChoutesOS] TransparencyEffects, on unless false."""
    parser = configparser.ConfigParser(interpolation=None, strict=False)
    parser.optionxform = str
    try:
        parser.read(KDEGLOBALS, encoding="utf-8")
        value = parser.get("ChoutesOS", "TransparencyEffects", fallback="true")
    except (configparser.Error, OSError, UnicodeDecodeError):
        return True
    return value.strip().lower() not in ("false", "0", "off", "no")


def theme_css(night, glass):
    t = dict(TOKENS[night])
    if glass:
        t.update(
            backdrop_image=("background-image: radial-gradient(ellipse at 12% 0%, {glow}, transparent 52%), "
                            "radial-gradient(ellipse at 100% 100%, {glow2}, transparent 48%);").format(**t),
            rail_bg="transparent", layer_bg=t["glass_layer"], card_bg=t["glass_card"],
            card_bg_hover=t["glass_card_hover"],
            card_shadow=f"inset 0 1px {t['rim']}, 0 2px 8px {t['shadow']}",
            rim_shadow=f"inset 0 1px {t['rim']}",
            sheen=("background-image: linear-gradient(135deg, rgba(255,255,255,0.10), transparent 45%);"),
            accent_image="background-image: linear-gradient(135deg, #9660f8, #c040ff);",
            accent_shadow="0 2px 10px rgba(150,96,248,0.35)",
            # the rust-glass spring: a short overshoot
            motion="transition: background-color 250ms cubic-bezier(0.34, 1.36, 0.64, 1), "
                   "box-shadow 250ms ease, opacity 250ms cubic-bezier(0.34, 1.36, 0.64, 1);",
        )
    else:
        t.update(
            backdrop_image="", rail_bg=t["pane"], layer_bg=t["layer"], card_bg=t["card"],
            card_bg_hover=t["card_hover"], card_shadow="none", rim_shadow="none", sheen="",
            accent_image="", accent_shadow="none", motion="transition: none;",
        )
    t["success_dark"] = TOKENS[True]["success"]
    return CSS.format(**t)


def texture(path, width, height):
    """Scaled texture, cached by path, mtime and size; None if unreadable."""
    try:
        mtime = os.stat(path).st_mtime_ns
    except (OSError, TypeError):
        return None
    key = (path, mtime, width, height)
    if key not in _texture_cache:
        try:
            pixbuf = GdkPixbuf.Pixbuf.new_from_file_at_scale(path, width, height, True)
            _texture_cache[key] = Gdk.Texture.new_for_pixbuf(pixbuf)
        except GLib.Error:
            _texture_cache[key] = None
    return _texture_cache[key]


class SizedPicture(Gtk.Picture):
    """Picture that asks for a fixed size (0 = take what it is given), whatever the image size."""

    def __init__(self, paintable, width, height):
        super().__init__(paintable=paintable, content_fit=Gtk.ContentFit.COVER, can_shrink=True)
        self.fixed = (width, height)

    def do_measure(self, orientation, for_size):
        size = self.fixed[0 if orientation == Gtk.Orientation.HORIZONTAL else 1]
        return size, size, -1, -1


def first_file(*paths):
    return next((p for p in paths if p and os.path.isfile(p)), None)


def cover_path(game):
    return first_file(f"{COVERS_DIR}/{game.gameid}.png", game.cover)


def banner_path(game):
    return first_file(f"{BANNERS_DIR}/{game.gameid}.png", cover_path(game))


def title_hue(title):
    return int(hashlib.md5(title.encode()).hexdigest()[:2], 16) * 360 // 256


_hue_provider = None
_hues = set()


def hue_class(hue):
    """CSS class for a placeholder cover gradient; one provider holds them all."""
    global _hue_provider
    if hue not in _hues:
        _hues.add(hue)
        if _hue_provider is None:
            _hue_provider = Gtk.CssProvider()
            Gtk.StyleContext.add_provider_for_display(Gdk.Display.get_default(), _hue_provider,
                                                      Gtk.STYLE_PROVIDER_PRIORITY_USER + 3)
        css = "".join(f".cp-hue-{h} {{ background-image: linear-gradient(160deg, hsl({h}, 70%, 45%), "
                      f"hsl({(h + 50) % 360}, 60%, 18%)); }}" for h in sorted(_hues))
        _hue_provider.load_from_data(css.encode())
    return f"cp-hue-{hue}"


def button(label=None, icon=None, css="cp-btn", size=16):
    btn = Gtk.Button()
    box = Gtk.Box(spacing=8, halign=Gtk.Align.CENTER)
    if icon:
        box.append(new_icon_image(f"{icon}.svg", size))
    if label:
        box.append(Gtk.Label(label=label))
    btn.set_child(box)
    btn.add_css_class(css)
    return btn


class ChoutesShell(Gtk.Box):
    """Wraps the main window content: rail + header + Home, Library, game page.

    `classic` is the original stack, kept as a hidden child so every existing
    action (add, edit, delete, settings pages) keeps working unchanged.
    """

    def __init__(self, win, classic):
        super().__init__()
        self.win = win
        self._ = win_translate()
        self.add_css_class("cp-shell")
        self.signature = None
        self.history = []
        self.page_game = None
        self.category = None
        self.cat_chips = {}
        self.order = {}
        self.sort = "recent"
        self.rows = []

        self.provider = Gtk.CssProvider()
        Gtk.StyleContext.add_provider_for_display(Gdk.Display.get_default(), self.provider,
                                                  Gtk.STYLE_PROVIDER_PRIORITY_USER + 2)
        self.style_manager = Adw.StyleManager.get_default()
        self.style_manager.connect("notify::dark", lambda *_a: self.apply_theme())
        self.glass_monitor = Gio.File.new_for_path(KDEGLOBALS).monitor_file(Gio.FileMonitorFlags.NONE, None)
        self.glass_monitor.connect("changed", self.on_kdeglobals_changed)
        self.apply_theme()

        self.stack = Gtk.Stack(hexpand=True, vexpand=True, hhomogeneous=False, vhomogeneous=False)
        self.stack.set_transition_type(Gtk.StackTransitionType.CROSSFADE)
        self.stack.set_transition_duration(167)

        self.append(self.build_rail())
        right = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, hexpand=True)
        right.append(self.build_header())
        layer = Gtk.Box(vexpand=True, hexpand=True)
        layer.add_css_class("cp-layer")
        layer.set_overflow(Gtk.Overflow.HIDDEN)
        layer.append(self.stack)
        right.append(layer)
        self.append(right)

        self.home_box = self.page_box()
        self.stack.add_named(self.scrolled(self.home_box), "home")
        self.stack.add_named(self.build_library(), "library")
        self.game_box = self.page_box()
        self.stack.add_named(self.scrolled(self.game_box), "game")
        self.stack.add_named(classic, "classic")
        self.show("home")

    # ---------- theme ----------
    def apply_theme(self):
        self.glass = rust_glass_on()
        self.provider.load_from_data(theme_css(self.style_manager.get_dark(), self.glass).encode())
        if hasattr(self, "stack"):
            self.stack.set_transition_duration(167 if self.glass else 0)

    def on_kdeglobals_changed(self, _monitor, _file, _other, event):
        if event in (Gio.FileMonitorEvent.CHANGES_DONE_HINT, Gio.FileMonitorEvent.CREATED,
                     Gio.FileMonitorEvent.DELETED, Gio.FileMonitorEvent.RENAMED,
                     Gio.FileMonitorEvent.MOVED_IN):
            if rust_glass_on() != self.glass:
                self.apply_theme()

    # ---------- layout helpers ----------
    def page_box(self):
        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=36)
        box.set_margin_top(28)
        box.set_margin_bottom(32)
        box.set_margin_start(32)
        box.set_margin_end(32)
        return box

    def scrolled(self, child):
        sw = Gtk.ScrolledWindow(hexpand=True, vexpand=True)
        sw.set_policy(Gtk.PolicyType.NEVER, Gtk.PolicyType.AUTOMATIC)
        sw.set_child(child)
        return sw

    def clear(self, box):
        while (child := box.get_first_child()) is not None:
            box.remove(child)

    def label(self, text, css=None, xalign=0, wrap=False, ellipsize=False):
        lbl = Gtk.Label(label=text, xalign=xalign)
        for c in (css.split() if css else ()):
            lbl.add_css_class(c)
        if wrap:
            lbl.set_wrap(True)
        if ellipsize:
            lbl.set_ellipsize(Pango.EllipsizeMode.END)
        return lbl

    def section(self, title, extra=None):
        """A titled block, as the sections of Software: title left, actions right."""
        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=12)
        head = Gtk.Box(spacing=8)
        head.append(self.label(title, "cp-subtitle"))
        head.append(Gtk.Box(hexpand=True))
        if extra is not None:
            head.append(extra)
        box.append(head)
        return box

    # ---------- rail and header ----------
    def rail_item(self, name, icon, text, callback):
        btn = Gtk.Button()
        btn.add_css_class("cp-rail-item")
        overlay = Gtk.Overlay()
        content = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=4,
                          halign=Gtk.Align.CENTER, valign=Gtk.Align.CENTER)
        content.append(new_icon_image(f"{icon}.svg", 20))
        content.append(Gtk.Label(label=text))
        overlay.set_child(content)
        pill = Gtk.Box(halign=Gtk.Align.START, valign=Gtk.Align.CENTER)
        pill.add_css_class("cp-rail-pill")
        pill.set_can_target(False)
        overlay.add_overlay(pill)
        btn.set_child(overlay)
        btn.set_tooltip_text(text)
        btn.connect("clicked", callback)
        btn.overlay = overlay
        if name:
            self.nav[name] = btn
        return btn

    def build_rail(self):
        _ = self._
        rail = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=4)
        rail.add_css_class("cp-rail")
        rail.set_size_request(88, -1)
        rail.set_hexpand(False)
        self.nav = {}
        rail.append(self.rail_item("home", "choutes-play-home-symbolic", _("Home"), lambda _b: self.show("home")))
        lib = self.rail_item("library", "choutes-play-library-symbolic", _("Library"), lambda _b: self.show("library"))
        self.lib_badge = self.label("", "cp-badge", xalign=0.5)
        self.lib_badge.set_halign(Gtk.Align.END)
        self.lib_badge.set_valign(Gtk.Align.START)
        self.lib_badge.set_margin_top(6)
        self.lib_badge.set_margin_end(18)
        self.lib_badge.set_visible(False)
        self.lib_badge.set_can_target(False)
        lib.overlay.add_overlay(self.lib_badge)
        rail.append(lib)
        rail.append(Gtk.Box(vexpand=True))
        rail.append(self.rail_item(None, "choutes-play-add-symbolic", _("Add game"), self.win.on_button_add_clicked))
        rail.append(self.rail_item(None, "choutes-play-settings-symbolic", _("Settings"), self.win.on_button_settings_clicked))
        return rail

    def build_header(self):
        header = Gtk.Box()
        header.add_css_class("cp-header")
        self.search = Gtk.SearchEntry(placeholder_text=self._("Search your games"))
        self.search.add_css_class("cp-search")
        self.search.set_size_request(560, -1)
        self.search.set_hexpand(False)
        self.search.set_halign(Gtk.Align.CENTER)
        self.search.set_valign(Gtk.Align.CENTER)
        self.search.connect("search-changed", self.on_search)
        center = Gtk.Box(hexpand=True, halign=Gtk.Align.CENTER, margin_start=12, margin_end=100)
        center.append(self.search)
        header.append(center)
        return header

    def show(self, name, push=True):
        current = self.stack.get_visible_child_name()
        if push and current and current != name and current != "classic":
            self.history.append(current)
        self.stack.set_visible_child_name(name)
        active = "library" if name == "game" else name
        for key, btn in self.nav.items():
            (btn.add_css_class if key == active else btn.remove_css_class)("cp-active")

    def on_key(self, keyval, state):
        """Keys of the window in this view: Ctrl+F searches, Escape clears the search or goes back."""
        if keyval == Gdk.KEY_f and state & Gdk.ModifierType.CONTROL_MASK:
            self.search.grab_focus()
            return True
        if keyval == Gdk.KEY_Escape:
            if self.search.get_text():
                self.search.set_text("")
            elif self.stack.get_visible_child_name() == "game":
                self.go_back()
            return True
        return False

    def go_back(self, *_args):
        self.show(self.history.pop() if self.history else "home", push=False)

    # ---------- data ----------
    def game_data(self):
        """games (visible, from the window) plus fresh playtime/last played from disk."""
        raw = {d.get("gameid"): (i, d) for i, d in enumerate(load_json_file(GAMES_JSON, [])) if isinstance(d, dict)}
        rows = []
        for game in self.win.games:
            index, data = raw.get(game.gameid, (-1, {}))
            try:
                playtime = int(data.get("playtime", game.playtime) or 0)
            except (TypeError, ValueError):
                playtime = 0
            rows.append({"game": game, "added": index, "playtime": playtime,
                         "last": data.get("last_played", game.last_played) or ""})
        return rows

    def refresh(self, force=False):
        rows = self.game_data()
        running = tuple(sorted(self.win.running))
        signature = (tuple((r["game"].gameid, r["game"].title, r["playtime"], r["last"], cover_path(r["game"]))
                           for r in rows), running)
        if not force and signature == self.signature:
            return
        self.signature = signature
        self.rows = rows
        by_title = sorted(rows, key=lambda r: r["game"].title.lower())
        self.order = {
            "az": by_title,
            "recent": sorted(by_title, key=lambda r: r["last"], reverse=True),
            "played": sorted(by_title, key=lambda r: r["playtime"], reverse=True),
        }
        self.order = {k: {r["game"].gameid: i for i, r in enumerate(v)} for k, v in self.order.items()}
        self.build_home()
        self.fill_library()
        if self.page_game is not None:
            game = next((r["game"] for r in rows if r["game"].gameid == self.page_game.gameid), None)
            if game is None:
                self.page_game = None
                if self.stack.get_visible_child_name() == "game":
                    self.go_back()
            else:
                self.build_game_page(game)
        playing = sum(1 for r in rows if r["game"].gameid in self.win.running)
        self.lib_badge.set_label(str(playing))
        self.lib_badge.set_visible(playing > 0)

    def info(self, game):
        return next((r for r in self.rows if r["game"] is game), {"playtime": 0, "last": ""})

    def runner_text(self, game):
        _ = self._
        if game.runner == "Linux-Native":
            return _("Linux")
        if game.runner == "Steam":
            return "Steam"
        return _("Windows")

    # ---------- actions ----------
    def play(self, game):
        self.win.shell_game = game
        self.win.on_button_play_clicked(game=game)

    def menu(self, game, widget):
        self.win.shell_game = game
        rect = Gdk.Rectangle()
        rect.x, rect.y, rect.width, rect.height = 0, 0, max(widget.get_width(), 1), 1
        self.win.open_context_menu(game, widget, rect)
        self.win.context_menu.popup()

    def edit(self, game):
        self.win.shell_game = game
        self.win.on_button_edit_clicked(None)

    def open_game(self, game):
        self.page_game = game
        self.build_game_page(game)
        self.show("game")

    def play_button(self, game, css="cp-accent"):
        running = game.gameid in self.win.running
        btn = button(self._("Stop") if running else self._("Play"),
                     "choutes-play-stop-symbolic" if running else "choutes-play-play-symbolic", css)
        btn.connect("clicked", lambda _b: self.play(game))
        return btn

    def more_button(self, game):
        btn = button(icon="choutes-play-more-symbolic", css="cp-icon-btn")
        btn.set_tooltip_text(self._("More options"))
        btn.connect("clicked", lambda b: self.menu(game, b))
        return btn

    # ---------- cards ----------
    def cover_widget(self, game, width, height, css="cp-cover"):
        overlay = Gtk.Overlay()
        overlay.add_css_class(css)
        overlay.set_overflow(Gtk.Overflow.HIDDEN)
        overlay.set_size_request(width, height)
        # Fixed size: a child that expands must not stretch the cover across the window.
        overlay.set_hexpand(False)
        overlay.set_vexpand(False)
        overlay.set_halign(Gtk.Align.START)
        tex = texture(cover_path(game), width * 2, height * 2)
        if tex is not None:
            overlay.set_child(SizedPicture(tex, width, height))
        else:
            box = Gtk.Box(hexpand=False, vexpand=False)
            box.add_css_class(hue_class(title_hue(game.title)))
            icon = first_file(f"{ICONS_DIR}/{game.gameid}.png")
            if icon and (tex := texture(icon, 96, 96)) is not None:
                side = min(72, width - 8)
                # SizedPicture: a plain Picture asks for width in proportion to the height it gets.
                img = SizedPicture(tex, side, side)
                img.set_content_fit(Gtk.ContentFit.CONTAIN)
                img.set_halign(Gtk.Align.CENTER)
                img.set_valign(Gtk.Align.CENTER)
                img.set_hexpand(True)
                box.append(img)
            elif width >= 60:
                initials = "".join(w[0] for w in game.title.split()[:2]).upper() or "?"
                lbl = self.label(initials, "cp-initials", xalign=0.5)
                lbl.set_hexpand(True)
                box.append(lbl)
            overlay.set_child(box)
        return overlay

    def card(self, game, subtitle):
        """A game card, as the app cards of Software: art, name, a line and the status."""
        _ = self._
        running = game.gameid in self.win.running
        btn = Gtk.Button(hexpand=False, halign=Gtk.Align.START, valign=Gtk.Align.START)
        btn.add_css_class("cp-card")
        btn.game = game
        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=4)
        cover = self.cover_widget(game, COVER_W, COVER_H)
        if running:
            badge = self.label("● " + _("Playing"), "cp-playing-badge")
            badge.set_halign(Gtk.Align.START)
            badge.set_valign(Gtk.Align.START)
            badge.set_margin_top(8)
            badge.set_margin_start(8)
            cover.add_overlay(badge)
        play = button(icon="choutes-play-stop-symbolic" if running else "choutes-play-play-symbolic",
                      css="cp-round-play", size=14)
        play.set_halign(Gtk.Align.END)
        play.set_valign(Gtk.Align.END)
        play.set_margin_end(8)
        play.set_margin_bottom(8)
        play.set_tooltip_text(_("Stop") if running else _("Play"))
        play.connect("clicked", lambda _b: self.play(game))
        cover.add_overlay(play)
        cover.set_margin_bottom(6)
        box.append(cover)
        title = self.label(game.title, "cp-tile-title", ellipsize=True)
        title.set_max_width_chars(1)
        title.set_hexpand(True)
        box.append(title)
        box.append(self.label(subtitle, "cp-caption", ellipsize=True))
        foot = Gtk.Box(margin_top=6)
        foot.append(self.label(game.category if isinstance(game.category, str) and game.category else "",
                               "cp-tertiary", ellipsize=True))
        foot.append(Gtk.Box(hexpand=True))
        foot.append(self.label(_("Playing") if running else self.runner_text(game),
                               "cp-success" if running else "cp-caption-strong"))
        box.append(foot)
        box.set_size_request(COVER_W, -1)
        btn.set_child(box)
        btn.connect("clicked", lambda _b: self.open_game(game))
        click = Gtk.GestureClick(button=Gdk.BUTTON_SECONDARY)
        click.connect("pressed", lambda *_a: self.menu(game, btn))
        btn.add_controller(click)
        return btn

    def playing_row(self, game):
        """A row of a running game, as the Downloads rows of Software."""
        info = self.info(game)
        row = Gtk.Box(spacing=14)
        row.add_css_class("cp-row")
        row.append(self.cover_widget(game, 32, 48, "cp-thumb"))
        texts = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, valign=Gtk.Align.CENTER, hexpand=True)
        title = self.label(game.title, "cp-body-strong", ellipsize=True)
        title.set_max_width_chars(1)
        texts.append(title)
        texts.append(self.label("● " + self._("Playing now") + " · " + self.playtime_text(info["playtime"]), "cp-success"))
        row.append(texts)
        details = button(self._("Details"))
        details.set_valign(Gtk.Align.CENTER)
        details.connect("clicked", lambda _b: self.open_game(game))
        row.append(details)
        stop = button(self._("Stop"), "choutes-play-stop-symbolic", "cp-btn", 12)
        stop.set_valign(Gtk.Align.CENTER)
        stop.connect("clicked", lambda _b: self.play(game))
        row.append(stop)
        return row

    def now_playing(self):
        games = [r["game"] for r in self.rows if r["game"].gameid in self.win.running]
        if not games:
            return None
        box = self.section(self._("Now playing"))
        rows = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=4)
        for game in games:
            rows.append(self.playing_row(game))
        box.append(rows)
        return box

    def playtime_text(self, seconds):
        return self.win.format_playtime(seconds) or (self._("Less than a minute") if seconds else self._("Not played yet"))

    def last_text(self, iso):
        return (self.win.format_last_played(iso) if iso else None) or self._("Never played")

    # ---------- home ----------
    def build_home(self):
        _ = self._
        self.clear(self.home_box)
        rows = self.rows
        if not rows:
            self.home_box.append(self.empty_state())
            return

        played = sorted((r for r in rows if r["last"]), key=lambda r: r["last"], reverse=True)
        hero = played[0] if played else max(rows, key=lambda r: r["added"])
        self.home_box.append(self.hero(hero["game"], _("Continue playing") if played else _("Ready to play")))
        if (now := self.now_playing()) is not None:
            self.home_box.append(now)

        # The hero game is not repeated in the shelves under it.
        rest = [r for r in rows if r is not hero]
        shelves = (
            (_("Jump back in"), [r for r in played if r is not hero][:12], lambda r: self.last_text(r["last"])),
            (_("Most played"), sorted((r for r in rest if r["playtime"] >= 60), key=lambda r: r["playtime"], reverse=True)[:12],
             lambda r: self.playtime_text(r["playtime"])),
            (_("Recently added"), sorted(rest, key=lambda r: r["added"], reverse=True)[:12], lambda r: self.playtime_text(r["playtime"])),
            (_("Not played yet"), [r for r in rest if not r["playtime"] and not r["last"]][:12], lambda r: _("New in your library")),
        )
        shown = set()
        for title, items, sub in shelves:
            # A small library would show the same few games on every shelf: skip a repeat.
            ids = {id(r) for r in items}
            if items and not ids <= shown:
                shown |= ids
                self.home_box.append(self.shelf(title, items, sub))

    def shelf(self, title, items, sub):
        more = Gtk.Button(label=self._("See all"))
        more.add_css_class("cp-link")
        more.connect("clicked", lambda _b: self.show("library"))
        box = self.section(title, more)
        strip = Gtk.Box(spacing=12, margin_bottom=8)
        for row in items:
            strip.append(self.card(row["game"], sub(row)))
        strip.append(Gtk.Box(hexpand=True))  # takes the spare width, so the cards keep their size
        sw = Gtk.ScrolledWindow()
        sw.set_policy(Gtk.PolicyType.AUTOMATIC, Gtk.PolicyType.NEVER)
        sw.set_child(strip)
        # The mouse wheel scrolls the page, not the shelf (Shift+wheel and touchpads still scroll the shelf).
        wheel = Gtk.EventControllerScroll(flags=Gtk.EventControllerScrollFlags.VERTICAL)
        wheel.set_propagation_phase(Gtk.PropagationPhase.CAPTURE)
        wheel.connect("scroll", self.scroll_page, sw)
        sw.add_controller(wheel)
        box.append(sw)
        return box

    @staticmethod
    def scroll_page(ctl, _dx, dy, sw):
        outer = sw.get_parent().get_ancestor(Gtk.ScrolledWindow) if sw.get_parent() else None
        if (outer is None or ctl.get_unit() != Gdk.ScrollUnit.WHEEL
                or ctl.get_current_event_state() & Gdk.ModifierType.SHIFT_MASK):
            return False
        adj = outer.get_vadjustment()
        adj.set_value(adj.get_value() + dy * adj.get_page_size() ** (2 / 3))
        return True

    def empty_state(self):
        _ = self._
        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=12, halign=Gtk.Align.CENTER,
                      valign=Gtk.Align.CENTER, vexpand=True, margin_top=80)
        logo = Gtk.Image.new_from_file(PathManager.get_icon("choutes-play.svg"))
        logo.set_pixel_size(96)
        box.append(logo)
        box.append(self.label(_("Your library is empty"), "cp-title", xalign=0.5))
        box.append(self.label(_("Add a Windows or Linux game and it will show up here."), "cp-body-large", xalign=0.5))
        add = button(_("Add game"), "choutes-play-add-symbolic", "cp-accent")
        add.set_halign(Gtk.Align.CENTER)
        add.set_margin_top(8)
        add.connect("clicked", self.win.on_button_add_clicked)
        box.append(add)
        return box

    def hero(self, game, eyebrow):
        """The hero of Home, as the one of Software: text on the accent light, art on the right."""
        _ = self._
        info = self.info(game)
        hero = Gtk.Box(spacing=40)
        hero.add_css_class("cp-hero")
        left = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=12, valign=Gtk.Align.CENTER, hexpand=True)
        top = Gtk.Box(spacing=12)
        top.append(self.cover_widget(game, 64, 96, "cp-hero-icon"))
        pill = self.label(eyebrow, "cp-pill")
        pill.set_valign(Gtk.Align.START)
        top.append(pill)
        left.append(top)
        title = self.label(game.title, "cp-hero-title", ellipsize=True)
        title.set_max_width_chars(1)
        title.set_hexpand(True)
        left.append(title)
        meta = [self.playtime_text(info["playtime"])]
        if info["last"]:
            meta.append(_("Last played {}").format(self.last_text(info["last"]).lower()))
        left.append(self.label(" · ".join(meta), "cp-body-large", ellipsize=True))
        actions = Gtk.Box(spacing=12, margin_top=8)
        play = self.play_button(game)
        actions.append(play)
        details = Gtk.Button(label=_("Details"))
        details.add_css_class("cp-link")
        details.set_valign(Gtk.Align.CENTER)
        details.connect("clicked", lambda _b: self.open_game(game))
        actions.append(details)
        left.append(actions)
        hero.append(left)
        tex = texture(banner_path(game), 1280, 720)
        if tex is not None:
            art = SizedPicture(tex, 460, 260)
            art.add_css_class("cp-hero-art")
            art.set_overflow(Gtk.Overflow.HIDDEN)
            art.set_valign(Gtk.Align.CENTER)
            hero.append(art)
        self.hero_play = play
        return hero

    # ---------- game page ----------
    def build_game_page(self, game):
        """A page for one game, as the app page of Software."""
        _ = self._
        self.clear(self.game_box)
        self.game_box.set_spacing(24)
        info = self.info(game)

        crumbs = Gtk.Box(spacing=10)
        back = button(icon="choutes-play-back-symbolic", css="cp-icon-btn")
        back.set_tooltip_text(_("Back"))
        back.connect("clicked", self.go_back)
        crumbs.append(back)
        crumbs.append(self.label(_("Library"), "cp-title cp-crumb"))
        crumbs.append(self.label("›", "cp-title cp-crumb"))
        name = self.label(game.title, "cp-title", ellipsize=True)
        name.set_max_width_chars(1)
        name.set_hexpand(True)
        crumbs.append(name)
        self.game_box.append(crumbs)

        cols = Gtk.Box(spacing=32)
        side = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=10, valign=Gtk.Align.START)
        side.add_css_class("cp-surface")
        side.set_size_request(320, -1)
        side.set_hexpand(False)
        art = self.cover_widget(game, 200, 300)
        art.set_halign(Gtk.Align.CENTER)
        side.append(art)
        title = self.label(game.title, "cp-title", wrap=True)
        title.set_max_width_chars(16)
        title.set_margin_top(6)
        side.append(title)
        side.append(self.label(self.runner_text(game), "cp-accent-text"))
        tags = Gtk.Box(spacing=6)
        if isinstance(game.category, str) and game.category:
            tags.append(self.label(game.category, "cp-tag"))
        if game.gameid in self.win.running:
            tags.append(self.label("● " + _("Playing now"), "cp-tag cp-success"))
        side.append(tags)
        actions = Gtk.Box(spacing=8, margin_top=10)
        play = self.play_button(game)
        play.set_hexpand(True)
        actions.append(play)
        edit = Gtk.Button(label=_("Edit"))
        edit.add_css_class("cp-btn")
        edit.connect("clicked", lambda _b: self.edit(game))
        actions.append(edit)
        actions.append(self.more_button(game))
        side.append(actions)
        path = self.label(game.path or "-", "cp-tertiary", ellipsize=True)
        path.set_max_width_chars(1)
        path.set_selectable(True)
        path.set_tooltip_text(game.path or None)
        side.append(path)
        cols.append(side)

        main = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=28, hexpand=True)
        tex = texture(banner_path(game), 1280, 720)
        if tex is not None:
            art_box = self.section(_("Artwork"))
            art = SizedPicture(tex, 0, 300)
            art.add_css_class("cp-hero-art")
            art.set_overflow(Gtk.Overflow.HIDDEN)
            art_box.append(art)
            main.append(art_box)
        stats = self.section(_("Your stats"))
        grid = Gtk.Grid(column_spacing=8, row_spacing=8, column_homogeneous=True)
        tiles = ((_("Playtime"), self.playtime_text(info["playtime"]), "choutes-play-play-symbolic"),
                 (_("Last played"), self.last_text(info["last"]), "choutes-play-reboot-symbolic"),
                 (_("Runs with"), self.runner_text(game),
                  "choutes-play-linux-symbolic" if game.runner == "Linux-Native" else "choutes-play-windows-symbolic"),
                 (_("Category"), game.category if isinstance(game.category, str) and game.category else _("None"),
                  "choutes-play-categories-symbolic"))
        for i, (label, value, icon) in enumerate(tiles):
            tile = Gtk.Box(spacing=14)
            tile.add_css_class("cp-surface")
            ic = Gtk.Box(valign=Gtk.Align.CENTER, halign=Gtk.Align.START)
            ic.set_hexpand(False)
            ic.add_css_class("cp-stat-icon")
            img = new_icon_image(f"{icon}.svg", 18)
            img.set_hexpand(True)
            img.set_halign(Gtk.Align.CENTER)
            ic.append(img)
            tile.append(ic)
            texts = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, valign=Gtk.Align.CENTER)
            texts.append(self.label(label, "cp-caption"))
            val = self.label(value, "cp-body-strong", ellipsize=True)
            val.set_max_width_chars(1)
            val.set_hexpand(True)
            texts.append(val)
            tile.append(texts)
            grid.attach(tile, i % 2, i // 2, 1, 1)
        stats.append(grid)
        main.append(stats)
        cols.append(main)
        self.game_box.append(cols)

    # ---------- library ----------
    def build_library(self):
        _ = self._
        page = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=24)
        page.set_margin_top(28)
        page.set_margin_bottom(32)
        page.set_margin_start(32)
        page.set_margin_end(32)

        head = Gtk.Box(spacing=8)
        titles = Gtk.Box(orientation=Gtk.Orientation.VERTICAL)
        titles.append(self.label(_("Library"), "cp-title-large"))
        self.lib_count = self.label("", "cp-caption")
        titles.append(self.lib_count)
        head.append(titles)
        head.append(Gtk.Box(hexpand=True))
        add = button(_("Add game"), "choutes-play-add-symbolic")
        add.set_valign(Gtk.Align.CENTER)
        add.connect("clicked", self.win.on_button_add_clicked)
        head.append(add)
        page.append(head)

        self.lib_now = Gtk.Box(orientation=Gtk.Orientation.VERTICAL)
        page.append(self.lib_now)

        tools = Gtk.Box(spacing=8)
        self.chip_box = Gtk.Box(spacing=8)
        self.sort_keys = ["recent", "played", "az"]
        self.sort_drop = Gtk.DropDown.new_from_strings([_("Recently played"), _("Most played"), _("A–Z")])
        self.sort_drop.add_css_class("cp-dropdown")
        self.sort_drop.set_valign(Gtk.Align.CENTER)
        self.sort_drop.connect("notify::selected", lambda d, _p: self.set_sort(self.sort_keys[d.get_selected()]))
        tools.append(self.chip_box)
        tools.append(self.sort_drop)
        games = self.section(_("All games"), tools)

        self.lib_flow = Gtk.FlowBox(homogeneous=False, selection_mode=Gtk.SelectionMode.NONE,
                                    valign=Gtk.Align.START, column_spacing=12, row_spacing=12)
        self.lib_flow.set_max_children_per_line(30)
        self.lib_flow.set_filter_func(self.lib_filter)
        self.lib_flow.set_sort_func(self.lib_sort)
        self.lib_empty = self.label(_("No games match your search."), "cp-body-large", xalign=0.5)
        self.lib_empty.set_margin_top(40)
        games.append(self.lib_flow)
        games.append(self.lib_empty)
        page.append(games)
        self.set_sort("recent")
        return self.scrolled(page)

    def on_search(self, *_args):
        if self.search.get_text().strip() and self.stack.get_visible_child_name() != "library":
            self.show("library")
        self.lib_flow.invalidate_filter()
        self.update_lib_empty()

    def set_sort(self, key):
        self.sort = key
        if self.order:
            self.lib_flow.invalidate_sort()

    def set_category(self, category):
        self.category = category
        for cat, chip in self.cat_chips.items():
            (chip.add_css_class if cat == category else chip.remove_css_class)("cp-active")
        self.lib_flow.invalidate_filter()
        self.update_lib_empty()

    def fill_library(self):
        _ = self._
        self.lib_flow.remove_all()
        for row in self.rows:
            child = Gtk.FlowBoxChild(hexpand=False, halign=Gtk.Align.START)
            child.set_focusable(False)
            child.add_css_class("cp-lib-child")
            child.row = row
            child.set_child(self.card(row["game"], self.playtime_text(row["playtime"])))
            self.lib_flow.append(child)
        self.clear(self.chip_box)
        cats = sorted({r["game"].category for r in self.rows if isinstance(r["game"].category, str) and r["game"].category})
        if self.category not in cats:
            self.category = None
        self.cat_chips = {}
        if cats:
            for cat, text in [(None, _("All"))] + [(c, c) for c in cats]:
                chip = Gtk.Button(label=text)
                chip.add_css_class("cp-chip")
                chip.connect("clicked", lambda _b, c=cat: self.set_category(c))
                self.cat_chips[cat] = chip
                self.chip_box.append(chip)
            self.set_category(self.category)
        self.clear(self.lib_now)
        if (now := self.now_playing()) is not None:
            self.lib_now.append(now)
        self.lib_now.set_visible(now is not None)
        n = len(self.rows)
        self.lib_count.set_label(str(n) + " " + (_("game") if n == 1 else _("games")))
        self.update_lib_empty()

    def lib_filter(self, child):
        game = child.row["game"]
        text = self.search.get_text().strip().lower()
        if text and text not in game.title.lower():
            return False
        return self.category is None or game.category == self.category

    def update_lib_empty(self):
        visible = any(self.lib_filter(c) for c in self.lib_rows())
        self.lib_empty.set_visible(bool(self.rows) and not visible)

    def lib_rows(self):
        child = self.lib_flow.get_first_child()
        while child is not None:
            yield child
            child = child.get_next_sibling()

    def lib_sort(self, a, b):
        order = self.order[self.sort]
        return order[a.row["game"].gameid] - order[b.row["game"].gameid]


def win_translate():
    from choutes_play.language_config import setup_gettext
    return setup_gettext('choutes-play')
