"""Choutes Play home view: sidebar, Home page, Library and game page."""

import os
import hashlib

from gi.repository import Gtk, Gdk, GdkPixbuf, GLib, Pango

from choutes_play.path_manager import COVERS_DIR, BANNERS_DIR, ICONS_DIR, GAMES_JSON, PathManager
from choutes_play.utils import load_json_file, new_icon_image, add_css_once

CSS = """
.cp-shell {
    color: #ECE8F6;
    background-color: #0E0B16;
    background-image:
        radial-gradient(circle at 95% 0%, rgba(140, 92, 255, 0.34), transparent 42%),
        radial-gradient(circle at 0% 100%, rgba(64, 140, 255, 0.12), transparent 40%);
}
.cp-lib-child, .cp-lib-child:hover, .cp-lib-child:focus, .cp-lib-child:focus-within {
    background: none;
    border: none;
    padding: 0;
    min-height: 0;
    box-shadow: none;
    outline: none;
}
.cp-sidebar {
    background-color: rgba(255, 255, 255, 0.035);
    border-right: 1px solid rgba(255, 255, 255, 0.06);
    padding: 22px 14px 16px 14px;
}
.cp-brand-name { font-size: 17px; font-weight: 800; }
.cp-brand-sub { font-size: 11px; font-weight: 700; letter-spacing: 2px; color: #B99BFF; }
.cp-nav-btn {
    background: none;
    border: none;
    box-shadow: none;
    border-radius: 12px;
    padding: 10px 14px;
    min-height: 0;
    color: rgba(236, 232, 246, 0.72);
    transition: background 150ms;
}
.cp-nav-btn label { color: inherit; font-weight: 700; }
.cp-nav-btn:hover { background-color: rgba(255, 255, 255, 0.07); color: #FFFFFF; }
.cp-nav-btn.cp-active {
    color: #FFFFFF;
    background-image: linear-gradient(90deg, rgba(165, 123, 255, 0.34), rgba(91, 63, 214, 0.10));
    box-shadow: inset 3px 0 #A57BFF;
}
.cp-section-label { font-size: 11px; font-weight: 800; letter-spacing: 2px; color: rgba(236, 232, 246, 0.42); }
.cp-panel {
    background-color: rgba(255, 255, 255, 0.05);
    border: 1px solid rgba(255, 255, 255, 0.07);
    border-radius: 16px;
    padding: 14px;
}
.cp-now {
    background-image: linear-gradient(135deg, rgba(165, 123, 255, 0.30), rgba(91, 63, 214, 0.14));
    border: 1px solid rgba(165, 123, 255, 0.35);
    border-radius: 16px;
    padding: 12px;
}
.cp-dot { background-color: #4CE39A; border-radius: 99px; min-width: 8px; min-height: 8px; }
.cp-big-number { font-size: 22px; font-weight: 900; }
.cp-muted { color: rgba(236, 232, 246, 0.58); font-size: 12px; }
.cp-hero { border-radius: 26px; background-color: #1A1426; }
.cp-hero-shade {
    background-image:
        linear-gradient(90deg, rgba(14, 11, 22, 0.94) 0%, rgba(14, 11, 22, 0.62) 42%, rgba(14, 11, 22, 0.0) 78%),
        linear-gradient(0deg, rgba(14, 11, 22, 0.75) 0%, rgba(14, 11, 22, 0.0) 45%);
}
.cp-eyebrow { color: #C3A8FF; font-size: 12px; font-weight: 800; letter-spacing: 3px; }
.cp-hero-title { font-size: 42px; font-weight: 900; }
.cp-hero-meta { color: rgba(236, 232, 246, 0.80); font-size: 14px; font-weight: 600; }
.cp-play {
    background-image: linear-gradient(135deg, #A57BFF, #5B3FD6);
    color: #FFFFFF;
    border: none;
    border-radius: 999px;
    padding: 12px 30px;
    box-shadow: 0 10px 28px rgba(123, 77, 255, 0.45);
}
.cp-play label { font-weight: 800; font-size: 15px; color: #FFFFFF; }
.cp-play:hover { box-shadow: 0 10px 34px rgba(165, 123, 255, 0.70); }
.cp-play.cp-stop {
    background-image: linear-gradient(135deg, #FF7A93, #D2365B);
    box-shadow: 0 10px 28px rgba(210, 54, 91, 0.45);
}
.cp-ghost {
    background-color: rgba(255, 255, 255, 0.10);
    border: 1px solid rgba(255, 255, 255, 0.16);
    border-radius: 999px;
    padding: 12px 18px;
    color: #FFFFFF;
    box-shadow: none;
}
.cp-ghost:hover { background-color: rgba(255, 255, 255, 0.18); }
.cp-ghost label { color: #FFFFFF; font-weight: 700; }
.cp-small-btn { padding: 6px 12px; border-radius: 999px; }
.cp-row-title { font-size: 19px; font-weight: 800; }
.cp-page-title { font-size: 30px; font-weight: 900; }
.cp-card {
    background: none;
    border: none;
    box-shadow: none;
    padding: 6px;
    border-radius: 18px;
    transition: transform 160ms ease-out;
}
.cp-card:hover, .cp-card:focus-visible { transform: translateY(-4px); }
.cp-cover {
    border-radius: 14px;
    background-color: #221A33;
    box-shadow: 0 8px 22px rgba(0, 0, 0, 0.40);
    transition: box-shadow 160ms;
}
.cp-card:hover .cp-cover, .cp-card:focus-visible .cp-cover {
    box-shadow: 0 0 0 2px #A57BFF, 0 14px 32px rgba(123, 77, 255, 0.45);
}
.cp-card-play {
    background-image: linear-gradient(135deg, #A57BFF, #5B3FD6);
    border-radius: 999px;
    min-width: 40px;
    min-height: 40px;
    padding: 0;
    border: none;
    color: #FFFFFF;
    opacity: 0;
    transition: opacity 160ms;
}
.cp-card:hover .cp-card-play, .cp-card-play:focus-visible { opacity: 1; }
.cp-running-badge {
    background-color: rgba(14, 11, 22, 0.80);
    border-radius: 999px;
    padding: 3px 10px;
    font-size: 11px;
    font-weight: 800;
    color: #4CE39A;
}
.cp-initials { font-size: 34px; font-weight: 900; color: rgba(255, 255, 255, 0.92); }
.cp-card-title { font-size: 13px; font-weight: 700; }
.cp-chip {
    background-color: rgba(255, 255, 255, 0.06);
    border: 1px solid rgba(255, 255, 255, 0.08);
    border-radius: 999px;
    padding: 6px 16px;
    min-height: 0;
    box-shadow: none;
    color: rgba(236, 232, 246, 0.80);
}
.cp-chip label { color: inherit; font-weight: 700; }
.cp-chip.cp-active {
    background-image: linear-gradient(135deg, #A57BFF, #5B3FD6);
    border-color: transparent;
    color: #FFFFFF;
}
.cp-search {
    background-color: rgba(255, 255, 255, 0.06);
    border: 1px solid rgba(255, 255, 255, 0.08);
    border-radius: 12px;
    color: #ECE8F6;
    min-height: 40px;
    box-shadow: none;
}
.cp-search text { color: #ECE8F6; }
.cp-stat-label { font-size: 11px; font-weight: 800; letter-spacing: 2px; color: rgba(236, 232, 246, 0.50); }
.cp-stat-value { font-size: 17px; font-weight: 800; }
.cp-empty-title { font-size: 24px; font-weight: 900; }
"""

COVER_W, COVER_H = 168, 252
_texture_cache = {}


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


def icon_button(icon, label=None, css=()):
    button = Gtk.Button()
    box = Gtk.Box(spacing=10)
    box.append(new_icon_image(f"{icon}.svg", 16))
    if label:
        box.append(Gtk.Label(label=label))
    button.set_child(box)
    for c in css:
        button.add_css_class(c)
    return button


class ChoutesShell(Gtk.Box):
    """Wraps the main window content: sidebar + Home, Library, game page.

    `classic` is the original stack, kept as a hidden child so every existing
    action (add, edit, delete, settings pages) keeps working unchanged.
    """

    def __init__(self, win, classic):
        super().__init__()
        add_css_once("choutes_shell", CSS, Gtk.STYLE_PROVIDER_PRIORITY_USER + 2)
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

        self.stack = Gtk.Stack(hexpand=True, vexpand=True, hhomogeneous=False, vhomogeneous=False)
        self.stack.set_transition_type(Gtk.StackTransitionType.CROSSFADE)
        self.stack.set_transition_duration(180)

        self.append(self.build_sidebar())
        self.append(self.stack)

        self.home_box = self.page_box()
        self.stack.add_named(self.scrolled(self.home_box), "home")
        self.stack.add_named(self.build_library(), "library")
        self.game_box = self.page_box()
        self.stack.add_named(self.scrolled(self.game_box), "game")
        self.stack.add_named(classic, "classic")
        self.show("home")

    # ---------- layout helpers ----------
    def page_box(self):
        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=26)
        for side in ("top", "bottom", "start", "end"):
            getattr(box, f"set_margin_{side}")(28)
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
        if css:
            lbl.add_css_class(css)
        if wrap:
            lbl.set_wrap(True)
        if ellipsize:
            lbl.set_ellipsize(Pango.EllipsizeMode.END)
        return lbl

    # ---------- sidebar ----------
    def build_sidebar(self):
        _ = self._
        side = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=6)
        side.add_css_class("cp-sidebar")
        side.set_size_request(236, -1)
        side.set_hexpand(False)

        brand = Gtk.Box(spacing=12, margin_bottom=22, margin_start=6)
        logo = Gtk.Image.new_from_file(PathManager.get_icon("choutes-play.svg"))
        logo.set_pixel_size(40)
        brand.append(logo)
        names = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, valign=Gtk.Align.CENTER)
        names.append(self.label("Choutes Play", "cp-brand-name"))
        names.append(self.label("CHOUTESOS", "cp-brand-sub"))
        brand.append(names)
        side.append(brand)

        self.nav = {}
        for name, icon, text in (("home", "choutes-play-home-symbolic", _("Home")),
                                 ("library", "choutes-play-library-symbolic", _("Library"))):
            btn = icon_button(icon, text, ("cp-nav-btn",))
            btn.connect("clicked", lambda _b, n=name: self.show(n))
            self.nav[name] = btn
            side.append(btn)

        side.append(Gtk.Separator(margin_top=10, margin_bottom=10, opacity=0.15))
        add = icon_button("choutes-play-add-symbolic", _("Add game"), ("cp-nav-btn",))
        add.connect("clicked", self.win.on_button_add_clicked)
        side.append(add)
        settings = icon_button("choutes-play-settings-symbolic", _("Settings"), ("cp-nav-btn",))
        settings.connect("clicked", self.win.on_button_settings_clicked)
        side.append(settings)

        side.append(Gtk.Box(vexpand=True))

        self.now_box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=8, visible=False)
        self.now_box.add_css_class("cp-now")
        side.append(self.now_box)

        stats = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=2, margin_top=10)
        stats.add_css_class("cp-panel")
        self.stat_games = self.label("0", "cp-big-number")
        self.stat_hours = self.label("", "cp-muted")
        stats.append(self.label(_("YOUR LIBRARY"), "cp-section-label"))
        stats.append(self.stat_games)
        stats.append(self.stat_hours)
        side.append(stats)
        return side

    def show(self, name, push=True):
        current = self.stack.get_visible_child_name()
        if push and current and current != name and current != "classic":
            self.history.append(current)
        self.stack.set_visible_child_name(name)
        for key, btn in self.nav.items():
            (btn.add_css_class if key == name else btn.remove_css_class)("cp-active")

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
        self.update_now_playing()
        if self.page_game is not None:
            game = next((r["game"] for r in rows if r["game"].gameid == self.page_game.gameid), None)
            if game is None:
                self.page_game = None
                if self.stack.get_visible_child_name() == "game":
                    self.go_back()
            else:
                self.build_game_page(game)
        total = sum(r["playtime"] for r in rows)
        _ = self._
        self.stat_games.set_label(str(len(rows)) + " " + (_("game") if len(rows) == 1 else _("games")))
        self.stat_hours.set_label(_("{} hours played").format(total // 3600))

    def info(self, game):
        return next((r for r in self.rows if r["game"] is game), {"playtime": 0, "last": ""})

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

    # ---------- cards ----------
    def cover_widget(self, game, width, height):
        overlay = Gtk.Overlay()
        overlay.add_css_class("cp-cover")
        overlay.set_overflow(Gtk.Overflow.HIDDEN)
        overlay.set_size_request(width, height)
        tex = texture(cover_path(game), width * 2, height * 2)
        if tex is not None:
            overlay.set_child(SizedPicture(tex, width, height))
        else:
            hue = title_hue(game.title)
            box = Gtk.Box()
            css = f"cp-hue-{hue}"
            add_css_once(css, f".{css} {{ background-image: linear-gradient(160deg, hsl({hue}, 70%, 45%), hsl({(hue + 50) % 360}, 60%, 18%)); }}")
            box.add_css_class(css)
            icon = first_file(f"{ICONS_DIR}/{game.gameid}.png")
            if icon and (tex := texture(icon, 96, 96)) is not None:
                img = Gtk.Picture.new_for_paintable(tex)
                img.set_size_request(72, 72)
                img.set_halign(Gtk.Align.CENTER)
                img.set_valign(Gtk.Align.CENTER)
                img.set_hexpand(True)
                box.append(img)
            else:
                initials = "".join(w[0] for w in game.title.split()[:2]).upper() or "?"
                lbl = self.label(initials, "cp-initials", xalign=0.5)
                lbl.set_hexpand(True)
                box.append(lbl)
            overlay.set_child(box)
        return overlay

    def card(self, game, subtitle, width=COVER_W, height=COVER_H):
        button = Gtk.Button()
        button.add_css_class("cp-card")
        button.game = game
        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=8)
        cover = self.cover_widget(game, width, height)
        if game.gameid in self.win.running:
            badge = self.label("● " + self._("Playing"), "cp-running-badge")
            badge.set_halign(Gtk.Align.START)
            badge.set_valign(Gtk.Align.START)
            badge.set_margin_top(10)
            badge.set_margin_start(10)
            cover.add_overlay(badge)
        play = Gtk.Button()
        play.add_css_class("cp-card-play")
        play.set_child(new_icon_image("choutes-play-stop-symbolic.svg" if game.gameid in self.win.running
                                      else "choutes-play-play-symbolic.svg", 16))
        play.set_halign(Gtk.Align.END)
        play.set_valign(Gtk.Align.END)
        play.set_margin_end(10)
        play.set_margin_bottom(10)
        play.set_tooltip_text(self._("Stop") if game.gameid in self.win.running else self._("Play"))
        play.connect("clicked", lambda _b: self.play(game))
        cover.add_overlay(play)
        box.append(cover)
        title = self.label(game.title, "cp-card-title", ellipsize=True)
        title.set_max_width_chars(1)
        title.set_hexpand(True)
        box.append(title)
        box.append(self.label(subtitle, "cp-muted", ellipsize=True))
        box.set_size_request(width, -1)
        button.set_child(box)
        button.connect("clicked", lambda _b: self.open_game(game))
        click = Gtk.GestureClick(button=Gdk.BUTTON_SECONDARY)
        click.connect("pressed", lambda *_a: self.menu(game, button))
        button.add_controller(click)
        return button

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
        self.home_box.append(self.hero(hero["game"], _("CONTINUE PLAYING") if played else _("READY TO PLAY"), home=True))

        shelves = (
            (_("Jump back in"), [r for r in played if r is not hero][:12], lambda r: self.last_text(r["last"])),
            (_("Most played"), sorted((r for r in rows if r["playtime"] >= 60), key=lambda r: r["playtime"], reverse=True)[:12],
             lambda r: self.playtime_text(r["playtime"])),
            (_("Recently added"), sorted(rows, key=lambda r: r["added"], reverse=True)[:12], lambda r: self.playtime_text(r["playtime"])),
            (_("Not played yet"), [r for r in rows if not r["playtime"] and not r["last"]][:12], lambda r: _("New in your library")),
        )
        for title, items, sub in shelves:
            if items:
                self.home_box.append(self.shelf(title, items, sub))

    def shelf(self, title, items, sub):
        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=10)
        head = Gtk.Box()
        head.append(self.label(title, "cp-row-title"))
        head.append(Gtk.Box(hexpand=True))
        more = Gtk.Button(label=self._("See all"))
        more.add_css_class("cp-ghost")
        more.add_css_class("cp-small-btn")
        more.connect("clicked", lambda _b: self.show("library"))
        head.append(more)
        box.append(head)
        strip = Gtk.Box(spacing=8)
        for row in items:
            strip.append(self.card(row["game"], sub(row)))
        sw = Gtk.ScrolledWindow()
        sw.set_policy(Gtk.PolicyType.AUTOMATIC, Gtk.PolicyType.NEVER)
        sw.set_child(strip)
        box.append(sw)
        return box

    def empty_state(self):
        _ = self._
        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=14, halign=Gtk.Align.CENTER, valign=Gtk.Align.CENTER, vexpand=True)
        logo = Gtk.Image.new_from_file(PathManager.get_icon("choutes-play.svg"))
        logo.set_pixel_size(96)
        box.append(logo)
        box.append(self.label(_("Your library is empty"), "cp-empty-title", xalign=0.5))
        box.append(self.label(_("Add a Windows or Linux game and it will show up here."), "cp-muted", xalign=0.5))
        add = icon_button("choutes-play-add-symbolic", _("Add game"), ("cp-play",))
        add.set_halign(Gtk.Align.CENTER)
        add.connect("clicked", self.win.on_button_add_clicked)
        box.append(add)
        return box

    def hero(self, game, eyebrow, home=False):
        _ = self._
        info = self.info(game)
        running = game.gameid in self.win.running
        overlay = Gtk.Overlay()
        overlay.add_css_class("cp-hero")
        overlay.set_overflow(Gtk.Overflow.HIDDEN)
        tex = texture(banner_path(game), 1920, 620)
        overlay.set_child(SizedPicture(tex, 0, 400) if tex is not None else Gtk.Box(height_request=400))
        shade = Gtk.Box()
        shade.add_css_class("cp-hero-shade")
        shade.set_can_target(False)
        overlay.add_overlay(shade)

        content = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=10, valign=Gtk.Align.END, halign=Gtk.Align.START)
        content.set_margin_start(40)
        content.set_margin_bottom(36)
        content.set_margin_end(40)
        if not home:
            back = icon_button("choutes-play-close-symbolic", _("Back"), ("cp-ghost", "cp-small-btn"))
            back.connect("clicked", self.go_back)
            back.set_halign(Gtk.Align.START)
            overlay.add_overlay(back)
            back.set_valign(Gtk.Align.START)
            back.set_margin_top(20)
            back.set_margin_start(20)
        content.append(self.label(eyebrow, "cp-eyebrow"))
        title = self.label(game.title, "cp-hero-title", wrap=True)
        title.set_max_width_chars(28)
        content.append(title)
        meta = [self.playtime_text(info["playtime"])]
        if info["last"]:
            meta.append(_("Last played {}").format(self.last_text(info["last"]).lower()))
        if running:
            meta.insert(0, "● " + _("Playing now"))
        content.append(self.label("   ·   ".join(meta), "cp-hero-meta"))

        buttons = Gtk.Box(spacing=10, margin_top=10)
        play = icon_button("choutes-play-stop-symbolic" if running else "choutes-play-play-symbolic",
                           _("Stop") if running else _("Play"), ("cp-play",) + (("cp-stop",) if running else ()))
        play.connect("clicked", lambda _b: self.play(game))
        buttons.append(play)
        if home:
            details = Gtk.Button(label=_("Details"))
            details.add_css_class("cp-ghost")
            details.connect("clicked", lambda _b: self.open_game(game))
            buttons.append(details)
        else:
            edit = Gtk.Button(label=_("Edit"))
            edit.add_css_class("cp-ghost")
            edit.connect("clicked", lambda _b: self.edit(game))
            buttons.append(edit)
        more = Gtk.Button(label="•••")
        more.add_css_class("cp-ghost")
        more.set_tooltip_text(_("More options"))
        more.connect("clicked", lambda b: self.menu(game, b))
        buttons.append(more)
        content.append(buttons)
        overlay.add_overlay(content)
        self.hero_play = play
        return overlay

    # ---------- game page ----------
    def build_game_page(self, game):
        _ = self._
        self.clear(self.game_box)
        info = self.info(game)
        self.game_box.append(self.hero(game, (game.category or _("Game")).upper() if isinstance(game.category, str) else _("GAME")))
        tiles = Gtk.Box(spacing=14, homogeneous=True)
        runner = {"Linux-Native": _("Linux"), "Steam": "Steam"}.get(game.runner, game.runner or _("Default"))
        for name, value in ((_("PLAYTIME"), self.playtime_text(info["playtime"])),
                            (_("LAST PLAYED"), self.last_text(info["last"])),
                            (_("RUNS WITH"), runner),
                            (_("CATEGORY"), game.category if isinstance(game.category, str) and game.category else _("None"))):
            tile = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=6)
            tile.add_css_class("cp-panel")
            tile.append(self.label(name, "cp-stat-label"))
            tile.append(self.label(value, "cp-stat-value", ellipsize=True))
            tiles.append(tile)
        self.game_box.append(tiles)
        path = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=6)
        path.add_css_class("cp-panel")
        path.append(self.label(_("GAME FILE"), "cp-stat-label"))
        loc = self.label(game.path or "-", "cp-muted", ellipsize=True)
        loc.set_selectable(True)
        path.append(loc)
        self.game_box.append(path)

    # ---------- library ----------
    def build_library(self):
        _ = self._
        page = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=18)
        for side in ("top", "start", "end"):
            getattr(page, f"set_margin_{side}")(28)

        head = Gtk.Box(spacing=12)
        titles = Gtk.Box(orientation=Gtk.Orientation.VERTICAL)
        titles.append(self.label(_("Library"), "cp-page-title"))
        self.lib_count = self.label("", "cp-muted")
        titles.append(self.lib_count)
        head.append(titles)
        head.append(Gtk.Box(hexpand=True))
        self.search = Gtk.SearchEntry(placeholder_text=_("Search your games"))
        self.search.add_css_class("cp-search")
        self.search.set_size_request(280, -1)
        self.search.set_valign(Gtk.Align.CENTER)
        self.search.connect("search-changed", self.on_search)
        head.append(self.search)
        page.append(head)

        bar = Gtk.Box(spacing=8)
        self.chip_box = Gtk.Box(spacing=8)
        bar.append(self.chip_box)
        bar.append(Gtk.Box(hexpand=True))
        self.sort_chips = {}
        for key, text in (("recent", _("Recently played")), ("played", _("Most played")), ("az", _("A–Z"))):
            chip = Gtk.Button(label=text)
            chip.add_css_class("cp-chip")
            chip.connect("clicked", lambda _b, k=key: self.set_sort(k))
            self.sort_chips[key] = chip
            bar.append(chip)
        page.append(bar)

        self.lib_flow = Gtk.FlowBox(homogeneous=False, selection_mode=Gtk.SelectionMode.NONE,
                                    valign=Gtk.Align.START, column_spacing=6, row_spacing=10)
        self.lib_flow.set_max_children_per_line(30)
        self.lib_flow.set_filter_func(self.lib_filter)
        self.lib_flow.set_sort_func(self.lib_sort)
        self.lib_empty = self.label(_("No games match your search."), "cp-muted", xalign=0.5)
        self.lib_empty.set_margin_top(40)
        flow_box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, margin_bottom=28)
        flow_box.append(self.lib_flow)
        flow_box.append(self.lib_empty)
        page.append(self.scrolled(flow_box))
        self.set_sort("recent")
        return page

    def on_search(self, *_args):
        self.lib_flow.invalidate_filter()
        self.update_lib_empty()

    def set_sort(self, key):
        self.sort = key
        for k, chip in self.sort_chips.items():
            (chip.add_css_class if k == key else chip.remove_css_class)("cp-active")
        if getattr(self, "order", None):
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
            child = Gtk.FlowBoxChild()
            child.set_focusable(False)
            child.add_css_class("cp-lib-child")
            child.set_halign(Gtk.Align.CENTER)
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
        self.lib_empty.set_visible(not visible)

    def lib_rows(self):
        child = self.lib_flow.get_first_child()
        while child is not None:
            yield child
            child = child.get_next_sibling()

    def lib_sort(self, a, b):
        order = self.order[self.sort]
        return order[a.row["game"].gameid] - order[b.row["game"].gameid]

    # ---------- running ----------
    def update_now_playing(self):
        _ = self._
        self.clear(self.now_box)
        games = [r["game"] for r in self.rows if r["game"].gameid in self.win.running]
        self.now_box.set_visible(bool(games))
        if not games:
            return
        head = Gtk.Box(spacing=8)
        dot = Gtk.Box(valign=Gtk.Align.CENTER)
        dot.add_css_class("cp-dot")
        head.append(dot)
        head.append(self.label(_("NOW PLAYING"), "cp-section-label"))
        self.now_box.append(head)
        for game in games:
            row = Gtk.Box(spacing=10)
            row.append(self.cover_widget(game, 40, 60))
            title = self.label(game.title, "cp-card-title", ellipsize=True)
            title.set_hexpand(True)
            title.set_max_width_chars(1)
            row.append(title)
            stop = Gtk.Button()
            stop.add_css_class("cp-ghost")
            stop.add_css_class("cp-small-btn")
            stop.set_child(new_icon_image("choutes-play-stop-symbolic.svg", 12))
            stop.set_tooltip_text(_("Stop"))
            stop.set_valign(Gtk.Align.CENTER)
            stop.connect("clicked", lambda _b, g=game: self.play(g))
            row.append(stop)
            self.now_box.append(row)


def win_translate():
    from choutes_play.language_config import setup_gettext
    return setup_gettext('choutes-play')
