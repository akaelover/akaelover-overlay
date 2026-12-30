# Copyright 2026
# Distributed under the terms of the GNU General Public License v2

EAPI=8

RUST_MIN_VER="1.95.0"
CRAFT_REPO="tangency-labs/solidcraft"
inherit craft-cargohome

DESCRIPTION="Parametric 3D CAD written in Rust (community Craft app)"
KEYWORDS="~amd64"
IUSE+=" +cadir +mesh-convert +profile +raytrace +render-library +usage-stats"

CRAFT_PKGS=( solidcraft solidcraft-cli )

src_compile() {
	# Todas las opciones de la app tienen su USE
	local CRAFT_NO_DEFAULT_FEATURES=1
	local CRAFT_FEATURES=(
		# El núcleo geométrico no es opcional
		solidcraft/solidcore
		solidcraft-cli/solidcore
		$(usev cadir solidcraft/cadir)
		$(usev cadir solidcraft-cli/cadir)
		$(usev mesh-convert solidcraft/mesh-convert)
		$(usev mesh-convert solidcraft-cli/mesh-convert)
		$(usev profile solidcraft/profile)
		$(usev profile solidcraft-cli/profile)
		$(usev raytrace solidcraft/raytrace-cpu)
		$(usev raytrace solidcraft-cli/raytrace-cpu)
		$(usev render-library solidcraft/bundled-render-library)
		$(usev usage-stats solidcraft/usage-stats)
	)
	craft-cargohome_src_compile
}
