# Copyright 2026
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit desktop xdg

MY_PN="${PN%-bin}"

DESCRIPTION="Native PC port of Super Mario Odyssey, needs your own game files (binary)"
HOMEPAGE="https://github.com/Simon3Sarkis/super-odyssey-pc-recomp"
SRC_URI="https://github.com/Simon3Sarkis/${MY_PN}/releases/download/v${PV}/Super.Odyssey.PC.Recomp-${PV}-linux-x86_64.AppImage
	-> ${P}.AppImage"

S="${WORKDIR}/squashfs-root"

# El programa es MIT; el resto son los componentes que trae la AppImage
LICENSE="MIT Apache-2.0 Apache-2.0-with-LLVM-exceptions BSD BSD-2 GPL-2 LGPL-2.1+ PSF-2 ZLIB"
SLOT="0"
KEYWORDS="-* ~amd64"
# strip rompe odysseygen (PyInstaller) y las bibliotecas de zig
RESTRICT="mirror strip test"

# SDL3 y FFmpeg van incluidos; SDL3 carga estas bibliotecas al arrancar
RDEPEND="
	dev-libs/wayland
	media-libs/vulkan-loader[X,wayland]
	net-misc/curl
	sys-apps/dbus
	virtual/libudev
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

src_prepare() {
	default
	sed -i "s|^Exec=SuperOdysseyRecomp|Exec=${MY_PN}|" superodysseyrecomp.desktop || die
}

src_install() {
	# cp -a para conservar enlaces y permisos de ejecución (doins los pierde)
	dodir "/opt/${PN}"
	cp -a usr "${ED}/opt/${PN}/" || die
	fperms -R a+rX "/opt/${PN}"

	# Las actualizaciones las lleva Portage: sin aviso de versión nueva
	newbin - "${MY_PN}" <<-EOF
		#!/bin/sh
		export ODYSSEY_NO_UPDATE_CHECK=1
		exec "${EPREFIX}/opt/${PN}/usr/bin/SuperOdysseyRecomp" "\$@"
	EOF

	domenu superodysseyrecomp.desktop
	newicon -s 512 superodysseyrecomp.png superodysseyrecomp.png
}

pkg_postinst() {
	xdg_pkg_postinst
	elog "El paquete no incluye el juego: hacen falta las carpetas exefs y romfs"
	elog "de tu propia copia de Super Mario Odyssey (1.0.0, o 1.4.1 ya aplicada)."
	elog "Datos, partidas y shaders: ~/.local/share/${MY_PN}"
	elog "(o la carpeta que elijas al instalar el juego)."
}
