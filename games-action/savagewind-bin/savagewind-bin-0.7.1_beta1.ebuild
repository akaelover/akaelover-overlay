# Copyright 2026
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit desktop xdg

MY_PN="${PN%-bin}"
# 0.7.1_beta1 -> 0.7.1-beta.1
MY_PV="${PV/_beta/-beta.}"

DESCRIPTION="Native port of Zelda: Breath of the Wild, needs your own game files (binary)"
HOMEPAGE="https://github.com/Revivedx/SavageWindRecomp"
SRC_URI="https://github.com/Revivedx/SavageWindRecomp/releases/download/v${MY_PV}/Savage_Wind-${MY_PV}-x86_64.AppImage
	-> ${P}.AppImage"

S="${WORKDIR}/squashfs-root"

# El programa es MIT; el resto son los componentes que trae la AppImage
LICENSE="MIT Apache-2.0 Apache-2.0-with-LLVM-exceptions BSD CC0-1.0 GPL-2 LGPL-2.1+ OFL-1.1 PSF-2 ZLIB"
SLOT="0"
KEYWORDS="-* ~amd64"
# strip rompe swgen (PyInstaller) y las bibliotecas de zig
RESTRICT="mirror strip test"

# SDL3 y FFmpeg van incluidos; SDL3 carga estas bibliotecas al arrancar.
# curl: lo usa la configuración para descargar NVIDIA DLSS
RDEPEND="
	dev-libs/wayland
	media-libs/vulkan-loader[X,wayland]
	net-misc/curl
	sys-apps/dbus
	virtual/libudev
	virtual/zlib
	x11-libs/libX11
	x11-libs/libXcursor
	x11-libs/libXext
	x11-libs/libXi
	x11-libs/libXrandr
	x11-libs/libxkbcommon
	x11-misc/xdg-utils
	|| (
		media-video/pipewire
		media-libs/libpulse
		media-libs/alsa-lib
	)
"

QA_PREBUILT="opt/${PN}/*"

src_unpack() {
	cp "${DISTDIR}/${P}.AppImage" "${WORKDIR}/" || die
	chmod +x "${WORKDIR}/${P}.AppImage" || die
	cd "${WORKDIR}" || die
	"./${P}.AppImage" --appimage-extract >/dev/null || die "No se pudo extraer la AppImage"
}

src_install() {
	# cp -a para conservar enlaces y permisos de ejecución (doins los pierde)
	dodir "/opt/${PN}"
	cp -a usr "${ED}/opt/${PN}/" || die
	fperms -R a+rX "/opt/${PN}"

	# Las actualizaciones las lleva Portage: sin aviso de versión nueva
	newbin - "${MY_PN}" <<-EOF
		#!/bin/sh
		export SAVAGEWIND_NO_UPDATE_CHECK=1
		exec "${EPREFIX}/opt/${PN}/usr/bin/savagewind" "\$@"
	EOF

	domenu savagewind.desktop
	doicon savagewind.png
}

pkg_postinst() {
	xdg_pkg_postinst
	elog "El paquete no incluye el juego: hacen falta las carpetas exefs y romfs"
	elog "(y aoc1 y aoc2 para los DLC) de tu propia copia, versión 1.9.0."
	elog "Datos, partidas y ajustes: ~/.local/share/${MY_PN}"
	elog "Configuración y descarga de NVIDIA DLSS: ${MY_PN} --config"
}
