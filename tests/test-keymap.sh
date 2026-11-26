#!/bin/sh
# Checks keymap.awk on small keymaps shaped like the firmware's.
#   sh tests/test-keymap.sh          (AWK=busybox\ awk to try another awk)
set -eu
HERE=$(cd "$(dirname "$0")/.." && pwd)
script=$HERE/data/opt/lib/nls-bard-audio/keymap.awk
AWK=${AWK:-awk}
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
fails=0
tab=$(printf '\t')

run() { $AWK -v keymap="$1" -f "$script" "$2"; }
fail() { echo "FAIL: $*"; fails=$((fails + 1)); }

# The audio commands go into the eReader model only, before the context's end.
cat > "$tmp/content_reader.xml" <<XML
<keymap>
${tab}<model id="_DA2">
${tab}${tab}<context id="ContentReaderBaseApp">
${tab}${tab}${tab}<command id="Other" shortcut="Dots1" label="" />
${tab}${tab}</context>
${tab}</model>
${tab}<model id="_NLSBR20">
${tab}${tab}<context id="ContentReaderBaseApp">
${tab}${tab}${tab}<command id="Other" shortcut="Dots1" label="" />
${tab}${tab}</context>
${tab}</model>
</keymap>
XML
run content_reader "$tmp/content_reader.xml" > "$tmp/out" || fail "content_reader exited $?"
[ "$(grep -c PlayDocument "$tmp/out")" = 1 ] || fail "PlayDocument should be added once"
[ "$(grep -n PlayDocument "$tmp/out" | cut -d: -f1)" = 10 ] || fail "PlayDocument is not in the _NLSBR20 context"
[ "$(sed -n 11p "$tmp/out")" = "${tab}${tab}${tab}<command id=\"StopPlayback\" shortcut=\"Dots1489\" label=\"Enter+C\" />" ] \
    || fail "StopPlayback should follow PlayDocument"
[ "$(sed -n 12p "$tmp/out")" = "${tab}${tab}</context>" ] || fail "the context should close after the commands"
[ "$(grep -vc -e PlayDocument -e StopPlayback "$tmp/out")" = "$(wc -l < "$tmp/content_reader.xml")" ] \
    || fail "other lines should be unchanged"

# A missing AudioPlayingContainer context is created before </model>.
cat > "$tmp/ui_toolbox.xml" <<XML
<keymap>
${tab}<model id="_NLSBR20">
${tab}${tab}<context id="DocumentReaderPrompt">
${tab}${tab}</context>
${tab}</model>
</keymap>
XML
run ui_toolbox "$tmp/ui_toolbox.xml" > "$tmp/out" || fail "ui_toolbox exited $?"
[ "$(grep -c '<command' "$tmp/out")" = 8 ] || fail "ui_toolbox should add 8 commands"
[ "$(sed -n 12,15p "$tmp/out" | tr -d '\t')" = '<context id="AudioPlayingContainer">
<command id="PlayPause" shortcut="Dots12489" label="Enter+F" />
</context>
</model>' ] || fail "AudioPlayingContainer should be created at the end of the model"

# An existing AudioPlayingContainer is extended, not duplicated.
sed "s|${tab}</model>|${tab}${tab}<context id=\"AudioPlayingContainer\">\n${tab}${tab}</context>\n${tab}</model>|" \
    "$tmp/ui_toolbox.xml" > "$tmp/ui2.xml"
run ui_toolbox "$tmp/ui2.xml" > "$tmp/out" || fail "ui_toolbox with the context exited $?"
[ "$(grep -c AudioPlayingContainer "$tmp/out")" = 1 ] || fail "AudioPlayingContainer should not be duplicated"

# Missing model or context, or an unknown keymap, fail.
grep -v ContentReaderBaseApp "$tmp/content_reader.xml" > "$tmp/no-context.xml"
if run content_reader "$tmp/no-context.xml" > /dev/null 2>&1; then fail "a missing context should fail"; fi
sed 's/_NLSBR20/_OTHER/' "$tmp/content_reader.xml" > "$tmp/no-model.xml"
if run content_reader "$tmp/no-model.xml" > /dev/null 2>&1; then fail "a missing model should fail"; fi
if run bogus "$tmp/content_reader.xml" > /dev/null 2>&1; then fail "an unknown keymap should fail"; fi

[ "$fails" = 0 ] && echo "keymap tests passed" || exit 1
