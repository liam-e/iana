#!/usr/bin/env bash
# Install test for the iana package. Runs as root inside a throwaway Arch container,
# with the project mounted read-only at /src:
#
#   docker run --rm -v "$PWD:/src:ro" archlinux:latest bash /src/tests/install_test.sh
#
# Builds the package from aur/PKGBUILD and the checked-out etc/ files, swaps it in for
# iana-etc, and checks lookups, agreement with iana-etc, upgrades with local edits, and
# switching back.
set -euo pipefail

fail() { echo "FAIL: $*" >&2; exit 1; }
# Exact name match: pacman -Q also answers for packages that "provide" the name.
installed() { pacman -Qq | grep -qx "$1"; }
step() { echo; echo "==> $*"; }

step "Preparing container"
pacman -Syu --noconfirm --needed base-devel namcap >/dev/null
useradd -m builder
cp /etc/services /tmp/arch-services
cp /etc/protocols /tmp/arch-protocols
pkgver=$(sed -n 's/^pkgver=//p' /src/aur/PKGBUILD)

# build REL [EXTRA_LINE]: build pkgrel REL, optionally appending a line to services.
# Prints the package path. Checksums are enforced unless the content was altered.
build() {
    local rel=$1 extra=${2:-} dir=/tmp/build-$1 checks=()
    mkdir -p "$dir"
    sed "s/^pkgrel=.*/pkgrel=$rel/" /src/aur/PKGBUILD > "$dir/PKGBUILD"
    cp /src/etc/services "$dir/services-$pkgver-$rel"
    cp /src/etc/protocols "$dir/protocols-$pkgver-$rel"
    if [[ -n $extra ]]; then
        echo "$extra" >> "$dir/services-$pkgver-$rel"
        checks=(--skipchecksums)
    fi
    chown -R builder "$dir"
    su builder -c "cd $dir && makepkg --noconfirm -f ${checks[*]:-}" >/dev/null
    echo "$dir/iana-$pkgver-$rel-any.pkg.tar.zst"
}

step "Building pkgrel 1 (checksums must match etc/)"
pkg1=$(build 1)
lint=$(namcap "$pkg1" /src/aur/PKGBUILD)
[[ -z $lint ]] || fail "namcap: $lint"

step "Replacing iana-etc"
pacman -U --noconfirm --ask=4 "$pkg1" >/dev/null
installed iana || fail "iana not installed"
! installed iana-etc || fail "iana-etc still installed"
pacman -Dk >/dev/null || fail "dependency check failed (filesystem needs iana-etc)"
cmp -s /etc/services /src/etc/services || fail "/etc/services differs from etc/services"
cmp -s /etc/protocols /src/etc/protocols || fail "/etc/protocols differs from etc/protocols"

step "Checking lookups through glibc"
expect() { [[ $($1 | tr -s ' ') == "$2" ]] || fail "$1 gave '$($1)', expected '$2'"; }
expect "getent services ssh" "ssh 22/tcp"
expect "getent services 443/tcp" "https 443/tcp"
expect "getent services domain/udp" "domain 53/udp"
expect "getent protocols tcp" "tcp 6 TCP"
expect "getent protocols 17" "udp 17 UDP"
getent services 9/dccp >/dev/null || fail "dccp entry not readable"

step "Comparing with iana-etc's files"
# Every entry must match iana-etc where iana-etc has that name. Names iana-etc lacks
# (registered after its last update) are allowed and counted.
awk '
    FNR == NR { if ($0 !~ /^#/ && NF) { seen[$1 " " $2] = 1; split($2, p, "/"); has[$1 "/" p[2]] = 1 }; next }
    /^#/ || !NF { next }
    { split($2, p, "/") }
    !(($1 "/" p[2]) in has) { new++; next }
    { checked++ }
    !(($1 " " $2) in seen) { print "mismatch: " $0; bad++ }
    END { printf "services: %d checked against iana-etc, %d not in it\n", checked, new; exit bad > 0 }
' /tmp/arch-services /etc/services || fail "services disagree with iana-etc"
awk '
    FNR == NR { if ($0 !~ /^#/ && NF) { num[$1] = $2 }; next }
    /^#/ || !NF { next }
    !($1 in num) { new++; next }
    num[$1] != $2 { print "mismatch: " $0 " (iana-etc: " num[$1] ")"; bad++ }
    END { printf "protocols: %d not in iana-etc\n", new; exit bad > 0 }
' /tmp/arch-protocols /etc/protocols || fail "protocols disagree with iana-etc"

step "Upgrading with a local edit"
echo "localsvc        65000/tcp" >> /etc/services
pkg2=$(build 2 "# changed in pkgrel 2")
pacman -U --noconfirm "$pkg2" >/dev/null
grep -q '^localsvc' /etc/services || fail "local edit lost on upgrade"
[[ -f /etc/services.pacnew ]] || fail "no /etc/services.pacnew after upgrade"
grep -q 'changed in pkgrel 2' /etc/services.pacnew || fail ".pacnew is not the new file"
expect "getent services localsvc" "localsvc 65000/tcp"

step "Switching back to iana-etc"
pacman -S --noconfirm --ask=4 iana-etc >/dev/null
installed iana-etc || fail "iana-etc not reinstalled"
! installed iana || fail "iana still installed"
pacman -Dk >/dev/null || fail "dependency check failed after switching back"

echo
echo "All install tests passed."
