# Copyright 2026
# Distributed under the terms of the GNU General Public License v2

# @ECLASS: craft-cargohome.eclass
# @MAINTAINER:
# juanpedro@tuta.io
# @SUPPORTED_EAPIS: 8
# @BLURB: Apps de la Craft App Suite compiladas con una caché de cargo empaquetada
# @DESCRIPTION:
# En vez de listar CRATES y mapear a mano cada commit de craft-libs, se usa
# un tarball con el CARGO_HOME que deja «cargo fetch --locked» (lo genera
# scripts/craft-deps.sh). Cada commit git queda como fuente propia, así que
# no hay colisiones en el lockfile ni hashes que mantener.
#
# Ebuild mínimo:
#   EAPI=8
#   RUST_MIN_VER="1.95.0"
#   inherit craft-cargohome
#   DESCRIPTION="..."
#   CRAFT_PKGS=( foo foo-cli )

case ${EAPI} in
	8) ;;
	*) die "${ECLASS}: EAPI ${EAPI:-0} no soportado" ;;
esac

if [[ -z ${_CRAFT_CARGOHOME_ECLASS} ]]; then
_CRAFT_CARGOHOME_ECLASS=1

: "${RUST_MIN_VER:=1.95.0}"

inherit desktop multiprocessing rust xdg

# @ECLASS_VARIABLE: CRAFT_REPO
# @PRE_INHERIT
# @DESCRIPTION:
# Repositorio de GitHub (dueño/nombre). Por defecto storytold/${PN}.
: "${CRAFT_REPO:=storytold/${PN}}"

# @ECLASS_VARIABLE: CRAFT_TAG
# @PRE_INHERIT
# @DESCRIPTION:
# Etiqueta git de la versión. Por defecto v${PV}.
: "${CRAFT_TAG:=v${PV}}"

# @ECLASS_VARIABLE: CRAFT_DEPS_REPO
# @DESCRIPTION:
# Repo donde se publican los tarballs de dependencias.
: "${CRAFT_DEPS_REPO:=akaelover/akaelover-overlay}"

# @ECLASS_VARIABLE: CRAFT_PKGS
# @REQUIRED
# @DESCRIPTION:
# Paquetes de cargo a compilar (array), p. ej. ( foo foo-cli ).

# @ECLASS_VARIABLE: CRAFT_ICON
# @DEFAULT_UNSET
# @DESCRIPTION:
# Ruta (relativa a ${S}) de un PNG para el icono, si el repo no trae
# un árbol hicolor/ ya hecho.

HOMEPAGE="https://github.com/${CRAFT_REPO}"
SRC_URI="
	https://github.com/${CRAFT_REPO}/archive/refs/tags/${CRAFT_TAG}.tar.gz -> ${P}.tar.gz
	https://github.com/${CRAFT_DEPS_REPO}/releases/download/${P}-deps/${P}-deps.tar.xz
"
S="${WORKDIR}/${CRAFT_REPO#*/}-${CRAFT_TAG#v}"

LICENSE="|| ( MIT Apache-2.0 )"
SLOT="0"

BDEPEND="virtual/pkgconfig"

# Mismo stack para todas: egui/winit/wgpu + audio + portapapeles
DEPEND="
	media-libs/alsa-lib
	media-libs/fontconfig
	media-libs/vulkan-loader
	x11-libs/libxkbcommon
	dev-libs/wayland
"
RDEPEND="${DEPEND}"

craft-cargohome_src_configure() {
	export CARGO_HOME="${WORKDIR}/cargo-home"
	export CARGO_NET_OFFLINE=true
}

craft-cargohome_src_compile() {
	[[ ${#CRAFT_PKGS[@]} -gt 0 ]] || die "${ECLASS}: CRAFT_PKGS vacío"
	local p args=()
	for p in "${CRAFT_PKGS[@]}"; do args+=( -p "${p}" ); done
	cargo build --release --offline --frozen -j"$(makeopts_jobs)" \
		"${args[@]}" --bins || die "cargo build failed"
}

craft-cargohome_src_install() {
	# Todos los ejecutables que ha dejado cargo (los build scripts van
	# en target/release/build/, a otra profundidad)
	local f
	while IFS= read -r -d '' f; do
		dobin "${f}"
	done < <(find target/release -maxdepth 1 -type f -executable -print0)

	# .desktop: los del propio proyecto, nunca los de vendor/
	local desktop icon
	while IFS= read -r -d '' f; do
		domenu "${f}"
		[[ -z ${icon} ]] && icon=$(sed -n 's/^Icon=//p' "${f}")
	done < <(find packaging assets -name '*.desktop' -not -path '*/vendor/*' -print0 2>/dev/null)

	# Iconos: árbol hicolor del repo si existe; si no, CRAFT_ICON
	local hc
	hc=$(find assets packaging -type d -name hicolor -not -path '*/vendor/*' 2>/dev/null | head -n1)
	if [[ -n ${hc} ]]; then
		insinto /usr/share/icons
		doins -r "${hc}"
	elif [[ -n ${CRAFT_ICON} && -f ${CRAFT_ICON} ]]; then
		newicon -s 256 "${CRAFT_ICON}" "${icon:-${PN}}.png"
	fi

	einstalldocs
}

fi

EXPORT_FUNCTIONS src_configure src_compile src_install

RESTRICT+=" mirror"
