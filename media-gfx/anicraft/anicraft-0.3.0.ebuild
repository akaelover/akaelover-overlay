# Copyright 2026
# Distributed under the terms of the GNU General Public License v2

EAPI=8

RUST_MIN_VER="1.95.0"

inherit desktop multiprocessing rust xdg

DESCRIPTION="Open-source 2D vector animation editor written in pure Rust"
HOMEPAGE="https://github.com/storytold/anicraft"
SRC_URI="
	https://github.com/storytold/anicraft/archive/refs/tags/v${PV}.tar.gz -> ${P}.tar.gz
	https://github.com/akaelover/akaelover-overlay/releases/download/${P}-deps/${P}-deps.tar.xz
"

LICENSE="|| ( MIT Apache-2.0 )"
SLOT="0"
KEYWORDS="~amd64"

# Copia aquí las DEPEND/RDEPEND de deckcraft: misma base (egui/winit/wgpu)
RDEPEND=""
DEPEND="${RDEPEND}"
BDEPEND="virtual/pkgconfig"

src_configure() {
	# Caché de cargo empaquetada con «cargo fetch»: todos los crates y los
	# 11 commits de craft-libs, sin mapear nada a mano.
	export CARGO_HOME="${WORKDIR}/cargo-home"
	export CARGO_NET_OFFLINE=true
}

src_compile() {
	cargo build --release --offline --frozen -j$(makeopts_jobs) \
		-p anicraft -p anicraft-cli --bins || die "cargo build failed"
}

src_install() {
	local b
	for b in anicraft anicraft-cli; do
		[[ -x target/release/${b} ]] && dobin target/release/${b}
	done

	domenu packaging/linux/ai.storyteller.anicraft.desktop

	# El Icon= del .desktop decide el nombre con el que se instala el icono
	local icon
	icon=$(sed -n 's/^Icon=//p' packaging/linux/ai.storyteller.anicraft.desktop)
	local png
	png=$(find assets/app-icon -name '*.png' | sort | tail -n1)
	[[ -n ${png} ]] && newicon "${png}" "${icon:-anicraft}.png"

	einstalldocs
}
