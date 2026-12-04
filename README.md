# nls-bard-audio (retired)

This package is retired. Its work is now part of
[nls-audio](https://github.com/LibreBraille/nls-audio) 0.7, which replaces it:
installing nls-audio 0.7 or later removes nls-bard-audio.

nls-audio now:

- reports the NLS eReader as audio-capable in every app, not only the BARD app
  and the book reader, so audiobooks play and, on 3.1.0, Bluetooth headphones
  can be paired and used;
- adds the audiobook keys (play/pause, stop, rewind/fast-forward, the loop and
  text-audio menu) to the eReader's keymaps at boot, the same way this package
  did: on copies bound over the stock files, only when the stock files match
  pinned hashes.

As before, nothing here touches copy protection: books are decrypted by the
reader's own BARD certificate and your account's book authorizations, exactly
as on the DA2. Only the device's capability answers change.

The last version of this package is in the history of this repository.

## License

MIT, see LICENSE.
