# AGENTS.md

This repo is reference material for building audio apps for the TrimUI Brick, Brick Hammer and
Brick Pro, mainly on MustardOS (muOS), with NextUI covered for testing beside it
([docs/nextui.md](docs/nextui.md)). It is self-contained: the docs, drop-in C modules, templates
and a working skeleton app cover what the sydilaxe app repos learned, so there is no need to dig
through those. Read [README.md](README.md) for the index, then the doc for the part you are working
on. To start a new app, copy `examples/skeleton/` and the `src/` files it uses.

## Rules that save a build

1. **Read buttons as a raw `SDL_Joystick`, not `SDL_GameController`, on both firmwares.** MustardOS swaps
   A/B (and X/Y) in its GameController mapping depending on the user's layout setting, and NextUI's
   mapping is positional (A arrives as B: BrickIO Probe quit on A). The raw numbers are fixed, but differ
   between the two: tell the firmware apart first (`/opt/muos`: MustardOS; `IS_NEXT=yes`: NextUI). Tables: [docs/input.md](docs/input.md),
   code: [src/brick_input.h](src/brick_input.h).
2. **Read only MustardOS's `muOS-Keys` controller.** Its numbering differs between the Brick and
   the Brick Pro: detect at run time (vendor `0x756d`, product 2 Brick, 3 Brick Pro). The TrimUI's
   own gamepad is there underneath it: ignore it, or every press arrives twice. The apps have no
   TrimUI OS input code any more; docs/input.md keeps TrimUI OS's numbering only as reference.
3. **The d-pad is hat 0.** L2/R2 are buttons on MustardOS, and axes 2 and 5 on NextUI.
4. **Draw opaque pixels.** MustardOS shows the alpha channel: a surface drawn with alpha 0 shows as a
   black screen. OR `0xFF000000` into every pixel before presenting. [docs/mustardos.md](docs/mustardos.md)
5. **The Brick Pro's screen can stay dark under MustardOS** after the window opens. Run the
   `wake_screen.sh` template once the first frames are up, then rebuild the SDL renderer about 2.5 s
   later. If the app folder name has a space, quote the path when running it.
6. **LEDs: save what is there at start and put it back on exit**, and keep a copy in a file so a
   crash can be undone on the next start. MustardOS starts with LED brightness at 0, so set
   `max_scale*` yourself (1..60). [docs/leds.md](docs/leds.md)
7. **Never write LED sysfs files from the audio thread.** A `frame_hex` write can block in the kernel
   (it does on the original Brick). Write from a thread of its own, only when something changed, at
   most every 25 ms.
8. **On the original Brick use the named zones** (`f1`, `f2`, `m`, `lr`), not `frame_hex`, unless you
   use the toggle workaround in [docs/leds.md](docs/leds.md). On the Brick Pro use `frame_hex`: the
   named zones only reach the left stick's ring there.
9. **Use `lib/brickio` for sound and MIDI.** It opens the USB interface first, direct (about 25 ms
   round trip instead of 90), in 32-bit float, follows hot-plug and drift, and runs real-time. Keep
   your `process` function small: memory locked with `mlockall`, flush-to-zero set on the audio
   thread, governor `performance` while running. [lib/brickio/README.md](lib/brickio/README.md),
   [docs/audio.md](docs/audio.md)
10. **Follow USB audio hot-plug**: pass every SDL event to `ua_event` (or, without brickio, reopen the
    SDL audio device on `SDL_AUDIODEVICEADDED/REMOVED`). The top USB-C port is the host port.
11. **Build with zig** for `aarch64-linux-gnu.2.28 -mcpu=cortex_a53` against a stub `libSDL2-2.0.so.0`;
    the device's own SDL2 is loaded at run time. [docs/build.md](docs/build.md)
12. **Release for MustardOS; NextUI builds are for testing.** The sydilaxe TrimUI apps release
    MustardOS `.muxapp` packages for the Brick and Brick Pro: no TrimUI OS or Knulli builds. One binary
    can serve every device; package it as `<Name>-mustardos.muxapp` (`<Name>/` with `mux_launch.sh`).
    The same binary and app folder also run on NextUI as `Tools/tg5040/<Name>.pak` (the app's
    `launch.sh` is the pak's), built beside it (Conduit's `make package-nextui`) for comparing the two.
    Keep anything firmware-specific behind a run-time check (brickio's `plat.h`), never a second build.

## Keeping this repo right

- Tag every fact with its source (`[app]`, `[muOS]`, `[NextUI]`, `[LED'oh]`, `[web]`,
  `[unverified]`), as the docs do.
- When a device test confirms or disproves something, fix the doc, move the item out of
  [docs/open-questions.md](docs/open-questions.md) and note the firmware version it was tested on.
- `lib/brickio/` (USB audio and MIDI, and the performance log) is a copy of a release of
  [brickio](https://github.com/sydilaxe/Brickio-dev), kept up to date by `.github/workflows/sync.yml`
  (daily: it opens a pull request when brickio has a newer release, tests included) or by hand with
  `tools/brickio-update.sh`. Change it in brickio, not here. `src/ringleds.*` came from TrimFX and is
  this repo's own now. `tools/sysinfo.sh` and `tools/mksdlstub.py` are copies
  from the sydilaxe apps; `brick_input`, `brick_zones` and `brick_midi` are standalone versions of their code.
  If you improve one in an app, bring it back here.
- Before committing: `tests/run.sh`, `cd examples/skeleton && make package`, `cd tools && make`.
