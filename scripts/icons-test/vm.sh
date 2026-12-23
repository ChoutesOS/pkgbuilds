#!/usr/bin/env bash
# Boots a plain base VM (the official cloud image) in QEMU, installs Plasma, the published
# ChoutesOS packages and the choutes-plasma-theme of the branch, logs a test user in to a Plasma
# Wayland session and takes screenshots of the icons: the desktop and taskbar, the menu, the tray,
# Dolphin with the home folders, the application icons, then ChoutesOS Light and an accent colour.
# Only for testing: nothing is signed or published. The VM has no password; ssh uses a key made
# for this run. Usage: vm.sh OUTPUT_DIRECTORY SOURCE_DIRECTORY PACKAGE_FILE...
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
    -qmp unix:/tmp/qmp.sock,server=on,wait=off \
    -serial "file:${out}/serial-$1.log" -daemonize \
  || qemu-system-x86_64 ${accel} -machine q35 -m 6144 -smp 4 \
    -drive "file=${work}/arch.qcow2,if=virtio" -drive "file=${work}/seed.iso,if=virtio,format=raw" \
    -nic user,model=virtio-net-pci,hostfwd=tcp:127.0.0.1:2222-:22 \
    -vga none -device "virtio-vga,xres=${W},yres=${H}" -device qemu-xhci -device usb-tablet \
    -display none -qmp unix:/tmp/qmp.sock,server=on,wait=off \
    -serial "file:${out}/serial-$1.log" -daemonize
}
login() {
  for _ in $(seq 1 30); do vm 'pgrep -x plasmashell > /dev/null' && break; sleep 5; done
  sleep 40
}
# Dolphin, maximised, in FOLDER with big icons; then closed.
dolphin_shot() {
  local name="$1" folder="$2"
  vs "setsid -f dolphin --new-window '${folder}' > /dev/null 2>&1"; sleep 8
  vs 'qdbus6 org.kde.kglobalaccel /component/kwin org.kde.kglobalaccel.Component.invokeShortcut "Window Maximize"' > /dev/null 2>&1
  sleep 3
  q move $((W / 2)) 20; sleep 1
  shot "${name}"
  vs 'qdbus6 org.kde.kglobalaccel /component/kwin org.kde.kglobalaccel.Component.invokeShortcut "Window Close"' > /dev/null 2>&1
  sleep 3
}
round() {
  local tag="$1"
  q move $((W / 2)) $((H / 3)); sleep 2
  shot "${tag}-01-desktop"
  q keys meta_l; sleep 4
  shot "${tag}-02-menu"
  q keys esc; sleep 2
  # The tray pop-up with every tray icon.
  q move $((W - 147)) $((H - 24)); sleep 1; q click; sleep 4
  shot "${tag}-03-tray"
  q keys esc; sleep 2
  dolphin_shot "${tag}-04-dolphin-home" "/home/tester"
  dolphin_shot "${tag}-05-app-icons" "/home/tester/Apps"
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
echo "instance-id: icons-test" > "${work}/meta-data"
cloud-localds "${work}/seed.iso" "${work}/user-data" "${work}/meta-data"
curl -fsSLo "${work}/arch.qcow2" https://geo.mirror.pkgbuild.com/images/latest/Arch-Linux-x86_64-cloudimg.qcow2
qemu-img resize -q "${work}/arch.qcow2" 24G

echo "=== first boot"
start_vm 1
ln -sf "${out}/serial-1.log" "${out}/serial.log"
wait_ssh || exit 1
echo "=== Plasma, the published ChoutesOS packages and the branch's theme"
scp -q -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -i "${work}/key" -P 2222 \
  "$@" "${src}/packages/choutes-keyring/choutes.gpg" "${src}/packages/choutes-keyring/choutes-trusted" \
  tester@127.0.0.1:
vm 'sudo pacman -Sy --noconfirm archlinux-keyring > /dev/null && sudo pacman -Su --noconfirm --needed \
  plasma-desktop plasma-workspace kwin sddm dolphin konsole systemsettings breeze papirus-icon-theme \
  inter-font ttf-jetbrains-mono noto-fonts mesa xorg-server kactivitymanagerd kglobalacceld qt6-tools \
  kirigami-addons ocean-sound-theme xdg-desktop-portal-kde plasma-nm networkmanager plasma-pa pipewire-pulse \
  wireplumber krunner kdeplasma-addons kate okular gwenview ark spectacle elisa kcalc plasma-systemmonitor \
  kinfocenter partitionmanager haruna firefox vlc python qt6-5compat qt6-websockets plasma5support xdg-user-dirs \
  > /tmp/pacman.log 2>&1; echo "pacman: $?"; tail -3 /tmp/pacman.log
  sudo pacman-key --add ~/choutes.gpg > /dev/null 2>&1
  while read -r line; do sudo pacman-key --lsign-key "${line%%:*}" > /dev/null 2>&1; done < ~/choutes-trusted
  printf "\n[choutes]\nServer = https://packages.choutes.com/\$arch\n" | sudo tee -a /etc/pacman.conf > /dev/null
  sudo pacman -Sy --noconfirm --needed choutes-wallpapers choutes-music-widgets > /tmp/choutes.log 2>&1; echo "choutes: $?"; tail -2 /tmp/choutes.log
  # The ChoutesOS apps only for their menu entries and icons: no scripts, no dependencies.
  sudo pacman -Swdd --noconfirm choutes-apps 2>&1 | tail -2
  sudo pacman -Udd --noconfirm --noscriptlet /var/cache/pacman/pkg/choutes-apps-*.pkg.tar.zst 2>&1 | tail -2
  sudo pacman -Udd --noconfirm ~/choutes-plasma-theme-*.pkg.tar.zst 2>&1 | tail -2
  ls /usr/share/icons; ls /usr/share/icons/Choutes/scalable/apps | head -60 | tr "\n" " "; echo
  sudo timedatectl set-timezone Asia/Kuala_Lumpur
  printf "KWIN_COMPOSE=O2\n" | sudo tee -a /etc/environment > /dev/null
  printf "[Autologin]\nUser=tester\nSession=plasma\n" | sudo tee /etc/sddm.conf.d/99-icons-test.conf > /dev/null
  mkdir -p ~/.config
  printf "[KDE]\nLookAndFeelPackage=org.choutes.desktop\n" > ~/.config/kdeglobals
  printf "[Daemon]\nAutolock=false\nLockOnResume=false\n" > ~/.config/kscreenlockerrc
  # Dolphin: big icons, no hidden files, no welcome page.
  printf "[General]\nShowFullPath=false\nShowStatusBar=true\n[IconsMode]\nIconSize=96\nPreviewSize=96\n" > ~/.config/dolphinrc
  LC_ALL=C xdg-user-dirs-update --force
  mkdir -p ~/Games ~/Applications ~/Projects ~/Apps
  # A folder of the apps, to see their icons side by side.
  for app in choutes-store choutes-welcome choutes-cleaner choutes-drivers choutes-restore-points choutes-reset \
             systemsettings org.kde.dolphin org.kde.konsole org.kde.kate org.kde.okular org.kde.gwenview org.kde.ark \
             org.kde.spectacle org.kde.elisa org.kde.haruna org.kde.kcalc org.kde.plasma-systemmonitor \
             org.kde.kinfocenter org.kde.partitionmanager firefox vlc; do
    [[ -f /usr/share/applications/${app}.desktop ]] && cp /usr/share/applications/${app}.desktop ~/Apps/ && chmod +x ~/Apps/${app}.desktop
  done
  # The ChoutesOS apps by their icons, also where an app has no menu entry of its own.
  while IFS=: read -r icon name; do
    [[ -f ~/Apps/${icon}.desktop ]] || printf "[Desktop Entry]\nType=Application\nName=%s\nIcon=%s\nExec=true\n" "${name}" "${icon}" > ~/Apps/${icon}.desktop
    chmod +x ~/Apps/${icon}.desktop
  done <<< "choutes-store:Software
choutes-welcome:Welcome
choutes-cleaner:Cleaner
choutes-drivers:Driver Manager
choutes-windows-apps:Windows App Support
choutes-restore-points:Restore Points
choutes-reset:Reset System"
  ls ~/Apps | tr "\n" " "; echo
  sudo systemctl enable sddm NetworkManager 2> /dev/null; sudo systemctl set-default graphical.target 2> /dev/null'
vm 'sudo poweroff' || true
sleep 15

echo "=== second boot: ChoutesOS Dark"
start_vm 2
wait_ssh || exit 1
login
vs 'kreadconfig6 --file kdeglobals --group Icons --key Theme; kreadconfig6 --file kdeglobals --group General --key AccentColor'
vs 'plasma-apply-lookandfeel -a org.choutes.desktop'; sleep 12
round dark

echo "=== ChoutesOS Light"
vs 'plasma-apply-lookandfeel -a org.choutes.light.desktop'; sleep 12
round light

echo "=== accent colour orange (ChoutesOS Dark)"
vs 'plasma-apply-lookandfeel -a org.choutes.desktop'; sleep 10
vs 'plasma-apply-colorscheme --accent-color "#F97316"; sleep 3; kreadconfig6 --file kdeglobals --group General --key AccentColor; /usr/lib/choutes/accent-folders; echo "accent-folders: $?"; kreadconfig6 --file kdeglobals --group Icons --key Theme'
sleep 8
dolphin_shot orange-04-dolphin-home "/home/tester"

vs 'journalctl --user -b --no-pager -o cat | grep -iE "icon|svg" | tail -40' > "${out}/messages.txt"
vm 'sudo poweroff' || true

cd "${out}" || exit 1
for f in *.png; do
  convert "${f}" -resize 1200x -quality 80 "${f%.png}.jpg"
  echo "===== IMAGE ${f%.png}.jpg"
  base64 -w 0 "${f%.png}.jpg"
  echo
  echo "===== END IMAGE"
done
ls -l
