# Copyright 2026
# Distributed under the terms of the GNU General Public License v2

EAPI=8

RUST_MIN_VER="1.95.0"
CRAFT_FONTS_REV="c1db6d1a8ed772191241c3d185e2104be84d8691"
CRAFT_I18N_REV="951452be12daba79ba2bda179d0ca6305026a92f"
inherit craft-cargohome

DESCRIPTION="Node-based procedural material designer written in pure Rust"
LICENSE+=" fonts? ( OFL-1.1 )"
KEYWORDS="~amd64"

CRAFT_PKGS=( materialcraft materialcraft-cli )
