# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

RUST_MIN_VER="1.95.0"
# Desde la 0.23.0 usa varios commits de craft-libs a la vez: con CRATES y
# GIT_CRATES (craft-gitdeps) solo cabe uno por crate y cargo no resuelve.
inherit craft-cargohome optfeature

DESCRIPTION="Open-source photo editor and raw developer (Lightroom-style), written in Rust"
HOMEPAGE="
	https://getartcraft.com/apps/lightcraft
	https://github.com/storytold/lightcraft
"

LICENSE="|| ( Apache-2.0 MIT ) OFL-1.1"
# Dependent crate licenses
LICENSE+="
	Apache-2.0 BSD-2 BSD Boost-1.0 CDLA-Permissive-2.0 IJG ISC MIT
	MPL-2.0 UoI-NCSA Unicode-3.0 ZLIB
"
KEYWORDS="~amd64"
IUSE="heif"
# Los tests necesitan colecciones de fotos RAW de prueba que no vienen en el tarball
RESTRICT="mirror test"

# Ventanas (X11/Wayland) y GPU se cargan con dlopen en tiempo de ejecución
RDEPEND+="
	x11-libs/libX11
	x11-libs/libxcb:=
	x11-libs/libXcursor
	x11-libs/libXi
	x11-libs/libxkbcommon[X]
"

QA_FLAGS_IGNORED="usr/bin/.*"

CRAFT_PKGS=( lightcraft lightcraft-cli )

src_compile() {
	local args=( -p lightcraft -p lightcraft-cli --bins )
	use heif && args+=( --features heif )
	cargo build --release --offline --frozen -j"$(makeopts_jobs)" \
		"${args[@]}" || die "cargo build failed"
}

src_install() {
	# Binarios, .desktop, iconos hicolor y documentación
	craft-cargohome_src_install

	local app_id=ai.storyteller.lightcraft
	insinto /usr/share/mime/packages
	newins packaging/linux/${app_id}.mime.xml ${app_id}.xml

	sed -e "s/@VERSION@/${PV}/g" -e "s/@DATE@/2026-12-13/g" \
		packaging/linux/${app_id}.metainfo.xml.in > "${T}"/${app_id}.metainfo.xml || die
	insinto /usr/share/metainfo
	doins "${T}"/${app_id}.metainfo.xml
}

pkg_postinst() {
	xdg_pkg_postinst

	optfeature "native file dialogs" sys-apps/xdg-desktop-portal
	optfeature "Vulkan rendering on Mesa drivers" media-libs/mesa[vulkan]

	elog "Los modelos de reducción de ruido se descargan desde la propia aplicación"
	elog "la primera vez que se usan."
}
