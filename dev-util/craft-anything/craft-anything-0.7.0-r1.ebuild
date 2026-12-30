# Copyright 2026
# Distributed under the terms of the GNU General Public License v2

EAPI=8

RUST_MIN_VER="1.97.0"
CRAFT_FONTS_REV="b076417b5880bd4154bd22f00695b1d28c6bea83"
inherit craft-cargohome

DESCRIPTION="Inspect how any app works and build your own version with an AI agent"
LICENSE+=" fonts? ( OFL-1.1 )"
KEYWORDS="~amd64"
IUSE+=" +wasm-plugins"

CRAFT_PKGS=( craft-anything craft-anything-cli )

src_compile() {
	# Todas las opciones de la app tienen su USE
	local CRAFT_NO_DEFAULT_FEATURES=1
	local CRAFT_FEATURES=(
		$(usev wasm-plugins craft-anything/wasm-plugins)
		$(usev wasm-plugins craft-anything-cli/wasm-plugins)
	)
	craft-cargohome_src_compile
}
