# Copyright 2026
# Distributed under the terms of the GNU General Public License v2

EAPI=8

RUST_MIN_VER="1.95.0"
CRAFT_FONTS_REV="b076417b5880bd4154bd22f00695b1d28c6bea83"
CRAFT_I18N_REV="09ca7a56a00e2de610d56c365704fc3e26109f5c"
inherit craft-cargohome

DESCRIPTION="Open-source 2D vector animation editor written in pure Rust"
LICENSE+=" fonts? ( OFL-1.1 )"
KEYWORDS="~amd64"
IUSE+=" +gpu +sound"

CRAFT_PKGS=( anicraft anicraft-cli )

src_compile() {
	# Todas las opciones de la app tienen su USE
	local CRAFT_NO_DEFAULT_FEATURES=1
	local CRAFT_FEATURES=(
		$(usev gpu anicraft/gpu-stage)
		$(usev sound anicraft/sound-output)
	)
	craft-cargohome_src_compile
}
