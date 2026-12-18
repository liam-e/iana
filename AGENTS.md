# iana

Builds a short, curated `/etc/services` and `/etc/protocols` from the IANA registries and
publishes them as the `iana` AUR package, a drop-in for Arch's `iana-etc`.

- All logic is in `src/generate.py`, using the standard library only. Keep it that way.
- `etc/` and `aur/` are generated. Don't edit them by hand: change the generator or
  `data/services.allow`, then run `uv run make generate`.
- The AUR's `.SRCINFO` is written by the generator, not by makepkg. After changing the PKGBUILD
  template, check it with `cd aur && diff <(makepkg --printsrcinfo) .SRCINFO`.
- Release tags are `pkgver-pkgrel` (e.g. `20261217-1`). The PKGBUILD downloads `etc/` from that
  tag, so a tag must point at the commit holding the matching files.
- Run `uv run make test lint` before finishing, and `make install-test` (needs Docker) after
  changing the PKGBUILD template or anything under `etc/`.
