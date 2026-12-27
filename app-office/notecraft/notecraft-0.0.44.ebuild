# Copyright 2026
# Distributed under the terms of the GNU General Public License v2

EAPI=8

RUST_MIN_VER="1.95.0"
CRAFT_REPO="AlienTechSoftware/notecraft"
inherit craft-cargohome

DESCRIPTION="Notes app with local dictation, written in Rust (community Craft app)"
KEYWORDS="~amd64"

CRAFT_PKGS=( notecraft notecraft-cli )
CRAFT_ICON="website/assets/icon-256.png"
