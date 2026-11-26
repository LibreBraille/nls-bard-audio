#!/bin/sh
# Build the hasAudio shim. Openbread's recipe runs this and installs data/ and
# the shim; see README.md.
#
#   sh build.sh [OUT_DIR]     writes OUT_DIR/hasaudio-shim.so (default: build/)
#
# CC defaults to arm-linux-gnueabihf-gcc, or the bread-uitest Arm GCC toolchain
# when that is checked out next to this repo.
set -eu
HERE=$(cd "$(dirname "$0")" && pwd)
OUT=${1:-$HERE/build}

if [ -z "${CC:-}" ]; then
    for c in \
        "$(command -v arm-linux-gnueabihf-gcc 2>/dev/null || true)" \
        "$(command -v arm-none-linux-gnueabihf-gcc 2>/dev/null || true)" \
        "$HERE"/../bread-uitest/work/toolchain/*/bin/arm-none-linux-gnueabihf-gcc; do
        [ -x "$c" ] && { CC=$c; break; }
    done
fi
[ -n "${CC:-}" ] || { echo "no armhf cross gcc found; set CC=" >&2; exit 1; }

mkdir -p "$OUT"
"$CC" -shared -fPIC -O2 -nostdlib -Wl,--no-undefined \
    -o "$OUT/hasaudio-shim.so" "$HERE/src/hasaudio-shim.c"
echo "built $OUT/hasaudio-shim.so"
