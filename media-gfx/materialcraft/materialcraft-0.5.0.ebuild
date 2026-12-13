# Copyright 2026
# Distributed under the terms of the GNU General Public License v2

EAPI=8

RUST_MIN_VER="1.95.0"

inherit craft-cargohome

DESCRIPTION="Node-based procedural material designer written in pure Rust"
KEYWORDS="~amd64"

CRAFT_PKGS=( materialcraft materialcraft-cli )
