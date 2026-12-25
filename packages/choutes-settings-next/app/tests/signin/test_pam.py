"""The PAM side: only SDDM and the lock screen ever try a PIN; anything odd
falls back to the password (pam_choutes_pin says "ignore")."""
import pathlib
import sys

DATA = pathlib.Path(__file__).resolve().parents[2] / "data" / "signin"
sys.path.insert(0, str(DATA))

def test_the_pam_profile_filters_services_and_falls_through():
    text = (DATA / "pam-configs" / "choutes-pin").read_text()
    assert "Auth-Type: Primary" in text
    for block in ("Auth:", "Auth-Initial:"):
        body = text.split(block, 1)[1]
        lines = [l.strip() for l in body.splitlines()[1:3]]
        assert lines[0].split() == ["[success=ignore", "default=1]", "pam_succeed_if.so", "quiet", "service", "in", "sddm:kde"]
        assert lines[1].startswith("[success=end default=ignore]")
        # the C module: on a right PIN it clears PAM_AUTHTOK, so pam_kwallet5
        # never gets the PIN (tests/pam/tst_pam_choutes_pin.c)
        assert lines[1].split()[-1] == "pam_choutes_pin.so"
    prio = int(text.split("Priority:", 1)[1].split()[0])
    assert prio > 256  # before pam_unix, so pam_unix uses try_first_pass


def test_the_socket_is_per_connection_and_the_service_is_locked_down():
    socket_unit = (DATA / "units" / "choutes-signind.socket").read_text()
    service = (DATA / "units" / "choutes-signind@.service").read_text()
    assert "Accept=yes" in socket_unit and "SocketMode=0666" in socket_unit
    for want in ("StandardInput=socket", "ProtectHome=yes", "PrivateNetwork=yes", "StateDirectory=choutes-signin",
                 "StateDirectoryMode=0700", "RuntimeMaxSec="):
        assert want in service
    # recovery runs chpasswd, which writes /etc/shadow
    assert "ProtectSystem=full" not in service and "ProtectSystem=strict" not in service


def test_the_service_starts_isolated_from_its_installed_folder(tmp_path):
    import shutil
    import subprocess
    for f in ("choutes_signin.py", "choutes_signind.py"):
        shutil.copy(DATA / f, tmp_path / f)
    r = subprocess.run(["python3", "-I", str(tmp_path / "choutes_signind.py"), "--check"], cwd="/", capture_output=True)
    assert r.returncode == 0, r.stderr


def test_packaging_ships_and_removes_the_profile():
    root = DATA.parents[1]
    cmake = (root / "CMakeLists.txt").read_text()
    assert "pam-configs/choutes-pin" in cmake and "pam_choutes_pin MODULE" in cmake and "choutes-signind.socket" in cmake
    assert "${KDE_INSTALL_LIBDIR}/security" in cmake
    assert "choutes-pin" in (root / "debian" / "choutes-settings.prerm").read_text()
    control = (root / "debian" / "control").read_text()
    depends = control.split("Depends: libnotify-bin", 1)[1].split("\n")[0]
    assert "libargon2-1" in depends and "libpam0g" in depends
    # the module is left out of dh_shlibdeps (no shlibs info for libpam in the chroot)
    assert "dh_shlibdeps -Xpam_choutes_pin.so" in (root / "debian" / "rules").read_text()
