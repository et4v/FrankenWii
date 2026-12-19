# Kiosk setup

Boots from power-on straight into the Wii System Menu with no boot text, login
prompt, or desktop at any point.

> These are the first-version files (Flatpak Dolphin). The NUC has moved on to a
> custom Dolphin build with a watchdog and a clock-pinning service. Those get
> added here once they're pulled off the NUC.

## Files

| file | what it does |
|---|---|
| `wii-kiosk.service` | systemd unit. takes over tty1 (no display manager) and runs Xorg + Dolphin there |
| `wii-kiosk-launch.sh` | starts openbox and boots Dolphin straight into the System Menu, fullscreen, no cursor or popups |
| `wii-kiosk-stop.sh` | closes Dolphin cleanly on shutdown so the Wii's date/time/settings actually save |
| `nuc-setup.sh` | one-shot setup: packages, Dolphin, kiosk user, service, quiet GRUB |
| `fix-net.sh` | gets the NUC online through the Mac's Internet Sharing |

## Setup

1. Install Ubuntu Server (by hand, or with [`autoinstall/`](autoinstall/)).
2. Copy this folder over and run `sudo ./nuc-setup.sh`.
3. Install the Wii Menu once, **as the `wiikiosk` user** (Dolphin's NAND is
   per-user, so installing it under the admin account does nothing for the
   kiosk). The setup script prints how: temporarily launch plain Dolphin,
   then `Tools > Perform Online System Update`. That pulls the real System
   Menu and channels from Nintendo's update servers, no console needed.
4. Put the real launcher back, then
   `sudo systemctl enable wii-kiosk.service && sudo reboot`.

Press power and it should go straight to the health and safety screen.

## Things that bit me

- **cage doesn't work here.** cage 0.2.1 aborts when an X11 app closes a
  window, and Dolphin is X11, so it went with plain Xorg + openbox.
- **Settings only save on a clean quit.** Dolphin writes the Wii's SYSCONF
  when it exits, so a normal SIGTERM on reboot lost the date and time every
  time. That's what `wii-kiosk-stop.sh` is for.
- **Flatpak's sandbox refuses ambient capabilities**, and logind adds one to
  every seat session. `CapabilityBoundingSet=` (empty) is the only thing that
  kept it off.
- **Newer Flathub Dolphin (2606a) segfaulted on input**, so the setup pins 2603a.
