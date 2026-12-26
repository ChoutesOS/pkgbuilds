# SPDX-License-Identifier: GPL-3.0-or-later
# Software for ChoutesOS: the objects the QML pages of Software use (catalog, filters,
# installer, settings, reviews), built on the engine of choutes-apps. The pages are adapted
# from the store of techoraye (GPL-3.0-or-later); see CREDITS in the software folder.
import hashlib
import json
import os
import re
import threading
import time
import unicodedata
from pathlib import Path

from PyQt6.QtCore import (QAbstractListModel, QByteArray, QModelIndex, QObject, QProcess, QTimer, Qt,
                          pyqtProperty, pyqtSignal, pyqtSlot)
from PyQt6.QtQml import qmlRegisterType

ODRS = "https://odrs.gnome.org/1.0/reviews/api"
FLATHUB = "https://flathub.org/api/v2"
FEED_LISTS = ("popular", "trending", "recently-updated", "recently-added")
FEED_MAX_AGE = 24 * 3600
REVIEWS_MAX_AGE = 6 * 3600
APP_ID = re.compile(r"^[A-Za-z0-9_][A-Za-z0-9_+-]*(\.[A-Za-z0-9_+-]+)+$")

G = {}            # the globals of choutes-apps (helpers and constants)
CATALOG = None    # the one Catalog; the filters read it


def _cache_dir():
    base = Path(os.environ.get("XDG_CACHE_HOME", str(Path.home() / ".cache"))) / "choutes-store"
    base.mkdir(parents=True, exist_ok=True)
    return base


def _state_dir():
    base = G["STATE_DIR"]
    base.mkdir(parents=True, exist_ok=True)
    return base


def app_key(ident):
    return ident[:-8] if ident.endswith(".desktop") else ident


def fold(text):
    text = unicodedata.normalize("NFKD", text or "")
    return " ".join("".join(c for c in text if not unicodedata.combining(c)).lower().split())


def _words(text):
    return [w for w in re.split(r"[^a-z0-9]+", text) if w]


def _one_edit(a, b):
    """True when a and b differ by at most one letter added, removed or changed."""
    if abs(len(a) - len(b)) > 1:
        return False
    if len(a) == len(b):
        return sum(x != y for x, y in zip(a, b)) <= 1
    if len(a) > len(b):
        a, b = b, a
    i = 0
    while i < len(a) and a[i] == b[i]:
        i += 1
    return a[i:] == b[i + 1:]


def search_score(query, row):
    """0 when the query does not match; higher is better: exact name, name start, a word of
    the name, initials, one typo, a keyword, the summary."""
    q = fold(query)
    if not q:
        return 0
    name = fold(row["name"])
    if name == q:
        return 100
    if name.startswith(q):
        return 80
    name_words = _words(name)
    for i in range(1, len(name_words)):
        if " ".join(name_words[i:]).startswith(q):
            return 60
    query_words = _words(q)
    if len(name_words) >= 2 and len(query_words) == 1 and len(q) >= 2 \
            and "".join(w[0] for w in name_words).startswith(q):
        return 55
    if len(q) >= 5 and (_one_edit(q, name) or any(_one_edit(q, w) for w in name_words)):
        return 50
    keywords = [fold(k) for k in row["keywords"]]
    if row["replaces"] and q in keywords:
        return 90
    if any(k.startswith(q) for k in keywords if k):
        return 40
    if len(q) >= 5 and any(_one_edit(q, k) for k in keywords if k):
        return 35
    hay = fold(row["summary"]) + " " + fold(row["appId"])
    if query_words and all(w in hay for w in query_words):
        return 20
    return 0


# ---- what the pages show of an app --------------------------------------------------------------
SHOWN_CHOUTES_APPS = {"choutes-play"}
ROLES = ["appId", "name", "summary", "description", "iconSource", "iconSize", "screenshot", "screenshots",
         "videos", "developer", "license", "source", "ref", "remote", "categories", "keywords", "installed",
         "systemCopy", "inLibrary", "preview", "releases", "minimumAge", "brandLight", "brandDark", "urls",
         "desktopId", "isFree", "verified", "recommended", "popularity", "trending", "updatedAt", "addedAt",
         "ratingAvg", "ratingCount", "ratingHistogram", "kind", "listed", "windowsState", "windowsNote",
         "downloadSize", "windowsAntiCheat", "replaces", "formats"]


def _html(description):
    """The plain description of choutes-apps (paragraphs and "• " lists) as the little HTML the
    page shows."""
    from html import escape
    out = []
    for block in (description or "").split("\n\n"):
        lines = [l for l in block.split("\n") if l.strip()]
        if lines and all(l.startswith("• ") for l in lines):
            out.append("<ul>" + "".join(f"<li>{escape(l[2:])}</li>" for l in lines) + "</ul>")
        elif lines:
            out.append(f"<p>{escape(' '.join(lines))}</p>")
    return "".join(out)


def _free(license_text):
    text = (license_text or "").lower()
    return bool(text) and "proprietary" not in text and "licenseref" not in text


class Feeds:
    """Flathub's lists (popular, trending, updated, new) and the star counts of ODRS, kept in
    the cache for a day and read again in the background."""

    def __init__(self):
        self.lists = {}
        self.apps = {}        # id -> {installs, trending, verified, updated_at, added_at}
        self.hits = {}        # id -> what Flathub says of the app (name, summary, icon)
        self.ratings = {}     # id -> {avg, count, histogram}
        self.fetched = 0
        self.read()

    @staticmethod
    def path():
        return _cache_dir() / "feeds.json"

    def read(self):
        try:
            data = json.loads(self.path().read_text())
        except (OSError, ValueError):
            return
        if isinstance(data, dict):
            self.lists = data.get("lists", {}) if isinstance(data.get("lists"), dict) else {}
            self.apps = data.get("apps", {}) if isinstance(data.get("apps"), dict) else {}
            self.hits = data.get("hits", {}) if isinstance(data.get("hits"), dict) else {}
            self.ratings = data.get("ratings", {}) if isinstance(data.get("ratings"), dict) else {}
            self.fetched = data.get("fetched", 0) if isinstance(data.get("fetched"), (int, float)) else 0

    def stale(self):
        return time.time() - self.fetched > FEED_MAX_AGE

    def fetch(self):
        """Reads everything again (in a thread). Keeps the old part of what could not be read."""
        get_json = G["_get_json"]
        lists, apps, hits = dict(self.lists), dict(self.apps), dict(self.hits)
        got = False
        for name in FEED_LISTS:
            ids = []
            try:
                for page in (1, 2):
                    data = get_json(f"{FLATHUB}/collection/{name}?page={page}&per_page=250", timeout=15)
                    found = data.get("hits", []) if isinstance(data, dict) else []
                    for hit in found:
                        ident = app_key(hit.get("app_id") or "") if isinstance(hit, dict) else ""
                        if not APP_ID.match(ident) or ident in ids:
                            continue
                        ids.append(ident)
                        entry = apps.setdefault(ident, {})
                        for key in ("installs_last_month", "trending", "updated_at", "added_at"):
                            if isinstance(hit.get(key), (int, float)) and not isinstance(hit.get(key), bool):
                                entry[key] = hit[key]
                        entry["verified"] = hit.get("verification_verified") is True
                        cats = hit.get("main_categories") or []
                        hits[ident] = {"name": hit.get("name") or "", "summary": hit.get("summary") or "",
                                       "icon": hit.get("icon") or "", "developer": hit.get("developer_name") or "",
                                       "categories": [cats] if isinstance(cats, str) else
                                       [c for c in cats if isinstance(c, str)]}
                    if not found or page >= (data.get("totalPages") or 1):
                        break
                lists[name] = ids
                got = True
            except (OSError, ValueError):
                pass
        ratings = self.ratings
        try:
            data = get_json(f"{ODRS}/ratings", timeout=20)
            if isinstance(data, dict):
                ratings = {}
                for key, stars in data.items():
                    if not isinstance(stars, dict):
                        continue
                    ident = app_key(key)
                    hist = [int(stars.get(f"star{i}", 0) or 0) for i in range(1, 6)]
                    count = sum(hist)
                    if count <= 0 or (ident in ratings and ratings[ident]["count"] >= count):
                        continue
                    ratings[ident] = {"avg": round(sum((i + 1) * n for i, n in enumerate(hist)) / count, 2),
                                      "count": count, "histogram": hist}
                got = True
        except (OSError, ValueError):
            pass
        if not got:
            return False
        self.lists, self.apps, self.hits, self.ratings = lists, apps, hits, ratings
        self.fetched = int(time.time())
        try:
            tmp = self.path().with_suffix(".new")
            tmp.write_text(json.dumps({"lists": lists, "apps": apps, "hits": hits, "ratings": ratings,
                                       "fetched": self.fetched}))
            tmp.replace(self.path())
        except OSError:
            pass
        return True


def _iso_time(value):
    if isinstance(value, (int, float)) and value > 0:
        return int(value / 1000 if value > 1e11 else value)
    if isinstance(value, str) and value:
        from datetime import datetime, timezone
        try:
            d = datetime.fromisoformat(value.replace("Z", "+00:00"))
        except ValueError:
            return 0
        return int((d if d.tzinfo else d.replace(tzinfo=timezone.utc)).timestamp())
    return 0


def _date(seconds):
    from PyQt6.QtCore import QDateTime
    return QDateTime.fromSecsSinceEpoch(int(seconds)) if seconds else None


class Catalog(QAbstractListModel):
    """Every app Software offers or finds on this PC, one row each, with what the feeds add."""
    loadingChanged = pyqtSignal()
    settledChanged = pyqtSignal()
    feedsChanged = pyqtSignal()
    installedChanged = pyqtSignal()
    revisionChanged = pyqtSignal()
    _feedsRead = pyqtSignal(bool)

    def __init__(self, backend):
        super().__init__()
        self.backend = backend
        self.rows = []
        self.index_of = {}
        self.feeds = Feeds()
        self._loading = True
        self._settled = False
        self._revision = 0
        self._fetching = False
        self.alternatives = self._read_alternatives()
        self._roles = {Qt.ItemDataRole.UserRole + 1 + i: QByteArray(r.encode()) for i, r in enumerate(ROLES)}
        self._role_names = {k: bytes(v).decode() for k, v in self._roles.items()}
        backend.storeChanged.connect(self.rebuild)
        backend.appImageChanged.connect(self._appimages_changed)
        self._feedsRead.connect(self._feedsDone)
        if backend._store is not None:
            self.rebuild()

    @staticmethod
    def _read_alternatives():
        try:
            data = json.loads((G["SHARE"] / "org/choutes/software/windows-alternatives.json").read_text())
            return [a for a in data.get("alternatives", []) if isinstance(a, dict)]
        except (OSError, ValueError, AttributeError):
            return []

    # -- the rows -----------------------------------------------------------------------------------
    def _row(self, entry, store):
        g = G
        card = store.card(entry)
        meta = entry["meta"]
        variants = [v for v in card["variants"] if v["source"] in ("flatpak", "choutes", "arch", "aur")]
        if not variants:
            return None
        first = variants[0]
        ident = meta.get("id") or first["id"]
        system = [v for v in variants if v.get("installed") and v.get("system")]
        installed = any(v.get("installed") for v in variants)
        shots = [{"thumb": s, "full": s, "caption": ""} for s in (meta.get("screenshots") or []) if s]
        key = app_key(ident)
        feed = self.feeds.apps.get(key, {})
        rating = self.feeds.ratings.get(key) or self.feeds.ratings.get(key.lower()) or {}
        replaces, extra_words = [], []
        for alt in self.alternatives:
            if key in alt.get("apps", []):
                replaces.append(alt.get("windows", ""))
                extra_words += [alt.get("windows", "")] + list(alt.get("words", []))
        keywords = [k for k in (meta.get("keywords") or "").split() if k] + [w for w in extra_words if w]
        icon = meta.get("icon") or ""
        return {
            "appId": ident, "name": meta.get("name") or ident, "summary": meta.get("summary") or "",
            "description": _html(meta.get("description", "")),
            "iconSource": icon, "iconSize": 128 if icon.startswith("file:") else 0,
            "screenshot": shots[0]["full"] if shots else "", "screenshots": shots, "videos": [],
            "developer": meta.get("developer") or "", "license": meta.get("license") or "",
            "source": first["source"], "ref": first["id"], "remote": first.get("remote", ""),
            "categories": list(meta.get("categories") or []), "keywords": keywords,
            "installed": installed, "systemCopy": system[0]["id"] if system else "",
            "inLibrary": installed, "preview": False, "releases": meta.get("releases") or [],
            "minimumAge": 0, "brandLight": meta.get("brandLight") or "", "brandDark": meta.get("brandDark") or "",
            "urls": {"homepage": meta.get("homepage") or "", "help": meta.get("help") or "",
                     "donate": meta.get("donate") or "", "bugtracker": meta.get("bugtracker") or "",
                     "license": "", "download": ""},
            "desktopId": meta.get("desktop") or (ident + ".desktop" if first["source"] == "flatpak" else ""),
            "isFree": _free(meta.get("license")),
            "verified": bool(meta.get("verified") or feed.get("verified")),
            "recommended": False,
            "popularity": int(feed.get("installs_last_month", 0) or 0),
            "trending": float(feed.get("trending", 0) or 0),
            "updatedAt": _date(_iso_time(feed.get("updated_at"))), "addedAt": _date(_iso_time(feed.get("added_at"))),
            "ratingAvg": float(rating.get("avg", 0)), "ratingCount": int(rating.get("count", 0)),
            "ratingHistogram": list(rating.get("histogram", [0, 0, 0, 0, 0])),
            "kind": "game" if "Game" in (meta.get("categories") or []) else "app",
            "listed": bool(entry.get("shop")) and bool(meta.get("summary")) and bool(icon)
                      and not any(g["install_blocked"](v["id"]) for v in variants),
            "windowsState": "", "windowsNote": "", "downloadSize": 0, "windowsAntiCheat": False,
            "replaces": [r for r in replaces if r],
            "formats": [{"source": v["source"], "ref": v["id"], "remote": v.get("remote", ""),
                         "desktopId": "", "installed": bool(v.get("installed"))} for v in variants],
        }

    def _extra_rows(self, store, seen):
        """Installed apps the catalogue lacks (AUR, Flatpak, AppImages), and Flathub's popular
        apps when this PC has no Flathub list yet."""
        g = G
        out = []
        state = store.state
        for item in store.installed_list():
            key = item["key"]
            v = item["variants"][0]
            if v["source"] not in ("flatpak", "aur") or v["id"] in seen or not item.get("app"):
                continue
            seen.add(v["id"])
            out.append(self._plain_row(v["id"], item["name"], item.get("summary", ""), item.get("icon", ""),
                                       v["source"], v["id"], installed=True,
                                       system=v.get("system", False)))
        for a in (self.backend._appImageSample if self.backend._appImageSample is not None else g["appimage_list"]()):
            out.append(self._plain_row("appimage:" + a["id"], a["name"], a.get("summary") or "AppImage",
                                       a.get("icon", ""), "appimage", a["id"], installed=True))
        for ident, hit in self.feeds.hits.items():
            if ident in seen or not hit.get("name") or g["install_blocked"](ident):
                continue
            seen.add(ident)
            row = self._plain_row(ident, hit["name"], hit.get("summary", ""), hit.get("icon", ""), "flatpak",
                                  ident, installed=ident in state.get("flatpak", set()))
            row["listed"] = bool(hit.get("summary") and hit.get("icon"))
            row["developer"] = hit.get("developer", "")
            row["categories"] = hit.get("categories", [])
            row["kind"] = "game" if "Game" in row["categories"] else "app"
            out.append(row)
        return out

    def _plain_row(self, ident, name, summary, icon, source, ref, installed=False, system=False):
        key = app_key(ident)
        feed = self.feeds.apps.get(key, {})
        rating = self.feeds.ratings.get(key, {})
        return {r: None for r in ROLES} | {
            "appId": ident, "name": name or ref, "summary": summary or "", "description": "",
            "iconSource": icon or "", "iconSize": 0, "screenshot": "", "screenshots": [], "videos": [],
            "developer": "", "license": "", "source": source, "ref": ref, "remote": "", "categories": [],
            "keywords": [], "installed": installed, "systemCopy": ref if system else "", "inLibrary": installed,
            "preview": False, "releases": [], "minimumAge": 0, "brandLight": "", "brandDark": "",
            "urls": {"homepage": "", "help": "", "donate": "", "bugtracker": "", "license": "", "download": ""},
            "desktopId": "", "isFree": False, "verified": bool(feed.get("verified")), "recommended": False,
            "popularity": int(feed.get("installs_last_month", 0) or 0), "trending": float(feed.get("trending", 0) or 0),
            "updatedAt": _date(_iso_time(feed.get("updated_at"))), "addedAt": _date(_iso_time(feed.get("added_at"))),
            "ratingAvg": float(rating.get("avg", 0)), "ratingCount": int(rating.get("count", 0)),
            "ratingHistogram": list(rating.get("histogram", [0, 0, 0, 0, 0])), "kind": "app",
            "listed": False, "windowsState": "", "windowsNote": "", "downloadSize": 0, "windowsAntiCheat": False,
            "replaces": [], "formats": [{"source": source, "ref": ref, "remote": "", "desktopId": "",
                                         "installed": installed}]}

    @pyqtSlot()
    def rebuild(self):
        store = self.backend._store
        if store is None:
            return
        rows, seen = [], set()
        for entry in list(store.entries.values()):
            if entry["key"].startswith("winboat:"):
                continue
            # The tools of ChoutesOS (Cleaner, Driver Manager, Settings, Files, ...) are part of the
            # system and pages of Settings, not apps to find here; Choutes Play is an app.
            if all(v["source"] == "choutes" and v["id"] not in SHOWN_CHOUTES_APPS for v in entry["variants"]):
                continue
            row = self._row(entry, store)
            if row is None or row["appId"] in seen:
                continue
            seen.add(row["appId"])
            seen.update(f["ref"] for f in row["formats"])
            rows.append(row)
        rows += self._extra_rows(store, seen)
        self.beginResetModel()
        self.rows = rows
        self.index_of = {}
        for i, r in enumerate(rows):
            self.index_of.setdefault(app_key(r["appId"]), i)
            self.index_of.setdefault(app_key(r["appId"]).lower(), i)
        self.endResetModel()
        self._revision += 1
        self.revisionChanged.emit()
        self.installedChanged.emit()
        if self._loading and self.backend._storeState in ("ready", "empty"):
            QTimer.singleShot(0, self._ready)       # after the pages are made: they fill themselves then
        if self.feeds.stale():
            self.fetchFeeds()

    def _appimages_changed(self):
        state = self.backend._appImageState
        if state.startswith("ok: ") or state == "":
            self.rebuild()

    def _ready(self):
        if self._loading:
            self._loading = False
            self.loadingChanged.emit()
            self._settled = True
            self.settledChanged.emit()

    def fetchFeeds(self):
        if self._fetching or os.environ.get("QT_QPA_PLATFORM") == "offscreen":
            return
        self._fetching = True
        threading.Thread(target=lambda: self._feedsRead.emit(self.feeds.fetch()), daemon=True).start()

    def _feedsDone(self, ok):
        self._fetching = False
        if ok:
            self.rebuild()
            self.feedsChanged.emit()

    # -- the model ----------------------------------------------------------------------------------
    def rowCount(self, parent=QModelIndex()):
        return 0 if parent.isValid() else len(self.rows)

    def roleNames(self):
        return self._roles

    def data(self, index, role=Qt.ItemDataRole.DisplayRole):
        if not index.isValid() or not 0 <= index.row() < len(self.rows):
            return None
        name = self._role_names.get(role)
        return self.rows[index.row()].get(name) if name else None

    # -- what the pages ask -------------------------------------------------------------------------
    @pyqtProperty(bool, notify=loadingChanged)
    def loading(self):
        return self._loading

    @pyqtProperty(bool, notify=settledChanged)
    def settled(self):
        return self._settled

    @pyqtProperty(int, notify=revisionChanged)
    def revision(self):
        return self._revision

    @pyqtProperty(str, notify=feedsChanged)
    def pickOfTheDay(self):
        return ""

    def row_for(self, ident):
        i = self.index_of.get(app_key(ident or ""))
        if i is None:
            i = self.index_of.get(app_key(ident or "").lower())
        return self.rows[i] if i is not None else None

    @pyqtSlot(str, result="QVariantMap")
    def find(self, ident):
        row = self.row_for(ident)
        if row is None:
            for r in self.rows:
                if r["ref"] == ident or (r["desktopId"] and app_key(r["desktopId"]) == app_key(ident)):
                    row = r
                    break
        return dict(row) if row else {}

    @pyqtSlot(result="QStringList")
    def featuredIds(self):
        return []

    @pyqtSlot(str, result="QStringList")
    def feed(self, name):
        return [i for i in self.feeds.lists.get(name, []) if i in self.index_of]

    @pyqtSlot(result="QStringList")
    @pyqtSlot(str, result="QStringList")
    def windowsPrograms(self, which=""):
        return []

    @pyqtSlot(result="QStringList")
    def fromWindows(self):
        out = []
        for alt in self.alternatives:
            for ident in alt.get("apps", []):
                if ident in self.index_of and ident not in out:
                    out.append(ident)
                    break
        return out

    def _installed_refs(self):
        store = self.backend._store
        if store is None:
            return set()
        s = store.state
        return set(s.get("flatpak", set())) | set(s.get("packages", set())) | set(s.get("appimages", set()))

    @pyqtSlot(str, result=bool)
    def isInstalled(self, ref):
        return any(r["ref"] == ref and r["installed"] for r in self.rows) or ref in self._installed_refs()

    @pyqtSlot(str, result=str)
    def systemCopy(self, ref):
        for r in self.rows:
            for f in r["formats"]:
                if f["ref"] == ref and r["systemCopy"]:
                    return r["systemCopy"]
        return ""

    @pyqtSlot(str, result=bool)
    def inLibrary(self, ref):
        return self.isInstalled(ref)

    @pyqtSlot()
    def refreshInstalled(self):
        self.backend._refreshInstalled()

    @pyqtSlot()
    def reload(self):
        self.backend.loadStore()


class CatalogFilter(QAbstractListModel):
    """Search box, category, curated list and sort order on top of the catalog: every row of
    apps in Software is one of these."""
    changed = pyqtSignal()
    countChanged = pyqtSignal()
    sourceModelChanged = pyqtSignal()

    def __init__(self, parent=None):
        super().__init__(parent)
        self._source = None
        self._text = ""
        self._category = ""
        self._installed = False
        self._sort = "popularity"
        self._kind = ""
        self._ids = []
        self._limit = 0
        self._min = 0
        self._system = False
        self._rows = []
        self._later = QTimer(self)
        self._later.setSingleShot(True)
        self._later.setInterval(0)
        self._later.timeout.connect(self._rank)

    def _source_changed(self):
        self._later.start()

    @pyqtProperty(QObject, notify=sourceModelChanged)
    def sourceModel(self):
        return self._source

    @sourceModel.setter
    def sourceModel(self, model):
        if model is self._source:
            return
        if self._source is not None:
            try:
                self._source.modelReset.disconnect(self._source_changed)
            except TypeError:
                pass
        self._source = model if isinstance(model, Catalog) else None
        if self._source is not None:
            self._source.modelReset.connect(self._source_changed)
        self.sourceModelChanged.emit()
        self._rank()

    def _prop(name, kind, notify):
        attr = "_" + name

        def getter(self):
            return getattr(self, attr)

        def setter(self, value):
            if getattr(self, attr) == value:
                return
            setattr(self, attr, value)
            self.changed.emit()
            self._later.start()
        return pyqtProperty(kind, getter, setter, notify=notify)

    text = _prop("text", str, changed)
    category = _prop("category", str, changed)
    installedOnly = _prop("installed", bool, changed)
    sortRole = _prop("sort", str, changed)
    kind = _prop("kind", str, changed)
    ids = _prop("ids", "QStringList", changed)
    limit = _prop("limit", int, changed)
    minRatingCount = _prop("min", int, changed)
    showSystemPackages = _prop("system", bool, changed)
    del _prop

    @pyqtProperty(int, notify=countChanged)
    def count(self):
        return len(self._rows)

    def setText(self, text):
        self.text = text

    def _rank(self):
        source = self._source
        rows = []
        if source is not None:
            wanted = {app_key(i): n for n, i in enumerate(self._ids)}
            query = fold(self._text)
            for r in source.rows:
                if self._installed and not r["inLibrary"]:
                    continue
                if self._category and self._category not in r["categories"]:
                    continue
                if self._kind and r["kind"] != self._kind:
                    continue
                pos = 0
                if self._ids:
                    pos = wanted.get(app_key(r["appId"]), -1)
                    if pos < 0:
                        continue
                if r["ratingCount"] < self._min:
                    continue
                listed = r["listed"] or self._installed
                score = 0
                if query:
                    if listed:
                        score = search_score(query, r)
                    elif self._system and (fold(r["name"]) == query or r["ref"] == query):
                        score = 100
                    if not score:
                        continue
                elif not listed:
                    continue
                newest = r["addedAt"] or r["updatedAt"]
                rows.append((pos, -score, r, newest.toSecsSinceEpoch() if newest else 0))
            by = self._sort
            if by == "name":
                rows.sort(key=lambda x: fold(x[2]["name"]))
            elif by == "newest":
                rows.sort(key=lambda x: (-x[3], fold(x[2]["name"])))
            elif by == "rating":
                rows.sort(key=lambda x: (-(x[2]["ratingAvg"] if x[2]["ratingCount"] >= 10 else 0),
                                         -x[2]["ratingCount"], fold(x[2]["name"])))
            else:
                rows.sort(key=lambda x: (-x[2]["popularity"], not x[2]["verified"], fold(x[2]["name"])))
            if query:
                rows.sort(key=lambda x: x[1])
            if self._ids:
                rows.sort(key=lambda x: x[0])
            rows = [x[2] for x in rows]
            if self._limit > 0:
                rows = rows[:self._limit]
        before = len(self._rows)
        self.beginResetModel()
        self._rows = rows
        self.endResetModel()
        if before != len(rows):
            self.countChanged.emit()

    def rowCount(self, parent=QModelIndex()):
        return 0 if parent.isValid() else len(self._rows)

    def roleNames(self):
        return CATALOG._roles if CATALOG else {}

    def data(self, index, role=Qt.ItemDataRole.DisplayRole):
        if not index.isValid() or not 0 <= index.row() < len(self._rows):
            return None
        name = CATALOG._role_names.get(role) if CATALOG else None
        return self._rows[index.row()].get(name) if name else None

    @pyqtSlot(int, result="QVariantMap")
    def get(self, row):
        return dict(self._rows[row]) if 0 <= row < len(self._rows) else {}

    def row_ids(self):
        return [r["appId"] for r in self._rows]


class SearchSuggestions(QObject):
    """The few apps under the search box while it is typed in."""
    sourceChanged = pyqtSignal()
    queryChanged = pyqtSignal()
    shownChanged = pyqtSignal()
    currentChanged = pyqtSignal()
    countChanged = pyqtSignal()
    openApp = pyqtSignal(str)
    showResults = pyqtSignal(str)

    def __init__(self, parent=None):
        super().__init__(parent)
        SearchSuggestions.shown_last = self      # for the self-test
        self._filter = CatalogFilter(self)
        self._filter.limit = 6
        self._filter.countChanged.connect(self.countChanged)
        self._source = None
        self._query = self._pending = ""
        self._shown = False
        self._current = -1
        self._later = QTimer(self)
        self._later.setSingleShot(True)
        self._later.setInterval(150)
        self._later.timeout.connect(self._apply)

    def _apply(self):
        self._later.stop()
        self._query = self._pending
        self._filter.text = self._query
        self._filter._rank()
        self.current = -1
        self.queryChanged.emit()
        self._set_shown(bool(self._query))

    @pyqtProperty(QObject, notify=sourceChanged)
    def source(self):
        return self._source

    @source.setter
    def source(self, model):
        self._source = model
        self._filter.sourceModel = model
        self.sourceChanged.emit()

    @pyqtProperty(QObject, constant=True)
    def rows(self):
        return self._filter

    @pyqtProperty(str, notify=queryChanged)
    def query(self):
        return self._query

    @pyqtProperty(bool, notify=shownChanged)
    def shown(self):
        return self._shown

    def _set_shown(self, shown):
        if shown != self._shown:
            self._shown = shown
            self.shownChanged.emit()

    @pyqtProperty(int, notify=countChanged)
    def count(self):
        return self._filter.count

    @pyqtProperty(int, notify=currentChanged)
    def current(self):
        return self._current

    @current.setter
    def current(self, row):
        row = max(-1, min(row, self.count))
        if row != self._current:
            self._current = row
            self.currentChanged.emit()

    @pyqtProperty(bool)
    def showSystemPackages(self):
        return self._filter.showSystemPackages

    @showSystemPackages.setter
    def showSystemPackages(self, on):
        self._filter.showSystemPackages = on

    @pyqtSlot(str)
    def type(self, text):
        self._pending = text.strip()
        if not self._pending:
            self._query = ""
            self.dismiss()
            return
        self._later.start()

    @pyqtSlot()
    def down(self):
        if self._shown:
            self.current = 0 if self._current >= self.count else self._current + 1

    @pyqtSlot()
    def up(self):
        if self._shown:
            self.current = self.count if self._current <= 0 else self._current - 1

    @pyqtSlot()
    def accept(self):
        if self._later.isActive():
            self._later.stop()
            self._query = self._pending
            self._filter.text = self._query
            self._filter._rank()
            self._current = -1
        row, query = self._current, self._query
        ids = self._filter.row_ids()
        ident = ids[row] if 0 <= row < len(ids) else ""
        self.dismiss()
        if ident:
            self.openApp.emit(ident)
        elif query:
            self.showResults.emit(query)

    @pyqtSlot()
    def dismiss(self):
        self._later.stop()
        self.current = -1
        self._set_shown(False)

    @pyqtSlot()
    def forget(self):
        self._query = self._pending = ""
        self.dismiss()


# ---- installing, removing, updating -------------------------------------------------------------
IDLE, PENDING, DOWNLOADING, INSTALLING, REMOVING, DONE, FAILED, CANCELLED = range(8)


class ListModel(QAbstractListModel):
    """A list of dicts as a model with a count (downloads, updates, history)."""
    countChanged = pyqtSignal()

    def __init__(self, roles, parent=None):
        super().__init__(parent)
        self.items = []
        self._names = {Qt.ItemDataRole.UserRole + 1 + i: r for i, r in enumerate(roles)}
        self._roles = {k: QByteArray(v.encode()) for k, v in self._names.items()}

    def set(self, items):
        before = len(self.items)
        self.beginResetModel()
        self.items = items
        self.endResetModel()
        if before != len(items):
            self.countChanged.emit()

    @pyqtProperty(int, notify=countChanged)
    def count(self):
        return len(self.items)

    def rowCount(self, parent=QModelIndex()):
        return 0 if parent.isValid() else len(self.items)

    def roleNames(self):
        return self._roles

    def data(self, index, role=Qt.ItemDataRole.DisplayRole):
        if not index.isValid() or not 0 <= index.row() < len(self.items):
            return None
        return self.items[index.row()].get(self._names.get(role))


class History(ListModel):
    """What Software did lately (kept in ~/.local/state/choutes/software-history.json)."""

    def __init__(self, parent=None):
        super().__init__(["appId", "name", "icon", "ref", "source", "action", "result", "message", "time", "ok"],
                         parent)
        self.reload()

    @staticmethod
    def path():
        return _state_dir() / "software-history.json"

    @pyqtSlot()
    def reload(self):
        try:
            data = json.loads(self.path().read_text())
        except (OSError, ValueError):
            data = []
        self.set([d for d in data if isinstance(d, dict)][:30] if isinstance(data, list) else [])

    def add(self, item):
        self.set([item] + self.items[:29])
        try:
            tmp = self.path().with_suffix(".new")
            tmp.write_text(json.dumps(self.items))
            tmp.replace(self.path())
        except OSError:
            pass


class Installer(QObject):
    """One queue for every install, update and removal of Software, run by the engine of
    choutes-apps one after the other."""
    busyChanged = pyqtSignal()
    updatesChanged = pyqtSignal()
    checkingChanged = pyqtSignal()
    jobsChanged = pyqtSignal()
    finished = pyqtSignal(bool, str, str)
    jobFinished = pyqtSignal("QVariantMap")
    catalogRefreshed = pyqtSignal()

    def __init__(self, backend, catalog):
        super().__init__()
        self.backend = backend
        self.catalog = catalog
        self._queue = []          # jobs that wait: {"id", "action", "app"}
        self._running = None      # the job the engine runs now
        self._next_id = 1
        self._outcomes = {}       # ref -> {state, reasonText}
        self._revision = 0
        self._jobs = ListModel(["jobId", "appId", "name", "icon", "ref", "source", "action", "state", "percent",
                                "bytesDone", "bytesTotal", "progressText", "cancellable", "position", "cancelling",
                                "setupWindow", "step"], self)
        self._updates = ListModel(["appId", "name", "icon", "ref", "source", "oldVersion", "newVersion", "notes",
                                   "notesText", "downloadSize", "queued"], self)
        self._history = History(self)
        backend.taskChanged.connect(self._task_changed)
        backend.updatesChanged.connect(self._updates_changed)
        catalog.modelReset.connect(self._updates_changed)
        self._updates_changed()

    # -- state the pages read -----------------------------------------------------------------------
    @pyqtProperty(int, notify=jobsChanged)
    def revision(self):
        return self._revision

    @pyqtProperty(bool, notify=busyChanged)
    def busy(self):
        return self._running is not None or bool(self._queue) or self.backend._task in ("store", "update")

    @pyqtProperty(str, notify=busyChanged)
    def working(self):
        if self._running:
            return "*" if self._running["action"] == "updateAll" else self._running["app"].get("ref", "")
        return "*" if self.backend._task == "update" else ""

    @pyqtProperty(int, notify=updatesChanged)
    def updateCount(self):
        return self._updates.count

    @pyqtProperty(int, notify=updatesChanged)
    def flatpakUpdates(self):
        return self._updates.count

    @pyqtProperty(bool, notify=checkingChanged)
    def checking(self):
        return bool(self.backend._checking)

    @pyqtProperty(str, notify=updatesChanged)
    def updatesError(self):
        return self.backend._checkError or ""

    @pyqtProperty(QObject, constant=True)
    def jobs(self):
        return self._jobs

    @pyqtProperty(QObject, constant=True)
    def updates(self):
        return self._updates

    @pyqtProperty(QObject, constant=True)
    def history(self):
        return self._history

    def _updates_changed(self):
        items = []
        try:
            found = json.loads(self.backend._updates)
        except (TypeError, ValueError):
            found = []
        queued = {j["app"].get("ref") for j in self._queue}
        for u in found:
            if u.get("repo") == "flatpak" and u.get("category", "Application") != "Application":
                continue        # runtimes update with the apps, they are not listed
            if u.get("repo") not in ("flatpak", "aur"):
                continue        # the system updates in Settings > Updates
            ref = u.get("id") or u.get("name", "")
            row = self.catalog.row_for(ref) or {}
            items.append({"appId": row.get("appId", ref), "name": row.get("name") or u.get("name") or ref,
                          "icon": row.get("iconSource", ""), "ref": ref,
                          "source": "flatpak" if u.get("repo") == "flatpak" else "aur",
                          "oldVersion": u.get("old", ""), "newVersion": u.get("new", ""),
                          "notes": u.get("notes", ""), "notesText": u.get("notes", ""),
                          "downloadSize": int(u.get("bytes", 0) or 0), "queued": ref in queued})
        self._updates.set(items)
        self.updatesChanged.emit()
        self.checkingChanged.emit()

    @pyqtSlot(str, str, result=bool)
    def hasUpdate(self, source, ref):
        return any(u["ref"] == ref and (not source or u["source"] == source) for u in self._updates.items)

    def _job_map(self, job, position):
        b = self.backend
        app = job["app"]
        running = job is self._running
        state = PENDING
        percent = -1
        if running:
            state = REMOVING if job["action"] == "remove" else DOWNLOADING
            progress = b.taskProgress
            percent = int(progress * 100) if progress >= 0 else -1
        return {"jobId": job["id"], "appId": app.get("appId", ""), "name": app.get("name", ""),
                "icon": app.get("iconSource", ""), "ref": app.get("ref", ""), "source": app.get("source", ""),
                "action": "update" if job["action"] == "updateAll" else job["action"], "state": state,
                "percent": percent, "bytesDone": 0, "bytesTotal": 0,
                "progressText": (b._status or "") if running else "",
                "cancellable": bool(b.canCancel) if running else True, "position": position,
                "cancelling": bool(b._cancelling) if running else False, "setupWindow": False, "step": ""}

    def _publish(self):
        jobs = ([self._running] if self._running else []) + self._queue
        self._jobs.set([self._job_map(j, i) for i, j in enumerate(jobs)])
        self._revision += 1
        self.jobsChanged.emit()
        self.busyChanged.emit()

    @pyqtSlot(str, result="QVariantMap")
    def job(self, ref):
        for i, j in enumerate(([self._running] if self._running else []) + self._queue):
            if j["app"].get("ref") == ref:
                return self._job_map(j, i)
        if ref in self._outcomes:
            return dict(self._outcomes[ref])
        return {"state": IDLE}

    # -- asking -------------------------------------------------------------------------------------
    def _queue_job(self, action, app):
        app = dict(app)
        ref = app.get("ref", "")
        if action != "updateAll" and any(j["app"].get("ref") == ref for j in
                                         ([self._running] if self._running else []) + self._queue):
            return -1
        job = {"id": self._next_id, "action": action, "app": app}
        self._next_id += 1
        self._outcomes.pop(ref, None)
        self._queue.append(job)
        self._publish()
        QTimer.singleShot(0, self._start_next)
        return job["id"]

    @pyqtSlot("QVariantMap", result=int)
    def get(self, app):
        return self._queue_job("install", app)

    @pyqtSlot("QVariantMap", result=int)
    def uninstall(self, app):
        return self._queue_job("remove", app)

    @pyqtSlot("QVariantMap", result=int)
    def closeAndUninstall(self, app):
        return self._queue_job("remove", app)

    @pyqtSlot("QVariantMap", result=int)
    def update(self, app):
        return self._queue_job("update", app)

    @pyqtSlot("QVariantMap", result=bool)
    def isRunning(self, app):
        return False

    @pyqtSlot(str, result="QVariantMap")
    def installedLauncher(self, ident):
        return {}

    @pyqtSlot()
    def updateAll(self):
        if self._updates.count:
            self._queue_job("updateAll", {"ref": "*", "name": "", "appId": ""})

    @pyqtSlot()
    def checkUpdates(self):
        if not self.backend._checking and not self.backend._task:
            self.backend._check()
            self.checkingChanged.emit()

    @pyqtSlot()
    def getUpdates(self):
        """Checks, then installs the app updates it found (as Update Now of a notification)."""
        if self.backend._checking or self.backend._task:
            return
        self.backend._autoInstall = True
        self.backend._check()
        self.checkingChanged.emit()

    @pyqtSlot()
    def refreshCatalog(self):
        if not self.backend._task:
            self.backend.refreshCatalog()

    @pyqtSlot(QObject)
    def setCatalog(self, catalog):
        pass

    @pyqtSlot(int, result=bool)
    def cancelJob(self, ident):
        if self._running and self._running["id"] == ident:
            if self.backend.canCancel:
                self.backend.cancelTask()
                self._publish()
                return True
            return False
        before = len(self._queue)
        self._queue = [j for j in self._queue if j["id"] != ident]
        self._publish()
        return len(self._queue) != before

    @pyqtSlot(str)
    def dismiss(self, ref):
        self._outcomes.pop(ref, None)
        self._revision += 1
        self.jobsChanged.emit()

    @pyqtSlot("QVariantMap", result=bool)
    def open(self, app):
        source, ref = app.get("source", ""), app.get("ref", "")
        if source == "appimage":
            self.backend.openAppImage(ref)
            return True
        if source in ("flatpak", "choutes", "arch", "aur"):
            self.backend.storeOpen("flatpak" if source == "flatpak" else source, ref)
            return True
        return False

    # -- running ------------------------------------------------------------------------------------
    def _start_next(self):
        b = self.backend
        if self._running or not self._queue or b._task:
            return
        job = self._queue.pop(0)
        self._running = job
        app, action = job["app"], job["action"]
        source, ref, name = app.get("source", ""), app.get("ref", ""), app.get("name", "")
        label = name or ref
        if action == "install":
            if source == "flatpak" and app.get("remote") == "flatpark":
                b.storeChooseRemote(ref, "flatpark")
            b.storeInstall("flatpak" if source == "flatpak" else source, ref, name)
        elif action == "remove":
            if source == "appimage":
                b.removeAppImage(ref)
                self._finish(True, f"{label} is removed.")
                return
            b.storeRemove(source, ref, name)
        elif action == "update":
            b._storeBusy, b._storeBusyName = f"{source}:{ref}", name
            if source == "flatpak":
                b._start("store", "flatpak", ["update", "-y", "--noninteractive", ref], restart=False,
                         after=b._refreshInstalled, done=f"Done. {label} is up to date.", status=f"Updating {label}…")
            elif source == "aur" and G["PACKAGE_NAME"].match(ref):
                b._start("store", "paru", ["-S", "--needed", *b.PARU, ref], restart=False,
                         after=b._refreshInstalled, done=f"Done. {label} is up to date.",
                         status=f"Building and installing {label} from the AUR…")
        elif action == "updateAll":
            items = json.loads(b._updates or "[]")
            b.updateEverything(False, any(u.get("repo") == "flatpak" for u in items),
                               any(u.get("repo") == "aur" for u in items))
        if not b._task:
            # nothing started: blocked, or nothing to do
            result = b._result or ""
            self._finish(result.startswith("ok: "), result.split(": ", 1)[-1] if result else
                         f"{label} could not be started.")
            return
        self._publish()

    def _task_changed(self):
        b = self.backend
        if self._running and not b._task:
            result = b._result or ""
            ok = result.startswith("ok: ")
            self._finish(ok, result.split(": ", 1)[-1] if result else "")
            return
        if self._running:
            self._publish()
        elif self._queue:
            self._start_next()
        else:
            self.busyChanged.emit()

    def _reason(self, label, action):
        """A failure always says why: the last error line of the task's log, else plain words."""
        lines = [l for l in getattr(self.backend, "_fullLog", None) or [] if l.strip()]
        errors = [l for l in lines if re.match(r"(?i)^(error|fatal|failed|warning: failed)\b", l)]
        line = (errors or lines or [""])[-1]
        line = re.sub(r"(?i)^error:\s*", "", line).strip()
        if line:
            return line[:300]
        verb = {"install": "installed", "remove": "removed"}.get(action, "updated")
        return f"{label} could not be {verb}, and no reason was given. Try again in a moment."

    def _finish(self, ok, message):
        job, self._running = self._running, None
        app, action = job["app"], job["action"]
        ref = app.get("ref", "")
        if not ok and not (message or "").strip():
            message = self._reason(app.get("name") or ref, action)
        cancelled = not ok and "Cancelled" in message
        state = DONE if ok else CANCELLED if cancelled else FAILED
        if not ok:
            self._outcomes[ref] = {"state": state, "reason": 0, "reasonText": message}
        shown = "update" if action == "updateAll" else action
        if action != "updateAll":
            self._history.add({"appId": app.get("appId", ""), "name": app.get("name") or ref,
                               "icon": app.get("iconSource", ""), "ref": ref, "source": app.get("source", ""),
                               "action": shown, "result": "done" if ok else "cancelled" if cancelled else "failed",
                               "message": message, "time": time.strftime("%Y-%m-%dT%H:%M:%S%z"), "ok": ok})
        self._publish()
        self.jobFinished.emit({"state": state, "action": shown, "ref": ref, "name": app.get("name", ""),
                               "icon": app.get("iconSource", ""), "reasonText": message})
        self.finished.emit(ok, ref, message)
        self.backend._refreshInstalled()
        QTimer.singleShot(150, self._start_next)


# ---- settings, reviews and the small helpers -----------------------------------------------------
class StoreSettings(QObject):
    changed = pyqtSignal()
    sourcesChanged = pyqtSignal()
    maintenanceChanged = pyqtSignal()

    def __init__(self, backend):
        super().__init__()
        self.backend = backend
        self._sources = []
        self._maintenance = ""
        self._system = bool(self._state().get("show_system_packages", False))
        backend.updatesChanged.connect(self.changed)

    @staticmethod
    def _state():
        try:
            data = json.loads((_state_dir() / "software.json").read_text())
            return data if isinstance(data, dict) else {}
        except (OSError, ValueError):
            return {}

    @pyqtProperty(bool, notify=changed)
    def autoUpdate(self):
        return bool(G["store_settings"]().get("auto_check", True))

    @autoUpdate.setter
    def autoUpdate(self, on):
        self.backend.setStoreSetting("auto_check", "true" if on else "false")
        self.changed.emit()

    @pyqtProperty(int, notify=changed)
    def checkHours(self):
        return int(G["store_settings"]().get("check_hours", 6))

    @pyqtProperty(str, notify=changed)
    def lastRun(self):
        at = self.backend._checkedAt
        return time.strftime("%d %B %Y, %H:%M", time.localtime(at)).lstrip("0") if at else ""

    @pyqtProperty(bool, notify=changed)
    def showSystemPackages(self):
        return self._system

    @showSystemPackages.setter
    def showSystemPackages(self, on):
        self._system = bool(on)
        data = self._state()
        data["show_system_packages"] = self._system
        try:
            (_state_dir() / "software.json").write_text(json.dumps(data))
        except OSError:
            pass
        self.changed.emit()

    @pyqtProperty("QVariantList", notify=sourcesChanged)
    def sources(self):
        return self._sources

    @pyqtSlot()
    def readSources(self):
        run = G["run"]
        out = []
        for line in run(["flatpak", "remotes", "--columns=name,url,options"], timeout=10).splitlines():
            bits = line.split("\t") if "\t" in line else line.split()
            if not bits:
                continue
            name = {"flathub": "Flathub", "flatpark": "FlatPark"}.get(bits[0], bits[0])
            out.append({"name": name, "kind": "flatpak", "address": bits[1] if len(bits) > 1 else "",
                        "components": [], "enabled": "disabled" not in (bits[2] if len(bits) > 2 else "")})
        repos = [r for r in re.findall(r"^\[([^\]]+)\]", Path("/etc/pacman.conf").read_text(errors="replace")
                                       if Path("/etc/pacman.conf").is_file() else "", re.M) if r != "options"]
        if repos:
            out.insert(0, {"name": "ChoutesOS packages", "kind": "system", "address": "", "components": repos,
                           "enabled": True})
        out.append({"name": "AUR", "kind": "aur", "address": "https://aur.archlinux.org",
                    "components": [], "enabled": bool(G["store_settings"]().get("show_aur", True))})
        self._sources = out
        self.sourcesChanged.emit()

    @pyqtProperty(str, notify=maintenanceChanged)
    def maintenance(self):
        return self._maintenance

    def _run(self, busy, done, failed, argv):
        if self._maintenance in ("repairing", "cleaning"):
            return
        self._maintenance = busy
        self.maintenanceChanged.emit()
        process = QProcess(self)

        def ended(code, _status):
            self._maintenance = done if code == 0 else failed
            self.maintenanceChanged.emit()
            process.deleteLater()
            self.backend._refreshInstalled()
        process.finished.connect(ended)
        process.start(argv[0], argv[1:])

    @pyqtSlot()
    def repair(self):
        # the user's apps, then the apps of every user (the system ones need the administrator)
        self._run("repairing", "repaired", "repairFailed",
                  ["sh", "-c", "flatpak repair --user && { [ -z \"$(flatpak list --system --columns=application)\" ]"
                   " || pkexec flatpak repair --system; }"])

    @pyqtSlot()
    def cleanDownloads(self):
        # unused runtimes and what they kept, with no question (the apps stay)
        self._run("cleaning", "cleaned", "cleanFailed",
                  ["flatpak", "uninstall", "--unused", "--delete-data", "-y", "--noninteractive"])

    @pyqtSlot()
    def openSystemUpdates(self):
        G["open_settings_updates"](False)


class Keeper(QObject):
    """The window may close while apps install: Software then goes on hidden."""

    def __init__(self, installer):
        super().__init__()
        self.installer = installer

    @pyqtSlot(result=bool)
    def windowClosing(self):
        if self.installer.busy:
            self.installer.backend.continueHidden()     # says so, and quits when all is done
            return True
        return False


class Memory(QObject):
    @pyqtSlot()
    def release(self):
        try:
            import ctypes
            ctypes.CDLL("libc.so.6").malloc_trim(0)
        except (OSError, AttributeError):
            pass


class Requests(QObject):
    openApp = pyqtSignal(str)
    showPage = pyqtSignal(str)      # Software was opened again: the window comes back (on that page)

    def __init__(self, start=""):
        super().__init__()
        self._start = start

    @pyqtProperty(str, constant=True)
    def startApp(self):
        return self._start


def _user_hash():
    """What GNOME Software and Discover send to ODRS too: one person keeps their reviews."""
    import getpass
    try:
        machine = Path("/etc/machine-id").read_bytes()[:128]
    except OSError:
        return ""
    if not machine:
        return ""
    return hashlib.sha1(b"gnome-software[" + getpass.getuser().encode() + b":" + machine + b"]").hexdigest()


def _locale():
    lang = (os.environ.get("LC_MESSAGES") or os.environ.get("LANG") or "en").split(".")[0]
    return "en" if lang in ("C", "POSIX", "") else lang


class Reviews(QObject):
    """Reviews of one app from the Open Desktop Ratings Service, the service GNOME Software
    and Discover use: reading them, writing one, and the helpful votes."""
    appIdChanged = pyqtSignal()
    changed = pyqtSignal()
    submitted = pyqtSignal(bool, str)
    removed = pyqtSignal(bool)
    _loaded = pyqtSignal(str, str)
    _sent = pyqtSignal(str, int, str, str)

    SUMMARY_MAX, TEXT_MAX = 70, 3000

    def __init__(self, parent=None):
        super().__init__(parent)
        self._app = ""
        self._version = ""
        self._reviews, self._mine, self._rating = [], {}, {}
        self._available, self._loading, self._sending = True, False, False
        self._hash = _user_hash()
        self._locale = _locale()
        self._key = ""
        self._loaded.connect(self._done)
        self._sent.connect(self._after_send)

    @pyqtProperty(str, notify=appIdChanged)
    def appId(self):
        return self._app

    @appId.setter
    def appId(self, ident):
        if ident == self._app:
            return
        self._app = ident or ""
        self._reviews, self._mine, self._rating, self._key = [], {}, {}, ""
        self.appIdChanged.emit()
        self.changed.emit()
        if self._app:
            self.reload()

    @pyqtProperty(str, notify=appIdChanged)
    def version(self):
        return self._version

    @version.setter
    def version(self, value):
        self._version = value or ""

    @pyqtProperty(bool, notify=changed)
    def available(self):
        return self._available

    @pyqtProperty(bool, notify=changed)
    def loading(self):
        return self._loading

    @pyqtProperty(bool, notify=changed)
    def sending(self):
        return self._sending

    @pyqtProperty(bool, notify=changed)
    def canWrite(self):
        return bool(self._hash) and not self._mine

    @pyqtProperty(str, constant=True)
    def userHash(self):
        return self._hash

    @pyqtProperty("QVariantList", notify=changed)
    def reviews(self):
        return [dict(r, date=_date(r["dateSeconds"])) for r in self._reviews]

    @pyqtProperty("QVariantMap", notify=changed)
    def mine(self):
        return dict(self._mine, date=_date(self._mine.get("dateSeconds", 0))) if self._mine else {}

    @pyqtProperty("QVariantMap", notify=changed)
    def rating(self):
        return self._rating

    def _cache(self):
        key = hashlib.sha1(f"{self._app}\n{self._locale}".encode()).hexdigest()
        path = _cache_dir() / "reviews"
        path.mkdir(parents=True, exist_ok=True)
        return path / f"{key}.json"

    def _query(self, extra):
        return dict({"app_id": self._app, "locale": self._locale, "distro": "ChoutesOS",
                     "version": self._version.strip() or "unknown"}, **extra)

    @pyqtSlot()
    @pyqtSlot(bool)
    def reload(self, fresh=False):
        if not self._app:
            return
        try:
            cached = json.loads(self._cache().read_text())
            if cached.get("app") == self._app:
                self._apply(cached)
                if not fresh and time.time() - cached.get("time", 0) < REVIEWS_MAX_AGE:
                    return
        except (OSError, ValueError, AttributeError):
            pass
        if os.environ.get("QT_QPA_PLATFORM") == "offscreen":
            return
        self._loading = True
        self.changed.emit()
        app = self._app
        compat = [app[:-8] if app.endswith(".desktop") else app + ".desktop"]

        def work():
            get_json = G["_get_json"]
            out = {"app": app, "time": time.time(), "reviews": [], "rating": {}}
            ok = False
            try:
                base = self._query({"limit": 50, "compat_ids": compat})
                if self._hash:
                    base["user_hash"] = self._hash
                theirs = get_json(f"{ODRS}/fetch", base, timeout=15)
                others = []
                if self._locale.split("_")[0] != "en":
                    others = get_json(f"{ODRS}/fetch", dict(base, locale="en", limit=20), timeout=15)
                seen = set()
                for r in (theirs if isinstance(theirs, list) else []) + (others if isinstance(others, list) else []):
                    if not isinstance(r, dict):
                        continue
                    if not r.get("review_id"):
                        out.setdefault("key", r.get("user_skey", ""))
                        continue
                    if r["review_id"] in seen:
                        continue
                    seen.add(r["review_id"])
                    out["reviews"].append(r)
                ok = True
                from urllib.parse import quote
                stars = get_json(f"{ODRS}/ratings/{quote(app, safe='')}", timeout=15)
                if isinstance(stars, dict):
                    hist = [int(stars.get(f"star{i}", 0) or 0) for i in range(1, 6)]
                    count = sum(hist)
                    if count:
                        out["rating"] = {"average": sum((i + 1) * n for i, n in enumerate(hist)) / count,
                                         "count": count, "histogram": hist}
            except (OSError, ValueError):
                pass
            self._loaded.emit(app, json.dumps(out) if ok else "")
        threading.Thread(target=work, daemon=True).start()

    def _apply(self, data):
        mine_lang = self._locale.split("_")[0]
        self._reviews, self._mine = [], {}
        self._key = data.get("key", "") or ""
        for r in data.get("reviews", []):
            item = {"id": int(r.get("review_id", 0)), "summary": r.get("summary", ""),
                    "text": r.get("description", ""), "author": (r.get("user_display") or "").strip(),
                    "stars": max(0.5, min(5.0, int(r.get("rating", 0) or 0) / 20)),
                    "dateSeconds": int(r.get("date_created", 0) or 0),
                    "up": max(0, int(r.get("karma_up", 0) or 0)), "down": max(0, int(r.get("karma_down", 0) or 0)),
                    "voted": int(r.get("vote_id", 0) or 0) > 0, "skey": r.get("user_skey", ""),
                    "serverApp": r.get("app_id", self._app),
                    "otherLanguage": bool(r.get("locale")) and r.get("locale", "").split("_")[0] != mine_lang}
            if not self._key and r.get("app_id") == self._app:
                self._key = item["skey"]
            if self._hash and r.get("user_hash") == self._hash and not self._mine:
                self._mine = dict(item, canDelete=bool(item["skey"]))
            else:
                self._reviews.append(item)
        self._rating = data.get("rating") or {}
        self._available = True

    def _done(self, app, raw):
        if app != self._app:
            return
        self._loading = False
        if raw:
            data = json.loads(raw)
            self._apply(data)
            try:
                self._cache().write_text(raw)
            except OSError:
                pass
        elif not self._reviews:
            self._available = False
        self.changed.emit()

    @pyqtSlot(int, str, str, result=str)
    def problem(self, stars, summary, text):
        if not 1 <= stars <= 5:
            return "Choose how many stars you give it."
        if len(summary.strip()) < 2:
            return "Give your review a title."
        if len(summary.strip()) > self.SUMMARY_MAX:
            return f"The title can be {self.SUMMARY_MAX} characters at most."
        if len(text.strip()) < 2:
            return "Write a few words about the app."
        if len(text.strip()) > self.TEXT_MAX:
            return f"Your review can be {self.TEXT_MAX} characters at most."
        if "<" in summary or "<" in text:
            return "Leave out the < sign. Reviews are plain text."
        return ""

    @pyqtSlot(result=str)
    def defaultName(self):
        import pwd
        try:
            return pwd.getpwuid(os.getuid()).pw_gecos.split(",")[0].strip()
        except (KeyError, IndexError):
            return ""

    def _post(self, path, body, what, extra=0):
        app = self._app

        def work():
            try:
                answer = G["_get_json"](f"{ODRS}/{path}", body, timeout=15)
                self._sent.emit(what, extra, app, json.dumps(answer))
            except OSError as error:
                text = ""
                try:
                    text = error.read().decode("utf-8", "replace")      # an HTTP refusal
                except (AttributeError, OSError):
                    pass
                self._sent.emit(what, extra, app, "error:" + text)
            except ValueError:
                self._sent.emit(what, extra, app, "{}")
        threading.Thread(target=work, daemon=True).start()

    @pyqtSlot(int, str, str, str)
    def submit(self, stars, summary, text, name):
        wrong = self.problem(stars, summary, text)
        if wrong or not self._hash or not self._app or self._sending:
            self.submitted.emit(False, wrong or "Reviews can't be written on this PC.")
            return
        self._sending = True
        self.changed.emit()
        self._draft = {"stars": stars, "summary": summary.strip(), "text": text.strip(), "author": name.strip()}
        self._post("submit", self._query({"user_hash": self._hash, "rating": max(1, min(5, stars)) * 20,
                                          "summary": summary.strip(), "description": text.strip(),
                                          "user_display": name.strip() or "Unknown", "user_skey": self._key}),
                   "submit")

    def _vote_body(self, item):
        return {"review_id": item["id"], "app_id": item.get("serverApp", self._app), "user_hash": self._hash,
                "user_skey": item.get("skey", "")}

    @pyqtSlot(int, bool)
    def vote(self, ident, useful):
        for r in self._reviews:
            if r["id"] == ident and not r["voted"] and self._hash and r["skey"]:
                r["voted"] = True
                r["up" if useful else "down"] += 1
                self.changed.emit()
                self._post("upvote" if useful else "downvote", self._vote_body(r), "vote", ident)
                return

    @pyqtSlot(int)
    def report(self, ident):
        for r in self._reviews:
            if r["id"] == ident and self._hash and r["skey"]:
                self._post("report", self._vote_body(r), "report", ident)
                self._reviews = [x for x in self._reviews if x["id"] != ident]
                self.changed.emit()
                return

    @pyqtSlot()
    def removeMine(self):
        if self._mine and self._hash:
            self._post("remove", self._vote_body(self._mine), "remove")

    def _after_send(self, what, ident, app, raw):
        if app != self._app:
            return
        failed = raw.startswith("error:")
        body = raw[6:] if failed else raw
        message = ""
        try:
            message = json.loads(body).get("msg", "") if body else ""
        except (ValueError, AttributeError):
            pass
        if what == "submit":
            self._sending = False
            if failed:
                why = ("You've already reviewed this app." if "already reviewed" in message
                       else "Your review has a word that isn't allowed. Change it and try again." if "taboo" in message
                       else "Reviews from this PC have been turned off by the Open Desktop Ratings Service."
                       if "disabled" in message
                       else "We couldn't send your review. Check your internet connection and try again.")
                self.changed.emit()
                self.submitted.emit(False, why)
                return
            d = getattr(self, "_draft", {})
            self._mine = {"id": 0, "summary": d.get("summary", ""), "text": d.get("text", ""),
                          "author": d.get("author", ""), "stars": float(d.get("stars", 0)),
                          "dateSeconds": int(time.time()), "up": 0, "down": 0, "canDelete": True,
                          "skey": self._key, "serverApp": self._app}
            try:
                self._cache().unlink()
            except OSError:
                pass
            self.changed.emit()
            self.submitted.emit(True, "")
        elif what == "vote" and failed and "already voted" not in message:
            for r in self._reviews:
                if r["id"] == ident and r["voted"]:
                    r["voted"] = False
            self.changed.emit()
        elif what == "remove":
            if not failed:
                self._mine = {}
                try:
                    self._cache().unlink()
                except OSError:
                    pass
            self.changed.emit()
            self.removed.emit(not failed)


class Localized(QObject):
    """i18n(), i18nc(), i18np() and i18ncp() for the pages: English words, %1 to %9 filled in."""

    @staticmethod
    def _fill(text, args):
        def value(a):
            if isinstance(a, float) and a.is_integer():
                return str(int(a))
            return str(a)
        for n, a in reversed(list(enumerate(args, 1))):
            text = text.replace(f"%{n}", value(a))
        return text

    @staticmethod
    def _plural(singular, plural, n):
        try:
            return singular if int(n) == 1 else plural
        except (TypeError, ValueError):
            return plural

    @pyqtSlot(str, result=str)
    @pyqtSlot(str, "QVariant", result=str)
    @pyqtSlot(str, "QVariant", "QVariant", result=str)
    @pyqtSlot(str, "QVariant", "QVariant", "QVariant", result=str)
    @pyqtSlot(str, "QVariant", "QVariant", "QVariant", "QVariant", result=str)
    def i18n(self, text, *args):
        return self._fill(text, args)

    @pyqtSlot(str, str, result=str)
    @pyqtSlot(str, str, "QVariant", result=str)
    @pyqtSlot(str, str, "QVariant", "QVariant", result=str)
    @pyqtSlot(str, str, "QVariant", "QVariant", "QVariant", result=str)
    @pyqtSlot(str, str, "QVariant", "QVariant", "QVariant", "QVariant", result=str)
    def i18nc(self, _context, text, *args):
        return self._fill(text, args)

    @pyqtSlot(str, str, "QVariant", result=str)
    @pyqtSlot(str, str, "QVariant", "QVariant", result=str)
    @pyqtSlot(str, str, "QVariant", "QVariant", "QVariant", result=str)
    def i18np(self, singular, plural, n, *args):
        return self._fill(self._plural(singular, plural, n), (n, *args))

    @pyqtSlot(str, str, str, "QVariant", result=str)
    @pyqtSlot(str, str, str, "QVariant", "QVariant", result=str)
    @pyqtSlot(str, str, str, "QVariant", "QVariant", "QVariant", result=str)
    def i18ncp(self, _context, singular, plural, n, *args):
        return self._fill(self._plural(singular, plural, n), (n, *args))


def setup(engine, backend, glob, start_app=""):
    """Puts the objects of Software in the engine; returns them (kept alive by the caller)."""
    global CATALOG
    G.update(glob)
    qmlRegisterType(CatalogFilter, "org.choutes.software.data", 1, 0, "CatalogFilter")
    qmlRegisterType(SearchSuggestions, "org.choutes.software.data", 1, 0, "SearchSuggestions")
    qmlRegisterType(Reviews, "org.choutes.software.data", 1, 0, "Reviews")
    catalog = Catalog(backend)
    CATALOG = catalog
    browse, library = CatalogFilter(), CatalogFilter()
    browse.sourceModel = catalog
    library.sourceModel = catalog
    library.installedOnly = True
    installer = Installer(backend, catalog)
    settings = StoreSettings(backend)
    keeper, memory, requests = Keeper(installer), Memory(), Requests(start_app)
    localized = Localized()
    ctx = engine.rootContext()
    ctx.setContextObject(localized)
    for name, obj in (("catalog", catalog), ("browse", browse), ("library", library), ("installer", installer),
                      ("keeper", keeper), ("requests", requests), ("storeSettings", settings),
                      ("memory", memory)):
        ctx.setContextProperty(name, obj)
    ctx.setContextProperty("startApp", start_app)
    engine.addImportPath(str(G["SHARE"]))
    return [catalog, browse, library, installer, settings, keeper, memory, requests, localized]
