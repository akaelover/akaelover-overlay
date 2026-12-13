# Copyright 2026
# Distributed under the terms of the GNU General Public License v2

EAPI=8

RUST_MIN_VER="1.95.0"
inherit craft-cargohome

DESCRIPTION="Read, organize and protect PDFs; written from scratch in pure Rust"
KEYWORDS="~amd64"

CRAFT_PKGS=( pdfcraft pdfcraft-cli )
