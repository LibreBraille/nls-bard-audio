# nls-bard-audio

BARD audiobook playback for the **NLS eReader**.

The NLS eReader ships the same firmware and the same NLS BARD app and book reader
as the NLS DA2 player, and has working audio output (through `nls-audio`). But the
stock firmware gates **audiobook** playback to the DA2 by a device-model capability
check, so on the eReader the BARD app offers braille books only and the book reader
refuses audio content. This package flips that capability check for the two apps and
restores the audio playback keys, so the eReader can download and play BARD
audiobooks.

It is an add-on for a [Cellshock](https://github.com/LibreBraille/cellshock)-rooted
NLS eReader and installs with `opkg` like the other Openbread packages.

## What it does, and what it does not

- **Does:** override `Capabilities::hasAudio()`,
  `AudioPlayer::hasActiveOutput()` and
  `libaudioclient::DBusAudioServerProxy::hasActiveOutput()` for `nlsbard` and
  `bookreader` via an `LD_PRELOAD` shim, and add play/pause, stop,
  rewind/fast-forward and a loop / text-audio entry to the eReader keymap.
- **Does not:** circumvent or weaken copy protection. Decryption uses the
  **device's own** NLS BARD certificate (in EEPROM) and the per-book
  `BookAuthorization` delivered to the signed-in BARD account, exactly as the DA2
  does. No keys are extracted, modified or shipped. The shim only changes the
  model/capability answers; the DRM path is untouched.

You must be a BARD-eligible user with the eReader registered to your own BARD
account.

## How it works (reboot-safe, no firmware edits)

Everything is assembled at boot and **bind-mounted** over the stock paths, so a boot
without the package — or after `disable` / package removal — is fully stock. This
follows the Cellshock `menuext` / `nls-audio` pattern.

- `/etc/init.d/S61nls-bard-audio` runs before `S62apps` (which starts `baker` and
  the apps) and calls `/opt/bin/nls-bard-audio start`.
- `start` copies the stock `nlsbard` / `bookreader` to `/run` (tmpfs), binds a
  shim-preload wrapper over `/usr/bin/<app>`, and adds the audio keys to copies of
  the stock keymaps in `/run` with `keymap.awk`, binding them over
  `/etc/keymapping/`. It does this only when the stock keymap and the result match
  the hashes in `keymaps.sha256`, so an unknown firmware keeps stock keys (audio
  still works, just without the extra keys).
- `baker` loads the keymaps once at boot and **cannot be restarted** (monit reboots
  the device if `baker` dies), so changes take effect on reboot. `postinst` / `prerm`
  mark `reboot-required`.

The shim interposes exported C++ symbols, so it is independent of the firmware
build. Only `keymaps.sha256` is firmware-specific: it lists the stock keymap
hashes the additions are known to fit, and the hash of each result.

## Keys added (eReader `_NLSBR20` profile, free chords only — `Space+G`/braille
grade is left untouched)

| Action | Chord / key |
| --- | --- |
| Play / pause (while playing) | Enter + dots 1-2-4 (Enter+F) |
| Read document / stop | Enter+F / Enter + dots 1-4 (Enter+C) |
| Rewind / fast-forward | inner thumb keys (Back / Advance) |
| Loop / switch text-audio | Space + dots 2-3-5-6 |
| Speed up / down (stock) | Enter+Dot5 / Enter+Dot2 |

Speech-control commands (`StopTTS`, `ToggleTTS`) are intentionally **not** added:
the firmware's TTS-control commands target the vendor speech service the eReader
lacks, so handling them belongs in `nls-speech`, not here.

## Build and install

The package is built by [Openbread](https://github.com/LibreBraille/openbread)'s
`packages/nls-bard-audio` recipe, from a tagged release of this repo, and
installs from the Openbread feed:

```sh
opkg install nls-bard-audio
# reboot when prompted
```

The apps appear audio-capable after the reboot. `opkg remove nls-bard-audio` and
reboot to revert to stock.

To build the shim yourself (needs an armhf cross compiler; override with `CC=`):

```sh
sh build.sh                 # -> build/hasaudio-shim.so
sh tests/test-keymap.sh     # keymap.awk tests, on the host
```

### Supporting another firmware

No firmware files are shipped or needed to build. To add a firmware, run
`keymap.awk` on its stock `keymap_content_reader.xml` and `keymap_ui_toolbox.xml`
and check the result, then add a line per file to `keymaps.sha256`:

```sh
awk -v keymap=ui_toolbox -f data/opt/lib/nls-bard-audio/keymap.awk keymap_ui_toolbox.xml > out.xml
echo "$(sha256sum < keymap_ui_toolbox.xml | cut -d' ' -f1) $(sha256sum < out.xml | cut -d' ' -f1) keymap_ui_toolbox.xml"
```

## Layout

| Path | Purpose |
| --- | --- |
| `src/hasaudio-shim.c` | the LD_PRELOAD shim (3 capability symbols → true) |
| `build.sh` | builds the shim |
| `data/opt/bin/nls-bard-audio` | control script (start/stop/enable/disable/check/status) |
| `data/opt/lib/nls-bard-audio/keymap.awk` | adds the audio keys to a stock keymap |
| `data/opt/lib/nls-bard-audio/keymaps.sha256` | stock keymaps it fits, and the expected results |
| `data/opt/lib/nls-bard-audio/*-wrap` | app wrappers bound over `/usr/bin/<app>` |
| `data/etc/init.d/S61nls-bard-audio` | thin boot hook |
| `tests/test-keymap.sh` | tests for `keymap.awk` |

## License

MIT, matching the Cellshock project.
