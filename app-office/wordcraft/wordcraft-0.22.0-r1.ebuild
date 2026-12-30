# Copyright 2026
# Distributed under the terms of the GNU General Public License v2

EAPI=8

RUST_MIN_VER="1.95.0"
CRAFT_FONTS_REV="b076417b5880bd4154bd22f00695b1d28c6bea83"
CRAFT_I18N_REV="02f5956811881daad9ea25c87501671b1e140a97"
inherit craft-cargohome

DESCRIPTION="Word processor written from scratch in pure Rust"
LICENSE+=" fonts? ( OFL-1.1 )"
KEYWORDS="~amd64"

CRAFT_PKGS=( wordcraft wordcraft-cli )
CRAFT_MANPAGES=1
