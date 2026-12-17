# lib/brickio: a copy of brickio

USB audio, MIDI and sync for the sydilaxe TrimUI apps, and the performance log. **This folder is a copy
of [brickio](https://github.com/sydilaxe/Brickio-dev)'s `src/`**, at the release `BRICKIO_VERSION`
names, with its Brick driver module in `kmod/` and its ring test in `tests/`. brickio is where this code
is worked on: change it there, not here. This README is the only file here that is this repo's own.

- **What each module does and how to take it into an app:** brickio's
  [README](https://github.com/sydilaxe/Brickio-dev#readme) and
  [docs/integrating.md](https://github.com/sydilaxe/Brickio-dev/blob/main/docs/integrating.md).
- **Bringing a newer release in:** `.github/workflows/sync.yml` does it daily (it opens a pull request
  from `sync/brickio` when brickio has a newer release), or by hand: `tools/brickio-update.sh` (the newest
  release), `tools/brickio-update.sh v0.7.4` or `tools/brickio-update.sh main`. Then `tests/run.sh` and
  the skeleton's build.
- **What the skeleton compiles:** `usbaudio`, with `aring`, `duplex`, `tune` and `kdrv` beside it (usbaudio
  needs them), `midi` and `perflog`. The others come with the copy and aren't built here.

`tests/run.sh` runs `tests/test_aring.c` under the address and undefined-behaviour sanitizers: a sine
through the input ring with jitter, bursts, clock drift, a stall, multichannel and mono, with no gaps or
clicks.
