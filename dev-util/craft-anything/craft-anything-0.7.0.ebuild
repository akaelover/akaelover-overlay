# Copyright 2026
# Distributed under the terms of the GNU General Public License v2

EAPI=8

RUST_MIN_VER="1.97.0"

inherit craft-cargohome

DESCRIPTION="Inspect how any app works and build your own version with an AI agent"
KEYWORDS="~amd64"

CRAFT_PKGS=( craft-anything craft-anything-cli )
