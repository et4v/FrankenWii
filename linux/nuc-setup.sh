#!/bin/bash
# run on the NUC with sudo, from the linux/ folder after copying it over.
# sets up packages, dolphin, the kiosk user, the service, and a quiet boot.
# installing the wii menu needs a screen + keyboard, so that's done after
# (instructions print at the end).
set -euo pipefail

if [ "$(id -u)" -ne 0 ]; then echo "run with sudo"; exit 1; fi
cd "$(dirname "$0")"

# installing ubuntu without network leaves apt pointed at the install usb and
# not at the real ubuntu mirrors, so every apt-get fails until this is fixed
echo "== apt sources"
[ -f /etc/apt/sources.list.d/cdrom.sources ] && mv /etc/apt/sources.list.d/cdrom.sources /etc/apt/cdrom.sources.bak
[ -f /etc/apt/sources.list.d/ubuntu.sources ] || cp /etc/apt/sources.list.d/ubuntu.sources.curtin.orig /etc/apt/sources.list.d/ubuntu.sources

# bare Xorg + openbox instead of a desktop, so there is nothing to ever show
# on screen except dolphin. mesa/vulkan for the intel iGPU, plymouth so boot
# is a splash instead of scrolling kernel text.
echo "== packages"
apt-get update
DEBIAN_FRONTEND=noninteractive apt-get install -y \
  flatpak openssh-server xserver-xorg-core xserver-xorg-input-libinput xinit xauth openbox wmctrl \
  mesa-vulkan-drivers libgl1-mesa-dri intel-media-va-driver vainfo \
  plymouth plymouth-theme-spinner

echo "== flatpak + Dolphin (large download)"
flatpak remote-add --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo
flatpak install -y --system flathub org.DolphinEmu.dolphin-emu
# pin to 2603a, the newer flathub build (2606a) segfaults on input in HotkeyScheduler
flatpak update -y --commit=798fc13ec9f60c686a5478c0b1409901b375a4fd39a0a95139a3af662741423e org.DolphinEmu.dolphin-emu
flatpak mask org.DolphinEmu.dolphin-emu

# don't wait ~2 min at boot for the second network port that's never plugged in
systemctl mask systemd-networkd-wait-online.service

# dolphin runs as its own unprivileged user, not the admin account, so the
# thing facing the TV can't sudo or mess with the system
echo "== kiosk user"
id wiikiosk >/dev/null 2>&1 || useradd -m -G input,video,render wiikiosk
# linger keeps wiikiosk's systemd user session (and its D-Bus bus) running
# even though nobody ever logs in as it, and flatpak's sandbox needs that bus
loginctl enable-linger wiikiosk

echo "== launcher + service"
install -m 755 wii-kiosk-launch.sh /usr/local/bin/wii-kiosk-launch.sh
install -m 755 wii-kiosk-stop.sh /usr/local/bin/wii-kiosk-stop.sh
install -m 644 wii-kiosk.service /etc/systemd/system/wii-kiosk.service
systemctl daemon-reload
# ubuntu server boots to multi-user.target but the service wants graphical.target
systemctl set-default graphical.target
# not enabled yet, it would grab tty1 before the wii menu is installed

# no grub menu, no kernel text, no blinking cursor. anything on screen before
# dolphin gives away that it's a PC.
echo "== quiet boot"
sed -i 's/^GRUB_TIMEOUT=.*/GRUB_TIMEOUT=0/' /etc/default/grub
sed -i 's/^GRUB_CMDLINE_LINUX_DEFAULT=.*/GRUB_CMDLINE_LINUX_DEFAULT="quiet splash loglevel=0 vt.global_cursor_default=0"/' /etc/default/grub
grep -q '^GRUB_TIMEOUT_STYLE' /etc/default/grub \
  && sed -i 's/^GRUB_TIMEOUT_STYLE=.*/GRUB_TIMEOUT_STYLE=hidden/' /etc/default/grub \
  || echo 'GRUB_TIMEOUT_STYLE=hidden' >> /etc/default/grub
update-grub

cat <<'EOF'

Done. The Wii Menu still has to be installed once, as wiikiosk. Temporarily set
/usr/local/bin/wii-kiosk-launch.sh to:
  openbox &
  exec flatpak run org.DolphinEmu.dolphin-emu -C Dolphin.Analytics.PermissionAsked=True
then `sudo systemctl start wii-kiosk`, use Tools > Perform Online System Update,
and restore the real launcher (from this directory). Then:
  sudo systemctl enable wii-kiosk.service && sudo reboot
EOF
