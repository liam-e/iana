.PHONY: test lint generate check-pkg

test:
	python -m pytest tests/ -v

lint:
	flake8 src/ tests/

# Fetch the IANA registries and rewrite etc/ and, if they changed, aur/.
generate:
	python -m src.generate

# Build the package from aur/ locally and lint it. Needs the release tag pushed.
check-pkg:
	cd aur && makepkg -f --clean && namcap PKGBUILD *.pkg.tar.zst
