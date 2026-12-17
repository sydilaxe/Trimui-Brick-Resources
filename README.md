# TrimUI Brick / Brick Pro: resources for audio app builds

Hardware facts that are hard to find elsewhere, for agents and people building audio apps for the
TrimUI **Brick**, **Brick Hammer** and **Brick Pro**, on **MustardOS** (muOS) and **NextUI**. The apps
release for MustardOS; NextUI builds exist for comparing the two on hardware. The two firmwares differ
in packaging, buttons, sound server and services: see [MustardOS](#mustardos) and [NextUI](#nextui) below.
A few TrimUI OS notes are kept as reference (NextUI runs on top of TrimUI OS, so they mostly apply to it).

Most of this was taken from code that already runs on the devices: the four sydilaxe TrimUI apps
(Columbia Street, HI5, RadioScan, Jaffedrone), MustardOS's own device files and scripts
(`MustardOS/internal`), NextUI's `tg5040` platform code, and the LED'oh! project's teardown notes.
Each fact is tagged with where it came from (see [Sources](#sources-and-confidence)).

## Start here

| You need | Read |
| --- | --- |
| The rules to follow and the mistakes to avoid | [AGENTS.md](AGENTS.md) |
| The LEDs: sysfs files, zones, effects, the per-LED maps | [docs/leds.md](docs/leds.md) |
| The buttons, sticks, triggers, F1/F2, HOME, side switch | [docs/input.md](docs/input.md) |
| Sound: PipeWire, buffers, USB audio, USB MIDI, threads | [docs/audio.md](docs/audio.md) |
| MustardOS: packaging, launch script, black screen fixes | [docs/mustardos.md](docs/mustardos.md) |
| NextUI: paks, environment, buttons, sound, and a MustardOS vs NextUI table | [docs/nextui.md](docs/nextui.md) |
| Specs, sysfs paths, GPIOs, USB ports | [docs/hardware.md](docs/hardware.md) |
| Cross-compiling with zig, linking SDL2, CI | [docs/build.md](docs/build.md) |
| Things nobody has confirmed yet | [docs/open-questions.md](docs/open-questions.md) |
| Mapping a Brick Hammer by hand | [docs/brick-hammer-mapping.md](docs/brick-hammer-mapping.md) |

## Drop-in code (no need to open the app repos)

Everything here builds as is: `cd examples/skeleton && make package` gives a MustardOS `.muxapp`
for all three devices (the apps build only for MustardOS) (the skeleton itself has not been run on hardware yet;
the code it is built from ships in the sydilaxe apps). `tests/run.sh` runs the host tests.

| File | What it is |
| --- | --- |
| [`examples/skeleton/`](examples/skeleton) | A working app: screen (opaque, MustardOS wake), input, USB audio in and out and USB MIDI through `lib/brickio`, LEDs, log; plus its Makefile (zig, SDL2 stub, the `.muxapp`) |
| [`src/brick_input.c`](src/brick_input.c), [`.h`](src/brick_input.h) | Buttons, sticks and side switch for all four firmware/device pairs, detected at run time |
| [`src/ringleds.c`](src/ringleds.c), [`.h`](src/ringleds.h) | Brick Pro: all 22 LEDs via `frame_hex` (level meter, stick rings, beat), saved and restored |
| [`src/brick_zones.c`](src/brick_zones.c), [`.h`](src/brick_zones.h) | Brick / Hammer: the named LED zones (F1, F2, top bar, shoulders), saved and restored |
| [`lib/brickio/`](lib/brickio) | **USB audio and MIDI** (a copy of [brickio](https://github.com/sydilaxe/Brickio-dev), shared by the apps): USB interface first, direct low-latency open, float at the interface's resolution, native channels and pairs, separate in and out devices with drift followed, real-time threads, AUTO buffer, watchdog, USB MIDI with a reader thread; also the clock link, sync and the performance log (`perflog`: audio load, dropouts, clicks, CPU, with tuning hints). [README](lib/brickio/README.md) |
| [`src/brick_midi.c`](src/brick_midi.c), [`.h`](src/brick_midi.h) | USB MIDI through ALSA raw MIDI: hot-plug, parser, send to all ports (older; `lib/brickio/midi` supersedes it) |
| [`templates/mustardos/`](templates/mustardos) | `mux_launch.sh`, `launch.sh` (governor, update loop), `wake_screen.sh`, a list glyph |
| [`templates/nextui/`](templates/nextui) | A pak's `launch.sh` (`Tools/tg5040/<Name>.pak/`) |
| [`third_party/SDL2-2.30.9-headers/`](third_party/SDL2-2.30.9-headers) | SDL2 headers to build against |
| [`tools/mksdlstub.py`](tools/mksdlstub.py) | Makes the link-time SDL2 stand-in |
| [`tools/sysinfo.sh`](tools/sysinfo.sh) | System and sound-path report, sampled while the app runs |
| [`tools/led_probe.sh`](tools/led_probe.sh) | On the device: light LEDs one by one, check colour order, try each zone; restores after |
| [`tools/probe-gadget.sh`](tools/probe-gadget.sh), [`tools/probe-iso.c`](tools/probe-iso.c) | On the device: what the bottom USB port can be as a USB device (gadget functions, isochronous endpoints). Copy `probe-gadget.sh` and `build/probe-iso` to one folder, run `sh probe-gadget.sh` as root with no app open and the bottom port empty. Results: [docs/hardware.md](docs/hardware.md#the-bottom-usb-port-as-a-device) |
| [`tools/joydump.c`](tools/joydump.c), [`tools/evdump.c`](tools/evdump.c) | On the device: print SDL joystick events (and how `brick_input` reads them) / raw kernel input events. `cd tools && make` |
| [`docs/brick-hammer-mapping.md`](docs/brick-hammer-mapping.md) | A checklist for mapping a Brick Hammer's LEDs and buttons by hand |

## The devices at a glance

| | Brick / Brick Hammer | Brick Pro |
| --- | --- | --- |
| SoC | Allwinner A133P, 4x Cortex-A53, PowerVR GE8300 | same |
| RAM | 1 GB | 1 GB |
| Screen | 3.2" 1024x768 | 3.95" 1024x768 |
| Battery | 3000 mAh | 5000 mAh |
| Analog sticks | none | two Hall-effect sticks, clickable |
| Addressable LEDs | 14 (measured on a Brick; Hammer to confirm) | 22 used (driver takes 23) |
| MustardOS board name | `tui-brick` | `tui-brick-pro` |
| muOS-Keys product id | 2 | 3 |
| TrimUI OS `DEVICE` | `brick` | `brickpro` |
| Speaker | mono | mono |

## MustardOS

The apps' release target. Details: [docs/mustardos.md](docs/mustardos.md).

- **Package:** `<Name>-mustardos.muxapp`, a zip of `<Name>/` with `mux_launch.sh`, installed from
  Applications > Archive Manager into `MUOS/application/` **[app]**.
- **Detect:** `/opt/muos` exists. The board is in `/opt/muos/device/config/board/name` (`tui-brick`,
  `tui-brick-pro`) **[muOS]**.
- **Buttons:** the virtual `muOS-Keys` pad, raw (A 5, B 4, ... MENU 14; the Brick Pro one higher). The
  TrimUI pad underneath must be ignored. L2 and R2 are buttons **[app] [muOS]**.
- **Sound:** PipeWire and WirePlumber (RT priority 88, quantum 256). brickio opens the interface
  directly and makes PipeWire let go of it **[muOS] [app]**.
- **Services:** udev, D-Bus, PipeWire, WirePlumber, chrony, haveged and MustardOS's own daemons
  **[muOS]**.
- **Idle:** dims, mutes and sleeps after two minutes without a press. Hold `idle_inhibit` and
  `caffeine` while the app runs **[app]**.
- **Screen:** shows the alpha channel (draw opaque). The Brick Pro can stay dark until `wake_screen.sh`
  runs **[app]**.
- **LEDs:** `/sys/class/led_anim`, brightness 0 at start. MustardOS's own LED settings use `rgb.sh`
  **[muOS]**.

## NextUI

For testing beside MustardOS. Details and a side-by-side table: [docs/nextui.md](docs/nextui.md).

- **Package:** a zip of `Tools/tg5040/<Name>.pak/` with `launch.sh`, unzipped at the card's root. The
  apps' own `launch.sh` works as the pak's **[NextUI] [app]**.
- **Detect:** `IS_NEXT=yes`. The board is `DEVICE` (`brick`, `brickpro`) **[NextUI]**.
- **Buttons:** the stock pad, raw (B 0, A 1, Y 2, X 3, ... MENU 8, the same on the Brick and the Pro).
  L2 and R2 are **axes 2 and 5**. SDL's GameController mapping there is positional (A arrives as B), so
  don't use it **[NextUI] [probe]**.
- **Sound:** ALSA directly, no PipeWire. `audiomon` points `.asoundrc`'s default at a Bluetooth sink or
  a USB-C DAC **[NextUI]**.
- **Services:** `trimui_inputd`, `keymon`, `batmon`, `audiomon` and `syslogd`, with Bluetooth and Wi-Fi
  only when on. The menu exits while a pak runs, and the governor is already `performance` **[NextUI]**.
- **Idle:** no idle timer inside a pak **[NextUI]**.
- **Screen:** Mali fbdev SDL driver at 1024x768. Alpha behaviour is **[unverified]** **[probe]**.
- **LEDs:** the same `/sys/class/led_anim`. NextUI's boot sets brightness to 0 **[NextUI]**.
- **Same on both:** TrimUI's Linux 4.9.191 kernel and its USB audio driver, the hardware and the sysfs
  paths **[NextUI] [muOS]**.
- **License:** NextUI's own code is PolyForm Noncommercial. Don't copy it into a GPL app **[NextUI]**.

## Sources and confidence

Facts carry one of these tags:

- **[app]**: used in a released sydilaxe TrimUI app and working on hardware.
- **[muOS]**: read from MustardOS's source (`MustardOS/internal`, `device/tui-brick*`, `script/`).
- **[NextUI]**: read from NextUI's source (`workspace/tg5040` platform code, `skeleton/SYSTEM/tg5040`, `PAKS.md`).
- **[LED'oh]**: from the LED'oh! project's Brick teardown (`ericreinsmidt/nextui-ledoh`).
- **[web]**: from spec sheets and reviews.
- **[probe]**: measured on a device with one of the probe tools here (the device and firmware are
  given with the result).
- **[unverified]**: sources disagree or nobody has tested it. See [docs/open-questions.md](docs/open-questions.md).

When you confirm something on a device, update the tag and the open questions list.
