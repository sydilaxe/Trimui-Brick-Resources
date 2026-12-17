# NextUI

NextUI (`LoveRetro/NextUI`) is a MinUI-based custom firmware for the TrimUI Brick, Brick Pro and Smart
Pro. Its `tg5040` platform covers the Brick, Brick Hammer and Brick Pro. The sydilaxe apps release
for MustardOS. NextUI builds (`make package-nextui` in Conduit, `make app-nextui` in brickio) are for
comparing the two on hardware. See [MustardOS vs NextUI](#mustardos-vs-nextui) below.

## How it runs

- NextUI **sits on top of the stock TrimUI firmware**. It doesn't replace the kernel or the root
  filesystem. The stock boot runs the SD card's `.system/tg5040/paks/MinUI.pak/launch.sh`, which
  starts NextUI's own daemons and then its menu **[NextUI]**.
- **Kernel:** TrimUI's Linux 4.9.191 with its built-in 2019 `snd-usb-audio`. MustardOS ships the same
  kernel (its `device/tui-brick/package/kernel.bin` is `4.9.191 (TRIMUIDEV@nuc)`) **[NextUI] [muOS]**.
  brickio's `snd-usb-audio-bk` (Linux 5.15's driver as a module) loads the same way on both.
- **Background processes:** `trimui_inputd` (stock input daemon), `keymon.elf` (volume and brightness
  keys), `batmon.elf`, `audiomon.elf` (Bluetooth and USB-C DAC switching), `syslogd`, and Bluetooth and
  Wi-Fi only when they're turned on. **No PipeWire, WirePlumber or D-Bus session** **[NextUI]**.
- **While a pak runs, the menu (`nextui.elf`) has exited**, and NextUI has already set the governor
  to `performance` **[NextUI]**.
- Sleep and power handling live in the menu and minarch (`PWR_*` in `api.c`), not in `keymon`. A pak
  isn't put to sleep by an idle timer, so nothing like MustardOS's `idle_inhibit` is needed **[NextUI]**.
  What the power button does inside a pak is **[unverified]**.
- Paks run as **root** **[NextUI]**.
- **License:** NextUI's own code is PolyForm Noncommercial 1.0.0 (since 2026-08-15, previously GPL-3).
  An app that only runs on it as a pak isn't bound by that, but don't copy NextUI code into a GPL app
  **[NextUI]**.

## Installing an app: a pak **[NextUI]**

A pak is a folder named `<Name>.pak` with a `launch.sh`, in `Tools/<platform>/` at the root of the SD
card. For the Brick and Brick Pro, `<platform>` is `tg5040`. It shows under **Tools** in the menu.
Ship it as a zip that the user unzips at the card's root:

```
Tools/tg5040/<Name>.pak/
  launch.sh          NextUI runs this, as root, with the menu closed
  <binary>, data, ...
```

Never put paks in `.system/`, because NextUI replaces that folder on every update. Template:
[`templates/nextui/launch.sh`](../templates/nextui/launch.sh).

The sydilaxe apps' own `launch.sh` (governor, update loop, logs) needs nothing from MustardOS, so the
same app folder works as a pak. MustardOS's `mux_launch.sh` and `wake_screen.sh` are simply not run
there **[app]**.

## Environment a pak inherits **[NextUI]**

| Variable | Value on a Brick |
| --- | --- |
| `IS_NEXT` | `yes`: the simplest way to tell NextUI apart (brickio's `plat.h` uses it) |
| `PLATFORM` | `tg5040` |
| `DEVICE` | `brick`, `brickpro` or `smartpro` (from `TRIMUI_MODEL`) |
| `TRIMUI_MODEL` | `Trimui Brick`, `Trimui Brick Pro`, ... |
| `SDCARD_PATH` | `/mnt/SDCARD` |
| `USERDATA_PATH` | `/mnt/SDCARD/.userdata/tg5040` (also `HOME`) |
| `LOGS_PATH` | `$USERDATA_PATH/logs` |
| `LD_LIBRARY_PATH` | `$SYSTEM_PATH/lib:/usr/trimui/lib:...` |

There's no `/opt/muos`. To detect the firmware, check `/opt/muos` first (MustardOS), then `IS_NEXT=yes`
(NextUI). Without `IS_NEXT`, `/mnt/SDCARD/.system/tg5040/paks/MinUI.pak` also means NextUI.

## Screen **[probe]**

- SDL2's video driver is the stock Mali fbdev one (`MALI_CreateWindow` in the log), at 1024x768. No
  `SDL_VIDEODRIVER` needs setting (BrickIO Probe, Brick, NextUI, 2026-12-15).
- Whether NextUI shows the alpha channel as MustardOS does is **[unverified]**. Keep drawing opaque
  pixels anyway. MustardOS's Brick Pro dark-screen wake is MustardOS-specific and isn't needed here
  **[unverified]**.

## Buttons **[probe] [NextUI]**

- **Read the raw joystick.** The stock SDL on NextUI has a GameController mapping for the Brick's pad,
  but it maps by **position**: A, the right-hand button, arrives as `SDL_CONTROLLER_BUTTON_B`. BrickIO
  Probe read A as B and quit on the first press (Brick, NextUI, 2026-12-15).
- There is one pad (`/dev/input/js0`, the stock TrimUI gamepad), so presses aren't doubled as they are
  under MustardOS.
- The numbers are the TrimUI OS ones in [input.md](input.md): B 0, A 1, Y 2, X 3, L1 4, R1 5, SELECT 6,
  START 7, MENU 8, the d-pad as hat 0, and **L2 and R2 as axes 2 and 5**. They're the same on the Brick
  and the Brick Pro, apart from the Pro's extra buttons.
- The volume keys (13 and 14) and brightness combos belong to `keymon`.

## LEDs **[NextUI]**

- The same `led_anim` driver and files as on MustardOS ([leds.md](leds.md)), so the LED code is the same.
- **Brightness starts at 0 here too.** NextUI's `MinUI.pak/launch.sh` writes 0 to `max_scale` (and on the
  Brick `max_scale_lr` and `max_scale_f1f2`) at boot, so set `max_scale*` yourself.
- NextUI keeps its own LED settings in `ledsettings_brick.txt` / `ledsettings_brickpro.txt` (LedControl.pak),
  and lights status LEDs (low battery, charging, standby). Whether any of that writes the LEDs while a pak
  runs is **[unverified]**. Save and restore as on MustardOS.

## Sound **[NextUI]**

- **ALSA directly, no PipeWire.** brickio's PipeWire release (`pwfree.h`) does nothing here, and plain
  SDL audio avoids PipeWire's ~18 ms.
- `audiomon.elf` writes `/mnt/SDCARD/.userdata/tg5040/.asoundrc` (`pcm.!default`) when a Bluetooth
  sink or a USB-C DAC connects, pointing the default device at bluealsa or the DAC. Apps that open the
  interface directly (`hw:` / `plughw:`, as brickio does) aren't affected. Apps using `default` follow it.
  Whether it interferes with brickio's hot-plug is **[unverified]**.
- Same kernel and drivers as MustardOS, so the USB audio behaviour and latency floor should match.
  Measure both with BrickIO Probe before choosing.

## Wi-Fi **[NextUI]**

NextUI starts and stops Wi-Fi with the stock firmware's `/etc/wifi/wifi_init.sh start|stop`. brickio's
audio mode (`tune.c`, from 0.7.5) uses the same script on NextUI.

## Hooks **[NextUI]**

Scripts in `$USERDATA_PATH/.hooks/{boot,pre-launch,post-launch,pre-sleep,post-resume}.d/` run around
launches and sleep (`HOOK_TYPE`, `HOOK_ROM_PATH`, ...). See NextUI's `HOOKS.md`.

## MustardOS vs NextUI

| | MustardOS | NextUI |
| --- | --- | --- |
| Package | `<Name>-mustardos.muxapp` (`<Name>/` + `mux_launch.sh`), installed from Archive Manager into `MUOS/application/` | a zip of `Tools/tg5040/<Name>.pak/` (`launch.sh`), unzipped at the card's root |
| Detect | `/opt/muos` exists | `IS_NEXT=yes` |
| Board | `/opt/muos/device/config/board/name`: `tui-brick`, `tui-brick-pro` | `DEVICE`: `brick`, `brickpro` |
| Kernel | TrimUI 4.9.191 (shipped as `kernel.bin`) | TrimUI 4.9.191 (stock) |
| Sound server | PipeWire + WirePlumber, RT priority 88, quantum 256 | none: ALSA directly; `audiomon` sets `.asoundrc` for BT / USB DAC |
| Background services | udev, D-Bus, PipeWire, WirePlumber, chrony, haveged, MustardOS daemons | `trimui_inputd`, `keymon`, `batmon`, `audiomon`, `syslogd` |
| Menu while the app runs | exited | exited |
| Governor at launch | app's choice (`SETUP_APP` applies MustardOS's) | `performance`, set by NextUI |
| Idle | dims, mutes (Idle Mute) and sleeps: hold `idle_inhibit` + `caffeine` | no idle timer in a pak |
| Buttons | `muOS-Keys` raw (A 5, B 4 ...; Pro one higher); TrimUI pad underneath, ignore it | stock pad raw (A 1, B 0 ...); GameController map is positional |
| L2 / R2 | buttons | axes 2 and 5 |
| LEDs | `/sys/class/led_anim`, brightness 0 at start; `rgb.sh` and `config/settings/rgb/` are MustardOS's | `/sys/class/led_anim`, brightness 0 at start (set by NextUI's boot); LedControl settings and status LEDs are NextUI's |
| Screen | alpha shown; Brick Pro may stay dark (wake script) | Mali fbdev; alpha **[unverified]** |
| Wi-Fi script | `/opt/muos/script/init/async/S02network.sh` | `/etc/wifi/wifi_init.sh` |
| License | GPL-3 | PolyForm Noncommercial (NextUI's own code) |
