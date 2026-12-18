from __future__ import annotations

import xml.etree.ElementTree as ET
from pathlib import Path

import pytest

from src.generate import (
    build_protocols,
    build_services,
    current_version,
    read_allowlist,
    registry_date,
    render_aur,
)

SERVICES_XML = """<?xml version='1.0' encoding='UTF-8'?>
<registry xmlns="http://www.iana.org/assignments" id="service-names-port-numbers">
  <updated>2026-12-17</updated>
  <record><name>https</name><protocol>tcp</protocol>
    <description>http protocol over TLS/SSL</description><number>443</number></record>
  <record><name>ssh</name><protocol>udp</protocol>
    <description>The Secure Shell (SSH) Protocol</description><number>22</number></record>
  <record><name>ssh</name><protocol>tcp</protocol>
    <description>The Secure Shell
      (SSH) Protocol</description><number>22</number></record>
  <record><name>https</name><protocol>tcp</protocol><description>no port</description></record>
  <record><name>http-alt</name><protocol>tcp</protocol><number>8080</number></record>
  <record><name>http-alt</name><protocol>tcp</protocol><number>591</number></record>
  <record><name>x11</name><protocol>tcp</protocol><number>6000-6063</number></record>
  <record><name>telnet</name><protocol>tcp</protocol><number>23</number></record>
  <record><protocol>tcp</protocol><number>1-2</number></record>
</registry>"""

PROTOCOLS_XML = """<?xml version='1.0' encoding='UTF-8'?>
<registry xmlns="http://www.iana.org/assignments" id="protocol-numbers">
  <updated>2026-03-09</updated>
  <registry id="protocol-numbers-1">
    <record><value>0</value><name>HOPOPT</name>
      <description>IPv6 Hop-by-Hop Option</description></record>
    <record><value>6</value><name>TCP</name><description>Transmission Control</description></record>
    <record><value>124</value><name>ISIS over IPv4</name></record>
    <record><value>148-252</value><description>Unassigned</description></record>
  </registry>
</registry>"""


def services_root() -> ET.Element:
    return ET.fromstring(SERVICES_XML)


def test_read_allowlist_skips_comments_and_blanks(tmp_path: Path) -> None:
    allow = tmp_path / "allow"
    allow.write_text("# header\n\nssh\nhttps  # web\n")
    assert read_allowlist(allow) == ["ssh", "https"]


def test_registry_date() -> None:
    assert registry_date(services_root()) == "20261217"


def test_build_services_filters_and_orders_by_port() -> None:
    text = build_services(services_root(), ["https", "ssh", "http-alt"])
    entries = [line for line in text.splitlines() if line and not line.startswith("#")]
    assert [e.split("#")[0].split() for e in entries] == [
        ["ssh", "22/tcp"],
        ["ssh", "22/udp"],
        ["https", "443/tcp"],
        ["http-alt", "591/tcp"],
        ["http-alt", "8080/tcp"],
    ]
    assert entries[0].endswith("# The Secure Shell (SSH) Protocol")
    assert "telnet" not in text


def test_build_services_fails_on_unknown_or_range_only_name() -> None:
    with pytest.raises(ValueError, match="nonexistent, x11"):
        build_services(services_root(), ["ssh", "x11", "nonexistent"])


def test_build_protocols_skips_ranges_and_names_with_spaces() -> None:
    text = build_protocols(ET.fromstring(PROTOCOLS_XML))
    entries = [line for line in text.splitlines() if line and not line.startswith("#")]
    assert [e.split("#")[0].split() for e in entries] == [
        ["hopopt", "0", "HOPOPT"],
        ["tcp", "6", "TCP"],
    ]


def test_render_aur_and_read_back_version(tmp_path: Path) -> None:
    sums = {"services": "a" * 64, "protocols": "b" * 64}
    pkgbuild, srcinfo = render_aur("20261217", 2, sums)
    assert "pkgver=20261217\npkgrel=2\n" in pkgbuild
    assert "provides=('iana-etc')" in pkgbuild
    assert "/$pkgver-$pkgrel/etc/services" in pkgbuild
    assert (
        "\tsource = services-20261217-2::https://raw.githubusercontent.com/"
        "liam-e/iana/20261217-2/etc/services\n"
    ) in srcinfo
    assert f"\tsha256sums = {'b' * 64}\n" in srcinfo

    path = tmp_path / ".SRCINFO"
    assert current_version(path) == ("", 0)
    path.write_text(srcinfo)
    assert current_version(path) == ("20261217", 2)
