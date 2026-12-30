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

inherit craft-extras desktop multiprocessing rust shell-completion xdg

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

# @ECLASS_VARIABLE: CRAFT_FEATURES
# @DEFAULT_UNSET
# @DESCRIPTION:
# Opciones de cargo (array), siempre como paquete/opción. Se rellena en el
# src_compile del ebuild, antes de llamar a craft-cargohome_src_compile.

# @ECLASS_VARIABLE: CRAFT_NO_DEFAULT_FEATURES
# @DEFAULT_UNSET
# @DESCRIPTION:
# Si tiene algún valor, no se activan las opciones por defecto de la app: solo
# las de CRAFT_FEATURES. Hace falta para que los USE también puedan quitar.

# @ECLASS_VARIABLE: CRAFT_MANPAGES
# @DEFAULT_UNSET
# @DESCRIPTION:
# Si tiene algún valor, genera las páginas man y el autocompletado de ${PN}-cli
# (las apps que traen el ejemplo man-and-completions).

# @ECLASS_VARIABLE: CRAFT_ICON
# @DEFAULT_UNSET
# @DESCRIPTION:
# Ruta (relativa a ${S}) de un PNG para el icono, si el repo no trae
# un árbol hicolor/ ya hecho.

HOMEPAGE="https://github.com/${CRAFT_REPO}"
SRC_URI="
	https://github.com/${CRAFT_REPO}/archive/refs/tags/${CRAFT_TAG}.tar.gz -> ${P}.tar.gz
	https://github.com/${CRAFT_DEPS_REPO}/releases/download/${P}-deps/${P}-deps.tar.xz
	${CRAFT_EXTRAS_URI}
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
	craft-extras_export
}

craft-cargohome_src_compile() {
	[[ ${#CRAFT_PKGS[@]} -gt 0 ]] || die "${ECLASS}: CRAFT_PKGS vacío"
	local p args=()
	for p in "${CRAFT_PKGS[@]}"; do args+=( -p "${p}" ); done
	[[ -n ${CRAFT_NO_DEFAULT_FEATURES} ]] && args+=( --no-default-features )
	if [[ ${#CRAFT_FEATURES[@]} -gt 0 ]]; then
		args+=( --features "$(printf '%s,' "${CRAFT_FEATURES[@]}")" )
	fi
	einfo "cargo build ${args[*]}"
	cargo build --release --offline --frozen -j"$(makeopts_jobs)" \
		"${args[@]}" --bins || die "cargo build failed"

	if [[ -n ${CRAFT_MANPAGES} ]]; then
		cargo build --release --offline --frozen -j"$(makeopts_jobs)" \
			-p "${PN}-cli" --example man-and-completions || die "cargo build failed (man)"
		target/release/examples/man-and-completions "${T}"/cli-docs || die
	fi
}

craft-cargohome_src_install() {
	# Todos los ejecutables que ha dejado cargo (los build scripts van
	# en target/release/build/, a otra profundidad)
	local f
	while IFS= read -r -d '' f; do
		dobin "${f}"
	done < <(find target/release -maxdepth 1 -type f -executable -print0)

	# .desktop: los del propio proyecto, nunca los de vendor/
	local icon
	while IFS= read -r -d '' f; do
		domenu "${f}"
		[[ -z ${icon} ]] && icon=$(sed -n 's/^Icon=//p' "${f}")
	done < <(find packaging assets -name '*.desktop' -not -path '*/vendor/*' -print0 2>/dev/null)

	# Tipos de archivo (para abrir documentos con doble clic), ficha y miniaturas
	local dir name
	while IFS= read -r -d '' f; do
		dir=/usr/share/metainfo name=${f##*/}
		case ${name} in
			*.mime.xml) dir=/usr/share/mime/packages name=${name%.mime.xml}.xml ;;
			*.thumbnailer) dir=/usr/share/thumbnailers ;;
			*) name=${name%.in} ;;
		esac
		sed -e "s/@VERSION@/${PV}/g" -e "s/@DATE@/2026-12-29/g" "${f}" > "${T}/${name}" || die
		insinto "${dir}"
		doins "${T}/${name}"
	done < <(find packaging/linux assets/platforms/linux -maxdepth 1 \( -name '*.mime.xml' \
		-o -name '*.metainfo.xml' -o -name '*.metainfo.xml.in' -o -name '*.thumbnailer' \) \
		-print0 2>/dev/null)

	if [[ -n ${CRAFT_MANPAGES} ]]; then
		doman "${T}"/cli-docs/*.1
		newbashcomp "${T}/cli-docs/${PN}-cli.bash" "${PN}-cli"
		dozshcomp "${T}/cli-docs/_${PN}-cli"
		dofishcomp "${T}/cli-docs/${PN}-cli.fish"
	fi

	# Iconos: todos los árboles hicolor del repo (SolidCraft tiene uno para la
	# app y otro para sus documentos); si no hay ninguno, CRAFT_ICON
	local hc hay=
	while IFS= read -r -d '' hc; do
		insinto /usr/share/icons
		doins -r "${hc}"
		hay=1
	done < <(find assets packaging -type d -name hicolor -not -path '*/vendor/*' -print0 2>/dev/null)
	if [[ -z ${hay} && -n ${CRAFT_ICON} && -f ${CRAFT_ICON} ]]; then
		newicon -s 256 "${CRAFT_ICON}" "${icon:-${PN}}.png"
	fi

	einstalldocs
}

fi

EXPORT_FUNCTIONS src_configure src_compile src_install

RESTRICT+=" mirror"
