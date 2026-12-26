# SPDX-License-Identifier: GPL-3.0-or-later
# Checks of software_backend without a window: the catalog rows, search, filters, the suggestions,
# the queue of the installer and the reviews. Run: QT_QPA_PLATFORM=offscreen python3 test_software_backend.py
import importlib.machinery
import importlib.util
import json
import os
import sys
import tempfile
from pathlib import Path

os.environ.setdefault("QT_QPA_PLATFORM", "offscreen")
here = Path(__file__).resolve().parent
os.environ["HOME"] = tempfile.mkdtemp()
os.environ["XDG_CACHE_HOME"] = tempfile.mkdtemp()

from PyQt6.QtCore import QCoreApplication, QObject, pyqtSignal  # noqa: E402

loader = importlib.machinery.SourceFileLoader("choutes_apps", str(here / "choutes-apps"))
spec = importlib.util.spec_from_loader("choutes_apps", loader)
ca = importlib.util.module_from_spec(spec)
loader.exec_module(ca)
sys.path.insert(0, str(here))
import software_backend as sb  # noqa: E402

app = QCoreApplication(sys.argv)


class FakeBackend(QObject):
    storeChanged = pyqtSignal()
    taskChanged = pyqtSignal()
    updatesChanged = pyqtSignal()
    appImageChanged = pyqtSignal()
    showRequested = pyqtSignal(str)
    PARU = ["--noconfirm"]

    def __init__(self):
        super().__init__()
        self._store = ca.Store(ca.sample_catalog(), ca.SAMPLE_STATE)
        self._storeState = "ready"
        self._appImageSample = [{"id": "krita", "name": "Krita", "summary": "Painting", "icon": "", "path": "/x",
                                 "size": 1}]
        self._task = self._result = self._status = self._checkError = self._appImageState = ""
        self._updates = json.dumps([{"name": "Spotify", "id": "com.spotify.Client", "repo": "flatpak", "old": "1",
                                     "new": "2", "category": "Application"},
                                    {"name": "Mesa", "id": "mesa", "repo": "arch", "old": "1", "new": "2"},
                                    {"name": "GNOME runtime", "id": "org.gnome.Platform", "repo": "flatpak",
                                     "category": "Runtime"}])
        self._checking = self._cancelling = False
        self._checkedAt = 0
        self.taskProgress, self.canCancel = 0.5, True
        self.calls = []

    def storeInstall(self, source, ident, name):
        self.calls.append(("install", source, ident))
        self._task = "store"
        self.taskChanged.emit()

    def storeRemove(self, source, ident, name):
        self.calls.append(("remove", source, ident))
        self._task = "store"
        self.taskChanged.emit()

    def storeChooseRemote(self, ident, remote):
        self.calls.append(("remote", ident, remote))

    def removeAppImage(self, ident):
        self.calls.append(("remove-appimage", ident))

    def cancelTask(self):
        self.calls.append(("cancel",))

    def _refreshInstalled(self):
        pass

    def finish(self, result):
        self._task, self._result = "", result
        self.taskChanged.emit()


failures = []


def check(what, ok):
    if not ok:
        failures.append(what)
        print("FAIL:", what)


sb.G.update(vars(ca))
backend = FakeBackend()
catalog = sb.Catalog(backend)
sb.CATALOG = catalog
catalog._ready()

# rows: one per app, the installed system copy, AppImages, AUR apps
firefox = catalog.find("org.mozilla.firefox")
check("Firefox is one row", sum(r["name"] == "Firefox" for r in catalog.rows) == 1)
check("Firefox from the packages, removable", firefox.get("installed") and firefox.get("source") == "arch"
      and firefox.get("systemCopy") == "")
check("ChoutesOS tools such as Cleaner are not listed in Software", catalog.find("choutes-cleaner") == {}
      and not any(r["name"] == "Cleaner" for r in catalog.rows))
check("Firefox description is HTML", firefox.get("description", "").startswith("<p>") and "<ul><li>" in firefox["description"])
check("an AppImage is in the library", catalog.find("appimage:krita").get("source") == "appimage")
check("an AUR app is in the library", catalog.find("vesktop-bin").get("source") == "aur")
check("a game is a game", catalog.find("net.lutris.Lutris").get("kind") == "game")
check("no fake ratings", all(r["ratingCount"] == 0 for r in catalog.rows))

# search and filters
check("exact name first", sb.search_score("vlc", catalog.find("org.videolan.VLC")) == 100)
check("one typo still finds", sb.search_score("lutrs", {"name": "Lutris", "keywords": [], "replaces": [],
                                                       "summary": "", "appId": ""}) == 50)
check("initials find", sb.search_score("gimp", catalog.find("org.gimp.GIMP")) > 0)
check("nothing for nonsense", sb.search_score("zzqq", firefox) == 0)
f = sb.CatalogFilter()
f.sourceModel = catalog
f.text = "fire"
f._rank()
check("search finds Firefox", f.row_ids()[:1] == ["org.mozilla.firefox"])
f.text = ""
f.kind = "game"
f._rank()
check("games only", f.count > 0 and all(r["kind"] == "game" for r in f._rows))
f.kind = ""
f.installedOnly = True
f._rank()
check("library has only installed apps", f.count > 0 and all(r["inLibrary"] for r in f._rows))
f.installedOnly = False
f.ids = ["org.videolan.VLC", "org.gimp.GIMP"]
f._rank()
check("curated order kept", f.row_ids() == ["org.videolan.VLC", "org.gimp.GIMP"])

# suggestions
s = sb.SearchSuggestions()
s.source = catalog
opened = []
s.openApp.connect(opened.append)
s.type("vl")
s.accept()
check("Enter with no pick shows results, picked opens the app", opened == [])
s.type("vlc")
s._apply()
s.down()
s.accept()
check("arrow down then Enter opens the first app", opened == ["org.videolan.VLC"])

# installer: app updates only (no system packages, no runtimes), a queue that runs one by one
inst = sb.Installer(backend, catalog)
check("only app updates are listed", [u["ref"] for u in inst._updates.items] == ["com.spotify.Client"])
check("hasUpdate", inst.hasUpdate("flatpak", "com.spotify.Client") and not inst.hasUpdate("", "mesa"))
gimp, vlc = catalog.find("org.gimp.GIMP"), catalog.find("org.videolan.VLC")
inst.get(gimp)
inst.get(vlc)
check("same app twice is refused", inst.get(gimp) == -1)
app.processEvents()
check("first install started", backend.calls[-1] == ("install", "flatpak", "org.gimp.GIMP"))
check("second waits", inst.job("org.videolan.VLC")["state"] == sb.PENDING and inst.job("org.gimp.GIMP")["state"] == sb.DOWNLOADING)
check("percent from the engine", inst.job("org.gimp.GIMP")["percent"] == 50)
done = []
inst.jobFinished.connect(done.append)
backend.finish("ok: Done. GNU Image Manipulation Program is installed.")
check("first finished", done and done[-1]["state"] == sb.DONE)
import time  # noqa: E402
end = time.time() + 2
while time.time() < end and backend.calls[-1][2:] != ("org.videolan.VLC",):
    app.processEvents()
check("second started after the first", backend.calls[-1] == ("install", "flatpak", "org.videolan.VLC"))
backend.finish("error: Cancelled.")
check("cancel is not a failure", done[-1]["state"] == sb.CANCELLED)
check("history kept", inst._history.count == 2 and sb.History.path().is_file())
inst.cancelJob(999)
inst.get(gimp)
app.processEvents()
inst.cancelJob(inst._running["id"])
check("cancel reaches the engine", backend.calls[-1] == ("cancel",))
backend.finish("ok: x")
inst.uninstall(catalog.find("appimage:krita"))
end = time.time() + 2
while time.time() < end and backend.calls[-1][0] != "remove-appimage":
    app.processEvents()
check("an AppImage is removed without the engine queue", backend.calls[-1] == ("remove-appimage", "krita"))
zap = catalog.find("rocks.zapfast.ZapFast")
inst.get(dict(zap, remote="flatpark"))
end = time.time() + 2
while time.time() < end and backend.calls[-1][0] != "install":
    app.processEvents()
check("FlatPark is chosen before its install", ("remote", "rocks.zapfast.ZapFast", "flatpark") in backend.calls)
backend.finish("ok: x")
end = time.time() + 2
while time.time() < end and inst._running is None and inst._queue:
    app.processEvents()

# a failure with no words still says why (the banner was "That did not work:" and nothing)
backend._fullLog = ["Updating app/org.onlyoffice.desktopeditors", "error: Failed to download extra data"]
check("the reason comes from the log", inst._reason("ONLYOFFICE", "update") == "Failed to download extra data")
backend._fullLog = []
check("no log, plain words", "could not be updated" in inst._reason("ONLYOFFICE", "update"))
inst.get(vlc)
end = time.time() + 2
while time.time() < end and backend.calls[-1][2:] != ("org.videolan.VLC",):
    app.processEvents()
backend.finish("")
check("an empty failure gets a reason", done[-1]["state"] == sb.FAILED and done[-1]["reasonText"].strip() != "")

# reviews: what ODRS answers becomes reviews, my own review, and the rules of a review
r = sb.Reviews()
r._hash = "abc"
r._app = "org.gimp.GIMP"
r._apply({"reviews": [{"review_id": 1, "summary": "Great", "description": "Works", "user_display": "A",
                       "rating": 100, "date_created": 1700000000, "karma_up": 2, "karma_down": 0,
                       "user_skey": "k", "app_id": "org.gimp.GIMP", "locale": "en"},
                      {"review_id": 2, "summary": "Mine", "description": "Mine", "rating": 60,
                       "user_hash": "abc", "user_skey": "k", "app_id": "org.gimp.GIMP"}],
          "rating": {"average": 4.0, "count": 2, "histogram": [0, 0, 1, 0, 1]}})
check("reviews read", len(r._reviews) == 1 and r._reviews[0]["stars"] == 5)
check("my review found", r._mine.get("id") == 2 and r._mine["stars"] == 3)
check("a review needs a title", r.problem(4, "", "text") != "")
check("no < in reviews", r.problem(4, "ok ok", "a <b>") != "")
check("a good review passes", r.problem(4, "Good app", "Works well") == "")

# words
loc = sb.Localized()
check("i18n fills %1", loc.i18n("Version %1", 2.0) == "Version 2")
check("i18np picks the plural", loc.i18np("One app", "%1 apps", 3) == "3 apps")

print("all good" if not failures else f"{len(failures)} failed")
sys.exit(1 if failures else 0)
