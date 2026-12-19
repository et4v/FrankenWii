#!/bin/sh
# ExecStop for wii-kiosk.service.
#
# dolphin only writes the wii's SYSCONF (date, time, settings) when it quits
# cleanly. systemd's default is to just SIGTERM it, and that lost the clock and
# settings on every single reboot. so ask the window to close like a person
# clicking X, and wait for dolphin to save and exit on its own.
# systemd runs this outside the X session, so wmctrl has to be told which
# display to talk to and given the kiosk user's X auth cookie
export DISPLAY=:0 XAUTHORITY=/home/wiikiosk/.Xauthority
i=0
# retry every second instead of closing once, because if the service gets
# stopped right after boot the window might not exist yet and wmctrl would
# just miss it. after 15 tries give up and SIGTERM, so a stuck dolphin can't
# hang shutdown until systemd's 30s timeout.
while pgrep -x dolphin-emu >/dev/null; do
  if [ "$i" -ge 15 ]; then pkill -TERM -x dolphin-emu; sleep 3; break; fi
  wmctrl -c Dolphin 2>/dev/null
  i=$((i + 1))
  sleep 1
done
exit 0
