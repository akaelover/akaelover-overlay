# Copyright 2026
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit desktop xdg

DESCRIPTION="Native port of Astral Chain, built from your own game files (binary setup)"
HOMEPAGE="https://github.com/captainj-sparrow/astral-chain-pc-recomp"
SRC_URI="https://github.com/captainj-sparrow/astral-chain-pc-recomp/releases/download/${PV}/Astral-Chain-Setup-${PV}-x86_64.AppImage
	-> ${P}.AppImage"

S="${WORKDIR}/squashfs-root"

# El programa es MIT; el resto son los componentes que trae la AppImage
LICENSE="MIT Apache-2.0 Apache-2.0-with-LLVM-exceptions BSD GPL-3+ ISC LGPL-2.1+ PSF-2 ZLIB"
SLOT="0"
KEYWORDS="-* ~amd64"
# Trae su propio compilador, bibliotecas estáticas y Python: no tocar
RESTRICT="mirror strip test"

# SDL3, Opus y libvpx van incluidos; SDL3 carga estas bibliotecas al arrancar
RDEPEND="
	dev-libs/wayland
	media-libs/fontconfig
	media-libs/freetype
	media-libs/vulkan-loader[X,wayland]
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
	cp -a . "${ED}/opt/${PN}/" || die
	fperms -R a+rX "/opt/${PN}"

	# Instalador: crea el juego a partir de los ficheros del usuario
	newbin - astral-chain-setup <<-EOF
		#!/bin/sh
		exec "${EPREFIX}/opt/${PN}/AppRun" "\$@"
	EOF

	# Juego: la carpeta del usuario, o el instalador si aún no existe
	newbin - astral-chain <<-EOF
		#!/bin/sh
		dir="\${ASTRAL_CHAIN_DIR:-\${XDG_DATA_HOME:-\$HOME/.local/share}/astral-chain}"
		if [ -x "\$dir/astralchain" ]; then
			cd "\$dir" && exec ./astralchain "\$@"
		fi
		echo "No hay juego en \$dir: se abre el instalador" >&2
		exec "${EPREFIX}/opt/${PN}/AppRun"
	EOF

	newicon astralchain-setup.png astral-chain.png
	make_desktop_entry astral-chain "Astral Chain" astral-chain "Game;ActionGame"
	make_desktop_entry astral-chain-setup "Astral Chain (instalador)" astral-chain "Game;"
}

pkg_postinst() {
	xdg_pkg_postinst
	elog "El paquete no incluye el juego. Ejecuta 'astral-chain-setup' con tu copia"
	elog "1.0.0 (NSP o XCI), la actualización 1.0.1 (NSP) y tu prod.keys."
	elog "Instálalo en ~/.local/share/astral-chain, donde lo busca 'astral-chain',"
	elog "o indica otra carpeta con la variable ASTRAL_CHAIN_DIR."
	if [[ -n ${REPLACING_VERSIONS} ]]; then
		elog "Tras actualizar, vuelve a ejecutar 'astral-chain-setup' y elige"
		elog "actualizar el juego instalado: conserva partidas y ajustes."
	fi
}
