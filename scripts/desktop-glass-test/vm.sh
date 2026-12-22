#!/usr/bin/env bash
# Boots a plain Arch Linux VM (the official cloud image) in QEMU, installs Plasma, the
# ChoutesOS wallpapers of packages.choutes.com and the choutes-motion and choutes-plasma-theme
# packages of the branch, logs a test user in to a Plasma Wayland session and takes
# screenshots: the desktop (ChoutesOS taskbar, clock and weather widget, the music widgets
# while a song plays in Elisa), the menu, a tray
# pop-up, a notification, tooltips, windows opening, minimising and closing (animations slowed
# down four times), then the same with ChoutesOS Light. Then an existing account: the old
# ChoutesOS panel, updated by the update script.
# Only for testing: nothing is signed or published. The VM has no password; ssh uses a key
# made for this run. Usage: vm.sh OUTPUT_DIRECTORY SOURCE_DIRECTORY PACKAGE_FILE...
set -u
out="$1"
src="$2"
shift 2
W=1600
H=900
here="$(cd "$(dirname "$0")" && pwd)"
work=/tmp/vm
mkdir -p "${out}" "${work}"
q() { python3 "${here}/qmp.py" "$@"; }
vm() {
  ssh -q -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=5 \
    -i "${work}/key" -p 2222 tester@127.0.0.1 "$@"
}
session='export XDG_RUNTIME_DIR=/run/user/$(id -u) QT_QPA_PLATFORM=wayland DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/$(id -u)/bus; export WAYLAND_DISPLAY=$(cd /run/user/$(id -u) && ls | grep -m1 -x "wayland-[0-9]");'
vs() { vm "${session} $1"; }
wait_ssh() {
  for _ in $(seq 1 120); do vm true 2> /dev/null && return 0; sleep 5; done
  echo "the VM did not answer"; tail -50 "${out}/serial.log"; return 1
}
shot() { q shot "${out}/$1.png"; echo "screenshot $1"; }
start_vm() {
  local accel="-enable-kvm -cpu host"
  [[ -w /dev/kvm ]] || { accel="-accel tcg"; echo "no KVM, slow emulation"; }
  # shellcheck disable=SC2086
  qemu-system-x86_64 ${accel} -machine q35 -m 6144 -smp 4 \
    -drive "file=${work}/arch.qcow2,if=virtio" -drive "file=${work}/seed.iso,if=virtio,format=raw" \
    -nic user,model=virtio-net-pci,hostfwd=tcp:127.0.0.1:2222-:22 \
    -vga none -device "virtio-vga-gl,xres=${W},yres=${H}" -display egl-headless,gl=on -device qemu-xhci -device usb-tablet \
    -audiodev none,id=snd0 -device ich9-intel-hda -device hda-output,audiodev=snd0 \
    -qmp unix:/tmp/qmp.sock,server=on,wait=off \
    -serial "file:${out}/serial-$1.log" -daemonize \
  || qemu-system-x86_64 ${accel} -machine q35 -m 6144 -smp 4 \
    -drive "file=${work}/arch.qcow2,if=virtio" -drive "file=${work}/seed.iso,if=virtio,format=raw" \
    -nic user,model=virtio-net-pci,hostfwd=tcp:127.0.0.1:2222-:22 \
    -vga none -device "virtio-vga,xres=${W},yres=${H}" -device qemu-xhci -device usb-tablet \
    -audiodev none,id=snd0 -device ich9-intel-hda -device hda-output,audiodev=snd0 \
    -display none -qmp unix:/tmp/qmp.sock,server=on,wait=off \
    -serial "file:${out}/serial-$1.log" -daemonize
}
login() {
  for _ in $(seq 1 30); do vm 'pgrep -x plasmashell > /dev/null' && break; sleep 5; done
  vm 'pgrep -a plasmashell; pgrep -a kwin_wayland'
  sleep 40
}
# A window: open it, frames of the opening, minimise it, frames, bring it back, close it, frames.
window_frames() {
  local tag="$1"
  vs 'kwriteconfig6 --file kdeglobals --group KDE --key AnimationDurationFactor 4; qdbus6 org.kde.KWin /KWin reconfigure' > /dev/null 2>&1
  sleep 2
  vs 'setsid -f konsole > /dev/null 2>&1'
  q burst "${out}/${tag}-open" 6 120
  sleep 3
  shot "${tag}-window"
  vs 'qdbus6 org.kde.kglobalaccel /component/kwin org.kde.kglobalaccel.Component.invokeShortcut "Window Minimize"' > /dev/null 2>&1
  q burst "${out}/${tag}-minimise" 6 120
  sleep 3
  q move 300 $((H - 24)); sleep 3
  shot "${tag}-tooltip"
  q click
  sleep 4
  vs 'qdbus6 org.kde.kglobalaccel /component/kwin org.kde.kglobalaccel.Component.invokeShortcut "Window Close"' > /dev/null 2>&1
  q burst "${out}/${tag}-close" 5 120
  vs 'kwriteconfig6 --file kdeglobals --group KDE --key AnimationDurationFactor --delete; qdbus6 org.kde.KWin /KWin reconfigure' > /dev/null 2>&1
  q move $((W / 2)) $((H / 3)); sleep 3
}
# The ChoutesOS window decoration: Dolphin and Konsole side by side, then Dolphin maximised with
# the pointer on the close button and on the maximise button.
decoration() {
  local tag="$1"
  vs 'kreadconfig6 --file kwinrc --group org.kde.kdecoration2 --key library; qdbus6 org.kde.KWin /KWin supportInformation | grep -iA3 "^Decoration"' | tee -a "${out}/decoration.txt"
  vs 'setsid -f dolphin ~ > /dev/null 2>&1'; sleep 8
  vs 'qdbus6 org.kde.kglobalaccel /component/kwin org.kde.kglobalaccel.Component.invokeShortcut "Window Quick Tile Left"' > /dev/null 2>&1; sleep 2
  vs 'setsid -f konsole > /dev/null 2>&1'; sleep 6
  vs 'qdbus6 org.kde.kglobalaccel /component/kwin org.kde.kglobalaccel.Component.invokeShortcut "Window Quick Tile Right"' > /dev/null 2>&1; sleep 2
  vs 'qdbus6 org.kde.kglobalaccel /component/kwin org.kde.kglobalaccel.Component.invokeShortcut "Window Quick Tile Right"' > /dev/null 2>&1; sleep 2
  q move $((W / 2)) $((H / 2)); sleep 1
  shot "${tag}-09-windows"
  vs 'qdbus6 org.kde.kglobalaccel /component/kwin org.kde.kglobalaccel.Component.invokeShortcut "Window Close"' > /dev/null 2>&1; sleep 3
  vs 'qdbus6 org.kde.kglobalaccel /component/kwin org.kde.kglobalaccel.Component.invokeShortcut "Window Maximize"' > /dev/null 2>&1; sleep 3
  q move $((W - 22)) 16; sleep 2
  shot "${tag}-10-close-hover"
  q move $((W - 70)) 16; sleep 2
  shot "${tag}-11-maximise-hover"
  vs 'qdbus6 org.kde.kglobalaccel /component/kwin org.kde.kglobalaccel.Component.invokeShortcut "Window Maximize"' > /dev/null 2>&1; sleep 3
  q move $((W / 2)) $((H - 120)); sleep 1
  shot "${tag}-12-window"
  vs 'qdbus6 org.kde.kglobalaccel /component/kwin org.kde.kglobalaccel.Component.invokeShortcut "Window Close"' > /dev/null 2>&1; sleep 3
}
# A song plays in Elisa (a music player): the visualizer, the lyrics line and the music player
# card show on the desktop; the window of Elisa is minimised.
music() {
  local tag="$1"
  vs 'qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$(cat ~/lyrics-elisa.js)"'
  vs 'setsid -f elisa ~/Music/song.ogg > /dev/null 2>&1'; sleep 12
  vs 'playerctl -p elisa play; playerctl -l; playerctl -p elisa metadata --format "{{status}} {{artist}} - {{title}}"'
  vs 'qdbus6 org.kde.kglobalaccel /component/kwin org.kde.kglobalaccel.Component.invokeShortcut "Window Minimize"' > /dev/null 2>&1
  q move $((W / 2)) $((H / 3)); sleep 15
  shot "${tag}-07-music"
  vs 'playerctl -p elisa pause'; sleep 8
  shot "${tag}-08-music-paused"
  vs 'pkill -x elisa'; sleep 3
}
popups() {
  local tag="$1"
  q move $((W / 2)) $((H / 3)); sleep 2
  shot "${tag}-01-desktop"
  q keys meta_l; sleep 1
  q burst "${out}/${tag}-02-menu-opening" 3 100
  sleep 3
  shot "${tag}-02-menu"
  q keys esc; sleep 2
  # The clock of the panel: the calendar pop-up.
  q move $((W - 100)) $((H - 26)); sleep 1; q click; sleep 4
  shot "${tag}-03-calendar"
  q keys esc; sleep 2
  vs 'notify-send -a "ChoutesOS" -i choutes-store "Kemas kini sedia" "Contoh pemberitahuan kaca rust-glass."'
  sleep 0.4
  shot "${tag}-04-notification-opening"
  sleep 3
  shot "${tag}-04-notification"
  # The volume of the tray: a pop-up with sliders. Then the OSD of the volume.
  vs 'qdbus6 org.kde.kglobalaccel /component/kmix org.kde.kglobalaccel.Component.invokeShortcut increase_volume' > /dev/null 2>&1
  sleep 1
  shot "${tag}-05-osd"
  sleep 3
  vs 'setsid -f krunner > /dev/null 2>&1'; sleep 4
  shot "${tag}-06-krunner"
  q keys esc; sleep 2
}

ssh-keygen -q -t ed25519 -N '' -f "${work}/key"
cat > "${work}/user-data" <<CLOUD
#cloud-config
users:
  - name: tester
    shell: /bin/bash
    sudo: ALL=(ALL) NOPASSWD:ALL
    lock_passwd: true
    ssh_authorized_keys:
      - $(cat "${work}/key.pub")
CLOUD
echo "instance-id: glass-test" > "${work}/meta-data"
cloud-localds "${work}/seed.iso" "${work}/user-data" "${work}/meta-data"
curl -fsSLo "${work}/arch.qcow2" https://geo.mirror.pkgbuild.com/images/latest/Arch-Linux-x86_64-cloudimg.qcow2
qemu-img resize -q "${work}/arch.qcow2" 24G

echo "=== first boot"
start_vm 1
ln -sf "${out}/serial-1.log" "${out}/serial.log"
wait_ssh || exit 1
echo "=== Plasma, the ChoutesOS wallpapers and the packages"
scp -q -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -i "${work}/key" -P 2222 \
  "$@" "${here}/panels.js" "${here}/old-layout.js" "${here}/lyrics-elisa.js" "${src}/packages/choutes-keyring/choutes.gpg" "${src}/packages/choutes-keyring/choutes-trusted" \
  tester@127.0.0.1:
vm 'sudo pacman -Sy --noconfirm archlinux-keyring > /dev/null && sudo pacman -Su --noconfirm --needed \
  plasma-desktop plasma-workspace kwin sddm dolphin konsole systemsettings breeze papirus-icon-theme \
  inter-font ttf-jetbrains-mono noto-fonts mesa xorg-server kactivitymanagerd kglobalacceld qt6-tools \
  kirigami-addons ocean-sound-theme xdg-desktop-portal-kde plasma-nm networkmanager plasma-pa pipewire-pulse \
  wireplumber libnotify krunner kdeplasma-addons \
  elisa playerctl ffmpeg cava qt6-5compat qt6-websockets python-websockets plasma5support noto-fonts-cjk > /tmp/pacman.log 2>&1; echo "pacman: $?"; tail -3 /tmp/pacman.log
  sudo pacman-key --add ~/choutes.gpg > /dev/null 2>&1
  while read -r line; do sudo pacman-key --lsign-key "${line%%:*}" > /dev/null 2>&1; done < ~/choutes-trusted
  printf "\n[choutes]\nServer = https://packages.choutes.com/\$arch\n" | sudo tee -a /etc/pacman.conf > /dev/null
  sudo pacman -Sy --noconfirm --needed choutes-wallpapers > /tmp/choutes.log 2>&1; echo "wallpapers: $?"; tail -2 /tmp/choutes.log
  sudo pacman -Udd --noconfirm ~/choutes-decoration-*.pkg.tar.zst ~/choutes-motion-*.pkg.tar.zst ~/choutes-music-widgets-*.pkg.tar.zst ~/choutes-plasma-theme-*.pkg.tar.zst | tail -2
  # A test song: tones with the tags of a known song, so that the lyrics line finds its words.
  mkdir -p ~/Music
  ffmpeg -loglevel error -f lavfi -i "sine=frequency=220:duration=248" -f lavfi -i "sine=frequency=330:duration=248" -f lavfi -i "anoisesrc=d=248:c=pink:a=0.08" -filter_complex "[0][1][2]amix=inputs=3,volume=2,apulsator=hz=2" -metadata title="Get Lucky" -metadata artist="Daft Punk" -metadata album="Random Access Memories" ~/Music/song.ogg; ls -l ~/Music
  sudo timedatectl set-timezone Asia/Kuala_Lumpur
  # KWin with OpenGL (Mesa llvmpipe), so that blur and animations run in the VM.
  printf "KWIN_COMPOSE=O2\nKWIN_EFFECTS_FORCE_ANIMATIONS=1\n" | sudo tee -a /etc/environment > /dev/null
  curl -s -o /dev/null -w "open-meteo: %{http_code}\n" "https://geocoding-api.open-meteo.com/v1/search?count=1&name=Kuala%20Lumpur"
  printf "[Autologin]\nUser=tester\nSession=plasma\n" | sudo tee /etc/sddm.conf.d/99-glass-test.conf > /dev/null
  mkdir -p ~/.config
  printf "[KDE]\nLookAndFeelPackage=org.choutes.desktop\n" > ~/.config/kdeglobals
  printf "[Daemon]\nAutolock=false\nLockOnResume=false\n" > ~/.config/kscreenlockerrc
  sudo systemctl enable sddm NetworkManager 2> /dev/null; sudo systemctl set-default graphical.target 2> /dev/null
  ls /usr/share/plasma/plasmoids | grep -E "choutes|visualizer|lyrics|musicplayer"; ls /usr/share/plasma/shells/org.kde.plasma.desktop/contents/updates/ | grep choutes; ls /usr/share/kwin/effects | grep choutes
  find /usr/share/plasma/desktoptheme/choutes -type f | sort'
vm 'sudo poweroff' || true
sleep 15

echo "=== second boot: a new account, ChoutesOS Dark"
start_vm 2
wait_ssh || exit 1
login
echo "--- panels and widgets:"
vs 'qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$(cat ~/panels.js)"' | tee "${out}/panels.txt"
echo "--- KWin effects:"
vs 'qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.loadedEffects' | tr "\n" " " | tee "${out}/effects.txt"; echo
vs "for e in choutes_windows choutes_popups choutes_minimize blur; do echo \$e \$(qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.isEffectLoaded \$e); done"
vs 'qdbus6 org.kde.KWin /KWin supportInformation' | grep -iE "compositing|opengl|renderer|backend|choutes|blur" | head -30
popups dark
music dark
window_frames dark
decoration dark

echo "=== ChoutesOS Light"
vs 'plasma-apply-lookandfeel -a org.choutes.light.desktop' ; sleep 12
popups light
music light
window_frames light
decoration light

echo "--- QML, plasmashell and KWin messages:"
vs 'journalctl --user -b --no-pager -o cat | grep -iE "qml|choutes|plasmoid|kwin|effect|svg|weather" | grep -v "^$" | grep -v preferences-system | tail -150' \
  | tee "${out}/messages.txt"

echo "=== an existing account: the old ChoutesOS panel, then the update"
vm 'sudo useradd -m -s /bin/bash olduser
  sudo cp ~/panels.js /home/olduser/
  sudo -u olduser mkdir -p /home/olduser/.config
  printf "[KDE]\nLookAndFeelPackage=org.choutes.light.desktop\n" | sudo -u olduser tee /home/olduser/.config/kdeglobals > /dev/null
  printf "[Theme]\nname=default\n" | sudo -u olduser tee /home/olduser/.config/plasmarc > /dev/null
  printf "[org.kde.kdecoration2]\nlibrary=org.kde.breeze\ntheme=Breeze\n" | sudo -u olduser tee /home/olduser/.config/kwinrc > /dev/null
  sudo sed -i "s/^User=tester/User=olduser/" /etc/sddm.conf.d/99-glass-test.conf
  sudo cp /usr/share/plasma/shells/org.kde.plasma.desktop/contents/updates/choutes-0.19.6.js /root/u.js
  # The account gets the layout of 0.19.5 first, without the update of 0.19.6 (as an old account).
  sudo mv /usr/share/plasma/shells/org.kde.plasma.desktop/contents/updates/choutes-0.19.6.js /root/
  git_layout=/usr/share/plasma/look-and-feel/org.choutes.desktop/contents/layouts/org.kde.plasma.desktop-layout.js
  sudo cp "${git_layout}" /root/new-layout.js
  sudo cp ~/old-layout.js "${git_layout}"
  sudo systemctl restart sddm'
login
vs 'qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$(cat ~/panels.js)"' 2>/dev/null
vm 'sudo -u olduser bash -c "export XDG_RUNTIME_DIR=/run/user/\$(id -u olduser) WAYLAND_DISPLAY=wayland-1 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/\$(id -u olduser)/bus; qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript \"\$(cat /home/olduser/panels.js)\""' | tee "${out}/old-panels-before.txt"
shot old-01-before
vm 'sudo mv /root/choutes-0.19.6.js /usr/share/plasma/shells/org.kde.plasma.desktop/contents/updates/
  sudo cp /root/new-layout.js /usr/share/plasma/look-and-feel/org.choutes.desktop/contents/layouts/org.kde.plasma.desktop-layout.js
  sudo systemctl restart sddm'
login
vm 'sudo -u olduser bash -c "export XDG_RUNTIME_DIR=/run/user/\$(id -u olduser) WAYLAND_DISPLAY=wayland-1 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/\$(id -u olduser)/bus; qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript \"\$(cat /home/olduser/panels.js)\""' | tee "${out}/old-panels-after.txt"
vm 'sudo cat /home/olduser/.config/plasmarc; sudo grep -A6 kdecoration2 /home/olduser/.config/kwinrc'
q move $((W / 2)) $((H / 3)); sleep 2
shot old-02-after
vm 'cat /tmp/pacman.log' > "${out}/pacman.log" 2> /dev/null
vm 'sudo poweroff' || true

cd "${out}" || exit 1
for f in *.png; do
  convert "${f}" -resize 1200x -quality 78 "${f%.png}.jpg"
  echo "===== IMAGE ${f%.png}.jpg"
  base64 -w 0 "${f%.png}.jpg"
  echo
  echo "===== END IMAGE"
done
ls -l
