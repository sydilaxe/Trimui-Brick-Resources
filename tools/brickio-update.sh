#!/bin/sh
# Brings lib/brickio up to a version of brickio (https://github.com/sydilaxe/Brickio-dev), where the USB
# audio and MIDI code is worked on. Change it there, not here: this script and .github/workflows/sync.yml
# replace what is in lib/brickio with brickio's copy.
#
#   tools/brickio-update.sh           # brickio's newest release (its highest v* tag)
#   tools/brickio-update.sh v0.7.4    # a given release
#   tools/brickio-update.sh main      # brickio's latest, unreleased
#
# It runs brickio's own tools/brickio-sync.sh (src/ into lib/brickio, the Brick's driver module into
# lib/brickio/kmod, BRICKIO_VERSION), and takes brickio's ring test into lib/brickio/tests with its
# include pointed at the copy. lib/brickio/README.md is this repo's and is left alone. Run from anywhere;
# then tests/run.sh and the skeleton's build, and commit.
set -eu
# quiet the clones of a tag
export GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=advice.detachedHead GIT_CONFIG_VALUE_0=false
root=$(cd "$(dirname "$0")/.." && pwd)
url=${BRICKIO_URL:-https://github.com/sydilaxe/Brickio-dev}
ref=${1:-$(git ls-remote --tags --refs "$url" 'v*' | sed 's|.*refs/tags/||' | sort -V | tail -n 1)}
[ -n "$ref" ] || { echo "no release tag found at $url" >&2; exit 1; }
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
git clone -q --depth 1 --branch "$ref" "$url" "$tmp/brickio"
dir="$root/lib/brickio"
# brickio's files only: a file brickio dropped goes too; this repo's README stays
find "$dir" -mindepth 1 -maxdepth 1 ! -name README.md -exec rm -rf -- {} +
(cd "$root" && BRICKIO_URL="$url" sh "$tmp/brickio/tools/brickio-sync.sh" "$ref" lib/brickio)
mkdir -p "$dir/tests"
sed 's|"\.\./src/|"../|' "$tmp/brickio/tests/test_aring.c" > "$dir/tests/test_aring.c"
