# Checks RETIRED_FLATPAKS of choutes-default-apps with a pretend flatpak: Mission Center stays until
# the Task Manager is installed, is removed once, is not installed again, and stays if the user adds it.
import importlib.machinery, importlib.util, os, subprocess, sys, tempfile
from pathlib import Path
path = sys.argv[1]
loader = importlib.machinery.SourceFileLoader("da", path)
spec = importlib.util.spec_from_loader("da", loader); m = importlib.util.module_from_spec(spec); loader.exec_module(m)
calls = []
installed = {"io.missioncenter.MissionCenter"}
def run(args, timeout=3600):
    calls.append(args)
    if args[:2] == ["flatpak", "info"]:
        return subprocess.CompletedProcess(args, 0 if args[-1] in installed else 1, "", "")
    if args[:2] == ["flatpak", "uninstall"]:
        installed.discard(args[-1]); return subprocess.CompletedProcess(args, 0, "", "")
    if args[:2] == ["pacman", "-Q"]:
        return subprocess.CompletedProcess(args, 1, "", "")
    return subprocess.CompletedProcess(args, 0, "", "")
m.run = run
d = tempfile.mkdtemp(); m.DONE = Path(d) / "done"
m.DONE.write_text("".join(f"{v}:{a}\n" for v, a in m.DEFAULTS + m.NATIVE) + "replaced:org.kde.haruna\n")
os.geteuid = lambda: 0
rep = Path(d) / "tm"
m.RETIRED_FLATPAKS = [("io.missioncenter.MissionCenter", str(rep))]
# 1. replacement not installed yet: Mission Center stays
m.main(); assert "io.missioncenter.MissionCenter" in installed and "retired:" not in m.DONE.read_text()
# 2. replacement installed: removed once, recorded
rep.write_text("x"); m.main()
assert "io.missioncenter.MissionCenter" not in installed and "retired:io.missioncenter.MissionCenter" in m.DONE.read_text()
# 3. user installs it again later: left alone; never reinstalled by KEPT
installed.add("io.missioncenter.MissionCenter"); calls.clear(); m.main()
assert "io.missioncenter.MissionCenter" in installed
assert not any(c[:2] == ["flatpak", "install"] for c in calls), calls
assert not any(c[:2] == ["flatpak", "uninstall"] for c in calls), calls
print("retire test OK")
