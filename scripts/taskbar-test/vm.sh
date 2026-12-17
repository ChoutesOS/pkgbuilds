#!/usr/bin/env bash
# Boots a plain Arch Linux VM (the official cloud image) in QEMU, installs Plasma and the
# choutes-plasma-theme package of the branch, logs a test user in to a Plasma Wayland session and
# takes screenshots of the taskbar: the desktop, the menu, the search and its results, a maximized
# window (the islands out of its way) and the pointer at the bottom edge below each island.
# Only for testing: nothing is signed or published. The VM has no password; ssh uses a key made
# for this run. Usage: vm.sh OUTPUT_DIRECTORY PACKAGE_FILE
set -u
out="$1"
package="$2"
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
# A command in the user's Plasma session.
session='export XDG_RUNTIME_DIR=/run/user/$(id -u) WAYLAND_DISPLAY=wayland-0 QT_QPA_PLATFORM=wayland DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/$(id -u)/bus;'
vs() { vm "${session} $1"; }
wait_ssh() {
  for _ in $(seq 1 120); do vm true 2> /dev/null && return 0; sleep 5; done
  echo "the VM did not answer"; tail -50 "${out}/serial.log"; return 1
}
shot() {
  q shot "${out}/$1.png"
  echo "screenshot $1"
}
start_vm() {
  local accel="-enable-kvm -cpu host"
  [[ -w /dev/kvm ]] || { accel="-accel tcg"; echo "no KVM, slow emulation"; }
  # shellcheck disable=SC2086
  qemu-system-x86_64 ${accel} -machine q35 -m 6144 -smp 4 \
    -drive "file=${work}/arch.qcow2,if=virtio" -drive "file=${work}/seed.iso,if=virtio,format=raw" \
    -nic user,model=virtio-net-pci,hostfwd=tcp:127.0.0.1:2222-:22 \
    -vga none -device "virtio-vga,xres=${W},yres=${H}" -device qemu-xhci -device usb-tablet \
    -display none -qmp unix:/tmp/qmp.sock,server=on,wait=off \
    -serial "file:${out}/serial-$1.log" -daemonize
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
echo "instance-id: taskbar-test" > "${work}/meta-data"
cloud-localds "${work}/seed.iso" "${work}/user-data" "${work}/meta-data"
curl -fsSLo "${work}/arch.qcow2" https://geo.mirror.pkgbuild.com/images/latest/Arch-Linux-x86_64-cloudimg.qcow2
qemu-img resize -q "${work}/arch.qcow2" 24G

echo "=== first boot"
start_vm 1
ln -sf "${out}/serial-1.log" "${out}/serial.log"
wait_ssh || exit 1
echo "=== Plasma and the package"
vm 'sudo pacman -Sy --noconfirm archlinux-keyring > /dev/null && sudo pacman -Su --noconfirm --needed \
  plasma-desktop plasma-workspace kwin sddm dolphin konsole systemsettings breeze papirus-icon-theme \
  inter-font ttf-jetbrains-mono noto-fonts mesa xorg-server kactivitymanagerd kglobalacceld qt6-tools \
  kirigami-addons ocean-sound-theme xdg-desktop-portal-kde plasma-nm networkmanager plasma-pa pipewire-pulse \
  wireplumber > /tmp/pacman.log 2>&1; echo "pacman: $?"; tail -3 /tmp/pacman.log'
scp -q -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -i "${work}/key" -P 2222 \
  "${package}" "${here}/panels.js" tester@127.0.0.1:
vm 'sudo pacman -Udd --noconfirm ~/choutes-plasma-theme-*.pkg.tar.zst | tail -2
  printf "[Autologin]\nUser=tester\nSession=plasma\n" | sudo tee /etc/sddm.conf.d/99-taskbar-test.conf > /dev/null
  mkdir -p ~/.config
  printf "[KDE]\nLookAndFeelPackage=org.choutes.desktop\n" > ~/.config/kdeglobals
  printf "[Daemon]\nAutolock=false\nLockOnResume=false\n" > ~/.config/kscreenlockerrc
  sudo systemctl enable sddm NetworkManager 2> /dev/null; sudo systemctl set-default graphical.target 2> /dev/null
  ls /usr/share/plasma/plasmoids | grep choutes'
vm 'sudo poweroff' || true
sleep 15

echo "=== second boot, Plasma"
start_vm 2
wait_ssh || exit 1
for _ in $(seq 1 30); do vm 'pgrep -x plasmashell > /dev/null' && break; sleep 5; done
vm 'pgrep -a plasmashell; pgrep -a kwin_wayland'
sleep 30

q move $((W / 2)) $((H / 3)); sleep 2
shot 01-desktop
echo "--- panels:"
vs 'qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$(cat ~/panels.js)"' | tee "${out}/panels.txt"

# The menu, with the Meta key as a user opens it.
q keys meta_l; sleep 4
shot 02-menu
q keys esc; sleep 2
# The search, with its shortcut Meta+S.
q keys meta_l+s; sleep 4
shot 03-search-open
q type system; sleep 4
shot 04-search-results
q keys ctrl+a; q type "12*12"; sleep 4
shot 05-search-calculator
q keys esc; sleep 2
# The search, with a click on its box.
q move 240 $((H - 30)); sleep 1; q click; sleep 4
shot 05b-search-click
q keys esc; sleep 2

# A maximized window: the islands get out of its way.
# Dolphin opened from the search, as a user opens it.
q keys meta_l+s; sleep 3; q type dolphin; sleep 3; q keys ret
sleep 8
q keys meta_l+pgup; sleep 4
q move $((W / 2)) $((H / 3)); sleep 3
shot 06-window-maximized
# The pointer at the bottom edge brings back only the island above it.
for spot in "centre $((W / 2))" "left 120" "right $((W - 120))"; do
  set -- ${spot}
  # KWin pushes the pointer back from the edge once; a mouse then pushes again. The tablet does
  # the same with a few moves onto the edge.
  for step in 1 2 3 4 5 6; do q move $(($2 + step % 2)) $((H - 1)); sleep 0.4; done
  sleep 3
  shot "07-pointer-bottom-$1"
  q move "$2" $((H / 3)); sleep 4
done
q keys alt+f4
sleep 4
shot 10-desktop-again

echo "--- QML and plasmashell messages:"
vs 'journalctl --user -b --no-pager -o cat | grep -iE "qml|choutes|plasmoid" | grep -v "^$" | tail -80' \
  | tee "${out}/qml-messages.txt"
vm 'cat /tmp/pacman.log' > "${out}/pacman.log" 2> /dev/null
vm 'sudo poweroff' || true

cd "${out}" || exit 1
for f in *.png; do
  convert "${f}" -quality 80 "${f%.png}.jpg"
  echo "===== IMAGE ${f%.png}.jpg"
  base64 -w 0 "${f%.png}.jpg"
  echo
  echo "===== END IMAGE"
done
ls -l
