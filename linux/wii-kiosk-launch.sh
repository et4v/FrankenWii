#!/bin/sh
# started by startx from wii-kiosk.service, the only thing on screen.
#
# -b   batch mode. no dolphin UI or game list ever shows, which is the whole
#      point, it should look like a wii and not an emulator. it also exits when
#      emulation stops, and Restart=always in the service brings it right back.
# -n   boot a NAND title by its title ID instead of a game file.
#      0000000100000002 is the Wii System Menu, so it powers on to the menu
#      like a real wii instead of straight into a game.
#
# the System Menu has to be installed once first with
# Tools > Perform Online System Update (see README.md).
#
# these go on the command line instead of into Dolphin.ini because dolphin
# writes its ini back out when it quits, so hand edits can get clobbered.
# command line overrides apply every launch no matter what's in the file.
# key names are from dolphin's Source/Core/Core/Config/MainSettings.cpp:
#   Display.Fullscreen=True                   fullscreen, no window frame
#   Interface.ConfirmStop=False               no "are you sure" popup blocking shutdown
#   Interface.CursorVisibility=0              0 = never show the cursor
#   Interface.OnScreenDisplayMessages=False   no OSD popups
#   Core.EnableWiiLink=True                   WiiLink channels work
#   Analytics.PermissionAsked=True            skip the first-run analytics prompt
#   Analytics.Enabled=False                   and say no to it

# there's no desktop, just bare X. dolphin's fullscreen is a request to the
# window manager, and with no window manager it doesn't get honored. openbox
# is only here for that, it never draws anything.
openbox &
exec flatpak run org.DolphinEmu.dolphin-emu -b -n 0000000100000002 \
  -C Dolphin.Display.Fullscreen=True \
  -C Dolphin.Interface.ConfirmStop=False \
  -C Dolphin.Interface.CursorVisibility=0 \
  -C Dolphin.Interface.OnScreenDisplayMessages=False \
  -C Dolphin.Core.EnableWiiLink=True \
  -C Dolphin.Analytics.PermissionAsked=True \
  -C Dolphin.Analytics.Enabled=False
