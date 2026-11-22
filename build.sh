#!/bin/sh
# Build nls-bard-audio: compile the armhf shim and assemble the opkg .ipk.
#
#   sh build.sh                         build the .ipk (needs an armhf cross gcc)
#   sh build.sh regen STOCK_KEYMAP_DIR  regenerate the keymap deltas + manifest
#                                       from a firmware's decrypted keymapping/
#
# The cross compiler defaults to the bread-uitest toolchain; override with CC.
set -eu
HERE=$(cd "$(dirname "$0")" && pwd)
FW=NLS_eReader_3.1.0_build4432
PKG=nls-bard-audio
VER=$(awk -F': ' '/^Version:/{print $2}' "$HERE/CONTROL/control")
ARCH=$(awk -F': ' '/^Architecture:/{print $2}' "$HERE/CONTROL/control")

# default cross compiler: bread-uitest Arm GCC 10.3 (arm-none-linux-gnueabihf)
if [ -z "${CC:-}" ]; then
    for c in \
        "$HERE"/../bread-uitest/work/toolchain/*/bin/arm-none-linux-gnueabihf-gcc \
        "$(command -v arm-none-linux-gnueabihf-gcc 2>/dev/null || true)" \
        "$(command -v arm-linux-gnueabihf-gcc 2>/dev/null || true)"; do
        [ -x "$c" ] && { CC=$c; break; }
    done
fi
[ -n "${CC:-}" ] || { echo "no armhf cross gcc found; set CC=" >&2; exit 1; }

regen() {
    stock=${1:?usage: build.sh regen STOCK_KEYMAP_DIR}
    out=$HERE/data/opt/lib/$PKG/keymaps/$FW
    python3 "$HERE/build/gen-keymaps.py" "$stock" "$out"
    {
        echo "# $PKG keymap gate for $FW"
        echo "# <stock-sha256>  keymap_<name>.xml"
        for n in content_reader ui_toolbox; do
            printf '%s  keymap_%s.xml\n' "$(sha256sum "$stock/keymap_$n.xml" | cut -d' ' -f1)" "$n"
        done
    } > "$out/manifest"
    echo "regenerated $out"
}

[ "${1:-}" = regen ] && { shift; regen "$@"; exit 0; }

echo "CC=$CC"
"$CC" -shared -fPIC -O2 -nostdlib -Wl,--no-undefined \
    -o "$HERE/data/opt/lib/$PKG/hasaudio-shim.so" "$HERE/src/hasaudio-shim.c"
echo "built shim:"; file "$HERE/data/opt/lib/$PKG/hasaudio-shim.so" 2>/dev/null || :

chmod 755 "$HERE/data/opt/bin/$PKG" "$HERE/data/opt/lib/$PKG"/*-wrap \
          "$HERE/data/etc/init.d/"* "$HERE/CONTROL/postinst" "$HERE/CONTROL/prerm"

# assemble the ipk (ar archive: debian-binary, control.tar.gz, data.tar.gz).
# Use --format=gnu and no --transform so opkg's minimal tar extractor (which
# cannot parse pax extended headers) accepts the archives.
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
echo '2.0' > "$work/debian-binary"
size=$(find "$HERE/data" -type f -exec cat {} + | wc -c)
ctl="$work/ctl"; mkdir "$ctl"
awk -v s="$size" '1; /^Maintainer:/{print "Installed-Size: " s}' "$HERE/CONTROL/control" > "$ctl/control"
for f in postinst prerm conffiles; do cp "$HERE/CONTROL/$f" "$ctl/$f"; done
chmod 755 "$ctl/postinst" "$ctl/prerm"
TAR_OPTS="--numeric-owner --owner=0 --group=0 --format=gnu"
tar $TAR_OPTS -C "$ctl"        -czf "$work/control.tar.gz" .
tar $TAR_OPTS -C "$HERE/data"  -czf "$work/data.tar.gz" .
out=$HERE/${PKG}_${VER}_${ARCH}.ipk
rm -f "$out"
# This opkg/feed uses the classic ipkg container: a gzip-compressed tar holding
# ./debian-binary, ./control.tar.gz, ./data.tar.gz (NOT a Debian ar archive).
tar $TAR_OPTS -C "$work" -czf "$out" ./debian-binary ./control.tar.gz ./data.tar.gz
echo "built $out"
ls -l "$out"
