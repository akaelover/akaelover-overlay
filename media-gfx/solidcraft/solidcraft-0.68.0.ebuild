# Copyright 2026
# Distributed under the terms of the GNU General Public License v2

EAPI=8

RUST_MIN_VER="1.95.0"
CRAFT_REPO="tangency-labs/solidcraft"
inherit craft-cargohome

DESCRIPTION="Parametric 3D CAD written in Rust (community Craft app)"
KEYWORDS="~amd64"

CRAFT_PKGS=( solidcraft solidcraft-cli )
