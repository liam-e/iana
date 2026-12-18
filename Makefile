.PHONY: test lint generate check-pkg install-test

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

# Build and install the package in a throwaway Arch container. Needs Docker.
install-test:
	docker run --rm -v "$(CURDIR):/src:ro" archlinux:latest bash /src/tests/install_test.sh
