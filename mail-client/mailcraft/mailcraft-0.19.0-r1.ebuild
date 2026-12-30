# Copyright 2026
# Distributed under the terms of the GNU General Public License v2

EAPI=8

RUST_MIN_VER="1.95.0"
CRAFT_REPO="UCS-Care-Group/mailcraft"
inherit craft-cargohome

DESCRIPTION="Mail, calendar, contacts and tasks app written in Rust (community Craft app)"
KEYWORDS="~amd64"

CRAFT_PKGS=( mailcraft mailcraft-cli )
