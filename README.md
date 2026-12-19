# Frankenwii

A Wii that's secretly a PC. An Intel NUC (Tiger Lake, i5-1135G7) lives inside
a real Wii shell, boots Ubuntu Server straight into the Wii System Menu on
Dolphin, and never shows any Linux on screen. You press the Wii's power
button, you get the health and safety screen, you press A, you're on the Wii
Menu. That's it.

![Wii Menu running on the NUC](docs/screenshots/wii-menu.png)

## How it fits together

```
Wii power button ─▶ ESP32 ─▶ PC817 optocoupler ─▶ NUC front-panel PWRBTN#
Wii status LED   ◀─ ESP32 ◀─ PC817 optocoupler ◀─ NUC front-panel PLED
                                                     │
                       NUC: Ubuntu Server ─▶ systemd ─▶ Xorg ─▶ Dolphin ─▶ Wii Menu
```

- **Power:** the ESP32 debounces the shell's original power button and pulses
  an optocoupler across the NUC's power-switch pins, same as a normal PC case
  button. A second optocoupler reads the NUC's power LED back so the shell LED
  shows the real state. The optocouplers mean the ESP32 and the NUC never share
  a ground.
- **Boot:** hidden GRUB, quiet kernel, no display manager. A systemd service
  takes over tty1, starts Xorg with nothing but openbox and Dolphin, and boots
  the System Menu by its title ID.
- **Controllers:** a Mayflash DolphinBar handles Wii Remote pairing on its own,
  so the ESP32 doesn't touch Bluetooth.
- **Wii Menu:** installed with Dolphin's Online System Update, so no NAND dump
  from a real console was needed.

## Repo layout

| folder | what's in it |
|---|---|
| [`firmware/`](firmware/) | ESP32 power button / LED firmware (PlatformIO, plus a copy laid out for the Arduino IDE) |
| [`linux/`](linux/) | kiosk systemd service, launch and clean-stop scripts, NUC setup script |
| [`linux/autoinstall/`](linux/autoinstall/) | Ubuntu Server autoinstall config (example, real one is gitignored) |
| [`linux/iso-build/`](linux/iso-build/) | scripts to rebuild the Ubuntu installer so it autoinstalls with no keyboard |
| [`cad/`](cad/) | 3D-printed parts, designed in Autodesk Fusion |

## Hardware

- ASRock NUC-1135G7 board, 16GB RAM, M.2 SATA SSD
- donor Wii shell (case modified with a Dremel, kept looking stock from outside)
- AITRIP ESP32 30-pin devkit + PC817 optocouplers
- Mayflash DolphinBar

### NUC front-panel header (`PANEL1`)

From ASRock's jumper manual, pin 1 is top left (look for the tiny "1" on the
silkscreen):

```
         1
HDLED+   ●  ●  PLED+
HDLED-   ●  ●  PLED-
GND      ●  ●  PWRBTN#
RESET#   ●  ●  GND
DUMMY    ●
```

- power button: `PWRBTN#` + the `GND` to its left
- power LED: `PLED+` / `PLED-`
- reset: `RESET#` + the `GND` to its right

## CAD

Printed parts for mounting the NUC inside the shell and getting air through
it. `.stl` files are for printing, `.3mf` files keep the slicer setup.

| part | what it does |
|---|---|
| `sled` / `sled-with-posts` | holds the NUC board inside the shell |
| `port-shield` | fills in around the NUC's ports at the back of the shell |
| `intake-vent-cover` | air intake styled after the original Wii vents |

## Firmware

```
cd firmware
pio run -t upload
```

The button and relay logic can be tested on a breadboard with just the ESP32,
an optocoupler, and an LED on the output side, no NUC needed.

## Status

Working: boots to the Wii Menu on the real hardware, settings survive reboots,
Wii Remotes work through the DolphinBar, power button and LED work on the
breadboard.

The files in `linux/` are the first version of the kiosk (Flatpak Dolphin).
Since then the NUC has moved to a custom Dolphin build, plus a watchdog that
recovers from a hung or black screen, a service that pins CPU/GPU clocks for
a steady 59.94 fps, and hotkeys for maintenance. Those live on the NUC right
now and get pushed here once I can pull them off.

Still to do:
- final wiring of the power circuit inside the shell
- hidden recovery mode to get to a normal Linux desktop without a keyboard
