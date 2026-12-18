# iana

A small `/etc/services` and `/etc/protocols` for Arch Linux, built from the official
[IANA registries](https://www.iana.org/protocols) and packaged for the AUR.

Arch's `iana-etc` ships the whole port registry (about 300 KB, thousands of entries, mostly
obscure vendor ports). This package keeps only the ~100 services in
[`data/services.allow`](data/services.allow), which comes to about 10 KB: the same idea as
Debian's `netbase`. `/etc/protocols` is small, so it's kept whole.

## Install

It isn't on the AUR yet (AUR account registration is paused). Until it is, build it from this repo;
the PKGBUILD downloads the files from the matching release tag:

```sh
git clone https://github.com/liam-e/iana
cd iana/aur && makepkg -si   # say yes when pacman offers to remove iana-etc
```

Once it's on the AUR, `yay -S iana` (or any AUR helper) will do the same.

It `provides` and `conflicts` with `iana-etc`, so `filesystem`'s dependency stays satisfied.
Both files are `backup` files: entries you add locally survive upgrades.

## How it updates

A daily GitHub Action (`.github/workflows/update.yml`):

1. fetches IANA's XML registries and rebuilds `etc/services` and `etc/protocols`;
2. if either changed, install-tests the package in an Arch container, rewrites `aur/PKGBUILD` and `aur/.SRCINFO`, commits, and tags
   `<pkgver>-<pkgrel>`, where `pkgver` is the registry's own update date;
3. pushes the new PKGBUILD to the AUR, if the `AUR_SSH_KEY` secret is set.

If a name in the allowlist disappears from IANA, the build fails, so nothing vanishes silently.

## Development

```sh
uv run make test lint   # tests and flake8
uv run make generate    # fetch IANA data and regenerate etc/ and aur/
make install-test       # build, install and exercise the package in an Arch container
```

To add a service, put its exact IANA service name in `data/services.allow` and run
`make generate`.

## Licence

The generator is MIT (see `LICENSE`). The generated files are IANA registry data, which is not
subject to copyright.
